# Intervals from a structural ensemble: 12 inversions (assumed wind error 10/20/30 deg x Welby or La Casa wind x dispersion x0.7/1.4), combined as an
# equal-weight mixture and by the member with the best held-out skill. 1000 replicates (SO2_NREP to change).
source("scripts/setup.R"); NR <- as.integer(Sys.getenv("SO2_NREP","1000")); MB <- readRDS("data/cache/ensemble_members.rds"); nmem <- nrow(MB$mem); grp <- GROUPS$E; gn <- grp_nom(grp); psd <- grp_psd(grp)
agv <- list(TOTAL=rep(1,NS),FLARES=c(1,1,1,0,0),STACKS=c(0,0,0,1,1))
rep_c <- function(r){ set.seed(14000+r); tr <- make_truth(REF); yraw <- background(REF,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM); y <- prel(yraw,mask)
  odd <- matrix(rep(dayi%%2==1,NM),nh,NM); k <- !odd&mask&!is.na(y); trn <- mask&odd; yh <- prel(yraw,mask,trn)
  fits <- lapply(seq_len(nmem),\(j){ X <- columns(MB$L[[j]]$G,wl1,mask); sig <- sqrt(matrix(rep(SIGM,each=nh),nh,NM)^2+MB$L[[j]]$T); iv <- invert(X,y,psd,sig,TAU,LKM)
    Xh <- columns(MB$L[[j]]$G,wl1,mask,trn); ivo <- invert(Xh,yh,psd,sig,TAU,LKM,use=odd); pr <- matrix(Xh%*%ivo$m,nh,NM); list(m=iv$m*gn,S=diag(gn)%*%iv$P%*%diag(gn),skill=cor(pr[k],yh[k])) })
  dr <- do.call(rbind,lapply(fits,\(f) MASS::mvrnorm(400,f$m,f$S))); truth <- tr$tm[SRC$src]; best <- which.max(sapply(fits,`[[`,"skill"))
  mk <- function(draws,lab){ u <- ints(NULL,NULL,SRC$src,truth,draws=draws); a <- rbindlist(lapply(names(agv),\(n) ints(NULL,NULL,n,sum(truth*agv[[n]]),draws=matrix(draws%*%agv[[n]],ncol=1)))); cbind(rbind(u,a),rep=r,case=lab) }
  rbind(mk(dr,"equal-weight mixture"),mk(MASS::mvrnorm(4000,fits[[best]]$m,fits[[best]]$S),"best-skill member")) }
D <- rbindlist(run_reps(NR,rep_c)); O <- metrics(D); setnames(O,"case","method"); put(O[,n_rep:=NR],"intervals","structural_ensemble.csv"); saveRDS(D,"results/intervals/structural_ensemble_reps.rds")
print(O[,.(method,el,cov50=round(cov50,2),cov80=round(cov80,2),cov95=round(cov95,2),width95=round(width95,1))])
