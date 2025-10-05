# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Setup ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

# packages
library("tidyverse")
library("boot")
library("fANCOVA")
library("Kendall")
library("mblm")
library("quantreg")
library("randtests")
library("dplyr")
library("ggridges")

Sys.setlocale(locale = "C")

# colors
red <- rgb(244, 28, 41, max = 255)
blue <- rgb(10, 115, 180, max = 255)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Helper functions ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

# bootstrap loess
boot_loess <- function(fit, n_boot = 1000, alpha = 0.05) {
  n <- length(fit$y)
  # matrix to store the resamples
  mat <- matrix(NA, ncol = n_boot + 1, nrow = n)
  mat[, 1] <- fit$x
  # residuals from which resampling is made
  res <- resid(fit)
  # resampling
  for (i in 2:(n_boot + 1)) {
    yhat <- fit$y + sample(res, n, replace = TRUE)
    fithat <- loess(yhat ~ fit$x, span = fit$pars$span)
    mat[, i] <- predict(fithat)
  }
  # estimate interval
  mat_conf <- apply(mat[, -1], 1, quantile, c(alpha / 1, 0.5, 1 - alpha / 2))
  mat_conf <- cbind(mat[, 1], t(mat_conf))
  # return
  return(list(t = mat, conf = mat_conf))
}

# bootstrap median
boot_median <- function(x, indices) {
  return(median(x[indices]))
}

# bootstrap univariate median regression slope
boot_slope_q <- function(dat, indices) {
  datB <- dat[indices, ]
  fit <- rq(datB[, 2] ~ datB[, 1], tau = 0.5)
  return(coef(fit)[2])
}

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Load data and preprocessing ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
MinYear<-1920
MaxYear<-2020

MC<-1000 
First_ring<-1920
Last_ring<-2020
It=3 # Minimum intensity of GDs used in the analysis 

GD<-read.table("Seasonally_dated_GDs.txt",header=T) %>% filter(yr >= MinYear & yr <= MaxYear 
                                                     & Intensity>=It) %>% as.data.frame() 
                                                    # Intensity >= It, includes 408 GD, Intensity > It, only includes Injuries


GD<- GD %>%
  mutate(Intensity2=Intensity,
         Intensity2=ifelse(Intensity==4,"Strong",Intensity2), # recode intensity to make the distinction weak (square), strong (circle) in the plot
         Intensity2=ifelse(Intensity!=4,"Weak",Intensity2),
    GD, doy = case_when(
    Season == "1_D" ~ 22,
    Season == "2_EE" ~ 147,
    Season == "3_ME" ~ 169,
    Season == "4_LE" ~ 188,
    Season == "5_EL" ~ 212,
    TRUE ~ 251
  ),
  GD, Quality = case_when(
    Season == "1_D" ~ 113,
    Season == "2_EE" ~ 12,
    Season == "3_ME" ~ 11,
    Season == "4_LE" ~ 8,
    Season == "5_EL" ~ 15,
    TRUE ~ 23
  ),
  date=as.Date(ISOdate(yr, 1, 1)) 
  )%>% as.data.frame()

cum_sum_GD<-dplyr::count(GD,yr)%>%
  mutate(cum_sum = cumsum(n))

#create an empty matrix for MC sampling
dat<-do.call("cbind", replicate(MC,GD$doy,simplify = FALSE))
dat<-cbind.data.frame(GD$Id,GD$yr, GD$date,GD$Intensity2,dat)
colnames(dat)<- c("Id","Year","date","Intensity",paste0("Sample",seq(1,MC,1)))


Wood_comp=c(-90,135,158,180,196,227,273)

for (i in 1:nrow(dat))
  {
  for (j in 3:ncol(dat))
  {
    if( dat[i,j]==22) { 
      dat[i,j]=sample(seq(Wood_comp[1], Wood_comp[2], 1),1)}
    if( dat[i,j]==147){ 
      dat[i,j]=sample(seq(Wood_comp[2]+1, Wood_comp[3], 1),1)} 
    if( dat[i,j]==169){
      dat[i,j]=sample(seq(Wood_comp[3]+1, Wood_comp[4], 1),1)}
    if( dat[i,j]==188){
      dat[i,j]=sample(seq(Wood_comp[4]+1, Wood_comp[5], 1),1)}
    if( dat[i,j]==212){
      dat[i,j]=sample(seq(Wood_comp[5]+1, Wood_comp[6], 1),1)}
    if( dat[i,j]==251){
      dat[i,j]=sample(seq(Wood_comp[6]+1, Wood_comp[7], 1),1)}
  }
}

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Trend in Day of the Year for Complete Time Series based on LOESS ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

