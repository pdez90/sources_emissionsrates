# P04: failure diagnostics with the corrected engine and corrected omission diagnostic D5 (rules results/P/P02/P02_rules_frozen.txt F1).
# Args: n10sim <old|nei> | n18sim <old|nei> | real <old|nei> | eval.  Seeds, designs and replicate counts as N10 / N18.
a <- commandArgs(TRUE); part <- a[1]; geom <- a[2]; OUT <- "results/P/P04"; dir.create(OUT,FALSE,TRUE)
if(part!="eval"){
  if(geom=="nei") options(M.nei2023pos=TRUE)
  src <- readLines("scripts/N10_failure_diagnostics.R")[1:34]
  src[2] <- 'source("scripts/M_engine_v2.R")'
  if(geom=="nei") src <- sub('"data/N/N10_jacobians.rds"','"data/N/N18_jacobians_nei.rds"',src,fixed=TRUE)
  src <- sub("J <- readRDS(CACHE)","stopifnot(file.exists(CACHE)); J <- ldJ(CACHE)",src,fixed=TRUE)          # cached v1 Jacobians rescaled to the v2 ppb factor
  i <- grep("nos <- fit(",src,fixed=TRUE); stopifnot(length(i)==1)
  src[i] <- '  iv5 <- invert(b$X[,-5,drop=FALSE],y,psd[-5],sig,TAU,LKM); nos <- iv5$m*gn[-5]        # SRU3 removed from the state (P02 F1)'
  i <- grep("D5_omit_sru3=",src,fixed=TRUE); stopifnot(length(i)==1)
  src[i] <- '    D5_omit_sru3=abs(sum(nos)-sum(est[-5]))/max(abs(tot),1), D5_secondary=abs(sum(nos)-tot)/max(abs(tot),1),'
  eval(parse(text=src))
  runL <- function(n,f){ L <- mclapply(seq_len(n),f,mc.cores=NCORE); bad <- which(sapply(L,\(x) is.null(x)||inherits(x,"try-error")))
    if(length(bad)){ message(length(bad)," replicate(s) failed; rerunning serially"); for(k in bad) L[[k]] <- try(f(k),silent=TRUE)
      bad <- which(sapply(L,\(x) is.null(x)||inherits(x,"try-error"))); if(length(bad)) stop(length(bad)," replicate(s) still failing: ",L[[bad[1]]]) }
    rbindlist(L) } }
if(part=="n10sim"){ set.seed(1010); NR <- 1000; tr_s <- sample(c(5,10,20,30,45),NR,TRUE); as_s <- sample(c(0,10,20,30),NR,TRUE)
  D <- runL(NR,\(r){ set.seed(101000+r); U <- upd(REF,wd_sd=tr_s[r]); tr <- make_truth(U)
    yraw <- background(U,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM); y <- prel(yraw,mask)
    d <- diagnose(y,mask,as_s[r]); cbind(data.table(rep=r,true_sd=tr_s[r],assumed_sd=as_s[r],true_total=sum(tr$tm),true_H25=tr$tm[["H-25"]],true_SRU3=tr$tm[["SRU3"]]),d) })
  fwrite(D,sprintf("%s/P04_N10_sim_replicates_%s.csv",OUT,geom)); cat("replicates:",nrow(D),"\n") }
