# P08: remaining manuscript-2 numbers with M_engine_v2 (rules results/P/P02 + addenda; default sigma = trim, 2.286 ug/m3 per ppb).
# Args: part (setups | grid | g | n23 | n19 | real) sigma (trim | mad1). Same setups, seeds and replicate counts as N24 / N23 / N19c / N21_6 / N10-real.
a <- commandArgs(TRUE); part <- a[1]; SG <- a[2]; options(P.sigma=SG,P.ugppb=2.286,M.nei2023pos=TRUE)
OUT <- "results/P/P08"; dir.create(OUT,FALSE,TRUE); tagf <- function(x) x[,`:=`(sigma_rule=SG,ug_per_ppb=2.286)]
if(part=="real10"){ src <- readLines("scripts/P04_diagnostics.R"); i <- grep("^a <- commandArgs",src); stopifnot(length(i)==1); src[i] <- 'a <- c("real",GEOM); part <- a[1]; geom <- a[2]; OUT <- "results/P/P08"'
  src <- sub('sprintf("%s/P04_real_diagnostics_%s.csv",OUT,geom)','sprintf("%s/P08_real_diagnostics_%s_%s.csv",OUT,geom,SG)',src,fixed=TRUE)
  for(GEOM in c("nei")) eval(parse(text=src)); quit(save="no") }
source("scripts/M_engine_v2.R"); source("scripts/N_interval.R"); SEED <- 24000
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1); mask0 <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM)
tvar <- function(U) ens_var(trans_ens(U,20,seed=313),E1); gbar <- function(U,n=50){ e <- trans_ens(U,n,seed=909); G <- Reduce(`+`,e)/n; rm(e); invisible(gc()); G }
both <- function(r,lab) rbind(summ(r),summ(list(gauss=r$total,skill=r$skill)),fill=TRUE)[,case:=lab]
fstat <- function(r,lab){ t <- dcast(r$total,rep~el,value.var=c("est","truth")); eF <- t$est_FLARES-t$truth_FLARES; eS <- t$est_STACKS-t$truth_STACKS
  j <- r$gauss[,.(a=all(truth>=lo95&truth<=hi95)),by=rep]; data.table(case=lab,cor_flare_stack=cor(eF,eS),opposite_sign=mean(sign(eF)!=sign(eS)),joint_cov95=mean(j$a)) }
if(part%in%c("setups","grid","g")){ V0 <- tvar(upd(REF,wd_sd=0)); V20 <- tvar(REF); G20 <- ldG("data/N/Gbar_ref20_nei.rds")
  SET <- list(S0=upd(INV0,tau=TAU,Lkm=LKM), S1=upd(INV0,tau=TAU,Lkm=LKM,trvar=V0), S2=upd(INV0,tau=TAU,Lkm=LKM,trvar=V20), W=upd(INV0,tau=TAU,Lkm=LKM,trvar=V20,G=G20)) }
if(part=="setups"){ S <- list(); F <- list(); dir.create(file.path(OUT,"reps"),FALSE)
  for(k in names(SET)){ r <- run_config(k,REF,SET[[k]],200,SEED); S[[k]] <- both(r,k); F[[k]] <- fstat(r,k)
    if(k%in%c("S1","W")) saveRDS(list(gauss=r$gauss,total=r$total),file.path(OUT,"reps",sprintf("%s_%s.rds",k,SG))); cat(k,"done\n") }
  fwrite(tagf(rbindlist(S,fill=TRUE)),sprintf("%s/P08_setups_%s.csv",OUT,SG)); fwrite(tagf(rbindlist(F)),sprintf("%s/P08_setups_flare_stack_%s.csv",OUT,SG)) }
if(part=="grid"){ S <- list(); for(w in c(0,5,10,20,30,45)){ lab <- sprintf("S1 sharp, true wind dir error %g deg",w)
    r <- run_config(lab,upd(REF,wd_sd=w),SET$S1,200,SEED); S[[lab]] <- both(r,lab)[,wd:=w]; cat(w,"done\n") }
  fwrite(tagf(rbindlist(S,fill=TRUE)),sprintf("%s/P08_wind_grid_S1_%s.csv",OUT,SG)) }
if(part=="g"){ cases <- list("reference (wd 20, ws 25%, h 25%, heat x4)"=REF); for(s in c(0,0.10,0.50)) cases[[sprintf("wind speed error %g%%",100*s)]] <- upd(REF,ws_sd=s)
  for(h in c(0.10,0.50)) cases[[sprintf("plume height +/-%g%%",100*h)]] <- upd(REF,h_rng=h); for(q in c(1.5,2)) cases[[sprintf("flare heat x%g",q)]] <- upd(REF,heat=q)
  S <- rbindlist(lapply(names(cases),\(n){ I <- if(n==names(cases)[1]) SET$S1 else upd(SET$S1,trvar=tvar(upd(cases[[n]],wd_sd=0)))
    r <- run_config(n,cases[[n]],I,200,SEED); cat(n,"done\n"); both(r,n) }),fill=TRUE)
  fwrite(tagf(S),sprintf("%s/P08_transport_factors_S1_%s.csv",OUT,SG)) }
