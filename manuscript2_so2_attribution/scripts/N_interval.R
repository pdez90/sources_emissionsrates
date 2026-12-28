# Helper: turn the N4-chosen interval method into inversion settings (method name from results/N/N04_chosen_method.txt)
interval_cfg <- function(I,U,rec=REC){ m <- readLines("results/N/N04_chosen_method.txt")[1]
  if(grepl("^\\(a\\)",m)){ b <- as.integer(sub(".*bootstrap ([0-9]+) d.*","\\1",m)); return(list(I=upd(I,boot=100,bblock=b),kind="boot",method=m)) }
  if(grepl("^\\(b\\)",m)){ E <- trans_ens(U,20,seed=313,rec=rec); A <- simplify2array(lapply(E,\(G) Reduce(`+`,lapply(seq_len(NS),\(i) G[,,i]*E1[,i]))))
    A <- sweep(A,c(1,2),apply(A,c(1,2),mean)); rm(E); gc(); return(list(I=upd(I,trvar=NULL,anom=A),kind="gauss",method=m)) }
  if(grepl("^Gaussian",m)) return(list(I=I,kind="gauss",method=m))
  stop("structural-ensemble method chosen: needs the N4(c) member set; handled separately") }
pick_tables <- function(r,kind){ if(kind=="boot") list(unit=r$boot,agg=r$boot_total) else list(unit=r$gauss,agg=r$total) }
