# P09: N04c structural ensemble (12 members: assumed wind error 10/20/30 deg x two wind fields x dispersion 0.7/1.4) rerun with the
# corrected engine (trimmed SD, 2.286 ug/m3 per ppb, NEI positions). Cached member Jacobians (data/N/N04c_members.rds, NEI positions,
# written by v1 code at 2.62) are rescaled: footprints x KPPB, transport variances x KPPB^2. Same seeds as N04c (14000 + r).
# Usage: N4_NREP=<n> Rscript scripts/P09_structural_ensemble.R   -> results/P/P09/
options(M.nei2023pos=TRUE, P.sigma="trim", P.ugppb=2.286)
src <- readLines("scripts/N04_honest_intervals.R")
src[2] <- 'source("scripts/M_engine_v2.R"); part <- "c"; NR <- as.integer(Sys.getenv("N4_NREP","1000"))'
src <- sub("MB <- readRDS(CACHE);","MB <- readRDS(CACHE); for(j in seq_along(MB$L)){ MB$L[[j]]$G <- MB$L[[j]]$G*KPPB; MB$L[[j]]$T <- MB$L[[j]]$T*KPPB^2 };",src,fixed=TRUE)
src <- sub('saveRDS(D,"results/N/N04c_structural.rds")','dir.create("results/P/P09",FALSE,TRUE); saveRDS(D,sprintf("results/P/P09/P09_structural_reps_%d.rds",NR))',src,fixed=TRUE)
src <- sub('fwrite(O,"results/N/N04c_coverage.csv")','O[,`:=`(sigma_rule="trim",ug_per_ppb=2.286,n_rep=NR)]; fwrite(O,sprintf("results/P/P09/P09_structural_coverage_%d.csv",NR))',src,fixed=TRUE)
stopifnot(sum(grepl("KPPB",src))==1, sum(grepl("results/P/P09",src))==2)
t0 <- Sys.time(); eval(parse(text=src[1:grep("^if\\(part==\"choose\"",src)-1])); cat("P09 finished,",format(Sys.time()-t0),"\n")
