# M_engine_v2.R (2026-12-28): corrected engine for the P series (rules results/P/P02/P02_rules_frozen.txt).
# Sources the unchanged v1 engine (M_run.R -> M_engine.R) and replaces only the defective pieces. Each fix can be switched for paired comparisons:
#   options(P.sigma = "trim" | "mad1" | "double")   measurement-error SD per monitor (v1 = "double")
#   options(P.ugppb = 2.286 | 2.62)                  ug/m3 per ppb used to turn modelled g/m3 into ppb (v1 = 2.62)
#   options(P.bootfix = TRUE | FALSE)                residual block bootstrap keeps missingness (v1 = FALSE)
#   options(P.tmvnfix = TRUE | FALSE)                exact truncated-normal tail sampling (v1 = FALSE)
source("scripts/M_run.R")
V2 <- list(sigma=getOption("P.sigma","trim"),ugppb=getOption("P.ugppb",2.286),bootfix=getOption("P.bootfix",TRUE),tmvnfix=getOption("P.tmvnfix",TRUE))

# ---- 1. measurement-error SD (one definition for all nine monitors unless "double"/"mad1" asked for)
trimsd <- function(v){ q <- quantile(v,c(.01,.99),na.rm=TRUE); sd(v[v>=q[1]&v<=q[2]],na.rm=TRUE) }
SIGM_v1 <- SIGM
SIGM <- switch(V2$sigma, double=SIGM_v1,
  mad1=apply(P0,2,\(v){ s <- mad(v,na.rm=TRUE); if(s<0.05) s <- trimsd(v); s }),   # mad() already includes 1.4826
  trim=apply(P0,2,trimsd), stop("unknown P.sigma"))

# ---- 2. ppb conversion: v1 footprints use 2.62 ug/m3 per ppb (25 C, 101.3 kPa). Rescale every footprint.
KPPB <- 2.62/V2$ugppb
fp_v1 <- fp; fp <- function(...) fp_v1(...)*KPPB
G0 <- G0*KPPB
ldG <- function(path) readRDS(path)*KPPB                      # cached Jacobians written by v1 code (ppb per g/s at 2.62)
ldJ <- function(path){ J <- readRDS(path); for(k in names(J)) J[[k]] <- J[[k]]*(if(startsWith(k,"T_")) KPPB^2 else KPPB); J }   # N10/N18 caches: G_* footprints, T_* variances

# ---- 3. exact truncated-normal Gibbs sampler (upper-tail inverse CDF on the log scale)
rtn0 <- function(mu,s){ lp <- pnorm(0,mu,s,lower.tail=FALSE,log.p=TRUE)        # log P(X > 0)
  x <- qnorm(log(runif(1))+lp,mu,s,lower.tail=FALSE,log.p=TRUE); max(x,.Machine$double.xmin) }
if(V2$tmvnfix) tmvn_gibbs <- function(m,A,n,burn=200){ p <- length(m); x <- pmax(m,0.01); out <- matrix(NA,n,p)
  for(it in seq_len(n+burn)){ for(j in seq_len(p)){ mu <- m[j]-sum(A[j,-j]*(x[-j]-m[-j]))/A[j,j]; x[j] <- rtn0(mu,1/sqrt(A[j,j])) }
    if(it>burn) out[it-burn,] <- x }
  out }

