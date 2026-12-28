# N17: score AERMOD (welby_setup) with the frozen rules results/N/aermod_return/N17_rules_frozen.txt. Run from the release root.
suppressMessages(library(data.table)); set.seed(505); a_ <- commandArgs(TRUE); OUT <- if(length(a_)) a_[1] else "results/N/aermod_return"; ST <- "results/hysplit"   # HYSPLIT predictions (release copy)
A <- fread(file.path(OUT,"aermod_return_welby_setup.csv")); print(A[,.N,by=.(met_status)]); print(A[,.N,by=member])
A <- A[met_status=="ok"]; A[,t:=as.POSIXct(t_utc_hour_beginning,format="%Y-%m-%d %H:%M",tz="UTC")]
A0 <- A[member==0,.(t,site=as.character(site),pred=so2_ppb_predicted)]; AM <- A[,.(pred=mean(so2_ppb_predicted)),by=.(t,site=as.character(site))]
okh <- A0[,.(n=.N),by=t][n==uniqueN(A0$site)]$t
P <- readRDS("results/N/N06_predictions.rds"); W <- readRDS("data/L/L05_met.rds"); X6 <- P$X; X6[,t:=W$t[hi]]
hy <- rbind(fread(file.path(ST,"S03_hysplit_predictions.csv"))[,.(t,site,ppb,s="er")],fread(file.path(ST,"S03c_hysplit_reserved_full.csv"))[,.(t,site,ppb,s="r")])
hy[,t:=as.POSIXct(t,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC")]
base <- unique(X6[,.(ev,set,hi,t,site,obs)])
H <- rbind(merge(base[set!="reserved"],hy[s=="er",.(pred=mean(ppb)),by=.(t,site)],by=c("t","site")),merge(base[set=="reserved"],hy[s=="r",.(pred=mean(ppb)),by=.(t,site)],by=c("t","site")))[,model:="HYSPLIT (HRRR 3 km)"]
mk <- function(D,nm) merge(base,D,by=c("t","site"))[,model:=nm]
ALL <- rbind(X6[,.(t,site,ev,set,hi,obs,pred,model)],H[,.(t,site,ev,set,hi,obs,pred,model)],mk(A0,"AERMOD m0")[,.(t,site,ev,set,hi,obs,pred,model)],mk(AM,"AERMOD ens mean")[,.(t,site,ev,set,hi,obs,pred,model)])
cs <- base[t %in% okh,.(ev,hi,site)]; X <- merge(ALL,cs,by=c("ev","hi","site"))
cnt <- merge(base[,.(full=.N),by=set],X[model=="AERMOD m0",.(common=.N,events=uniqueN(ev)),by=set],by="set"); print(cnt); fwrite(cnt,file.path(OUT,"N17_sample_counts.csv"))
stopifnot(X[,.N,by=.(set,model)][,uniqueN(N),by=set]$V1==1)
met <- function(D) D[,.(events=uniqueN(ev),monitor_hours=.N,n_obs_gt2=sum(obs>2),spearman=suppressWarnings(cor(pred,obs,method="spearman")),pearson=suppressWarnings(cor(pred,obs)),
   obs_when_hit=mean(obs[pred>0.5]),n_hit=sum(pred>0.5),obs_when_zero=mean(obs[pred<0.05]))]
S <- X[,met(.SD),by=.(set,model)]
ID <- X[,.(pi=sum(pred),oi=sum(pmax(obs,0))),by=.(set,model,ev,site)][,.(tp=site[which.max(pi)],to=site[which.max(oi)],pz=sum(pi)==0,pi=sum(pi),oi=sum(oi)),by=.(set,model,ev)]
ID <- ID[,.(correct_top_monitor=sum(tp==to&!pz),correct_top_zero_pred=sum(tp==to&pz),obs_over_pred=sum(oi)/sum(pi)),by=.(set,model)]
S <- merge(S,ID,by=c("set","model")); fwrite(S,file.path(OUT,"N17_skill.csv")); options(width=250)
print(S[order(set,-spearman),lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)])
mn <- setdiff(unique(X$model),"AERMOD ens mean"); B <- 1000
rk <- rbindlist(lapply(c("evaluation","held_out","reserved"),\(st){ D <- X[set==st]; evs <- unique(D$ev); Ds <- split(D,by="ev")
  bs <- replicate(B,{ smp <- sample(evs,length(evs),TRUE); Z <- rbindlist(Ds[smp]); sapply(mn,\(m) with(Z[model==m],suppressWarnings(cor(pred,obs,method="spearman")))) })
  rbindlist(combn(mn,2,simplify=FALSE,FUN=\(p){ d <- bs[p[1],]-bs[p[2],]; q <- quantile(d,c(.05,.95),na.rm=TRUE)
    data.table(set=st,model_x=p[1],model_y=p[2],spearman_diff=S[set==st&model==p[1]]$spearman-S[set==st&model==p[2]]$spearman,lo90=q[1],hi90=q[2],
      verdict=fifelse(q[1]>0,paste(p[1],"beats",p[2]),fifelse(q[2]<0,paste(p[2],"beats",p[1]),"cannot rank"))) })) }))
fwrite(rk,file.path(OUT,"N17_ranking.csv")); print(rk[grepl("AERMOD",model_x)|grepl("AERMOD",model_y),lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)])