if(part=="n23"){ st <- 0.907185; SZ <- list(LOW=list(F1=4,GBR=2,C005=4),INTERMEDIATE=list(F1=15,GBR=1,C005=3),INVENTORY=list(F1=50.4*st,GBR=0.16*st,C005=2.3*st))
  sp <- fread("results/P/P02/P02_speed_sigma_single_mad.csv"); fsd <- function(ws) sp$sigma[findInterval(ws,sp$lo,all.inside=TRUE)]; Us <- upd(REF,wd_fun=fsd)
  PL <- list(sharp=list(T=REF,G=G0,V=tvar(upd(REF,wd_sd=0))),`wind-averaged 20`=list(T=REF,G=ldG("data/N/Gbar_ref20_nei.rds"),V=tvar(REF)),`speed-dependent`=list(T=Us,G=gbar(Us),V=tvar(Us)))
  out <- list(); cr <- list()
  for(sn in names(SZ)) for(pn in names(PL)) for(z in c("all on","GBR true zero")){ lab <- paste(sn,pn,z,sep=" | ")
    U <- upd(PL[[pn]]$T,tgt=SZ[[sn]]); if(z!="all on") U <- upd(U,zero="GBR")
    ic <- interval_cfg(upd(INV0,tau=TAU,Lkm=LKM,G=PL[[pn]]$G,trvar=PL[[pn]]$V,skill=FALSE),U); r <- run_config(lab,U,ic$I,200,15000)
    tb <- pick_tables(r,ic$kind); m <- rbind(metrics(tb$unit)$M,metrics(tb$agg)$M,fill=TRUE); g <- metrics(rbind(r$gauss,r$total,fill=TRUE))$M
    m[,`:=`(size=sn,plume=pn,variant=z,gauss_cov95=g$cov95[match(m$el,g$el)])]; if(z!="all on"){ gg <- r$gauss[el=="GBR"]; m[el=="GBR",false_det_gauss_onesided:=mean(gg$lo95_1s>0)] }; out[[lab]] <- m
    t <- dcast(r$total,rep~el,value.var=c("est","truth")); cr[[lab]] <- data.table(size=sn,plume=pn,variant=z,cor_flare_stack_err=cor(t$est_FLARES-t$truth_FLARES,t$est_STACKS-t$truth_STACKS)); cat(lab,"done\n") }
  fwrite(tagf(rbindlist(out,fill=TRUE)),sprintf("%s/P08_flare_size_%s.csv",OUT,SG)); fwrite(tagf(rbindlist(cr)),sprintf("%s/P08_flare_stack_cor_%s.csv",OUT,SG)) }
if(part=="real"){ y <- prel(Y0,mask0); odd <- matrix(rep(dayi%%2==1,NM),nh,NM); kk <- !odd&mask0; trn <- ho_est(mask0,odd); yh <- prel(Y0,mask0,trn)     # N21_6 (all hours to 31 Oct 2026; nothing from 20 Dec 2026 on)
  res <- rbindlist(lapply(c(0,5,10,20,30,45),\(s){ Ua <- upd(REF,wd_sd=s); G <- if(s==0) G0 else if(s==20) ldG("data/N/Gbar_ref20_nei.rds") else gbar(Ua); X <- columns(G,wl1,mask0)
    sig <- sqrt(matrix(rep(SIGM,each=nh),nh,NM)^2+tvar(Ua)); psd <- grp_psd(GROUPS$E)
    Xh <- columns(G,wl1,mask0,trn); ivo <- invert(Xh,yh,psd,sig,TAU,LKM,use=odd); pr <- matrix(Xh%*%ivo$m,nh,NM); iv <- invert(X,y,psd,sig,TAU,LKM); gn <- grp_nom(GROUPS$E); est <- iv$m*gn; cat("real",s,"done\n")
    data.table(assumed_deg=s,r_even_days=cor(pr[kk],yh[kk]),rmse_even=sqrt(mean((pr[kk]-yh[kk])^2)),total_est=sum(est),H25_est=est[4],SRU3_est=est[5],F1=est[1],GBR=est[2],C005=est[3]) }))
  fwrite(tagf(res),sprintf("%s/P08_real_by_assumed_size_%s.csv",OUT,SG)); print(res) }