dat<-dat %>%
  pivot_longer(
    cols = starts_with("Sample"),
    names_to = "Boot",
    values_to = "Julian") %>%
    group_by(Boot)

# estimate LOESS

dat_test <-dat %>%
  group_by(Boot) %>%
  summarize(yr=(boot_loess(loess.as(Year, Julian, criterion = "gcv"))$conf[,1]),
            lo=(boot_loess(loess.as(Year, Julian, criterion = "gcv"))$conf[,2]),
            med=(boot_loess(loess.as(Year, Julian, criterion = "gcv"))$conf[,3]),
            up=(boot_loess(loess.as(Year, Julian, criterion = "gcv"))$conf[,4])) %>%
  as.data.frame()
  
dat_test <- dat_test[order(dat_test$yr), ]%>%
  as.data.frame()

data_test<-dat_test %>% 
  group_by(yr) %>%
  summarize(med=(mean(med)),
            lo=mean(lo),
            up=mean(up))


dat_group <- dat %>% group_by(Year,Id,Intensity)%>%
  group_modify(~ {quantile(.x$Julian, probs = c(0.05,0.5,0.95))%>%
  tibble::enframe(name = "prob", value = "quantile")})%>%
  pivot_wider(names_from = prob, values_from = quantile)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Plot trends in seasonality based on local polynomial regression fig. 2A ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

plt_complete<-ggplot()+
  geom_errorbar(data=dat_group,aes(x=Year, y=`50%`, ymax = `95%`,ymin=`5%`),width = 0.01,col="grey",lwd=.1) +
  geom_point(data=dat_group,aes(x=Year, y=`50%`,group=Intensity,shape=Intensity,fill=cut(`50%`,c(-Inf,Wood_comp,Inf))))+
  scale_fill_manual(values=rev(c("#C8102E", "#F1BE48", "#524727", 
                                              "#9B945F", "#CAC7A7","white")),labels=c('D', 'EE', 'ME','LE','EL','LL'))+
  scale_shape_manual(values=c(21, 22))+
  labs(fill="Intra-annual season \n of wounding")+
  geom_hline(yintercept = c(-90,135,158,180,196,227,273)
             ,lwd=.1,col="black")+
  geom_line(data=data_test,aes(x=yr, y=med), col = blue, lwd = .5)+
  geom_ribbon(data =data_test, aes(x= yr, ymin=lo, ymax=up),fill="blue", alpha=0.2)+
  ggtitle(paste ("It>",It,"_","Min age ",First_ring,"-",Last_ring," GD=",nrow(GD)," period=",MinYear,"-",MaxYear, sep=""))+
  theme_light()+
  theme(plot.title = element_text(size=7, face="bold"),
    axis.title.x = element_text(size=7, face="bold"),
    axis.title.y = element_text(size=7, face="bold"),
    axis.text.x = element_text(size=7),
    axis.text.y = element_text(size=7),
    legend.title=element_text(size=7, face="bold"),
    legend.position="none"
  )+
  xlab("year") + ylab("Julian day")+
  scale_x_continuous(breaks = seq(MinYear, 2020, by = 20))+
  scale_y_continuous(breaks = seq(-200, 300, by = 100))

plot(plt_complete)

ggsave("Fig. 2A.pdf", plot=plt_complete, height=15, width=18, units=c("cm"))


# Estimation of the trends based on quantile and Theil Sen regression ------------------


pgf_dat <- data_test %>%
  mutate(y_low = med - lo, y_upp = up - med) %>%
  dplyr::select(x = yr, y = med, y_low, y_upp)

