# Can a failed inversion be recognised without knowing the truth? Eight diagnostics D1-D7 and their logistic combination.
# Arg: develop | validate | real | eval; real also takes the error rule (trim | mad). Failure: refinery total off by more than 25%.
a <- commandArgs(TRUE); part <- a[1]; if(length(a)>1) options(so2.error_rule=a[2]); DIR <- "results/diagnostics"
DG <- c("D1_neg_count","D1_neg_size","D2_heldout_r","D3_wind_sens","D4_disp_disagree","D5_omit_sru3","D6_sector_ratio","D7_h25_vs_cems")
if(part!="eval"){ source("scripts/setup.R"); J <- readRDS("data/cache/jacobians.rds"); sect_all <- floor(((W$wd_3001+22.5)%%360)/45)+1; psd <- grp_psd(GROUPS$E); gn <- grp_nom(GROUPS$E)
  diagnose <- function(y,mask,a,yraw){ # a = assumed wind error (0, 10, 20, 30 deg)
    odd <- matrix(rep(dayi%%2==1,NM),nh,NM); sig <- sqrt(matrix(rep(SIGM,each=nh),nh,NM)^2+J[[sprintf("T_%d",a)]]); g <- \(s,k=1) J[[sprintf("G_%d_%g",s,k)]]
    fit <- function(G){ X <- columns(G,wl1,mask); iv <- invert(X,y,psd,sig,TAU,LKM); list(est=iv$m*gn,X=X,m=iv$m) }
    b <- fit(g(a)); est <- b$est; tot <- sum(est)
    trn <- mask&odd; yh <- prel(yraw,mask,trn); Xh <- columns(g(a),wl1,mask,trn); pr <- matrix(Xh%*%invert(Xh,yh,psd,sig,TAU,LKM,use=odd)$m,nh,NM); k <- !odd&mask&!is.na(yh)
    p10 <- fit(g(a+10))$est; s07 <- fit(g(a,0.7))$est; s14 <- fit(g(a,1.4))$est; nos <- invert(b$X[,-5,drop=FALSE],y,psd[-5],sig,TAU,LKM)$m*gn[-5]      # SRU3 left out of the state
    res <- y-matrix(b$X%*%b$m,nh,NM); ok <- mask&!is.na(y); sc <- rep(sect_all,NM)[ok]; rr <- res[ok]; mu <- tapply(rr,sc,mean); nn <- tapply(rr,sc,length); T1 <- max(abs(tot),1)
    data.table(F1=est[1],GBR=est[2],C005=est[3],H25=est[4],SRU3=est[5],total=tot,D1_neg_count=sum(est<0),D1_neg_size=sum(pmax(-est,0))/T1,D2_heldout_r=cor(pr[k],yh[k]),
      D3_wind_sens=abs(sum(p10)-tot)/T1,D4_disp_disagree=abs(sum(s14)-sum(s07))/T1,D5_omit_sru3=abs(sum(nos)-sum(est[-5]))/T1,D5_secondary=abs(sum(nos)-tot)/T1,
      D6_sector_ratio=sum(nn*(mu-mean(rr))^2,na.rm=TRUE)/(sum(!is.na(mu))-1)/var(rr),D7_h25_vs_cems=abs(est[4]/NOM[["H-25"]]-1)) } }
if(part=="develop"){ set.seed(1010); NR <- 1000; tr_s <- sample(c(5,10,20,30,45),NR,TRUE); as_s <- sample(c(0,10,20,30),NR,TRUE)
  D <- rbindlist(run_reps(NR,\(r){ set.seed(101000+r); U <- upd(REF,wd_sd=tr_s[r]); tr <- make_truth(U); yraw <- background(U,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM)
    cbind(data.table(rep=r,true_sd=tr_s[r],assumed_sd=as_s[r],true_total=sum(tr$tm),true_H25=tr$tm[["H-25"]],true_SRU3=tr$tm[["SRU3"]]),diagnose(prel(yraw,mask),mask,as_s[r],yraw)) })); put(D,"diagnostics","development_reps.csv") }
if(part=="validate"){ mon <- as.integer(format(W$t,"%m",tz="America/Denver")); winter <- mon%in%c(11,12,1,2,3,4); f_ <- \(id,lab,U=REF,...) list(id=id,lab=lab,U=U,...)
  # the order fixes the replicate seeds; the last condition has its own seeds and repeats the base design
  FAM <- list(f_("winter","winter half (Nov-Apr)",sub=winter),f_("summer","summer half (May-Oct)",sub=!winter),f_("sharp_truth","sharp-plume truth (no wind error)",upd(REF,wd_sd=0)),
    f_("dispersion_0.7","truth dispersion x0.7",sgm=0.7),f_("dispersion_1.4","truth dispersion x1.4",sgm=1.4),f_("flares_inventory","flares inventory-scale (F1 46 t/yr)",upd(REF,tgt=list(F1=46,GBR=2,C005=4))),
    f_("stacks_0.5","stacks x0.5",upd(REF,stack_k=0.5)),f_("stacks_2","stacks x2",upd(REF,stack_k=2)),f_("wind_speed_dependent","speed-dependent wind error",upd(REF,wd_fun=fsd)),
    f_("wind_10","fixed 10 deg wind error",upd(REF,wd_sd=10)),f_("wind_20","fixed 20 deg wind error"),f_("wind_30","fixed 30 deg wind error",upd(REF,wd_sd=30)))
  sim <- function(FAM,offset,dseed,NR=300){ grid <- CJ(f=seq_along(FAM),r=seq_len(NR)); grid[,id:=.I+offset]; set.seed(dseed); grid[,assumed:=sample(c(0,10,20,30),.N,TRUE)]
    rbindlist(run_reps(nrow(grid),\(k){ g <- grid[k]; f <- FAM[[g$f]]; set.seed(1810000+g$id); if(!is.null(f$sgm)) options(so2.sigma_scale=f$sgm); tr <- make_truth(f$U); options(so2.sigma_scale=1)
      yraw <- background(f$U,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM); if(!is.null(f$sub)) mask <- mask&matrix(rep(f$sub,NM),nh,NM); y <- prel(yraw,mask)
      d <- diagnose(y,mask,g$assumed,yraw); d[,D7_h25_vs_cems:=abs(H25/tr$tm[["H-25"]]-1)]
      cbind(data.table(condition=f$id,label=f$lab,rep=g$r,assumed_sd=g$assumed,true_total=sum(tr$tm),true_F1=tr$tm[["F1"]],true_GBR=tr$tm[["GBR"]],true_C005=tr$tm[["C005"]],true_H25=tr$tm[["H-25"]],true_SRU3=tr$tm[["SRU3"]]),d) })) }
  put(rbind(sim(FAM,0L,181818),sim(list(f_("base_design","base design, new replicates")),100000L,181819)),"diagnostics","validation_reps.csv") }