if(part=="n18sim"){ sp <- fread("results/P/P02/P02_speed_sigma_single_mad.csv"); fsd <- function(ws) sp$sigma[findInterval(ws,sp$lo,all.inside=TRUE)]
  mon <- as.integer(format(W$t,"%m",tz="America/Denver")); winter <- mon%in%c(11,12,1,2,3,4)
  FAM <- list(S1=list(U=upd(REF,tgt=list(F1=46,GBR=2,C005=4)),lab="flares inventory-scale (F1 46)"),
    S2=list(U=upd(REF,stack_k=0.5),lab="stacks x0.5"), S3=list(U=upd(REF,stack_k=2),lab="stacks x2"),
    W1=list(U=upd(REF,wd_fun=fsd),lab="wind error speed-dependent (N1, single MAD)"), W2=list(U=upd(REF,wd_sd=10),lab="wind error 10 deg"),
    W3=list(U=REF,lab="wind error 20 deg"), W4=list(U=upd(REF,wd_sd=30),lab="wind error 30 deg"),
    P1=list(U=upd(REF,wd_sd=0),lab="sharp-plume truth (no wind error)"), P2=list(U=REF,sgm=0.7,lab="truth dispersion sigma x0.7"),
    P3=list(U=REF,sgm=1.4,lab="truth dispersion sigma x1.4"),
    M1=list(U=REF,sub=winter,lab="winter half (Nov-Apr)"), M2=list(U=REF,sub=!winter,lab="summer half (May-Oct)"))
  NR <- 300
  sim_fams <- function(FAM,simG){ fams <- names(FAM); grid <- CJ(fam=fams,r=seq_len(NR)); grid[,id:=.I+if(simG) 100000L else 0L]   # N18 seeds and assumed-size draws
    set.seed(181818+simG); grid[,assumed:=sample(c(0,10,20,30),.N,TRUE)]
    runL(nrow(grid),\(k){ g <- grid[k]; f <- FAM[[g$fam]]; set.seed(1810000+g$id)
      if(!is.null(f$sgm)) options(M.sgm=f$sgm); tr <- make_truth(f$U); options(M.sgm=1)
      yraw <- background(f$U,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM); if(!is.null(f$sub)) mask <- mask&matrix(rep(f$sub,NM),nh,NM)
      y <- prel(yraw,mask); y[!mask] <- NA
      d <- diagnose(y,mask,g$assumed); d[,D7_h25_vs_cems:=abs(H25/tr$tm[["H-25"]]-1)]
      cbind(data.table(family=g$fam,label=f$lab,rep=g$r,id=g$id,assumed_sd=g$assumed,true_total=sum(tr$tm),true_F1=tr$tm[["F1"]],true_GBR=tr$tm[["GBR"]],
        true_C005=tr$tm[["C005"]],true_H25=tr$tm[["H-25"]],true_SRU3=tr$tm[["SRU3"]]),d) }) }
  if(geom=="old"){ D <- sim_fams(FAM,FALSE); fwrite(D,sprintf("%s/P04_N18_replicates_sim_old.csv",OUT)) }   # the 12 N18 families, original positions
  if(geom=="nei"){ D <- sim_fams(FAM,FALSE); fwrite(D,sprintf("%s/P04_N18_replicates_sim_nei.csv",OUT))     # the same 12 families under NEI positions
    D <- sim_fams(list(G1=list(U=REF,lab="NEI 2023 geometry")),TRUE); fwrite(D,sprintf("%s/P04_N18_replicates_simG_nei.csv",OUT)) }
  cat("n18sim",geom,"done\n") }
if(part=="real"){ RW <- as.POSIXct(fread("results/N/N00_reserved_hours.csv")$t,tz="UTC"); resv <- W$t%in%unique(as.POSIXct(unlist(lapply(-3:3,\(k) as.numeric(RW)+k*3600)),origin="1970-01-01",tz="UTC"))
  mask0 <- !is.na(Y0)&matrix(rep(!bad_h&!resv,NM),nh,NM); y <- prel(Y0,mask0)
  out <- rbindlist(lapply(c(0,10,20,30),\(a) cbind(data.table(geometry=geom,assumed_sd=a),diagnose(y,mask0,a))))
  fwrite(out,sprintf("%s/P04_real_diagnostics_%s.csv",OUT,geom)); print(out[,lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)]) }
