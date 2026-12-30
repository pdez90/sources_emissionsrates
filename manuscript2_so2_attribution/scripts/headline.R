# Refinery total, flares and stacks: four inversions at the reference truth, and SRU3 left out of the state. Arg: trim (default) | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim"); source("scripts/setup.R"); SEED <- 24000
SET <- std_setups(); S <- list(); FS <- list(); dir.create("results/headline/reps",FALSE,TRUE)
for(k in names(SET)){ r <- run_config(k,REF,SET[[k]],200,SEED); S[[k]] <- both(r,k); FS[[k]] <- flare_stack(r,k)
  if(k%in%c("sharp","wind_averaged")) saveRDS(list(gauss=r$gauss,total=r$total),sprintf("results/headline/reps/%s_%s.rds",k,RULE)); cat(k,"done\n") }
for(k in c("sharp","wind_averaged")){ n <- paste0(k,", SRU3 omitted"); r <- run_config(n,REF,upd(SET[[k]],group="D"),200,SEED); S[[n]] <- both(r,n); cat(n,"done\n") }
S <- rbindlist(S,fill=TRUE)[,error_rule:=RULE]; FS <- rbindlist(FS)[,error_rule:=RULE]
put(S,"headline",sprintf("setups_%s.csv",RULE)); put(FS,"headline",sprintf("flare_stack_%s.csv",RULE)); print(S[el%in%c("TOTAL","FLARES","STACKS"),.(case,el,truth=round(truth,1),bias=round(bias,1),rel_bias=round(rel_bias,3),rmse=round(rmse,1))]); print(FS)