if(part=="n19"){ options(P.paired=TRUE); src <- readLines("scripts/P05_timing_invest.R"); i0 <- grep('^if\\(part=="invest"\\)',src); i1 <- grep("^  Uall <- ",src)
  hdr <- src[1:grep("^writeLines",src)]; hdr[1] <- 'OUT <- "results/P/P08"; ZFB <- FALSE'; eval(parse(text=hdr)); OUT <- "results/P/P08"
  blk <- src[(i0+1):i1]; blk <- sub("options(M.nei2023pos=TRUE); source(\"scripts/M_engine_v2.R\"); source(\"scripts/N_interval.R\")","invisible(0)",blk,fixed=TRUE); eval(parse(text=blk))
  mk <- function(U,ex,t) list(U=U,ex=ex,t=t)
  cfgs <- list(baseline=mk(REF,NULL,"none"),`M met tower`=mk(Umet,NULL,"none"),`T timing`=mk(REF,NULL,"assim"),`B between`=mk(REF,BETW,"none"),`P perimeter`=mk(REF,PERI,"none"),`V plume-height wind`=mk(Uvert,NULL,"none"),
    `H4 order1 M+T`=mk(Umet,NULL,"assim"),`met tower + timing + 7 added monitors, no plume-height wind`=mk(Umet,rbind(BETW,PERI),"assim"),`everything incl. plume-height wind`=mk(Uall,rbind(BETW,PERI),"assim"))
  pv <- function(x){ m <- mean(x); s2 <- mean((x-m)^2); c(m,sqrt(s2),sqrt(mean(x^2))) }; out <- list(); ER <- list()
  for(n in names(cfgs)){ c <- cfgs[[n]]; rec <- if(is.null(c$ex)) REC else rbind(REC,c$ex); G <- gb(c$U,rec); TVc <- ens_var(trans_ens(c$U,20,seed=313,rec=rec),E1)
    I <- upd(INV0,tau=TAU,Lkm=LKM,G=G,trvar=TVc,extra_rec=c$ex,skill=FALSE); if(c$t=="assim") I <- upd(I,wfun=assim(P))
    ic <- interval_cfg(I,c$U,rec); r <- run_config(n,c$U,ic$I,200,16000)
    t <- dcast(r$total,rep~el,value.var=c("est","truth")); eT <- t$est_TOTAL-t$truth_TOTAL; eF <- t$est_FLARES-t$truth_FLARES; eS <- t$est_STACKS-t$truth_STACKS; cv <- mean((eF-mean(eF))*(eS-mean(eS)))
    out[[n]] <- data.table(config=n,n_rep=length(eT),T_bias=pv(eT)[1],T_sd=pv(eT)[2],T_rmse=pv(eT)[3],F_bias=pv(eF)[1],F_sd=pv(eF)[2],S_bias=pv(eS)[1],S_sd=pv(eS)[2],
      varF=pv(eF)[2]^2,varS=pv(eS)[2]^2,twocov=2*cv,varT=pv(eT)[2]^2,corFS=cor(eF,eS)); ER[[n]] <- data.table(config=n,rep=t$rep,eT,eF,eS); rm(G,TVc,r); invisible(gc()); cat(n,"done\n") }
  fwrite(tagf(rbindlist(out)),sprintf("%s/P08_variance_identity_seed16000_%s.csv",OUT,SG)); fwrite(tagf(rbindlist(ER)),sprintf("%s/P08_rep_errors_seed16000_%s.csv",OUT,SG)) }
