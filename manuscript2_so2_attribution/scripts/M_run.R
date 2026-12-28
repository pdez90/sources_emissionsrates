# M_run.R: replicate driver for workstream M (uses M_engine.R)
source("scripts/M_engine.R")
INV0 <- list(group="E",nonneg=FALSE,tau=0,Lkm=0,trvar=NULL,psd_k=c(1,1),mode="none",boot=0,G=NULL,extra_rec=NULL,extra_use=NULL,skill=TRUE,flare_known=FALSE,psd_all=1,wfun=NULL,flare_psd=NULL,tx=NULL,bblock=1,anom=NULL,fix=NULL)
upd <- function(base,...){ a <- list(...); for(n in names(a)) base[n] <- list(a[[n]]); base }
# transport ensemble variance (nh x nm) at nominal emissions, for uncertainty U
trans_var <- function(U,nmem=20,seed=99,extra_rec=NULL){ set.seed(seed); U$bg <- "none"; U$flare_k <- 1; U$zero <- NULL
  ens <- mclapply(seq_len(nmem),\(k){ set.seed(seed*1000+k); tr <- make_truth(U,extra_rec); tr$Ytr },mc.cores=NCORE)
  A <- simplify2array(ens); apply(A,c(1,2),var) }
one_rep <- function(r,U,I,seed){ set.seed(seed+r)
  tr <- make_truth(U,I$extra_rec,I$tx$geom); nm <- NM+if(is.null(I$extra_rec)) 0 else nrow(I$extra_rec)
  yraw <- background(U,nm)+tr$Ytr; if(!is.null(I$extra_use)) yraw[!I$extra_use] <- NA
  mask <- !is.na(yraw)&matrix(rep(!bad_h,nm),nh,nm); y <- prel(yraw,mask)
  wts <- if(!is.null(I$wfun)) I$wfun(tr$ev) else lapply(SRC$src[SRC$flare],\(s) weights(tr$ev[[s]],I$mode)); av <- attr(wts,"wvar"); names(wts) <- SRC$src[SRC$flare]
  G <- if(is.null(I$G)) G0 else I$G
  X <- columns(G,wts,mask); grp <- GROUPS[[I$group]]; Xg <- agg(X,grp)
  psd <- grp_psd(grp)*ifelse(sapply(grp,\(g) any(g%in%c("F1","GBR","C005","H-25"))),I$psd_k[1],1)
  psd <- psd*I$psd_all
  if(!is.null(I$fix)) psd[sapply(grp,\(g) all(g%in%I$fix))] <- 1e-3   # N9: source(s) fixed at measured values
  if(I$flare_known) psd <- ifelse(sapply(grp,\(g) all(g%in%c("F1","GBR","C005"))),0.3,psd)
  if(!is.null(I$flare_psd)) psd <- ifelse(sapply(grp,\(g) all(g%in%c("F1","GBR","C005"))),I$flare_psd,psd)
  sm <- c(SIGM,rep(median(SIGM[4:9])*(if(is.null(I$extra_sig_k)) 1 else I$extra_sig_k),nm-NM)); sig <- matrix(rep(sm,each=nh),nh,nm); if(!is.null(I$trvar)) sig <- sqrt(sig^2+I$trvar)
  if(!is.null(av)) for(f in names(av)){ i <- match(f,SRC$src); sig <- sqrt(sig^2+(G[,1:nm,i]*NOM[[f]]*tyr)^2*av[[f]]) }   # N11: activity uncertainty of assimilated timing
  Dm <- if(nm>NM) as.matrix(dist(rbind(REC,I$extra_rec)))/1000 else DKM
  if(!is.null(I$anom)){ K <- dim(I$anom)[3]; p0 <- ncol(Xg)   # low-rank transport covariance via zero-mean nuisance states
    Xa <- sapply(seq_len(K),\(k) as.vector(prel(I$anom[,,k],mask)))
    iva <- invert(cbind(Xg,Xa),y,c(psd,rep(1/sqrt(K-1),K)),sig,I$tau,I$Lkm,D=Dm,boot=I$boot,pm=c(rep(1,p0),rep(0,K)),bblock=I$bblock)
    iv <- list(m=iva$m[1:p0],P=iva$P[1:p0,1:p0,drop=FALSE],boot=if(I$boot>0) iva$boot[1:p0,,drop=FALSE] else NULL)
  } else iv <- invert(Xg,y,psd,sig,I$tau,I$Lkm,nonneg=I$nonneg,boot=I$boot,D=Dm,bblock=I$bblock)
  if(isTRUE(I$vif)&&is.null(I$anom)){ ok <- mask&!is.na(y); rs <- (y-matrix(Xg%*%iv$m,nh,nm))/sig   # N19 H2c: reduced chi-square inflation
    chi <- sum(rs[ok]^2)/(sum(ok)-ncol(Xg)); sig <- sig*sqrt(chi); iv <- invert(Xg,y,psd,sig,I$tau,I$Lkm,nonneg=I$nonneg,boot=I$boot,D=Dm,bblock=I$bblock) }
  if(!is.null(I$tx)){ # sequential Gaussian update with mobile-transect data (background known, independent of monitors)
    Xt <- agg(I$tx$X(wts),grp); yt <- as.vector(t(tr$Ytx))+rnorm(length(Xt[,1]),0,I$tx$noise); vt <- I$tx$noise^2+I$tx$var
    Pi <- solve(iv$P); Pn <- solve(Pi+crossprod(Xt/sqrt(vt))); iv$m <- as.vector(Pn%*%(Pi%*%iv$m+crossprod(Xt/vt,yt))); iv$P <- Pn }
  gn <- grp_nom(grp); el <- sapply(grp,paste,collapse="+"); truth <- sapply(grp,\(g) sum(tr$tm[g]))
  sd <- sqrt(diag(iv$P))
  out <- list(gauss=cbind(ints(iv$m*gn,sd*gn,el,truth),rep=r))
  agv <- list(TOTAL=rep(1,length(gn))); if(I$group=="E"){ agv$FLARES <- c(1,1,1,0,0); agv$STACKS <- c(0,0,0,1,1) }
  out$total <- rbindlist(lapply(names(agv),\(a){ v <- agv[[a]]*gn; cbind(ints(sum(iv$m*v),sqrt(as.numeric(t(v)%*%iv$P%*%v)),a,sum(truth*agv[[a]])),rep=r) }))
  if(I$nonneg) out$nonneg <- cbind(ints(NULL,NULL,el,truth,draws=sweep(iv$draws,2,gn,"*")),rep=r)
  if(I$boot>0){ out$boot <- cbind(ints(iv$m*gn,NULL,el,truth,boot=iv$boot*gn),rep=r)
    out$boot_total <- rbindlist(lapply(names(agv),\(a){ v <- agv[[a]]*gn; cbind(ints(sum(iv$m*v),NULL,a,sum(truth*agv[[a]]),boot=matrix(colSums(iv$boot*v),nrow=1)),rep=r) })) }
  out$cor <- data.table(rep=r,pair=if(length(el)>1) apply(combn(el,2),2,paste,collapse="~") else character(0),r=if(length(el)>1) cov2cor(iv$P)[upper.tri(iv$P)] else numeric(0))
  out$dofs <- data.table(rep=r,el=el,dofs=diag(diag(length(el))-iv$P%*%diag(1/psd^2,length(el))))
  if(I$skill){ odd <- matrix(rep(dayi%%2==1,nm),nh,nm); trn <- ho_est(mask,odd); Xh <- agg(columns(G,wts,mask,trn),grp)   # background from training days only (P10)
    ivo <- invert(Xh,prel(yraw,mask,trn),psd,sig,I$tau,I$Lkm,use=odd,D=Dm); pt <- prel(tr$Ytr,mask,trn); pr <- matrix(Xh%*%ivo$m,nh,nm); k <- !odd&matrix(rep(!bad_h,nm),nh,nm)&!is.na(y)
    out$skill <- data.table(rep=r,r_pred=cor(pr[k],pt[k]),rmse_pred=sqrt(mean((pr[k]-pt[k])^2)),sd_true=sd(pt[k])) }
  out }
