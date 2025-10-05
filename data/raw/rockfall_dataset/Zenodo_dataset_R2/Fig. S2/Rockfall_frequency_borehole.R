# Script used to compute fig S2. Correlation between rockfall activity and borehole data
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Libraries ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

library(dplyr)
library(dplR)
library(ggplot2)
library(colortools)
library(dendroTools)
library(tidyverse)
library(lubridate)
library(tidync)
library(scales)
library(reshape2)
library(cowplot)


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


# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #
# Correlation of rockfall activity with the meteorological series ----
# ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ #

# Borehole temperature series were extracted from Hoelzle, M. et al. 2022
# Long-term energy balance measurements at three different mountain permafrost sites in the Swiss Alps. Earth Syst. Sci. Data 14, 1531–1547 (2022)
# Correlations were  computed between rockfall activity and permafrost borehole temperatures at Corvatsch at 0.6 m depth. 

daily_data <- read.table("Corvatsch0_6R1.txt",header=T) 
daily_data<-daily_data %>%
  mutate(date = make_date(Year, Month, Day))

daily_data<-daily_data %>% 
  dplyr::select(date,T_0.5)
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
                                row_names_subset = TRUE, previous_year = T,
                                remove_insignificant = T, alpha = 0.05, 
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

breaksListr<-seq(-0.6,0.625,by=0.025)
col_Ramp=rev(c("#000000","#420c01","#611101","#991b02","#D53E4F",
               "#e04b1d","#F46D43","#f58331","#FE9E02",  "#fca00a",
               "#fcb238","#fccf03","#FED002","#fce079","#FEE488",
               "#ffeeb3", "#fff0ba", "#fcf5d9","#fff9e3","#fcfaf0",
               "white","white","white","white","white",
               "white","white","white","white",
               "#faffff","#f2ffff","#e8fcfc","#dbfbfa","#d4faf9",
               "#befaf8","#acfaf8","#06fcf5","#00e6df","#4aceca",
               "#33b8b5","#2fa8a5","#239996","#108784","#017370",
               "#1882c9","#1071b3","#015894","#0e466d","#052942"))

result_daily_element1_melted$Value<-cut( result_daily_element1_melted$Value,breaks=breaksListr,
                                         include.lowest=TRUE,label=c("[-0.6,-0.575]","[-0.575,-0.55]","[-0.55,-0.525]","[-0.25,-0.5]","[-0.5,-0.475]",
                                                                     "[-0.475,-0.45]","[-0.45,-0.425]","[-0.425,-0.4]","[-0.4,-0.375]","[-0.375,-0.35]",
                                                                     "[-0.35,-0.325]","[-0.325,-0.3]","[-0.3,-0.275]","[-0.275,-0.25]","[-0.25,-0.225]",
                                                                     "[-0.225,-0.2]","[-0.2,-0.175]","[-0.175,-0.15]","[-0.15,-0.125]","[-0.125,-0.1]",
                                                                     "[-0.1,-0.075]","[-0.075,-0.05]","[-0.05,-0.025]","[-0.025,0]", "[0,0.025]",
                                                                     "[0.025,0.05]","[0.05,0.075]","[0.075,0.1]","[0.1,0.125]","[0.125,0.15]","[0.15,0.175]",
                                                                     "[0.175,0.2]","[0.2,0.225]","[0.225,0.25]","[0.25,0.275]","[0.275,0.3]", "[0.3,0.325]",
                                                                     "[0.325,0.35]","[0.35,0.375]", "[0.375,0.4]", "[0.4,0.425]", "[0.425,0.45]","[0.45,0.475]",
                                                                     "[0.475,0.5]","[0.5,0.525]","[0.525,0.55]","[0.55,0.575]","[0.575,0.6]","[0.575,0.625]"))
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

