# Script used to compute fig. 3, fig 4 and S1.

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Libraries ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

library(dplyr)
library(dplR)
library(ggplot2)
library(dendroTools)
library(tidyverse)
library(lubridate)
library(tidync)
library(scales)
library(reshape2)
library(cowplot)
library(patchwork)


# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Read the GD file ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

Rockfall<-read.table("Tasch_GD.txt",header=T)%>%as.data.frame()
Slope_width<-177 # slope width in m
MBD<-0.58 # mean block diameter in m
MinYear<- 1920# min Year for analysis
MaxYear<- 2020# max Year for analysis
Period<-paste(MinYear,MaxYear,sep="-")
nyrs=9 # number of years used for smoothing


if(!identical(which(Rockfall$yr<MinYear), integer(0)))
{
Rockfall<-Rockfall[-which(Rockfall$yr<MinYear),]
}

if(!identical(which(Rockfall$yr>MaxYear), integer(0)))
{
  Rockfall<-Rockfall[-which(Rockfall$yr>MaxYear),]
}

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Compute the Conditional Impact Probability ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
Rockfall$NAtrees<-Rockfall$Sample_depth-Rockfall$GD
Rockfall$Tcovered<-(Rockfall$Sample_depth*MBD) + Rockfall$cumulated_DBH
Rockfall$TNotcovered<-Slope_width-Rockfall$Tcovered
Rockfall$Slopwdth_wo_tcovered<-Slope_width/Rockfall$Tcovered
Rockfall$RCI<-Rockfall$GD*Rockfall$Slopwdth_wo_tcovered
Rockfall$corrected_nno_impact_t<-Rockfall$NAtrees*Rockfall$Slopwdth_wo_tcovered
Rockfall$event_range_covered<-Rockfall$GD/Rockfall$Tcovered

Avg_Events_range_covered<-mean(Rockfall$event_range_covered)
Rockfall$Rockfallevent_missed<-Avg_Events_range_covered*Rockfall$TNotcovered

RCI_sd<-sd(Rockfall$RCI[which(Rockfall$yr==MinYear):which(Rockfall$yr==MaxYear)])
RCI_avg<-mean(Rockfall$RCI[which(Rockfall$yr==MinYear):which(Rockfall$yr==MaxYear)])
Rockfall$RCI_std=(Rockfall$RCI-RCI_avg)/RCI_sd

GD_sd<-sd(Rockfall$GD[which(Rockfall$yr==MinYear):which(Rockfall$yr==MaxYear)])
GD_avg<-mean(Rockfall$GD[which(Rockfall$yr==MinYear):which(Rockfall$yr==MaxYear)])
Rockfall$GD_std=(Rockfall$GD-GD_avg)/GD_sd


Rock_smoothed<-ffcsaps(Rockfall$RCI_std, nyrs=nyrs)
Rockfall$Rock_smoothed<-Rock_smoothed

Rockfall_corr<-Rockfall %>% 
  dplyr::select(RCI_std)
row.names(Rockfall_corr)<-Rockfall$yr

write.table(Rockfall,"Rockfall_Tasch_RCI_r.txt")

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Correlation of rockfall activity with the meteorological series ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

# Meteorological series were extracted from Imfeld et al. 2023. 
# A 258-year-long data set of temperature and precipitation fields for Switzerland since 1763. Clim. Past 19, 703???729
# We selected the grid point centered over the study site and retrieved data for the period 1920???2020. 

daily_data <- read.table("Imfeld23_tmp.txt",header=T) # use Imfeld23_prc.txt for daily precipitation and Imfeld23_tmp.txt for daily temperatures
daily_data <- data_transform(daily_data, format = 'daily', date_format = 'ymd') 

# Period of interest from May 15 to Sep 30
Min_doy<-yday("2023-05-15") # May 15 (n-1)
Max_doy<-yday("2023-09-30")+335  # Sep 30 (n)

doy_1jun<-yday("2023-06-01")
doy_30aug<-yday("2023-08-31")

# We used the daily_response function from the dendroTools package to calculate
# all possible values of correlations between rockfall and daily meteorological series. 

Daily_corr<- daily_response(response = Rockfall_corr, env_data = daily_data,
                                method = "cor", lower_limit = 30, upper_limit = (Max_doy-Min_doy),
                                row_names_subset = TRUE, previous_year = T,temporal_stability_check = "sequential",
                                remove_insignificant = T, alpha = 0.05, 
                                subset_years = c(MinYear,MaxYear),
                                cross_validation_type="randomized",boot_n=100)


