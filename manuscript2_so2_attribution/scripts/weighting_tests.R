# Why do seven added monitors not help the refinery total? Tests of over-weighting; paired random streams, seed 19000. Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim",so2.paired=TRUE); source("scripts/setup.R"); source("scripts/investment_configs.R")
A <- invest_I(Umet,SEVEN,"assim"); rec <- rbind(REC,SEVEN)
cfgs <- list(existing=list(U=REF,I=invest_I(REF,NULL,"none")),all=list(U=Umet,I=A),`added-monitor error x2`=list(U=Umet,I=upd(A,extra_sig_k=2)),`correlated transport error`=list(U=Umet,I=upd(A,trvar=NULL,anom=anomalies(Umet,rec))),
  `chi-square inflation`=list(U=Umet,I=upd(A,vif=TRUE)),`independent transport error at added monitors`=list(U=upd(Umet,indep_extra=TRUE),I=A))
O <- rbindlist(lapply(names(cfgs),\(n){ r <- run_config(n,cfgs[[n]]$U,cfgs[[n]]$I,200,19000); b <- r$boot_total[el=="TOTAL"]; e <- r$total[el=="TOTAL",est-truth]; cat(n,"done\n")
  data.table(config=n,total_rmse=sqrt(mean(e^2)),total_bias=mean(e),cov95_total=mean(b$truth>=b$lo95&b$truth<=b$hi95),width95_total=mean(b$hi95-b$lo95)) }))
O[,back_fraction:=(total_rmse[config=="all"]-total_rmse)/(total_rmse[config=="all"]-total_rmse[config=="existing"])]; put(O[,error_rule:=RULE],"investments",sprintf("weighting_tests_%s.csv",RULE)); print(O)
