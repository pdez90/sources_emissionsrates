# Fig 2: measured H-25 release events and forward-model skill (six models, common monitor-hours as N17), event-block bootstrap 90% and 95% intervals.
source("scripts/P2_theme.R"); set.seed(222)
src <- readLines("scripts/N17_score_aermod.R"); src[2] <- 'suppressMessages(library(data.table)); OUT <- "results/N/aermod_return"; ST <- "results/hysplit"'
eval(parse(text=src[2:14]))   # builds X: common sample of all models (N17 lines 2-14, unchanged apart from fixed OUT)
X[,pred:=pred*2.62/2.286]   # all six models wrote ppb at 2.62 ug/m3 per ppb; the paper uses 2.286 (Sect. 2.6). Ranks are unaffected.
X <- X[model!="AERMOD ens mean"]; X[model=="AERMOD m0",model:="AERMOD"]; X[model=="HYSPLIT (HRRR 3 km)",model:="HYSPLIT"]
lev <- c("sharp plume","wind-averaged 10 deg","wind-averaged 20 deg","puff (Welby winds)","HYSPLIT","AERMOD")
lab <- c("Gaussian plume","Wind-avg. 10\u00b0","Wind-avg. 20\u00b0","Puff","HYSPLIT","AERMOD"); X[,model:=factor(model,lev,lab)]
X[,set:=factor(set,c("evaluation","held_out","reserved"),c("Evaluation","Held-out","Reserved"))]
bs <- X[,{ evs <- unique(ev); s0 <- suppressWarnings(cor(pred,obs,method="spearman"))
  b <- replicate(1000,{ e <- sample(evs,replace=TRUE); d <- rbindlist(lapply(e,\(z) .SD[ev==z])); suppressWarnings(cor(d$pred,d$obs,method="spearman")) })
  .(spearman=s0,lo95=quantile(b,.025,na.rm=TRUE),hi95=quantile(b,.975,na.rm=TRUE),lo90=quantile(b,.05,na.rm=TRUE),hi90=quantile(b,.95,na.rm=TRUE),events=length(evs),monitor_hours=.N) },by=.(set,model)]
# measured H-25 hourly SO2 (CEMS) over the study period, events marked
W <- readRDS("data/L/L05_met.rds"); ce <- readRDS("data/K/cems_hourly.rds")[dupl==FALSE&PVName=="H25_SO2_E"&AggName=="1 Hour Calc",.(t,lbh=Value)]
EV <- unique(X[,.(ev,set,t)])[,.(start=min(t),end=max(t)),by=.(ev,set)]
cc <- ce[t>=min(W$t)&t<=max(W$t)][order(t)]; cc[,seg:=cumsum(c(1,diff(as.numeric(t))>6*3600))]
pa <- ggplot(cc,aes(t,pmax(lbh,0.1),group=seg))+geom_line(linewidth=0.2,colour="grey40")+
  geom_point(data=merge(EV,ce,by.x="start",by.y="t"),aes(start,pmax(lbh,0.1),colour=set),inherit.aes=FALSE,size=1)+scale_y_log10(labels=scales::label_number())+
  scale_colour_manual(values=c(Evaluation=OI[["orange"]],`Held-out`=OI[["sky"]],Reserved=OI[["blue"]]),name="Event set")+labs(x=NULL,y="H-25 SO\u2082 (lb/h)")+theme_amt()+theme(legend.position="top")
pb <- ggplot(bs,aes(spearman,model,colour=set))+geom_vline(xintercept=0,colour="grey50",linewidth=0.3)+
  geom_linerange(aes(xmin=lo95,xmax=hi95),position=position_dodge(width=0.6),linewidth=0.35)+geom_linerange(aes(xmin=lo90,xmax=hi90),position=position_dodge(width=0.6),linewidth=0.9)+
  geom_point(position=position_dodge(width=0.6),size=1.3)+scale_y_discrete(limits=rev(lab))+
  scale_colour_manual(values=c(Evaluation=OI[["orange"]],`Held-out`=OI[["sky"]],Reserved=OI[["blue"]]),name="Event set")+labs(x="Spearman correlation (pred. vs obs.)",y=NULL)+theme_amt()+theme(legend.position="none")
# example: reserved event with the largest observed integral; monitor with the highest observed sum
top <- X[set=="Reserved"&model=="Gaussian plume",.(oi=sum(pmax(obs,0))),by=ev][which.max(oi)]$ev
st <- X[ev==top&model=="Gaussian plume",.(oi=sum(pmax(obs,0))),by=site][which.max(oi)]$site
ex <- X[ev==top&site==st]; exo <- unique(ex[,.(t,v=obs)])[,series:="Observed"]; exm <- ex[,.(t,v=pred,series=as.character(model))]
EXd <- rbind(exo,exm); EXd[,series:=factor(series,c("Observed",lab))]
pc <- ggplot(EXd,aes(t,v,colour=series,linetype=series=="Observed"))+geom_line(linewidth=0.45)+geom_point(size=0.7)+
  scale_colour_manual(values=c(Observed=OI[["black"]],setNames(OI[c("vermillion","orange","yellow","green","blue","purple")],lab)),name=NULL)+scale_linetype_manual(values=c(`TRUE`="solid",`FALSE`="22"),guide="none")+
  scale_x_datetime(date_labels="%H:%M")+labs(x=sprintf("UTC, %s (monitor %s)",format(min(ex$t),"%d %b %Y"),st),y="SO\u2082 (ppb)")+theme_amt()+theme(legend.position="right")
p <- pa/(pb|pc)+plot_layout(heights=c(0.8,1.2))+tags()
save_fig(p,"fig2_models",17,13,bs[,lapply(.SD,\(z) if(is.numeric(z)) round(z,4) else z)])
fwrite(EXd,file.path(FIG,"fig2_models_example_event.csv")); fwrite(EV,file.path(FIG,"fig2_models_events.csv"))