if(part=="n19h"){ options(P.paired=TRUE); src <- readLines("scripts/P05_timing_invest.R"); i0 <- grep('^if\\(part=="invest"\\)',src); i1 <- grep("^  Uall <- ",src)   # N19 weighting tests, seed 19000
  hdr <- src[1:grep("^writeLines",src)]; hdr[1] <- 'OUT <- "results/P/P08"; ZFB <- FALSE'; eval(parse(text=hdr)); eval(parse(text=src[(i0+1):i1])); OUT <- "results/P/P08"
  ALL <- list(U=Umet,ex=rbind(BETW,PERI),t=TRUE); cfgs <- list(baseline=list(U=REF,ex=NULL,t=FALSE),all=ALL,`H2a all, added obs error x2`=c(ALL,list(sk=2)),
    `H2b all, correlated transport cov`=c(ALL,list(anom=TRUE)),`H2c all, chi-square inflation`=c(ALL,list(vif=TRUE)),`H3 all, independent transport error at added monitors`=c(ALL,list(indep=TRUE)))
  pv <- function(x) sqrt(mean(x^2)); out <- list()
  for(n in names(cfgs)){ c <- cfgs[[n]]; rec <- if(is.null(c$ex)) REC else rbind(REC,c$ex); U <- c$U; if(isTRUE(c$indep)) U <- upd(U,indep_extra=TRUE)
    G <- gb(c$U,rec); TVc <- ens_var(trans_ens(c$U,20,seed=313,rec=rec),E1); I <- upd(INV0,tau=TAU,Lkm=LKM,G=G,trvar=TVc,extra_rec=c$ex,skill=FALSE); if(c$t) I <- upd(I,wfun=assim(P))
    if(!is.null(c$sk)) I$extra_sig_k <- c$sk; if(isTRUE(c$vif)) I$vif <- TRUE
    if(isTRUE(c$anom)){ E <- trans_ens(c$U,20,seed=313,rec=rec); A <- simplify2array(lapply(E,\(Gm) Reduce(`+`,lapply(seq_len(NS),\(i) Gm[,,i]*E1[,i])))); A <- sweep(A,c(1,2),apply(A,c(1,2),mean)); rm(E); invisible(gc()); I <- upd(I,trvar=NULL,anom=A) }
    ic <- interval_cfg(I,U,rec); r <- run_config(n,U,ic$I,200,19000); tb <- pick_tables(r,ic$kind); b <- tb$agg[el=="TOTAL"]
    t <- dcast(r$total,rep~el,value.var=c("est","truth")); eT <- t$est_TOTAL-t$truth_TOTAL
    out[[n]] <- data.table(config=n,total_rmse=pv(eT),total_bias=mean(eT),cov95_total=mean(b$truth>=b$lo95&b$truth<=b$hi95),width95_total=mean(b$hi95-b$lo95),interval=ic$method); rm(G,TVc,r); invisible(gc()); cat(n,"done\n") }
  O <- rbindlist(out); gap <- O[config=="all"]$total_rmse-O[config=="baseline"]$total_rmse; O[,back_fraction:=(O[config=="all"]$total_rmse-total_rmse)/gap]
  fwrite(tagf(O),sprintf("%s/P08_weighting_tests_seed19000_%s.csv",OUT,SG)) }
if(part=="nocorr"){ V0 <- tvar(upd(REF,wd_sd=0)); V20 <- tvar(REF); SET <- list(S0=upd(INV0,tau=TAU,Lkm=LKM), S1=upd(INV0,tau=TAU,Lkm=LKM,trvar=V0), S2=upd(INV0,tau=TAU,Lkm=LKM,trvar=V20))
  S <- rbindlist(lapply(names(SET),\(k){ r <- run_config(paste(k,"no error correlation"),REF,upd(SET[[k]],tau=0,Lkm=0),100,SEED); both(r,paste(k,"no error correlation")) }),fill=TRUE)
  fwrite(tagf(S),sprintf("%s/P08_no_correlation_%s.csv",OUT,SG)) }
if(part=="nine"){ cfg <- CJ(md=c("none","sat","hourly"),Rk=c("diag_meas","diag_meas_transport","corr_meas_transport"),sorted=FALSE)   # N22 a_sim
  TV <- ens_var(trans_ens(REF,20,seed=313),E1); out <- list()
  for(k in seq_len(nrow(cfg))){ I <- upd(INV0,mode=cfg$md[k]); if(cfg$Rk[k]!="diag_meas") I$trvar <- TV; if(cfg$Rk[k]=="corr_meas_transport") I <- upd(I,tau=TAU,Lkm=LKM)
    r <- run_config(paste(cfg$md[k],cfg$Rk[k]),REF,I,200,2000); out[[k]] <- summ(r); cat(k,"done\n") }
  fwrite(tagf(rbindlist(out,fill=TRUE)),sprintf("%s/P08_nine_configs_%s.csv",OUT,SG)) }
if(part=="neg"){ r <- run_config("reference",REF,INV0,200,1100)    # N22b reference, Gaussian estimates (identical with or without the constraint)
  fwrite(tagf(r$gauss[,.(share_negative=mean(est<0)),by=.(case,el)]),sprintf("%s/P08_negative_share_%s.csv",OUT,SG)) }
if(part=="info"){ src <- readLines("scripts/M02_information.R"); set.seed(202)    # N22 a_info: DOFS and posterior SD, nine configurations
  blk <- src[grep("^# one timing realisation",src):grep("^T <- rbindlist",src)]; blk <- sub("; cat\\(.*$","",blk[length(blk)]) |> (\(z) c(blk[-length(blk)],z))()
  eval(parse(text=blk)); fwrite(tagf(as.data.table(T)),sprintf("%s/P08_information_%s.csv",OUT,SG)); print(T) }
cat("P08",part,SG,"finished\n")