# Extract the time period and window with corresponding to the highest correlation

Best_corr <- data.frame(Daily_corr$calculations,check.names=F)
Best_corr[,1:Min_doy]<-NA
Best_corr[,Max_doy:ncol(Best_corr)]<-NA

for (i in 1:nrow(Best_corr))
{
  for (j in 1:ncol(Best_corr))
  {
    prow=as.numeric(row.names(Best_corr))[i]
    rcol=as.numeric(colnames(Best_corr))[j]
    
    if (prow+rcol>Max_doy) 
    {
      Best_corr[i,j]<-NA
    }
  }
}

minr<-min(Best_corr,na.rm=T)
maxr<-max(Best_corr,na.rm=T)

if (minr<0 && abs(minr)>abs(maxr))
{
  doy<-which(Best_corr==min(Best_corr,na.rm=T),arr.ind=T)[2]
  time_window<-as.numeric(row.names(which(Best_corr==min(Best_corr,na.rm=T),arr.ind=T)))
}else
{
  doy<-which(Best_corr==max(Best_corr,na.rm=T),arr.ind=T)[2]
  time_window<-as.numeric(row.names(which(Best_corr==max(Best_corr,na.rm=T),arr.ind=T)))  
}
day_origin<-as.numeric(format(as.Date(doy-1, origin = '1900-12-31'),"%d"))
month_origin<-as.numeric(format(as.Date(doy-1, origin = '1900-12-31'),"%m"))
month_origin<-month.abb[month_origin]
date_origin<-paste(month_origin,day_origin,sep=" ")

day_end<-as.numeric(format(as.Date((doy+time_window-2), origin = '1900-12-31'),"%d"))
month_end<-as.numeric(format(as.Date((doy+time_window-2), origin = '1900-12-31'),"%m"))
month_end<-month.abb[month_end]
date_end<-paste(month_end,day_end,sep=" ")

date_best_recons <- paste(date_origin,date_end,sep=" - ")


# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Fig. 4 plot ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

result_daily_element1 <- data.frame(Best_corr,check.names=F)
result_daily_element1[,1:Min_doy]<-NA
result_daily_element1[,Max_doy:ncol(result_daily_element1)]<-NA

result_daily_element1$temp_row_names <- row.names(result_daily_element1)
result_daily_element1_melted <- melt(result_daily_element1,
                                     id.vars = "temp_row_names")
colnames(result_daily_element1_melted)[3] <- "Value"

breaksListr<-seq(-0.5,0.5,by=0.025)
col_Ramp=rev(c("#000000","#420c01","#611101","#991b02","#D53E4F",
               "#e04b1d","#F46D43","#f58331","#FE9E02",  "#fca00a",
               "#fcb238","#fccf03","#FED002","#fce079","#FEE488",
               "#ffeeb3", "#fff0ba", "#fcf5d9","#fff9e3","#fcfaf0",
               "#faffff","#f2ffff","#e8fcfc","#dbfbfa","#d4faf9",
               "#befaf8","#acfaf8","#06fcf5","#00e6df","#4aceca",
               "#33b8b5","#2fa8a5","#239996","#108784","#017370",
               "#1882c9","#1071b3","#015894","#0e466d","#052942"))

result_daily_element1_melted$Value<-cut( result_daily_element1_melted$Value,breaks=breaksListr,
                                         include.lowest=TRUE,label=c("[-0.5,-0.475]","[-0.475,-0.45]","[-0.45,-0.425]","[-0.425,-0.4]","[-0.4,-0.375]",
                                                                     "[-0.375,-0.35]","[-0.35,-0.325]","[-0.325,-0.3]","[-0.3,-0.275]","[-0.275,-0.25]",
                                                                     "[-0.25,-0.225]","[-0.225,-0.2]","[-0.2,-0.175]","[-0.175,-0.15]","[-0.15,-0.125]",
                                                                     "[-0.125,-0.1]","[-0.1,-0.075]","[-0.075,-0.05]","[-0.05,-0.025]","[-0.025,0]", 
                                                                     "[0,0.025]","[0.025,0.05]","[0.05,0.075]","[0.075,0.1]","[0.1,0.125]",
                                                                     "[0.125,0.15]","[0.15,0.175]","[0.175,0.2]","[0.2,0.225]","[0.225,0.25]",
                                                                     "[0.25,0.275]","[0.275,0.3]", "[0.3,0.325]","[0.325,0.35]","[0.35,0.375]",
                                                                     "[0.375,0.4]", "[0.4,0.425]", "[0.425,0.45]","[0.45,0.475]","[0.475,0.5]"))