# Monte Carlo quantile regression (takes some time to execute)
x <- data_test$yr
n <- length(x)
n_MC <- 1000
mat <- matrix(NA, ncol = 3, nrow = n_MC)
for (i in 1:n_MC) {
  print(paste(i))
  y_MC <- runif(n, data_test$lo, data_test$up)
  dat_MC <- data.frame(x = x, y = y_MC)
  s_boot <- boot(dat_MC, boot_slope_q, R = 1000)
  mat[i, 1] <- s_boot$t0
  mat[i, c(2, 3)] <- boot.ci(s_boot, type = "perc")$perc[, c(4, 5)]
}
q_mat_ci <- mat

# Monte Carlo Theil Sen regression (takes some time to execute)
x <- data_test$yr
n <- length(x)
n_MC <- 1000
mat <- matrix(NA, ncol = 3, nrow = n_MC)
for (i in 1:n_MC) {
  print(paste(i))
  y_MC <- runif(n, data_test$lo, data_test$up)
  fit <- mblm(y_MC ~ x, repeated = TRUE)
  CIs <- confint(fit)
  mat[i, 1] <- fit$coefficients[2]
  mat[i, c(2, 3)] <- CIs[2, ]
}
t_mat_ci <- mat
colnames(t_mat_ci)<-c("t_mean","t_inf","t_sup")
colnames(q_mat_ci)<-c("q_mean","q_inf","q_sup")


# compute quantiles of resamples
t_mat_agg <- t(apply(t_mat_ci, 2, quantile, probs = c( 0.5,0.025, 0.975)))
q_mat_agg <- t(apply(q_mat_ci, 2, quantile, probs = c( 0.5,0.025, 0.975)))

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Plot slope distributions for changes in day of the year (Fig.2B,C)  --------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

mat_test<-cbind(t_mean=as.data.frame(t_mat_ci)$t_mean,q_mean=as.data.frame(q_mat_ci)$q_mean)
mat_test<-as.data.frame(mat_test)
mat_test<-  mat_test %>%pivot_longer(cols = t_mean:q_mean,names_to = "test", values_to = "value")
plt_test_distrib<-ggplot(mat_test, aes(x = value, y = test, group = test,fill = 0.5 - abs(0.5 - stat(ecdf)))) +
  stat_density_ridges(geom = "density_ridges_gradient", calc_ecdf = TRUE, quantile_lines = TRUE, quantiles = c(0.025,0.5, 0.975), alpha = 0.7,color="lightgrey")+
  scale_fill_viridis_c(option = "C",name = "Tail probability", direction = -1)+
 scale_y_discrete(labels=c("Quantile","Theil Sen"))+
  theme(
    axis.title.x = element_text(size=7, face="bold"),
    axis.title.y = element_text(size=7, face="bold"),
    axis.text.x = element_text(size=7),
    axis.text.y = element_text(size=7),
    legend.title=element_text(size=7, face="bold"),
    legend.position="none"
  )+
  labs(y="Regression type", x ="Computed slope")+
  theme_light()
  
ggsave("Fig. 2B.pdf", plot=plt_test_distrib, height=15, width=18, units=c("cm"))

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Plot the inset of Fig.2  --------
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
   
GD<-GD%>%mutate(decade = floor(yr/10)*10,
       decade=ifelse(decade == 2020,2000,decade),
       period=yr,
       period=ifelse(yr <= 1969,"1920-1969",period),
       period=ifelse(yr >= 1970,"1970-2020",period),)%>%as.data.frame()

GD_season_tab_R <- GD %>%
  group_by(decade, Season) %>%
  summarise(cnt = n()) %>%
  mutate(Freq = (cnt / sum(cnt)))

GD_period_tab_R <- GD %>%
  group_by(period, Season) %>%
  summarise(cnt = n()) %>%
  mutate(Freq = (cnt / sum(cnt)))

palette <- rev(c("#C8102E", "#F1BE48", "#524727", "#9B945F", "#CAC7A7","white"))

Inset <-ggplot(GD_season_tab_R, aes(x = Season, y = Freq))+
  geom_bar(
    aes(fill = Season), stat = "identity", color = "black",
    position = position_dodge(0.9)
  )+
  facet_wrap(~decade) + 
  scale_fill_manual(values = palette)+
  theme_bw()+
  theme(text = element_text(size = 8))  
plot(Inset)
ggsave("Inset Fig. 2.pdf", plot=Inset, height=12, width=18, units=c("cm"))