# ---- 4. inversion with a bootstrap that keeps missingness (P02 F3, addenda 1-2). Block "pairs" bootstrap on the whitened regression:
#         the main fit is whitened exactly as in v1 (AR(1) tau, spatial L, observed hours only); each whitened row belongs to the day
#         block of its hour; day blocks are resampled with their rows (observations and design together), so a missing hour stays
#         missing, nothing is set to 0, and each bootstrap fit is solved with the same priors.
invert_v1 <- invert
if(V2$bootfix) invert <- function(X,y,psd,sigM,tau=0,Lkm=0,use=NULL,nonneg=FALSE,D=DKM,boot=0,pm=NULL,bblock=1){ if(is.null(pm)) pm <- rep(1,ncol(X))
  if(boot==0) return(invert_v1(X,y,psd,sigM,tau,Lkm,use,nonneg,D,boot=0,pm,bblock))
  nm <- ncol(y); p <- ncol(X); okr <- matrix(rep(!bad_h,nm),nh,nm)&!is.na(y); if(!is.null(use)) okr <- okr&use
  y2 <- y; y2[!okr] <- NA; wz <- function(Z){ Z[!okr] <- NA; whiten(Z,sigM,tau,Lkm,D) }
  yw <- as.vector(wz(y2)); Xw <- sapply(seq_len(p),\(k) as.vector(wz(matrix(X[,k],nh,nm)))); keep <- !is.na(yw)&complete.cases(Xw)
  hr <- ((which(keep)-1L)%%nh)+1L; Xw <- Xw[keep,,drop=FALSE]; yw <- yw[keep]; A <- crossprod(Xw)+diag(1/psd^2,p); b <- crossprod(Xw,yw)+pm/psd^2
  P <- solve(A); m <- as.vector(P%*%b); out <- list(m=m,P=P,A=A,Fi=crossprod(Xw),psd=psd)
  if(nonneg){ out$map <- solve.QP(A,as.vector(b),diag(p),rep(0,p))$solution; out$draws <- tmvn_gibbs(m,A,2000) }
  blk <- (dayi-1L)%/%bblock; ub <- sort(unique(blk)); rb <- match(blk[hr],ub); nb <- length(ub)
  out$boot <- replicate(boot,{ cnt <- tabulate(sample.int(nb,nb,TRUE),nb); w <- cnt[rb]
    as.vector(solve(crossprod(Xw,Xw*w)+diag(1/psd^2,p),crossprod(Xw,yw*w)+pm/psd^2)) })
  if(p==1) out$boot <- matrix(out$boot,nrow=1)
  out }

# ---- 5. intervals and detection: constrained draws also give P(emission > 1 t/yr)
ints_v1 <- ints
ints <- function(m,sd,el,truth,draws=NULL,boot=NULL){ o <- ints_v1(m,sd,el,truth,draws,boot)
  if(!is.null(draws)) o[,p_gt1:=colMeans(draws>1)] else if(is.null(boot)) o[,lo95_1s:=m-qnorm(.95)*sd]; o }
metrics_v1 <- metrics
metrics <- function(D,by="case"){ r <- metrics_v1(D,by)
  if("lo95_1s"%in%names(D)) r$M <- merge(r$M,D[,.(false_det_onesided=if(all(truth==0)) mean(lo95_1s>0) else NA_real_),by=c(by,"el")],by=c(by,"el"))
  if("p_gt1"%in%names(D)) r$M <- merge(r$M,D[,.(false_det_pgt1=if(all(truth==0)) mean(p_gt1>=0.95) else NA_real_),by=c(by,"el")],by=c(by,"el"))
  r }

# ---- 6. run_config fails loudly: crashed or failed replicates are rerun once serially, then the run stops if any are still missing
run_config_v1 <- run_config
run_config <- function(case,U,I,nrep=200,seed=1000){
  L <- mclapply(seq_len(nrep),one_rep,U=U,I=I,seed=seed,mc.cores=NCORE)
  bad <- which(sapply(L,\(x) is.null(x)||inherits(x,"try-error")))
  if(length(bad)){ message(case,": ",length(bad)," replicate(s) crashed or failed; rerunning serially"); for(r in bad) L[[r]] <- try(one_rep(r,U,I,seed),silent=TRUE)
    bad <- which(sapply(L,\(x) is.null(x)||inherits(x,"try-error"))); if(length(bad)) stop(case,": ",length(bad)," replicate(s) still failing: ",L[[bad[1]]]) }
  pick <- function(k) { x <- rbindlist(lapply(L,`[[`,k)); if(nrow(x)) x[,case:=case]; x }
  list(gauss=pick("gauss"),total=pick("total"),nonneg=if(I$nonneg) pick("nonneg") else NULL,boot=if(I$boot>0) pick("boot") else NULL,boot_total=if(I$boot>0) pick("boot_total") else NULL,
    cor=pick("cor"),dofs=pick("dofs"),skill=if(I$skill) pick("skill") else NULL,n_reps=nrep) }
cat(sprintf("M_engine_v2: sigma=%s, ug/m3 per ppb=%.3f (footprints x%.4f), bootfix=%s, tmvnfix=%s\n",V2$sigma,V2$ugppb,KPPB,V2$bootfix,V2$tmvnfix))