daily_corplot <- ggplot(result_daily_element1_melted,
                     aes_(x = ~as.numeric(variable), y = ~as.numeric(temp_row_names),
                          fill = ~Value)) +
  geom_tile() +
  xlab("Day of Year") +
  ylab("Window Width") +
  scale_x_continuous(expand = c(0, 0), breaks = sort(c(seq(0, nlevels(result_daily_element1_melted$variable), 50)),
                                                     decreasing = FALSE),
                     labels = sort(c(seq(0, nlevels(result_daily_element1_melted$variable), 50)))) 


daily_corplot <- daily_corplot+scale_fill_manual(values=col_Ramp,na.value = "white",name="r",drop=F)
daily_corplot <- daily_corplot +
  scale_y_continuous(expand = c(0, 0),
                     breaks = pretty_breaks())
daily_corplot <- suppressWarnings(daily_corplot +
                                 annotate(fontface = "bold", label = 'Previous Year', geom = 'label',
                                          x = 366 - ncol(result_daily_element1) / 12.8,
                                          y = round(max(as.numeric(row.names(result_daily_element1))) -
                                                      (max(as.numeric(row.names(result_daily_element1))) -
                                                         min(as.numeric(row.names(result_daily_element1)))) / 5), 0) +
                                 annotate(fontface = "bold", label = 'Current Year', geom = 'label',
                                          x = 366 + ncol(result_daily_element1) / 13.5,
                                          y = round(max(as.numeric(row.names(result_daily_element1))) -
                                                      (max(as.numeric(row.names(result_daily_element1))) -
                                                         min(as.numeric(row.names(result_daily_element1)))) / 5), 0) +
                                 geom_vline(xintercept = 366, size = 1) +
                                 xlab("Day of Year  (Including Previous Year)"))+
  theme(legend.position="bottom",legend.key.size = unit(0.2, "cm"),
        panel.border = element_blank(), panel.grid.major = element_blank(),
        panel.grid.minor = element_blank())


daily_corplot

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Fig3 (Main) plot ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

# extraction of the best time window 
Fig3_ts<-Daily_corr$optimized_return
Fig3_ts$yr<-as.numeric(row.names(Fig3_ts))
Fig3_ts$Rock_smoothed<-ffcsaps(Fig3_ts$RCI_std, nyrs=nyrs)
Fig3_ts$GD_std<-Rockfall$GD_std[which(Rockfall$yr==MinYear):which(Rockfall$yr==MaxYear)]

# extraction of meteorological series JJA 

doy_1jun<-yday("2023-06-01")
doy_30aug<-yday("2023-08-31")

doybest_init<-yday(as.Date(doy-1, origin = '1900-12-31'))
doybest_end<-yday(as.Date((doy+time_window-2), origin = '1900-12-31'))

JJA<-daily_data[,(doy_1jun:doy_30aug)]%>%
  mutate(Mean_JJA = rowMeans(.))%>%rownames_to_column(var="yr")%>%
  dplyr::select(yr=yr,Mean_JJA=Mean_JJA)%>%
  mutate(yr=as.numeric(yr))

Fig3_ts<-left_join(Fig3_ts,JJA,by="yr")

# Transformation of meteo and rockfall data into zscores

mto_sd<-sd(Fig3_ts$Optimized_return[which(Fig3_ts$yr==MinYear):which(Fig3_ts$yr==MaxYear)])
mto_avg<-mean(Fig3_ts$Optimized_return[which(Fig3_ts$yr==MinYear):which(Fig3_ts$yr==MaxYear)])
Fig3_ts$mto_std<-(Fig3_ts$Optimized_return-mto_avg)/mto_sd
Fig3_ts$mto_smoothed<-ffcsaps(Fig3_ts$mto_std, nyrs=nyrs)

JJA_sd<-sd(Fig3_ts$Mean_JJA[which(Fig3_ts$yr==MinYear):which(Fig3_ts$yr==MaxYear)])
JJA_avg<-mean(Fig3_ts$Mean_JJA[which(Fig3_ts$yr==MinYear):which(Fig3_ts$yr==MaxYear)])
Fig3_ts$JJA_std<-(Fig3_ts$Mean_JJA-JJA_avg)/JJA_sd
Fig3_ts$JJA_smoothed<-ffcsaps(Fig3_ts$JJA_std, nyrs=nyrs)

