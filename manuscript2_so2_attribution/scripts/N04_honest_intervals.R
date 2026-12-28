# N4 honest intervals (rules: N00 section N4). Truth REF (20 deg), inversion wind-averaged 20 deg. part = a | b | c | choose
source("scripts/M_run.R"); part <- commandArgs(TRUE)[1]; NR <- as.integer(Sys.getenv("N4_NREP","1000"))
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1)
G20 <- readRDS(if(isTRUE(getOption("M.nei2023pos"))) "data/N/Gbar_ref20_nei.rds" else "data/N/Gbar_ref20.rds")
cov_tab <- function(D,lab){ m <- metrics(D)$M; m[,method:=lab]; m }
collect_all <- function(r,kind,kt){ rbind(r[[kind]],r[[kt]],fill=TRUE) }
if(part=="a"){ T20 <- ens_var(trans_ens(REF,20,seed=313),E1); out <- list()
  for(b in c(1,3,7)){ r <- run_config(sprintf("block %d d",b),REF,upd(INV0,tau=TAU,Lkm=LKM,G=G20,trvar=T20,boot=100,bblock=b,skill=FALSE),NR,14000)
    D <- collect_all(r,"boot","boot_total"); saveRDS(D,sprintf("results/N/N04a_block%d.rds",b)); out[[length(out)+1]] <- cov_tab(D,sprintf("(a) block bootstrap %d d",b))
    if(b==1){ Dg <- collect_all(r,"gauss","total"); out[[length(out)+1]] <- cov_tab(Dg,"Gaussian posterior (reference)") }
    cat("block",b,"done\n") }
  O <- rbindlist(out); fwrite(O,"results/N/N04a_coverage.csv"); print(O[,.(method,el,cov50=round(cov50,2),cov80=round(cov80,2),cov95=round(cov95,2),w95=round(width95,1))]) }
if(part=="b"){ E <- trans_ens(REF,20,seed=313); K <- length(E)
  A <- simplify2array(lapply(E,\(G) Reduce(`+`,lapply(seq_len(NS),\(i) G[,,i]*E1[,i])))); Am <- apply(A,c(1,2),mean); A <- sweep(A,c(1,2),Am); rm(E); gc()
  r <- run_config("low-rank",REF,upd(INV0,tau=TAU,Lkm=LKM,G=G20,trvar=NULL,anom=A,skill=FALSE),NR,14000)
  D <- collect_all(r,"gauss","total"); saveRDS(D,"results/N/N04b_lowrank.rds"); O <- cov_tab(D,"(b) low-rank transport covariance (20 members)")
  fwrite(O,"results/N/N04b_coverage.csv"); print(O[,.(method,el,cov50=round(cov50,2),cov80=round(cov80,2),cov95=round(cov95,2),w95=round(width95,1))]) }
if(part=="c"){ CACHE <- "data/N/N04c_members.rds"
  if(!file.exists(CACHE)){ mem <- CJ(a=c(10,20,30),wind=c("welby_perturbed","lacasa"),sgm=c(0.7,1.4)); L <- list()
    for(k in seq_len(nrow(mem))){ U <- upd(REF,wd_sd=mem$a[k],truth_wind=mem$wind[k]); options(M.sgm=mem$sgm[k])
      e <- trans_ens(U,30,seed=909); G <- Reduce(`+`,e)/30; rm(e); Tv <- ens_var(trans_ens(U,20,seed=313),E1); options(M.sgm=1)
      L[[k]] <- list(G=G,T=Tv); gc(); cat("member",k,"\n") }
    saveRDS(list(mem=mem,L=L),CACHE) }
  MB <- readRDS(CACHE); mem <- MB$mem; nmem <- nrow(mem); grp <- GROUPS$E; gn <- grp_nom(grp); psd <- grp_psd(grp)
  agv <- list(TOTAL=rep(1,NS),FLARES=c(1,1,1,0,0),STACKS=c(0,0,0,1,1))
  rep_c <- function(r){ set.seed(14000+r); tr <- make_truth(REF); yraw <- background(REF,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM); y <- prel(yraw,mask)
    odd <- matrix(rep(dayi%%2==1,NM),nh,NM); k <- !odd&mask&!is.na(y); trn <- ho_est(mask,odd); yh <- prel(yraw,mask,trn)   # held-out split: background from training days only (P10)
    fits <- lapply(seq_len(nmem),\(j){ X <- columns(MB$L[[j]]$G,wl1,mask); sig <- sqrt(matrix(rep(SIGM,each=nh),nh,NM)^2+MB$L[[j]]$T)
      iv <- invert(X,y,psd,sig,TAU,LKM); Xh <- columns(MB$L[[j]]$G,wl1,mask,trn); ivo <- invert(Xh,yh,psd,sig,TAU,LKM,use=odd); pr <- matrix(Xh%*%ivo$m,nh,NM); list(m=iv$m*gn,S=diag(gn)%*%iv$P%*%diag(gn),skill=cor(pr[k],yh[k])) })
    dr <- do.call(rbind,lapply(fits,\(f) MASS::mvrnorm(400,f$m,f$S)))
    truth <- tr$tm[SRC$src]; best <- which.max(sapply(fits,`[[`,"skill"))
    mk <- function(draws,lab){ u <- ints(NULL,NULL,SRC$src,truth,draws=draws); a <- rbindlist(lapply(names(agv),\(n) ints(NULL,NULL,n,sum(truth*agv[[n]]),draws=matrix(draws%*%agv[[n]],ncol=1))))
      cbind(rbind(u,a),rep=r,case=lab) }
    rbind(mk(dr,"(c) structural ensemble, equal-weight mixture"),mk(MASS::mvrnorm(4000,fits[[best]]$m,fits[[best]]$S),"(c) structural ensemble, best-skill member")) }
  L <- mclapply(seq_len(NR),rep_c,mc.cores=NCORE); bad <- sapply(L,inherits,"try-error"); if(any(bad)) message(sum(bad)," failed: ",L[[which(bad)[1]]])
  D <- rbindlist(L[!bad]); saveRDS(D,"results/N/N04c_structural.rds"); O <- metrics(D)$M; setnames(O,"case","method")
  fwrite(O,"results/N/N04c_coverage.csv"); print(O[,.(method,el,cov50=round(cov50,2),cov80=round(cov80,2),cov95=round(cov95,2),w95=round(width95,1))]) }
if(part=="choose"){ O <- rbindlist(lapply(c("results/N/N04a_coverage.csv","results/N/N04b_coverage.csv","results/N/N04c_coverage.csv"),fread),fill=TRUE)
  O[,dev:=(abs(cov50-.5)+abs(cov80-.8)+abs(cov95-.95))/3]
  ch <- O[el=="TOTAL"][order(dev,width95)]; print(ch[,.(method,cov50,cov80,cov95,width95,dev)]); cat("\nChosen for N7 (frozen rule: total coverage closest to nominal, ties to narrower):",ch$method[1],"\n")
  fwrite(O,"results/N/N04_all_coverage.csv"); writeLines(ch$method[1],"results/N/N04_chosen_method.txt") }
