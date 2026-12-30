# Count the replicates in every replicate file.
library(data.table); F_ <- list(c("diagnostics/development_reps.csv",""),c("diagnostics/validation_reps.csv","condition"),c("investments/rep_errors_trim.csv","config"),c("investments/rep_errors_mad.csv","config"),
  c("groupings/reps.csv","setup,grouping"),c("plant2_flare_height/reps.csv","setup,truth_h,assumed_h"),c("sru3_stack/reps.csv","setup,cell"),c("intervals/structural_ensemble_reps.rds","case"),
  c("headline/reps/sharp_trim.rds","case"),c("headline/reps/wind_averaged_trim.rds","case"),c("headline/reps/sharp_mad.rds","case"),c("headline/reps/wind_averaged_mad.rds","case"))
O <- rbindlist(lapply(F_,\(z){ f <- file.path("results",z[1]); x <- if(grepl("rds$",f)) readRDS(f) else fread(f); if(!is.data.frame(x)) x <- x$total; x <- as.data.table(x); b <- strsplit(z[2],",")[[1]]
  y <- if(length(b)) x[,.(reps=uniqueN(rep)),by=b] else x[,.(reps=uniqueN(rep))]; data.table(file=f,cells=nrow(y),min_reps=min(y$reps),max_reps=max(y$reps)) })); fwrite(O,"results/record_checks/replicate_counts.csv"); print(O)
