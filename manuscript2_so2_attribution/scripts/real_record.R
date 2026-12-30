# Inversion of the real record (1 April 2025 to 31 October 2026) under assumed wind errors of 0 to 45 degrees, with held-out (even-day) skill. Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim"); source("scripts/setup.R")
y <- prel(Y0,mask0); odd <- matrix(rep(dayi%%2==1,NM),nh,NM); kk <- !odd&mask0; trn <- mask0&odd; yh <- prel(Y0,mask0,trn); psd <- grp_psd(GROUPS$E); gn <- grp_nom(GROUPS$E)
O <- rbindlist(lapply(c(0,5,10,20,30,45),\(s){ U <- upd(REF,wd_sd=s); G <- if(s==0) G0 else if(s==20) readRDS(GBAR20) else gbar(U); sig <- sqrt(matrix(rep(SIGM,each=nh),nh,NM)^2+tvar(U))
  Xh <- columns(G,wl1,mask0,trn); pr <- matrix(Xh%*%invert(Xh,yh,psd,sig,TAU,LKM,use=odd)$m,nh,NM); est <- invert(columns(G,wl1,mask0),y,psd,sig,TAU,LKM)$m*gn
  data.table(assumed_deg=s,r_even_days=cor(pr[kk],yh[kk]),rmse_even=sqrt(mean((pr[kk]-yh[kk])^2)),total_est=sum(est),t(setNames(est,paste0(SRC$src,"_est")))) }))
put(O[,error_rule:=RULE],"real_record",sprintf("by_assumed_wind_error_%s.csv",RULE)); print(O)
