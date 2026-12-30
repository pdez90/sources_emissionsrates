# Sharp-plume inversion: other transport errors one at a time, and error correlations switched off (100 replicates). Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim"); source("scripts/setup.R"); SEED <- 24000
cases <- list(reference=REF); for(s in c(0,0.10,0.50)) cases[[sprintf("wind speed error %g%%",100*s)]] <- upd(REF,ws_sd=s)
for(h in c(0.10,0.50)) cases[[sprintf("plume height +/-%g%%",100*h)]] <- upd(REF,h_rng=h); for(q in c(1.5,2)) cases[[sprintf("flare heat x%g",q)]] <- upd(REF,heat=q)
S <- rbindlist(lapply(names(cases),\(n){ r <- run_config(n,cases[[n]],upd(INV0,tau=TAU,Lkm=LKM,trvar=tvar(upd(cases[[n]],wd_sd=0))),200,SEED); cat(n,"done\n"); both(r,n) }),fill=TRUE)
put(S[,error_rule:=RULE],"sensitivity",sprintf("transport_factors_%s.csv",RULE))
SET <- std_setups()[1:3]; S <- rbindlist(lapply(names(SET),\(k) both(run_config(k,REF,upd(SET[[k]],tau=0,Lkm=0),100,SEED),k)),fill=TRUE)
put(S[,error_rule:=RULE],"sensitivity",sprintf("no_error_correlation_%s.csv",RULE))
