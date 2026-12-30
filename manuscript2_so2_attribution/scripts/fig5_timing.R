# Fig 5: satellite flare timing against flaring duty cycle (wind-averaged plume, speed-dependent wind error); a flare never detected keeps constant activity.
source("scripts/figure_theme.R")
D <- fread("results/timing/timing_cases.csv")[if_never_detected=="constant activity"&el=="FLARES"&truth_case=="all on"&plume=="wind-averaged"&timing!="whole-day fill"]
D[,duty:=factor(duty,c("rare-short","typical","frequent"),c("Rare, short","Typical","Frequent"))]
tl <- c("none"="No satellite timing","perfect hourly"="Perfect hourly activity","zero between overpasses"="Zero between overpasses","carry last state forward"="Carry last state forward","uncertain between overpasses"="Uncertainty between overpasses")
D[,timing:=factor(tl[timing],tl)]; cl <- setNames(OI[c("grey","black","vermillion","orange","blue")],tl)
a <- ggplot(D,aes(duty,100*rel_bias,colour=timing,group=timing))+geom_hline(yintercept=0,colour="grey50",linewidth=0.3)+geom_line(linewidth=0.45,position=position_dodge(0.3))+geom_point(size=1.5,position=position_dodge(0.3))+
  scale_y_continuous(trans=scales::pseudo_log_trans(sigma=10,base=10),breaks=c(-100,-50,-10,0,10,50,100,500))+scale_colour_manual(values=cl,name=NULL)+labs(x="Flaring duty cycle",y="Flare-sum bias (%)")+theme_amt()
b <- ggplot(D,aes(duty,100*cov95,colour=timing,group=timing))+geom_hline(yintercept=95,linetype="22",colour="grey50",linewidth=0.3)+geom_line(linewidth=0.45,position=position_dodge(0.3))+geom_point(size=1.5,position=position_dodge(0.3))+
  scale_colour_manual(values=cl,name=NULL)+scale_y_continuous(limits=c(0,100))+labs(x="Flaring duty cycle",y="Coverage of 95% interval (%)")+theme_amt()
g2 <- guides(colour=guide_legend(nrow=2)); a <- a+theme(legend.position="bottom")+g2; b <- b+theme(legend.position="bottom")+g2; p <- (a|b)/guide_area()+plot_layout(guides="collect",heights=c(1,0.14))+tags()
save_fig(p,"fig5_timing",17,8.5,D[,.(duty,timing,truth,bias,rel_bias,rmse,cov95,width95)])
