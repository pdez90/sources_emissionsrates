# P01: stage-1 read-only checks of the review findings (writes only results/P/P01/). Arg: basic | d5 | timing
part <- commandArgs(TRUE)[1]; OUT <- "results/P/P01"
if(part=="basic"){ options(M.nei2023pos=TRUE); source("scripts/M_run.R"); res <- list()
  # 11. period and wind counts
  Wr <- readRDS("data/L/L05_met.rds"); tz <- "America/Denver"
  cnt <- data.table(first_utc=format(min(W$t)),last_utc=format(max(W$t)),hours=nh,calendar_months_utc=uniqueN(format(W$t,"%Y-%m",tz="UTC")),
    welby_valid=sum(!is.na(Wr$wd_3001)&!is.na(Wr$ws_3001)),filled_from_other_sites=sum((is.na(Wr$wd_3001)|is.na(Wr$ws_3001))&!is.na(Wr$wd)&!is.na(Wr$ws)),invalid=sum(bad_h))
  fwrite(cnt,file.path(OUT,"P01_11_period_counts.csv")); print(cnt)
  # 5. H-25 missing CEMS hours by month (wind-valid hours)
  raw <- merge(W[,.(t)],ce[PVName=="H25_SO2_E"&AggName=="1 Hour Calc",.(t,v=Value*453.592/3600)],by="t",all.x=TRUE)$v
  mo <- format(W$t,"%Y-%m",tz=tz); k <- !bad_h
  H <- data.table(month=mo[k],miss=is.na(raw[k]))[,.(wind_valid_hours=.N,missing=sum(miss),share=round(mean(miss),3)),by=month]
  fwrite(H,file.path(OUT,"P01_05_h25_missing_by_month.csv")); print(H)
  cat(sprintf("H-25: wind-valid %d, missing %d; mean all (filled 0.8 g/s) %.3f t/yr; measured hours only %.3f t/yr\n",sum(k),sum(is.na(raw[k])),mean(EH[k])/tyr,mean(raw[k],na.rm=TRUE)/tyr))
  # 4. MAD double factor
  P0 <- pre(Y0); s2 <- apply(P0,2,\(v) 1.4826*mad(v,na.rm=TRUE)); s1 <- apply(P0,2,\(v) mad(v,na.rm=TRUE))
  M <- data.table(site=R0$site,SIGM_used=SIGM,double=s2,single=s1,ratio=s2/s1,fallback_used=s2<0.05); fwrite(M,file.path(OUT,"P01_04_mad.csv")); print(M)
  # 2. truncated-normal sampler
  set.seed(1); t1 <- tmvn_gibbs(-8,matrix(1),2000); t2 <- tmvn_gibbs(8,matrix(1),2000); t3 <- tmvn_gibbs(-3,matrix(1),2000)
  S <- data.table(mean_sd=c(-8,-3,8),share_exact_zero=c(mean(t1==0),mean(t3==0),mean(t2==0)),draw_mean=c(mean(t1),mean(t3),mean(t2)),
    exact_truncnorm_mean=sapply(c(-8,-3,8),\(m) m+dnorm(-m)/pnorm(m)),lo95_gt0=c(quantile(t1,.025)>0,quantile(t3,.025)>0,quantile(t2,.025)>0))
  fwrite(S,file.path(OUT,"P01_02_sampler.csv")); print(S)
  # 3. bootstrap regression test: one series (nm=1), known noise sd 1, partly observed (40% of days missing) vs fully observed
  set.seed(3); x <- rnorm(nh); bt <- function(miss){ y <- 2*x+rnorm(nh); if(miss) y[dayi%%5%in%c(1,3)] <- NA; Y <- matrix(y,nh,1)
     iv <- invert(matrix(x,nh,1),Y,psd=1e3,sigM=matrix(1,nh,1),boot=500,bblock=1); c(post_sd=sqrt(iv$P[1,1]),boot_sd=sd(as.vector(iv$boot)),n=sum(!is.na(y)&!bad_h)) }
  B <- rbind(data.table(series="partly observed (40% of days missing)",t(bt(TRUE))),data.table(series="fully observed",t(bt(FALSE))))[,ratio:=boot_sd/post_sd]
  fwrite(B,file.path(OUT,"P01_03_bootstrap.csv")); print(B) }
