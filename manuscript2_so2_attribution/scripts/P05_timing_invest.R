# P05: satellite timing (N11B) and investments (N7 + N12b table) with M_engine_v2 (rules P02 + addendum 3). Args: timing | invest
part <- commandArgs(TRUE)[1]; OUT <- "results/P/P05"; dir.create(OUT,FALSE,TRUE); ZFB <- FALSE
m07 <- readLines("scripts/M07_viirs_sampling.R")[9:18]; k <- grep("if(sum(w[!bad_h])==0) w <- rep(1,nh); w <- w/mean(w[!bad_h])",m07,fixed=TRUE); stopifnot(length(k)==1)
m07[k] <- sub("if(sum(w[!bad_h])==0) w <- rep(1,nh); w <- w/mean(w[!bad_h])","if(sum(w[!bad_h])==0) w <- rep(if(ZFB) 0 else 1,nh) else w <- w/mean(w[!bad_h])",m07[k],fixed=TRUE)
writeLines(m07,file.path(tempdir(),"m07.R"))
if(part=="timing"){
  src <- readLines("scripts/N11B_timing_cases.R")[1:36]
  src[2] <- 'options(M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); source("scripts/N_interval.R"); t0 <- Sys.time()'
  src[6] <- sub('readLines("scripts/M07_viirs_sampling.R")[9:18]','readLines(file.path(tempdir(),"m07.R"))',src[6],fixed=TRUE); stopifnot(grepl("m07.R",src[6]))
  src[8] <- sub("results/N/N01_speed_sigma.csv","results/P/P02/P02_speed_sigma_single_mad.csv",src[8],fixed=TRUE); stopifnot(grepl("P02_speed",src[8]))
  src[11] <- 'norm1 <- function(w){ if(sum(w[!bad_h])==0) return(rep(if(ZFB) 0 else 1,nh)); w/mean(w[!bad_h]) }'
  eval(parse(text=src)); out <- list()
  runs <- list(); for(cl in cells){ for(pn in names(PL)) for(tn in c("T0 none","T1 perfect hourly","T2a naive zero-fill","T2b naive carry-forward","T2c M7 day-fill","T3 assimilation")) runs[[length(runs)+1]] <- list(cl=cl,pn=pn,tn=tn,z=FALSE)
    for(pn in names(PL)) for(tn in c("T2a naive zero-fill","T2b naive carry-forward","T2c M7 day-fill")) runs[[length(runs)+1]] <- list(cl=cl,pn=pn,tn=tn,z=TRUE) }
  PP <- list(); for(d in names(DUTY)) PP[[d]] <- hmm_par(DUTY[[d]])
  for(R in runs){ cl <- R$cl; dc <- DUTY[[cl$duty]]; P <- PP[[cl$duty]]; Ut <- upd(Us,rate_mult=dc[1],dur_med=dc[2]); if(cl$zero) Ut$tgt$C005 <- 0
    TC <- list(`T0 none`=list(mode="none"),`T1 perfect hourly`=list(mode="hourly"),`T2a naive zero-fill`=list(wfun=fill_zero),
      `T2b naive carry-forward`=list(wfun=fill_carry),`T2c M7 day-fill`=list(wfun=vw("activity")),`T3 assimilation`=list(wfun=assim(P)))
    ZFB <- R$z; I <- upd(INV0,tau=TAU,Lkm=LKM,G=PL[[R$pn]]$G,trvar=PL[[R$pn]]$tv,skill=FALSE,boot=100,bblock=1)
    if(!is.null(TC[[R$tn]]$mode)) I$mode <- TC[[R$tn]]$mode; if(!is.null(TC[[R$tn]]$wfun)) I$wfun <- TC[[R$tn]]$wfun
    lab <- paste(cl$duty,if(cl$zero) "C005=0" else "LOW",R$pn,R$tn,if(R$z) "no-detection kept inactive" else "v1 fallback",sep=" | "); r <- run_config(lab,Ut,I,200,11000)
    m <- rbind(metrics(r$boot)$M,metrics(r$boot_total)$M,fill=TRUE)
    if(cl$zero){ z <- r$boot[el=="C005"]; g <- r$gauss[el=="C005"]; m[el=="C005",`:=`(false_detect=mean(z$lo95>0),false_detect_gauss_onesided=mean(g$lo95_1s>0),mean_est=mean(z$est))] }
    m[,`:=`(duty=cl$duty,truth_case=if(cl$zero) "C005 = 0" else "LOW",plume=R$pn,timing=R$tn,no_detection=if(R$z) "kept inactive" else "constant (v1)",gauss_cov95=metrics(rbind(r$gauss,r$total,fill=TRUE))$M[match(m$el,el)]$cov95)]
    out[[lab]] <- m; fwrite(rbindlist(out,fill=TRUE),file.path(OUT,"P05_timing_cases_v2.csv")); cat(lab,"done",format(Sys.time()-t0),"\n") }
  S <- rbindlist(out,fill=TRUE); O <- fread("results/N/N11_timing_cases.csv")
  X <- merge(O[,.(duty,truth_case,plume,timing,el,rel_bias_old=rel_bias,rmse_old=rmse,cov95_old=cov95,false_detect_old=if("false_detect"%in%names(O)) false_detect else NA_real_)],
    S[no_detection=="constant (v1)",.(duty,truth_case,plume,timing,el,rel_bias_new=rel_bias,rmse_new=rmse,cov95_new=cov95,false_detect_new=false_detect)],by=c("duty","truth_case","plume","timing","el"),all=TRUE)
  X <- merge(X,S[no_detection=="kept inactive",.(duty,truth_case,plume,timing,el,rel_bias_inactive=rel_bias,rmse_inactive=rmse,cov95_inactive=cov95,false_detect_inactive=false_detect)],by=c("duty","truth_case","plume","timing","el"),all.x=TRUE)
  fwrite(X,file.path(OUT,"P05_timing_old_vs_new.csv")) }
