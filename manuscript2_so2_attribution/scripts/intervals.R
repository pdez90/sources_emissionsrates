# Interval coverage (1000 replicates), non-negativity and false detection of a zero flare, and the perfect-transport check. Arg: coverage | nonneg | perfect.
part <- commandArgs(TRUE)[1]; source("scripts/setup.R")
if(part=="nonneg"){ I1 <- upd(INV0,nonneg=TRUE)
  R <- list(run_config("reference",REF,I1,200,1100),run_config("GBR true zero",upd(REF,zero="GBR"),I1,200,1200),run_config("C005 true zero",upd(REF,zero="C005"),I1,200,1300))
  put(rbindlist(lapply(R,\(r) rbind(summ(r,"gauss"),summ(r,"nonneg"),fill=TRUE)),fill=TRUE),"intervals","nonnegativity.csv") }
if(part=="coverage"){ I <- std_setups()$wind_averaged; I$skill <- FALSE; r <- run_config("1-day blocks",REF,BOOT(I),1000,14000)
  O <- rbind(metrics(rbind(r$boot,r$boot_total))[,method:="1-day block bootstrap"],metrics(rbind(r$gauss,r$total))[,method:="Gaussian posterior"],fill=TRUE); rm(r); gc()
  I$anom <- anomalies(REF); I["trvar"] <- list(NULL); r <- run_config("low-rank",REF,I,1000,14000)
  O <- rbind(O,metrics(rbind(r$gauss,r$total))[,method:="low-rank transport covariance (20 members)"],fill=TRUE); put(O,"intervals","coverage.csv"); print(O[,.(method,el,cov95=round(cov95,3),width95=round(width95,1))]) }
if(part=="perfect"){ U <- upd(REF,wd_sd=0,ws_sd=0,p_stab=0,h_rng=0,heat=1,rel_ens=FALSE); I <- upd(INV0,skill=FALSE)   # no transport error at all
  V <- list(`white noise, exact flare timing, uncorrelated errors`=list(upd(U,bg="white"),upd(I,mode="exact")),`persistent background, exact flare timing, correlated errors`=list(U,upd(I,mode="exact",tau=TAU,Lkm=LKM)),
    `persistent background, flare timing unknown, correlated errors`=list(U,upd(I,tau=TAU,Lkm=LKM)))
  O <- rbindlist(lapply(names(V),\(n){ r <- run_config(n,V[[n]][[1]],BOOT(V[[n]][[2]]),200,2000)
    rbind(metrics(rbind(r$gauss,r$total))[,interval:="Gaussian posterior"],metrics(rbind(r$boot,r$boot_total))[,interval:="1-day block bootstrap"],fill=TRUE) }),fill=TRUE); put(O,"intervals","perfect_transport.csv") }
cat("intervals",part,"finished\n")
