# M2: information content. Also estimates empirical residual correlation scales (used as the reference R in M2-M6)
source("scripts/M_run.R"); set.seed(202)
mask0 <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM); E0 <- prel(Y0,mask0)
# temporal scale: ACF of pre-processed real series, fitted exp(-lag/tau) over lags 1-24
acfs <- sapply(seq_len(NM),\(j) acf(E0[,j],lag.max=48,na.action=na.pass,plot=FALSE)$acf[-1]); lagv <- 1:48
tau <- apply(acfs,2,\(a) { k <- which(a>0.05&lagv<=24); if(length(k)<2) return(NA); -1/coef(lm(log(a[k])~0+lagv[k])) }); names(tau) <- R0$site
# spatial: lag-0 correlation between monitor pairs vs distance
cm <- cor(E0,use="pairwise.complete.obs"); pr <- which(upper.tri(cm),arr.ind=TRUE); sp <- data.table(d=DKM[pr],r=cm[pr],a=R0$site[pr[,1]],b=R0$site[pr[,2]])
Lfit <- tryCatch(coef(nls(r~exp(-d/L),sp[r>0],start=list(L=1)))[["L"]],error=\(e) NA)
TAU <- median(tau,na.rm=TRUE); LKM <- Lfit
cat("Empirical residual correlation: lag-1 ACF by monitor",paste(R0$site,round(acfs[1,],2),collapse="; "),"\n tau (h) by monitor",paste(round(tau,1),collapse=" "),"; median",round(TAU,1),"h\n")
cat(" spatial: pair correlations",paste(sprintf("%s-%s %.0fkm r=%.2f",sp$a,sp$b,sp$d,sp$r)[order(sp$d)][1:12],collapse="; "),"...\n fitted L",round(LKM,2),"km\n")
fwrite(data.table(tau_h=TAU,L_km=LKM,tau_by_site=paste(round(tau,1),collapse=" ")),"results/M/M3_corr_scales.csv"); fwrite(sp,"results/M/M3_spatial_pairs.csv")
# one timing realisation
tr <- make_truth(REF); E <- list(); wl <- list()
for(md in c("none","sat","hourly")){ w <- lapply(SRC$src[SRC$flare],\(s) weights(tr$ev[[s]],md)); names(w) <- SRC$src[SRC$flare]; wl[[md]] <- w }
ens <- trans_ens(REF,20)
psd <- PRIOR_SD/NOM; Sa <- diag(psd^2)
info <- function(md,Rk){ X <- columns(G0,wl[[md]],mask0); sig <- matrix(rep(SIGM,each=nh),nh,NM); tau <- 0; L <- 0
  if(Rk!="diag_meas"){ v <- ens_var(ens,nominal_e(wl[[md]])); sig <- sqrt(sig^2+v) }
  if(Rk=="corr_meas_transport"){ tau <- TAU; L <- LKM }
  y <- prel(Y0,mask0); okr <- mask0
  wz <- function(Z){ Z[!okr] <- NA; whiten(Z,sig,tau,L) }; Xw <- sapply(seq_len(NS),\(k) as.vector(wz(matrix(X[,k],nh,NM)))); Xw <- Xw[complete.cases(Xw),]
  Fi <- crossprod(Xw); Hh <- Xw%*%diag(psd); ev <- eigen(crossprod(Hh),symmetric=TRUE); lam <- ev$values
  P <- solve(Fi+solve(Sa)); A <- diag(NS)-P%*%solve(Sa); colnames(A) <- rownames(A) <- SRC$src
  vec <- ev$vectors; rownames(vec) <- SRC$src
  list(tab=data.table(timing=md,R=Rk,DOFS=round(sum(lam/(1+lam)),2),t(setNames(round(diag(A),2),paste0("A_",SRC$src))),t(setNames(signif(lam,3),paste0("lam",1:NS))),
       post_sd_tyr=paste(round(sqrt(diag(P))*NOM,1),collapse=" ")),A=A,vec=vec,lam=lam) }
cfg <- CJ(md=c("none","sat","hourly"),Rk=c("diag_meas","diag_meas_transport","corr_meas_transport"),sorted=FALSE)
res <- lapply(seq_len(nrow(cfg)),\(k) info(cfg$md[k],cfg$Rk[k]))
T <- rbindlist(lapply(res,`[[`,"tab")); cat("\nInformation content (prior-whitened). DOFS = sum lam/(1+lam); A_ = diagonal of the averaging kernel; post_sd in t/yr (F1 GBR C005 H-25 SRU3):\n"); print(T)
fwrite(T,"results/M/M2_information.csv")
cat("\nLeading eigenvectors (prior-whitened state; sources as rows) and averaging kernels for the realistic R:\n")
for(k in which(cfg$Rk=="corr_meas_transport")){ cat("\n== timing",cfg$md[k],"; eigenvalues",paste(signif(res[[k]]$lam,3),collapse=" "),"\n"); print(round(res[[k]]$vec,2)); cat("Averaging kernel:\n"); print(round(res[[k]]$A,2)) }
saveRDS(list(cfg=cfg,res=res),"results/M/M2_information.rds")
