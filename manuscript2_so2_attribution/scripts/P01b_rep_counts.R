# P01b: count replicates in the replicate files that this folder's scripts write (finding G). Writes results/P/P01/P01_G_replicate_counts.csv
# Only the files listed here are read, so other files on disk cannot change the result. Run it after P04, P08 and P09.
library(data.table)
SRC_ <- rbind(
  data.table(file=sprintf("results/P/P04/P04_N10_sim_replicates_%s.csv",c("old","nei")),script="P04_diagnostics.R n10sim",by=""),
  data.table(file=sprintf("results/P/P04/P04_N18_replicates_%s.csv",c("sim_old","sim_nei","simG_nei")),script="P04_diagnostics.R n18sim",by="family"),
  data.table(file=sprintf("results/P/P08/P08_rep_errors_seed16000_%s.csv",c("trim","mad1")),script="P08_paper_reruns.R n19",by="config"),
  data.table(file=sprintf("results/P/P08/reps/%s_%s.rds",rep(c("S1","W"),2),rep(c("trim","mad1"),each=2)),script="P08_paper_reruns.R setups",by="case"),
  data.table(file="results/P/P09/P09_structural_reps_1000.rds",script="P09_structural_ensemble.R",by="case"))
miss <- SRC_[!file.exists(file)]; if(nrow(miss)) stop("replicate file(s) not there yet; first run: ",paste(unique(miss$script),collapse="; "))
cnt <- function(x,by){ x <- as.data.table(x); if(by=="") data.table(case=NA_character_,reps=uniqueN(x$rep)) else x[,.(reps=uniqueN(rep)),by=c(case=by)] }
O <- rbindlist(lapply(seq_len(nrow(SRC_)),\(i){ f <- SRC_$file[i]; x <- if(grepl("rds$",f)) readRDS(f) else fread(f); L <- if(is.data.frame(x)) list(x) else x
  cbind(file=f,script=SRC_$script[i],rbindlist(lapply(L,cnt,by=SRC_$by[i]))[,.(min_reps=min(reps),max_reps=max(reps),n_tables=.N),by=case]) }))
fwrite(O,"results/P/P01/P01_G_replicate_counts.csv"); print(O[,.(file=basename(file),case=substr(case,1,60),min_reps,max_reps)],nrows=100)
