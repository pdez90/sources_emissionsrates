# Sharp-plume inversion against true wind-direction errors of 0 to 45 degrees. Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim"); source("scripts/setup.R"); I <- upd(INV0,tau=TAU,Lkm=LKM,trvar=tvar(upd(REF,wd_sd=0)))
S <- rbindlist(lapply(c(0,5,10,20,30,45),\(w){ r <- run_config(sprintf("true wind-direction error %g deg",w),upd(REF,wd_sd=w),I,200,24000); cat(w,"done\n"); both(r,sprintf("true wind-direction error %g deg",w))[,wd:=w] }),fill=TRUE)
put(S[,error_rule:=RULE],"sensitivity",sprintf("wind_error_grid_%s.csv",RULE))
