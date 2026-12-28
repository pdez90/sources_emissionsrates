# v2 (P series): corrected engine and bootstrap (results/P/P05/P05_timing_cases_v2.csv, v1 no-detection fallback as in the paper).
# Fig 5: satellite flare-timing treatments vs flaring duty cycle (N11 part B, NEI positions, wind-averaged plume, speed-dependent wind error, LOW flares).
source("scripts/P2v2_theme.R")
D <- fread("results/P/P05/P05_timing_cases_v2.csv")[no_detection=="constant (v1)"&el=="FLARES"&truth_case=="LOW"&plume=="wind-averaged"&timing!="T2c M7 day-fill"]
D[,duty:=factor(duty,c("rare-short","baseline","frequent"),c("Rare, short","Typical","Frequent"))]
tl <- c("T0 none"="No satellite timing","T1 perfect hourly"="Perfect hourly activity","T2a naive zero-fill"="Zero between overpasses","T2b naive carry-forward"="Carry last state forward","T3 assimilation"="Uncertainty between overpasses")
D[,timing:=factor(tl[timing],tl)]; cl <- setNames(OI[c("grey","black","vermillion","orange","blue")],tl)
a <- ggplot(D,aes(duty,100*rel_bias,colour=timing,group=timing))+geom_hline(yintercept=0,colour="grey50",linewidth=0.3)+geom_line(linewidth=0.45,position=position_dodge(0.3))+geom_point(size=1.5,position=position_dodge(0.3))+
  scale_y_continuous(trans=scales::pseudo_log_trans(sigma=10,base=10),breaks=c(-100,-50,-10,0,10,50,100,500))+scale_colour_manual(values=cl,name=NULL)+labs(x="Flaring duty cycle",y="Flare-sum bias (%)")+theme_amt()
b <- ggplot(D,aes(duty,100*cov95,colour=timing,group=timing))+geom_hline(yintercept=95,linetype="22",colour="grey50",linewidth=0.3)+geom_line(linewidth=0.45,position=position_dodge(0.3))+geom_point(size=1.5,position=position_dodge(0.3))+
  scale_colour_manual(values=cl,name=NULL)+scale_y_continuous(limits=c(0,100))+labs(x="Flaring duty cycle",y="Coverage of 95% interval (%)")+theme_amt()
g2 <- guides(colour=guide_legend(nrow=2)); a <- a+theme(legend.position="bottom")+g2; b <- b+theme(legend.position="bottom")+g2; p <- (a|b)/guide_area()+plot_layout(guides="collect",heights=c(1,0.14))+tags()
save_fig(p,"fig5_timing",17,8.5,D[,.(duty,timing,truth,bias,rel_bias,rmse,cov95,width95)])