run_config <- function(case,U,I,nrep=200,seed=1000){
  L <- mclapply(seq_len(nrep),one_rep,U=U,I=I,seed=seed,mc.cores=NCORE)
  bad <- sapply(L,inherits,"try-error"); if(any(bad)) { message(case,": ",sum(bad)," failed reps: ",L[[which(bad)[1]]]); L <- L[!bad] }
  pick <- function(k) { x <- rbindlist(lapply(L,`[[`,k)); if(nrow(x)) x[,case:=case]; x }
  list(gauss=pick("gauss"),total=pick("total"),nonneg=if(I$nonneg) pick("nonneg") else NULL,boot=if(I$boot>0) pick("boot") else NULL,boot_total=if(I$boot>0) pick("boot_total") else NULL,cor=pick("cor"),dofs=pick("dofs"),skill=if(I$skill) pick("skill") else NULL) }
summ <- function(res,kind="gauss"){ D <- res[[kind]]; m <- metrics(D); M <- merge(m$M,m$R,by="case")
  if(!is.null(res$skill)) M <- merge(M,res$skill[,.(r_pred=mean(r_pred),rmse_pred=mean(rmse_pred)),by=case],by="case")
  M[,kind:=kind]; M }
fmt <- function(M) M[,.(case,kind,el,truth=round(truth,1),bias=round(bias,1),rel_bias=round(rel_bias,2),rmse=round(rmse,1),width95=round(width95,1),
  cov50=round(cov50,2),cov80=round(cov80,2),cov95=round(cov95,2),false_det=round(false_det,2),p_misrank=round(p_misrank,2),pair_mis=round(pairwise_misorder,2),
  r_pred=if("r_pred"%in%names(M)) round(r_pred,2) else NA)]