if(part=="d5"){ # 1. omission diagnostic on real data, both geometries, with and without the phantom SRU3 term
  for(g in c("old","nei")){ if(g=="nei") options(M.nei2023pos=TRUE)
    src <- readLines("scripts/N10_failure_diagnostics.R"); if(g=="nei") src <- sub('"data/N/N10_jacobians.rds"','"data/N/N18_jacobians_nei.rds"',src,fixed=TRUE)
    src[2] <- 'source("scripts/M_run.R"); part <- "none"'
    src <- sub('D5_omit_sru3=abs(sum(nos)-tot)/max(abs(tot),1),','D5_omit_sru3=abs(sum(nos)-tot)/max(abs(tot),1), D5_no_phantom=abs(sum(nos[-5])-tot)/max(abs(tot),1), SRU3_in_omit_fit=nos[5],',src,fixed=TRUE)
    stopifnot(any(grepl("D5_no_phantom",src))); eval(parse(text=src[1:34]))
    RW <- as.POSIXct(fread("results/N/N00_reserved_hours.csv")$t,tz="UTC"); resv <- W$t%in%unique(as.POSIXct(unlist(lapply(-3:3,\(k) as.numeric(RW)+k*3600)),origin="1970-01-01",tz="UTC"))
    mask0 <- !is.na(Y0)&matrix(rep(!bad_h&!resv,NM),nh,NM); y <- prel(Y0,mask0)
    out <- rbindlist(lapply(c(0,10,20,30),\(a) cbind(data.table(geometry=g,assumed_sd=a),diagnose(y,mask0,a,Y0))))
    fwrite(out,file.path(OUT,sprintf("P01_01_real_d5_%s.csv",g))); print(out[,.(geometry,assumed_sd,total=round(total,1),SRU3_in_omit_fit=round(SRU3_in_omit_fit,1),D5=round(D5_omit_sru3,3),D5_no_phantom=round(D5_no_phantom,3))]) } }
if(part=="timing"){ # 8. hourly zero-fill: share of emitted mass in zero-weight hours, and no-detection fallback, N11B seeds
  options(M.nei2023pos=TRUE); src <- readLines("scripts/N11B_timing_cases.R"); i <- grep("^TVs <- ens_var",src); eval(parse(text=src[1:(i-1)]))
  out <- rbindlist(lapply(names(DUTY),\(dn){ dc <- DUTY[[dn]]; Ut <- upd(Us,rate_mult=dc[1],dur_med=dc[2])
    rbindlist(mclapply(1:200,\(r){ set.seed(11000+r); tr <- make_truth(Ut); invisible(background(Ut,NM)); d <- obs_det(tr$ev)
      rbindlist(lapply(FL,\(f){ e <- tr$ev[[f]]$e; k <- as.numeric(if(f=="C005") d$C005 else d$FG); w <- numeric(nh); w[OH] <- k; nodet <- sum(k)==0
        data.table(duty=dn,rep=r,src=f,mass_share_w0=sum(e[!bad_h&w==0])/sum(e[!bad_h]),no_detection=nodet,active_share=mean(e[!bad_h]>0)) })) },mc.cores=NCORE)) }))
  S <- out[,.(mass_share_in_zero_weight_hours=round(mean(mass_share_w0,na.rm=TRUE),3),reps_with_no_detection=round(mean(no_detection),3),active_hour_share=round(mean(active_share),4)),by=.(duty,src)]
  fwrite(S,file.path(OUT,"P01_08_zero_fill_mass_share.csv")); print(S) }