if(part=="real"){ RW <- as.POSIXct(fread("data/h25_events/reserved_hours.csv")$t,tz="UTC"); resv <- W$t%in%as.POSIXct(unlist(lapply(-3:3,\(k) as.numeric(RW)+k*3600)),origin="1970-01-01",tz="UTC")   # reserved events stay out
  m <- mask0&matrix(rep(!resv,NM),nh,NM); O <- rbindlist(lapply(c(0,10,20,30),\(s) cbind(data.table(assumed_sd=s),diagnose(prel(Y0,m),m,s,Y0)))); put(O[,error_rule:=RULE],"diagnostics",sprintf("real_record_%s.csv",RULE)); print(O) }
if(part=="eval"){ source("scripts/diagnostics_score.R"); N <- SC$N; D <- SC$D; trn <- D$rep%%2==1
  aucb <- function(f,s,nb=1000){ if(length(unique(f))<2) return(c(NA,NA,NA)); b <- replicate(nb,{ i <- sample.int(length(f),replace=TRUE); if(length(unique(f[i]))<2) NA else auc_(f[i],s[i]) }); c(auc_(f,s),quantile(b,c(.025,.975),na.rm=TRUE)) }
  thr <- sapply(SC$sD,\(s){ s_tr <- s[trn]; f_tr <- D$fail[trn]; th <- sort(unique(s_tr)); th[which.max(sapply(th,\(t) mean(s_tr[f_tr]>=t)+mean(s_tr[!f_tr]<t)-1))] })     # Youden threshold, development half
  PERF <- rbindlist(lapply(names(thr),\(d){ s <- SC$sD[[d]][!trn]; f <- D$fail[!trn]; data.table(diagnostic=d,threshold=thr[[d]],AUC_test=auc_(f,s),false_alarm_test=mean(s[!f]>=thr[[d]]),miss_test=mean(s[f]<thr[[d]]),failure_rate_test=mean(f)) }))
  set.seed(1818); lv <- unique(N$condition); ix <- c(split(seq_len(nrow(N)),factor(N$condition,c(tail(lv,1),head(lv,-1)))),list(POOLED=seq_len(nrow(N))))
  TR <- rbindlist(lapply(names(ix),\(g){ ii <- ix[[g]]; f <- N$fail[ii]; rbindlist(lapply(names(thr),\(d){ s <- SC$sN[[d]][ii]; a <- aucb(f,s); w <- s>=thr[[d]]
    data.table(condition=g,label=if(g=="POOLED") "all conditions" else N$label[ii][1],n=length(ii),failure_rate=mean(f),diagnostic=d,AUC=a[1],AUC_lo=a[2],AUC_hi=a[3],false_alarm=mean(w[!f]),miss=mean(!w[f])) })) }))
  p <- plogis(SC$sN$combined); f <- N$fail; lp <- qlogis(pmin(pmax(p,1e-6),1-1e-6)); fs2 <- !(abs(N$H25/N$true_H25-1)<=0.5&abs(N$SRU3/N$true_SRU3-1)<=0.5)
  CAL <- data.table(brier=mean((p-f)^2),brier_climatology=mean((mean(f)-f)^2),cal_intercept=coef(glm(f~offset(lp),family=binomial))[1],cal_slope=coef(glm(f~lp,family=binomial))[2],stack_attribution_AUC=auc_(fs2,SC$sN$combined))
  V <- TR[,.(pooled_AUC=AUC[condition=="POOLED"],min_condition_AUC=min(AUC[condition!="POOLED"],na.rm=TRUE),worst_condition=condition[condition!="POOLED"][which.min(AUC[condition!="POOLED"])]),by=diagnostic][,transfers:=pooled_AUC>=0.75&min_condition_AUC>=0.70]
  put(PERF,"diagnostics","development_performance.csv"); put(TR,"diagnostics","validation_performance.csv"); put(CAL,"diagnostics","combined_score_calibration.csv"); put(V,"diagnostics","transfer_verdicts.csv"); print(PERF); print(V); print(CAL) }
cat("diagnostics",part,"finished\n")