# Apply a linear detrending to rockfall and meteorological series

Fig3_ts$mto_detrend<-pracma::detrend(Fig3_ts$mto_std, tt='linear')
Fig3_ts$Rock_detrend<-pracma::detrend(Fig3_ts$RCI_std, tt='linear')

# Plot of the main figure

cols=c("#FFC300","#2A7B9B")

Fig3_main<-ggplot(Fig3_ts, aes(x=yr, y=RCI_std)) + 
  geom_bar(stat = 'identity',aes(fill=RCI_std>0), position = 'dodge',alpha=1)+
  scale_fill_manual(values=rev(cols))+
  geom_line(data = Fig3_ts,
            aes(x = yr, y = Rock_smoothed),size=0.7, alpha=1,colour="black")+
  scale_x_continuous(breaks = seq(1920,2020, by = 5),expand = c(0, 0))+
  geom_line(data = Fig3_ts,
            aes(x = yr, y = mto_smoothed),size=0.7,colour="#7b0023")+
  geom_line(data = Fig3_ts,
            aes(x = yr, y = JJA_smoothed),size=0.7,colour="#ff1558",linetype="dotted")+
  scale_y_continuous(name="Rockfall rate anomalies (wrt 1920-2020)", 
                     breaks=seq(-2,3,by=1),sec.axis=sec_axis(~.-mean(Fig3_ts$mto_smoothed,na.rm=TRUE), 
                     breaks=seq(-2,2,by=1),name="Temperature anomalies (Deg. C wrt-1920-2020)"))+
  theme_bw() +
  theme( # remove the vertical grid lines
    panel.grid.major.x = element_blank(),
    panel.grid.minor.x = element_blank(),
    panel.grid.major.y = element_blank(),
    panel.grid.minor.y = element_blank(),
    axis.text.x = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text.x.top = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text=element_text(size=8),
    axis.title=element_text(size=8),
    axis.title.y.right=element_text(margin=margin (10,10,10,10)),
    axis.title.y.left=element_text(margin=margin (10,10,10,10)),
    axis.title.x.top=element_text(margin=margin (10,10,10,10)),
    axis.title.x.bottom=element_text(margin=margin (10,10,10,10)),
    legend.position = "none")

