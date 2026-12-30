# Fig 3: recovered H-25 and SRU3 against the true wind-direction error; sharp Gaussian inversion, 200 replicates per level.
source("scripts/figure_theme.R"); `%|%` <- function(a,b) ifelse(is.na(a),b,a)
D <- fread("results/sensitivity/wind_error_grid_trim.csv")[el%in%c("H-25","SRU3")]; D[,`:=`(mean_est=truth+bias,sd_est=sqrt(pmax(rmse^2-bias^2,0)))]
D[,el:=factor(el,c("H-25","SRU3"),sprintf(c("H-25 stack (true %.1f t/yr)","SRU3 incinerator (true %.0f t/yr)"),D[wd==0][match(c("H-25","SRU3"),el)]$truth))]
p <- ggplot(D,aes(wd,mean_est))+geom_hline(yintercept=0,colour="grey75",linewidth=0.3)+geom_hline(aes(yintercept=truth),linetype="22",colour="grey40",linewidth=0.4)+
  geom_errorbar(aes(ymin=mean_est-sd_est,ymax=mean_est+sd_est),width=1.2,colour=OI[["blue"]],linewidth=0.4)+geom_line(colour=OI[["blue"]],linewidth=0.5)+geom_point(colour=OI[["blue"]],size=1.4)+
  geom_text(aes(x=wd+c(`0`=-1.6,`5`=0.3,`10`=1.6)[as.character(wd)] %|% 0,y=Inf,label=sprintf("%+.0f",100*rel_bias)),vjust=1.7,size=2.3,colour="grey25")+
  annotate("text",x=-15,y=Inf,label="Bias (%)",vjust=1.7,hjust=0,size=2.3,colour="grey25")+
  facet_wrap(~el,scales="free_y")+expand_limits(y=0)+scale_x_continuous(breaks=c(0,5,10,20,30,45),limits=c(-15,50))+scale_y_continuous(expand=expansion(mult=c(0.05,0.16)))+
  labs(x="True wind-direction error, SD (degrees)",y="Recovered emission (t/yr), mean \u00b1 1 SD")+theme_amt()
save_fig(p,"fig3_winderror",17,7,D[,.(el,wd,truth,mean_est,sd_est,bias,rel_bias,rmse)])
