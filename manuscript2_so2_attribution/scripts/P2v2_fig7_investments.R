# Fig 7 v2 (P series, 28 Dec 2026; corrected engine and bootstrap, trimmed-SD measurement error, 2.286 ug/m3 per ppb; results/P/P05, results/P/P08).
# Fig 7: monitoring investments (seed 16000 = N7/N12 runs, NEI positions): total RMSE and coverage, per-source RMSE, variance decomposition.
source("scripts/P2v2_theme.R")
M <- fread("results/P/P05/P05_investments_v2.csv"); ID <- fread("results/P/P08/P08_variance_identity_seed16000_trim.csv")
CT <- M[el=="TOTAL",.(config,total_rmse=rmse,total_cov95=cov95,joint=joint_cov95_all5)]
keep <- c("baseline"="Existing network","met tower (5 deg, 10%)"="+ Met tower","vertically resolved wind (10 deg, height 10%, speed known)"="+ Wind at plume height",
  "+1 monitor between source groups"="+ 1 SO2 monitor","+6 perimeter monitors (1.5 km ring)"="+ 6 perimeter monitors","satellite flare timing (assimilated)"="+ Satellite timing",
  "met tower + timing (assimilated)"="+ Met tower + timing","met tower + timing + 7 added monitors, no plume-height wind (assimilated timing)"="+ Met tower + timing + 7 monitors",
  "everything incl. plume-height wind (assimilated timing)"="Everything incl. plume-height wind")
names(keep) <- names(keep); lv <- unname(keep); stopifnot(all(names(keep)%in%CT$config))
lv <- gsub("SO2","SO\u2082",lv); keep[] <- lv
A <- CT[config%in%names(keep),.(config=factor(keep[config],rev(lv)),total_rmse,total_cov95,joint)]
A2 <- melt(A,id.vars="config",measure.vars=c("total_cov95","joint"),variable.name="what",value.name="cov"); A2[,what:=factor(what,c("total_cov95","joint"),c("Refinery total","All five sources jointly"))]
a <- ggplot(A,aes(total_rmse,config))+geom_col(fill=OI[["blue"]],width=0.6)+geom_text(aes(label=sprintf("%.0f",total_rmse)),hjust=-0.2,size=2.3)+
  scale_x_continuous(expand=expansion(mult=c(0,0.15)))+labs(x="Refinery-total RMSE (t/yr)",y=NULL)+theme_amt()
b <- ggplot(A2,aes(100*cov,config,colour=what,shape=what))+geom_vline(xintercept=95,linetype="22",colour="grey50",linewidth=0.3)+geom_point(size=1.6)+
  scale_colour_manual(values=unname(OI[c("blue","vermillion")]),name="95% interval coverage")+scale_shape_manual(values=c(16,17),name="95% interval coverage")+
  scale_x_continuous(limits=c(0,100))+labs(x="Coverage (%)",y=NULL)+theme_amt()+theme(axis.text.y=element_blank(),legend.position="bottom",legend.direction="vertical",legend.margin=margin(0,0,0,0))
U <- M[config%in%names(keep)&el%in%c("F1","GBR","C005","H-25","SRU3"),.(config=factor(keep[config],rev(lv)),el=factor(el,c("F1","GBR","C005","H-25","SRU3")),rmse)]
c_ <- ggplot(U,aes(rmse,config,fill=el))+geom_col(position=position_dodge(width=0.8),width=0.75)+
  scale_fill_manual(values=unname(OI[c("orange","yellow","vermillion","sky","blue")]),name=NULL)+labs(x="Per-source RMSE (t/yr)",y=NULL)+theme_amt()+theme(legend.position="bottom")+guides(fill=guide_legend(nrow=1))
cfv <- c("baseline","H4 order1 M+T","met tower + timing + 7 added monitors, no plume-height wind","everything incl. plume-height wind")
V <- ID[config%in%cfv,.(config=factor(config,cfv,c("Existing","Met + timing","Met + timing\n+ 7 monitors","Everything")),
  `var F`=varF,`var S`=varS,`2 cov(F,S)`=twocov,`var total`=varT)]
V2 <- melt(V,id.vars="config",variable.name="term"); V2[,term:=factor(term,c("var F","var S","2 cov(F,S)","var total"))]
d <- ggplot(V2,aes(term,value,fill=term))+geom_hline(yintercept=0,colour="grey40",linewidth=0.3)+geom_col(width=0.65)+facet_wrap(~config,nrow=2)+
  scale_fill_manual(values=unname(OI[c("orange","blue","grey","black")]),guide="none")+scale_x_discrete(labels=c("var F"="F","var S"="S","2 cov(F,S)"="C","var total"="T"))+labs(x="F flare, S stack, C = 2 cov(F,S), T total",y=expression("Error variance ("*t^2~yr^-2*")"))+theme_amt()+theme(strip.text=element_text(margin=margin(b=3)),panel.spacing.x=unit(3,"mm"))
p <- (a|b)/(c_|d)+plot_layout(heights=c(1,1.1))+tags()
save_fig(p,"fig7_investments",17,15,rbind(A[,.(panel="a,b",config,metric="total_rmse",value=total_rmse)],A2[,.(panel="b",config,metric=as.character(what),value=cov)],
  U[,.(panel="c",config,metric=paste("rmse",el),value=rmse)],V2[,.(panel="d",config,metric=as.character(term),value)]))
