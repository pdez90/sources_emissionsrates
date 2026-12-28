# Step 4: cached transport Jacobians (large, regenerated rather than shipped). They are built with the ORIGINAL engine
# (scripts/M_run.R -> M_engine.R, footprints in ppb at 2.62 ug/m3 per ppb) exactly as in the paper; the corrected engine rescales
# them when it reads them (ldG/ldJ in M_engine_v2.R). Each part runs in its own R session because the source positions are fixed
# when the engine is sourced. Run from the release root:
#   Rscript scripts/prepare/prep_04_caches.R n10    # data/N/N10_jacobians.rds     (original positions; ~44 MB)
#   Rscript scripts/prepare/prep_04_caches.R n18    # data/N/N18_jacobians_nei.rds (NEI 2023 positions; ~44 MB)
#   Rscript scripts/prepare/prep_04_caches.R n04c   # data/N/N04c_members.rds     (NEI 2023 positions; ~47 MB)
#   Rscript scripts/prepare/prep_04_caches.R gbar   # data/N/Gbar_ref20_nei.rds   (shipped; rebuild only to check)
part <- commandArgs(TRUE)[1]; dir.create("data/N",FALSE,TRUE)
if(part%in%c("n18","n04c","gbar")) options(M.nei2023pos=TRUE)
if(part%in%c("n10","n18")){ src <- readLines("scripts/N10_failure_diagnostics.R"); i <- grep("^J <- readRDS\\(CACHE\\)",src); src <- src[1:(i-1)]
  if(part=="n18") src <- sub('"data/N/N10_jacobians.rds"','"data/N/N18_jacobians_nei.rds"',src,fixed=TRUE)
  eval(parse(text=src)) }
if(part=="n04c"){ src <- readLines("scripts/N04_honest_intervals.R"); i0 <- grep('^if\\(part=="c"\\)',src); i1 <- grep("saveRDS\\(list\\(mem=mem,L=L\\),CACHE\\) \\}",src)
  stopifnot(length(i0)==1,length(i1)==1); blk <- c(src[1:4],sub('^if\\(part=="c"\\)\\{ ','',src[i0]),src[(i0+1):i1]); eval(parse(text=blk)) }
if(part=="gbar"){ source("scripts/M_run.R"); GBF <- "data/N/Gbar_ref20_nei.rds"; e <- trans_ens(REF,50,seed=909); saveRDS(Reduce(`+`,e)/50,GBF) }   # as N08b_h25_diagnosis.R line 8
cat("cache",part,"done\n")