if(part=="invest"){
  src <- readLines("scripts/N12b_investments_timing.R")[1:39]
  src[2] <- 'options(M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); source("scripts/N_interval.R")'
  src[13] <- sub('readLines("scripts/M07_viirs_sampling.R")[9:18]','readLines(file.path(tempdir(),"m07.R"))',src[13],fixed=TRUE); stopifnot(grepl("m07.R",src[13]))
  i <- grep("^norm1 <- ",src); stopifnot(length(i)==1); src[i] <- 'norm1 <- function(w){ if(sum(w[!bad_h])==0) return(rep(1,nh)); w/mean(w[!bad_h]) }'
  src <- c(src,"}"); eval(parse(text=src))
  Uall <- upd(REF,wd_sd=5,ws_sd=0,h_rng=0.10)
  cfgs <- list(baseline=list(U=REF,ex=NULL,t="none"), `met tower (5 deg, 10%)`=list(U=Umet,ex=NULL,t="none"),
    `vertically resolved wind (10 deg, height 10%, speed known)`=list(U=Uvert,ex=NULL,t="none"),
    `+1 monitor between source groups`=list(U=REF,ex=BETW,t="none"), `+6 perimeter monitors (1.5 km ring)`=list(U=REF,ex=PERI,t="none"),
    `met tower + between monitor`=list(U=Umet,ex=BETW,t="none"), `met tower + perimeter`=list(U=Umet,ex=PERI,t="none"),
    `satellite flare timing (assimilated)`=list(U=REF,ex=NULL,t="assim"), `satellite flare timing (perfect hourly, upper bound)`=list(U=REF,ex=NULL,t="hourly"),
    `met tower + timing (assimilated)`=list(U=Umet,ex=NULL,t="assim"), `met tower + timing (perfect hourly, upper bound)`=list(U=Umet,ex=NULL,t="hourly"),
    `met tower + timing + 7 added monitors, no plume-height wind (assimilated timing)`=list(U=Umet,ex=rbind(BETW,PERI),t="assim",old="all (assimilated timing)"),
    `met tower + timing + 7 added monitors, no plume-height wind (perfect hourly, upper bound)`=list(U=Umet,ex=rbind(BETW,PERI),t="hourly",old="all (perfect hourly timing, upper bound)"),
    `everything incl. plume-height wind (assimilated timing)`=list(U=Uall,ex=rbind(BETW,PERI),t="assim"),
    `everything incl. plume-height wind (perfect hourly, upper bound)`=list(U=Uall,ex=rbind(BETW,PERI),t="hourly"))
  out <- list()
  for(n in names(cfgs)){ c <- cfgs[[n]]; rec <- if(is.null(c$ex)) REC else rbind(REC,c$ex)
    G <- gb(c$U,rec); TVc <- ens_var(trans_ens(c$U,20,seed=313,rec=rec),E1)
    I <- upd(INV0,tau=TAU,Lkm=LKM,G=G,trvar=TVc,extra_rec=c$ex,skill=FALSE); if(c$t=="assim") I <- upd(I,wfun=assim(P)); if(c$t=="hourly") I$mode <- "hourly"
    ic <- interval_cfg(I,c$U,rec); r <- run_config(n,c$U,ic$I,200,16000); tb <- pick_tables(r,ic$kind)
    j <- tb$unit[,.(all5=all(truth>=lo95&truth<=hi95)),by=rep][,mean(all5)]; jg <- r$gauss[,.(all5=all(truth>=lo95&truth<=hi95)),by=rep][,mean(all5)]
    m <- rbind(metrics(tb$unit)$M,metrics(tb$agg)$M,fill=TRUE); g <- metrics(rbind(r$gauss,r$total,fill=TRUE))$M
    m[,`:=`(config=n,old_name=if(is.null(c$old)) n else c$old,interval=ic$method,joint_cov95_all5=j,gauss_cov95=g$cov95[match(m$el,g$el)],gauss_joint_cov95_all5=jg)]; out[[n]] <- m
    rm(G,TVc,r,tb); invisible(gc()); fwrite(rbindlist(out,fill=TRUE),file.path(OUT,"P05_investments_v2.csv")); cat(n,"done",format(Sys.time()),"\n") }
  S <- rbindlist(out,fill=TRUE); O <- fread("results/N/N12_investments_full.csv")
  if(!"baseline"%in%O$config) O <- rbind(O,fread("results/N/N12_investments_timing.csv")[config=="baseline"],fill=TRUE)
  X <- merge(O[,.(old_name=config,el,rel_bias_old=rel_bias,rmse_old=rmse,cov95_old=cov95,joint_old=joint_cov95_all5)],S[,.(config,old_name,el,rel_bias_new=rel_bias,rmse_new=rmse,cov95_new=cov95,joint_new=joint_cov95_all5,gauss_cov95,gauss_joint_cov95_all5)],by=c("old_name","el"),all=TRUE)
  fwrite(X,file.path(OUT,"P05_investments_old_vs_new.csv")) }
cat("P05",part,"finished\n")