if(part=="eval"){ suppressMessages({library(data.table); library(pROC)})
  dg <- c("D1_neg_count","D1_neg_size","D2_heldout_r","D3_wind_sens","D4_disp_disagree","D5_omit_sru3","D6_sector_ratio","D7_h25_vs_cems"); sgn <- setNames(ifelse(dg=="D2_heldout_r",-1,1),dg); nd <- setdiff(dg,"D7_h25_vs_cems")
  scl <- function(X,mu,sdv){ Z <- as.data.frame(X[,..dg]); Z[is.na(Z)] <- 0; as.data.frame(sweep(sweep(Z,2,mu),2,sdv,"/")) }
  aucb <- function(f,s,nb=1000){ if(length(unique(f))<2) return(c(NA,NA,NA)); a <- as.numeric(auc(roc(f,s,quiet=TRUE,direction="<")))
    b <- replicate(nb,{ i <- sample.int(length(f),replace=TRUE); if(length(unique(f[i]))<2) NA else as.numeric(auc(roc(f[i],s[i],quiet=TRUE,direction="<"))) }); c(a,quantile(b,c(.025,.975),na.rm=TRUE)) }
  PERF <- list(); TRANS <- list(); CAL <- list()
  for(dev in c("old","nei")){
    # (1) N10 procedure, refitted on the development half (odd replicates), thresholds frozen there (Youden), scored on even replicates
    D <- fread(sprintf("%s/P04_N10_sim_replicates_%s.csv",OUT,dev)); D[,fail:=abs(total/true_total-1)>0.25]; trn <- D$rep%%2==1
    Z0 <- as.data.frame(D[,..dg]); Z0[is.na(Z0)] <- 0; mu <- colMeans(Z0); sdv <- apply(Z0,2,sd); Zs <- scl(D,mu,sdv)
    fitA <- glm(fail~.,data=cbind(fail=D$fail,Zs)[trn,],family=binomial); fitB <- glm(fail~.,data=cbind(fail=D$fail,Zs[,nd])[trn,],family=binomial)
    S10 <- c(lapply(setNames(dg,dg),\(d){ s <- sgn[d]*D[[d]]; s[is.na(s)] <- max(s,na.rm=TRUE); s }),list(`logistic combination (all)`=predict(fitA,Zs),`logistic combination (without CEMS check D7)`=predict(fitB,Zs[,nd])))
    thr <- sapply(S10,\(s){ s_tr <- s[trn]; f_tr <- D$fail[trn]; th <- sort(unique(s_tr)); th[which.max(sapply(th,\(t) mean(s_tr[f_tr]>=t)+mean(s_tr[!f_tr]<t)-1))] })
    PERF[[dev]] <- rbindlist(lapply(names(S10),\(d){ s <- S10[[d]][!trn]; f <- D$fail[!trn]
      data.table(development_geometry=dev,diagnostic=d,threshold=thr[[d]],AUC_test=as.numeric(auc(roc(f,s,quiet=TRUE,direction="<"))),false_alarm_test=mean(s[!f]>=thr[[d]]),miss_test=mean(s[f]<thr[[d]]),failure_rate_test=mean(f)) }))
    # (2) N18 transfer: frozen combinations and thresholds applied to the 13 conditions
    sets <- if(dev=="old") list(mixed=c("P04_N18_replicates_sim_old.csv","P04_N18_replicates_simG_nei.csv")) else list(all_nei=c("P04_N18_replicates_sim_nei.csv","P04_N18_replicates_simG_nei.csv"))
    for(sn in names(sets)){ set.seed(1818); N <- rbindlist(lapply(file.path(OUT,sets[[sn]]),fread),fill=TRUE); N[,fail:=abs(total/true_total-1)>0.25]; Zn <- scl(N,mu,sdv)
      S <- c(lapply(setNames(dg,dg),\(d){ s <- sgn[d]*N[[d]]; s[is.na(s)] <- Inf; s }),list(`logistic combination (all)`=predict(fitA,Zn),`logistic combination (without CEMS check D7)`=predict(fitB,Zn[,nd])))
      groups <- c(split(seq_len(nrow(N)),N$family),list(POOLED=seq_len(nrow(N))))
      TRANS[[paste(dev,sn)]] <- rbindlist(lapply(names(groups),\(g){ ii <- groups[[g]]; f <- N$fail[ii]; rbindlist(lapply(names(S),\(d){ s <- S[[d]][ii]; a <- aucb(f,s); w <- s>=thr[[d]]
        data.table(set=sn,family=g,label=if(g=="POOLED") "all conditions" else N$label[ii][1],n=length(ii),failure_rate=mean(f),diagnostic=d,AUC=a[1],AUC_lo=a[2],AUC_hi=a[3],false_alarm=mean(w[!f]),miss=mean(!w[f])) })) }))
      p <- plogis(S[["logistic combination (all)"]]); f <- N$fail; lp <- qlogis(pmin(pmax(p,1e-6),1-1e-6))
      CAL[[paste(dev,sn)]] <- data.table(set=sn,brier=mean((p-f)^2),brier_climatology=mean((mean(f)-f)^2),cal_intercept=coef(glm(f~offset(lp),family=binomial))[1],cal_slope=coef(glm(f~lp,family=binomial))[2]) } }
  fwrite(rbindlist(PERF),file.path(OUT,"P04_N10_performance_v2.csv")); fwrite(rbindlist(TRANS),file.path(OUT,"P04_N18_performance_v2.csv")); fwrite(rbindlist(CAL),file.path(OUT,"P04_N18_calibration_v2.csv"))
  # old vs new side by side
  o10 <- fread("results/N/N10_diagnostic_performance.csv")[target=="acc_total",.(diagnostic,AUC_test_old=AUC_test,false_alarm_old=1-specificity_test,miss_old=1-sensitivity_test)]
  fwrite(merge(o10,rbindlist(PERF)[development_geometry=="old"],by="diagnostic",all=TRUE),file.path(OUT,"P04_N10_old_vs_new.csv"))
  o18 <- fread("results/N/N18/N18_performance.csv")[,.(family,diagnostic,AUC_old=AUC,false_alarm_old=false_alarm,miss_old=miss)]
  T2 <- dcast(rbindlist(TRANS),family+diagnostic~set,value.var=c("AUC","false_alarm","miss"))
  fwrite(merge(o18,T2,by=c("family","diagnostic"),all=TRUE),file.path(OUT,"P04_N18_old_vs_new.csv"))
  print(rbindlist(PERF)[,lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)]); print(rbindlist(CAL)) }
cat("P04",part,if(length(a)>1) geom,"finished\n")