Fig3_main<-Fig3_main+
  geom_point(aes(x=yr, y= GD_std),col="black",size=0.4)+
  geom_line(aes(x=yr, y= mto_std),col="#7b0023",alpha=.4)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Fig3 (Inset#1) plot -----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

Inset_data<-Fig3_ts%>%dplyr::select(RCI_std,mto_std,JJA_std)%>%
  pivot_longer(!RCI_std,names_to = "tget", values_to = "zscore")

Inset_plot<-ggplot(Inset_data,aes(x=RCI_std, y = zscore,color=tget)) + 
  geom_point(size=0.6)+ 
  geom_smooth(method='lm',se=FALSE,fullrange=TRUE,
              aes(color=tget))+
  scale_color_manual(values=c("#7b0023","#ff1558"))+
  theme_bw() +
  coord_fixed(ratio = 1)+
  scale_x_continuous(name=paste("Rockfall rate anom. (wrt ",Period,")",sep=""),breaks=seq(-3,4,by=1),limits=c(-3,4),expand = c(0, 0))+
  scale_y_continuous(name=paste("Temp. anom. (Deg. C wrt ",Period,")",sep=""),breaks=seq(-3,4,by=1),limits=c(-3,4),expand = c(0, 0))+
  theme( # remove the vertical grid lines
    panel.grid.major.x = element_blank(),
    panel.grid.minor.x = element_blank(),
    panel.grid.major.y = element_blank(),
    panel.grid.minor.y = element_blank(),
    axis.text.x = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text.x.top = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text=element_text(size=8),
    axis.title=element_text(size=8),
    axis.title.y.right=element_text(margin=margin (10,10,10,10)),
    axis.title.y.left=element_text(margin=margin (10,10,10,10)),
    axis.title.x.top=element_text(margin=margin (10,10,10,10)),
    axis.title.x.bottom=element_text(margin=margin (10,10,10,10)),
    legend.position = "none")


Fig3 <-
  ggdraw() +
  draw_plot(Fig3_main) +
  draw_plot(Inset_plot, x = 0.02, y = .55, width = .4, height = .4)

print(Fig3)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# FigM3. CIP plot -----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

M3a_plt<-ggplot() + 
  geom_area(data=Rockfall, aes(x=yr, y=(1/Slopwdth_wo_tcovered)*100),fill="#A5D721",alpha=.5)+
  geom_line(data=Rockfall, aes(x=yr, y=Sample_depth/3),size=0.5, alpha=1,colour="#5D8700")+
  scale_x_continuous(breaks = seq(1920,2020, by = 5),expand = c(0, 0))+
  scale_y_continuous(name="% of slope", 
                     breaks=seq(0,150,by=50),sec.axis=sec_axis(~.*3, 
                                                               breaks=seq(0,450,by=100),name="Sample depth"))+
  theme_bw() +
  theme( # remove the vertical grid lines
    panel.grid.minor.x = element_blank(),
    panel.grid.minor.y = element_blank(),
    axis.text.x = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text.x.top = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text=element_text(size=8),
    axis.title=element_text(size=8),
    axis.title.y.right=element_text(margin=margin (10,10,10,10)),
    axis.title.y.left=element_text(margin=margin (10,10,10,10)),
    axis.title.x.top=element_text(margin=margin (10,10,10,10)),
    axis.title.x.bottom=element_text(margin=margin (10,10,10,10)),
    legend.position = "none")

M3b_plt<-ggplot() + 
  geom_line(data=Rockfall, aes(x=yr, y=cumulated_DBH),size=0.5, alpha=1,colour="black")+
  scale_x_continuous(breaks = seq(1920,2020, by = 5),expand = c(0, 0))+
  scale_y_continuous(name="Cumulated DBH", 
                     breaks=seq(0,100,by=25))+
  theme_bw() +
  theme( # remove the vertical grid lines
    panel.grid.minor.x = element_blank(),
    panel.grid.minor.y = element_blank(),
    axis.text.x = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text.x.top = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text=element_text(size=8),
    axis.title=element_text(size=8),
    axis.title.y.right=element_text(margin=margin (10,10,10,10)),
    axis.title.y.left=element_text(margin=margin (10,10,10,10)),
    axis.title.x.top=element_text(margin=margin (10,10,10,10)),
    axis.title.x.bottom=element_text(margin=margin (10,10,10,10)),
    legend.position = "none")

M3c_data<-Rockfall%>%dplyr::select(yr,GD,RCI)%>%
  pivot_longer(!c(yr),names_to = "Disturbances", values_to = "Number", 
               values_transform = as.numeric)

M3c_plt<- ggplot() +
  geom_line(data = S6c_data, aes(x = yr, y = Number, color=Disturbances))+
  geom_point(data = S6c_data, aes(x = yr, y = Number, color=Disturbances),size=.5)+
  scale_x_continuous(breaks = seq(1920,2020, by = 5),expand = c(0, 0))+
  scale_y_continuous(name="Number of GDs", 
                     breaks=seq(0,60,by=10))+
  scale_color_manual(values = c("#A4DE02", "#507642"), name = NULL, labels = c("Raw","RCI-corrected")) +
  theme_bw() +
  theme( # remove the vertical grid lines
    panel.grid.minor.x = element_blank(),
    panel.grid.minor.y = element_blank(),
    axis.text.x = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text.x.top = element_text(angle = 90,vjust=0.5,hjust=1),
    axis.text=element_text(size=8),
    axis.title=element_text(size=8),
    axis.title.y.right=element_text(margin=margin (10,10,10,10)),
    axis.title.y.left=element_text(margin=margin (10,10,10,10)),
    axis.title.x.top=element_text(margin=margin (10,10,10,10)),
    axis.title.x.bottom=element_text(margin=margin (10,10,10,10)),
    legend.position = "none")
  
  layout <- "
AAAAAAA
BBBBBBB
BBBBBBB
CCCCCCC
CCCCCCC
CCCCCCC
CCCCCCC
"
  
CIP_Plot <- (M3b_plt + M3a_plt + M3c_plt)+
    plot_layout(design = layout)

# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Statistics ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

r_rockfall_best_mto_year<-cor.test(Fig3_ts$RCI_std,Fig3_ts$mto_std)
r_rockfall_best_mto_smooth<-cor.test(Fig3_ts$Rock_smoothed,Fig3_ts$mto_smoothed)

r_rockfall_JJA_year<-cor.test(Fig3_ts$RCI_std,Fig3_ts$Mean_JJA)
r_rockfall_JJA_smoothed<-cor.test(Fig3_ts$RCI_std,Fig3_ts$JJA_smoothed)

r_rockfall_JJA_detrended<-cor.test(Fig3_ts$Rock_detrend,Fig3_ts$mto_detrend)
