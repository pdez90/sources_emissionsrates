# engine.R: simulation and inversion engine. Run every script from the folder that holds scripts/ and data/.
# Options (set before sourcing):
#   so2.error_rule  "trim" (default): SD of the pre-processed series between its 1st and 99th percentiles, all nine monitors
#                   "mad": 1.4826 x median absolute deviation, with the trimmed SD where that is below 0.05 ppb (sensitivity case)
#   so2.paired      TRUE: each error and each source draws from its own random stream (see "random streams"); default FALSE
#   so2.sigma_scale multiplier on both dispersion parameters (default 1)
source("scripts/plume.R"); suppressMessages({library(parallel); library(quadprog)})
NCORE <- as.integer(Sys.getenv("SO2_CORES","12"))
UGPPB <- 2.286                                   # ug/m3 per ppb SO2: 64.066 g/mol x 84.0 kPa / (8.3145 x 283.15 K)
tyr <- 1e6/(365.25*86400)                        # g/s per t/yr
RULE <- getOption("so2.error_rule","trim")
# ---- meteorology and calendar
W <- readRDS("data/met_hourly.rds"); W[,`:=`(wd_3001=fifelse(is.na(wd_3001),wd,wd_3001),ws_3001=fifelse(is.na(ws_3001),ws,ws_3001))]
nh <- nrow(W); ld <- as.IDate(as.Date(format(W$t,tz="America/Denver"))); dayi <- as.integer(ld-min(ld))+1L; nd <- max(dayi)
bad_h <- is.na(W$wd)|is.na(W$ws)
# ---- monitors
R0 <- fread("data/monitors.csv",colClasses=list(character="site")); REC <- xy(R0$la,R0$lo); NM <- nrow(REC); DKM <- as.matrix(dist(REC))/1000
# ---- sources (built by scripts/prepare/04_source_table.R)
SRC <- fread("data/source_table.csv")[,.(src,lat,lon,flare,h,d,Ts,vs)]; NS <- nrow(SRC); stopifnot(identical(SRC$src,c("F1","GBR","C005","H-25","SRU3")))
ce <- readRDS("data/cems_hourly.rds")[dupl==FALSE]
EH <- merge(W[,.(t)],ce[PVName=="H25_SO2_E"&AggName=="1 Hour Calc",.(t,v=Value*453.592/3600)],by="t",all.x=TRUE)$v; EH[is.na(EH)] <- 0.8     # g/s
s3 <- merge(W[,.(t)],ce[PVName=="3SRU_CEMS_SO2VDF0",.(t,v=Value)],by="t",all.x=TRUE)$v; s3[is.na(s3)|s3<=0] <- NA
SH3 <- s3/mean(s3,na.rm=TRUE); SH3[is.na(SH3)] <- 1; SH3 <- SH3/mean(SH3[!bad_h])                 # SRU3: relative shape only
NOM <- c(F1=4,GBR=2,C005=4,`H-25`=mean(EH[!bad_h])/tyr,SRU3=100)                                  # period means, t/yr
PRIOR_SD <- c(F1=63,GBR=63,C005=63,`H-25`=0.2*NOM[["H-25"]],SRU3=100)                             # t/yr
# ---- observations and pre-processing
MM <- readRDS("data/so2_monitors_hourly.rds")[site%in%R0$site]
Y0 <- as.matrix(dcast(merge(W[,.(t)],MM[,.(t,site,v)],by="t",all.x=TRUE),t~site,value.var="v",fun.aggregate=mean)[,R0$site,with=FALSE])
# subtract the 7-day centred running mean over the hours where that monitor has data (mask = logical nh x nm). est = hours from which the
# running mean is estimated: all observed hours by default, the training hours only in a held-out split.
prel <- function(M,mask,est=mask){ out <- M; for(j in seq_len(ncol(M))){ ok <- mask[,j]; eo <- est[,j]; v <- ifelse(eo,M[,j],0)
  num <- frollsum(v,169,align="center",fill=NA); den <- frollsum(as.numeric(eo),169,align="center",fill=NA)
  num[is.na(num)] <- cumsum(v)[length(v)]; den[is.na(den)] <- sum(eo)                             # edges: whole-series mean
  bg <- num/pmax(den,1); gap <- den<0.5; if(any(gap&ok)&&sum(!gap)>1) bg <- approx(which(!gap),bg[!gap],seq_along(bg),rule=2)$y   # no training hour in the window
  out[,j] <- ifelse(ok,M[,j]-bg,NA) }; out }
# measurement-error SD per monitor, from the real series less its 7-day running median
pre1 <- function(v){ ok <- !is.na(v); if(sum(ok)<200) return(v*NA); f <- approx(which(ok),v[ok],seq_along(v),rule=2)$y; v-runmed(f,169,endrule="median") }
trimsd <- function(v){ q <- quantile(v,c(.01,.99),na.rm=TRUE); sd(v[v>=q[1]&v<=q[2]],na.rm=TRUE) }
P0 <- apply(Y0,2,pre1)
SIGM <- switch(RULE,trim=apply(P0,2,trimsd),mad=apply(P0,2,\(v){ s <- mad(v,na.rm=TRUE); if(s<0.05) s <- trimsd(v); s }),stop("unknown so2.error_rule"))
# ---- footprint: hours x receptors, ppb per g/s
fp <- function(s,met,rec,hmult=1){ p <- src_params(s); sxy <- xy(s$lat,s$lon)
  u10 <- pmax(met$ws,0.5); uh <- pmax(u10*(pmax(p$h,10)/10)^pexp[met$cls],1)
  Fb <- 9.81*p$vs*p$d^2*(p$Ts-288)/(4*p$Ts); He <- (p$h+rise(Fb,uh,met$cls))*hmult; hm <- ifelse(met$day,1500,300)
  to <- (met$wd+180)*pi/180; ex <- sin(to); ey <- cos(to); out <- matrix(0,nrow(met),nrow(rec)); gm <- getOption("so2.sigma_scale",1)
  for(j in seq_len(nrow(rec))){ dx <- rec[j,1]-sxy[1]; dy <- rec[j,2]-sxy[2]; xd <- dx*ex+dy*ey; yc <- -dx*ey+dy*ex; ok <- xd>1 & He<hm & !is.na(xd)
    sg <- sig(xd[ok],met$cls[ok]); if(gm!=1){ sg$sy <- sg$sy*gm; sg$sz <- sg$sz*gm }; hh <- He[ok]; u <- uh[ok]
    cg <- 1/(2*pi*u*sg$sy*sg$sz)*exp(-yc[ok]^2/(2*sg$sy^2))*(exp(-(3-hh)^2/(2*sg$sz^2))+exp(-(3+hh)^2/(2*sg$sz^2)))
    wm <- met$cls[ok]<=4 & sg$sz>1.6*hm[ok]; cg[wm] <- (1/(sqrt(2*pi)*u*sg$sy*hm[ok])*exp(-yc[ok]^2/(2*sg$sy^2)))[wm]
    out[ok,j] <- cg*1e6/UGPPB }
  out }
spec <- function(i,Q=50){ s <- as.list(SRC[i]); if(s$flare) s$Q <- Q; s }
met_base <- function(wd=W$wd_3001,ws=W$ws_3001){ m <- data.table(wd=wd,ws=pmax(ws,0.5),day=W$day,el=W$el); m[is.na(wd),wd:=0]; m[is.na(ws),ws:=1]; m[,cls:=stab(ws,el)]; m }
MET0 <- met_base()
G0 <- sapply(seq_len(NS),\(i) fp(spec(i),MET0,REC),simplify="array")   # sharp Gaussian plume, hours x monitors x sources
# ---- random streams. By default a replicate uses one stream (seed + replicate). With so2.paired=TRUE every error is drawn from its own stream,
#      seeded with (seed + replicate) x 100 + stream id, so configurations that share a seed share flare events, background and the standardised
#      error of every factor that is on: 1 wind direction, 2 wind speed, 3 stability, 4 plume height, 11-13 events of F1/GBR/C005, 20 background,
#      31-33 second wind field, 54-55 release parameters of H-25/SRU3. The main stream then serves only the inversion side.
PS <- new.env(); PS$base <- NULL; PS$nmet <- 0L; PS$nev <- 0L
st_ <- function(id,expr){ if(is.null(PS$base)) return(expr); old <- get(".Random.seed",globalenv()); on.exit(assign(".Random.seed",old,globalenv())); set.seed(PS$base*100+id); expr }
# ---- reference uncertainty of the synthetic truth
REF <- list(wd_sd=20,ws_sd=0.25,ar=0.8,p_stab=0.3,h_rng=0.25,heat=4,rel_ens=TRUE,bg="persistent",flare_k=1,zero=NULL,truth_wind="welby")
upd <- function(base,...){ a <- list(...); for(n in names(a)) base[n] <- list(a[[n]]); base }
ar1 <- function(n,r,s){ e <- numeric(n); z <- rnorm(n,0,s*sqrt(1-r^2)); e[1] <- rnorm(1,0,s); for(i in 2:n) e[i] <- r*e[i-1]+z[i]; e }
draw_release <- function(i,U) st_(50L+i,{ s <- as.list(SRC[i])          # stacks: position within 200 m, height +-20%, exit conditions; flares: as in the table
  if(U$rel_ens&&!s$flare){ ang <- runif(1,0,2*pi); r <- 200*sqrt(runif(1)); s$lat <- s$lat+r*cos(ang)/110574; s$lon <- s$lon+r*sin(ang)/(111320*cos(s$lat*pi/180)); s$h <- s$h*runif(1,.8,1.2)
    if(s$src=="H-25"){ s$Ts <- runif(1,700,900); s$vs <- runif(1,8,20) } else { s$Ts <- runif(1,900,1100); s$vs <- runif(1,3,15); s$d <- runif(1,.24,1.5) } }
  s })
truth_met <- function(U){ o <- 30L*PS$nmet; PS$nmet <- PS$nmet+1L; wd0 <- W$wd_3001; ws0 <- W$ws_3001
  if(U$truth_wind=="lacasa"){ wd0 <- fifelse(is.na(W$wd_0026),wd0,W$wd_0026); ws0 <- fifelse(is.na(W$ws_0026),ws0,W$ws_0026) }
  wd <- (wd0+if(!is.null(U$wd_fun)) st_(o+1L,ar1(nh,U$ar,1))*U$wd_fun(pmax(fifelse(is.na(ws0),1,ws0),0.5)) else if(U$wd_sd>0) st_(o+1L,ar1(nh,U$ar,U$wd_sd)) else 0)%%360
  ws <- ws0*if(U$ws_sd>0) exp(st_(o+2L,ar1(nh,U$ar,U$ws_sd))) else 1
  sh <- if(U$p_stab>0) st_(o+3L,sample(c(-1L,0L,1L),nd,TRUE,prob=c(U$p_stab/2,1-U$p_stab,U$p_stab/2)))[dayi] else 0L
  m <- met_base(wd,ws); m[,cls:=pmin(pmax(stab(ws,el)+sh,1L),6L)]; m }
# flare events: Poisson starts, lognormal duration (median 6 h, at most 72 h) and size, heat release in three levels, scaled to the target mean
RATE <- c(F1=2,GBR=1,C005=1)                                             # events per month
gen_events <- function(rate_m,target_tyr,U){ PS$nev <- PS$nev+1L; st_(10L+PS$nev,{ rm_ <- if(is.null(U$rate_mult)) 1 else U$rate_mult; dm_ <- if(is.null(U$dur_med)) 6 else U$dur_med
  n <- if(target_tyr<=0) 0L else rpois(1,rate_m*rm_*nh/730); st <- sample.int(nh,n); du <- pmin(pmax(round(rlnorm(n,log(dm_),1)),1),72); mg <- rlnorm(n,0,1)
  ql <- if(U$heat>1) sample(1:3,n,TRUE,prob=c(1,1,1)) else rep(2L,n); e <- numeric(nh); q <- rep(2L,nh); act <- logical(nh)
  for(k in seq_len(n)){ ix <- st[k]:min(nh,st[k]+du[k]-1); e[ix] <- e[ix]+mg[k]; q[ix] <- ql[k]; act[ix] <- TRUE }
  if(target_tyr>0 && sum(e)>0) e <- e*target_tyr*tyr/mean(e) else e <- e*0
  list(e=e,ql=q,act=act) }) }
# ---- one synthetic truth: enhancement (hours x receptors), true means (t/yr), events
make_truth <- function(U,extra_rec=NULL){ PS$nmet <- 0L; PS$nev <- 0L; st_(4L,{ m <- truth_met(U); rec <- if(is.null(extra_rec)) REC else rbind(REC,extra_rec)
  m2 <- NULL; if(isTRUE(U$indep_extra)&&!is.null(extra_rec)){ st <- .Random.seed; m2 <- truth_met(U); assign(".Random.seed",st,envir=.GlobalEnv) }   # independent wind error at the added monitors
  fpr <- function(sp,rr,hmi) if(is.null(m2)) fp(sp,m[rr],rec,hmi) else cbind(fp(sp,m[rr],REC,hmi),fp(sp,m2[rr],extra_rec,hmi))
  Ytr <- matrix(0,nh,nrow(rec)); ev <- list(); tm <- setNames(numeric(NS),SRC$src); hm <- if(U$h_rng>0) runif(NS,1-U$h_rng,1+U$h_rng) else rep(1,NS)
  for(i in seq_len(NS)){ s <- SRC$src[i]
    if(SRC$flare[i]){ tgt <- if(!is.null(U$tgt)) U$tgt[[s]] else NOM[[s]]*U$flare_k; if(!is.null(U$zero)&&s%in%U$zero) tgt <- 0
      e <- gen_events(RATE[[s]],tgt,U); ev[[s]] <- e; Qs <- if(U$heat>1) 50*U$heat^c(-1,0,1) else c(50,50,50)
      for(q in unique(e$ql[e$e>0])){ rr <- which(e$ql==q&e$e>0); f <- fpr(spec(i,Qs[q]),rr,hm[i]); Ytr[rr,] <- Ytr[rr,]+f*e$e[rr] }
      tm[s] <- mean(e$e[!bad_h])/tyr
    } else { e <- (if(s=="H-25") EH else NOM[["SRU3"]]*tyr*SH3)*(if(is.null(U$stack_k)) 1 else U$stack_k); dr <- draw_release(i,U); Ytr <- Ytr+fpr(dr,seq_len(nh),hm[i])*e; tm[s] <- mean(e[!bad_h])/tyr } }
  list(Ytr=Ytr,tm=tm,ev=ev) }) }
# background: the real monitor series shifted by 30 to 180 days ("persistent") or white noise; added monitors get white noise
background <- function(U,ncol=NM) st_(20L,{ if(U$bg=="white") matrix(rnorm(nh*ncol,0,rep(c(SIGM,rep(median(SIGM[4:9]),ncol-NM)),each=nh)),nh,ncol) else {
  sh <- sample(30:180,1)*24; idx <- ((seq_len(nh)-1+sh)%%nh)+1; B <- Y0[idx,]; if(ncol>NM) B <- cbind(B,matrix(rnorm(nh*(ncol-NM),0,median(SIGM[4:9])),nh,ncol-NM)); B } })
# ---- flare time weights known to the inversion: none (constant), hourly on/off, exact emission shape, day-time satellite passes
PASS <- fread("data/satellite/clear_day_passes.csv")$date; PASSI <- as.integer(as.IDate(PASS)-min(ld))+1L; PASSI <- PASSI[PASSI>=1&PASSI<=nd]
weights <- function(e,mode){ if(mode=="none") return(rep(1,nh))
  w <- switch(mode,hourly=as.numeric(e$act),exact=e$e,sat={ act <- as.numeric(tapply(e$e,dayi,sum))>0; w <- rep(mean(act[PASSI]),nd); w[PASSI] <- as.numeric(act[PASSI]); w[dayi] },stop("unknown timing mode"))
  if(sum(w[!bad_h])==0) w <- rep(1,nh); w/mean(w[!bad_h]) }
# ---- design columns (nominal enhancement per source; the state is a scale factor) and source groupings
src_e <- function(i,wts){ s <- SRC$src[i]; if(s=="H-25") EH else if(s=="SRU3") NOM[["SRU3"]]*tyr*SH3 else NOM[[s]]*tyr*wts[[s]] }
columns <- function(G,wts,mask,est=mask) sapply(seq_len(NS),\(i) as.vector(prel(G[,,i]*src_e(i,wts),mask,est)))
nominal_e <- function(wts) sapply(seq_len(NS),src_e,wts=wts)
GROUPS <- list(E=as.list(SRC$src),D=list("F1","GBR","C005","H-25"),C=list(c("F1","GBR"),"C005",c("H-25","SRU3")),B=list(c("F1","GBR","C005"),c("H-25","SRU3")),A=list(SRC$src))
agg <- function(X,grp) sapply(grp,\(g) rowSums(X[,match(g,SRC$src),drop=FALSE]))
grp_nom <- function(grp) sapply(grp,\(g) sum(NOM[g]))
grp_psd <- function(grp) sapply(grp,\(g) sqrt(sum(PRIOR_SD[g]^2))/sum(NOM[g]))
# ---- whitening: AR(1) in time (tau, h) and exponential correlation in space (L, km); Z and sig are hours x monitors
whiten <- function(Z,sig,tau=0,Lkm=0,D=DKM){ Z <- Z/sig
  if(tau>0){ r <- exp(-1/tau); Zl <- rbind(NA,Z[-nrow(Z),,drop=FALSE]); ok <- !is.na(Zl)&!is.na(Z); Z[ok] <- (Z[ok]-r*Zl[ok])/sqrt(1-r^2) }
  if(Lkm>0){ C <- exp(-D/Lkm); pat <- apply(!is.na(Z),1,\(v) paste(as.integer(v),collapse=""))
    for(p in unique(pat)){ cols <- which(strsplit(p,"")[[1]]=="1"); if(length(cols)<2) next; rows <- which(pat==p)
      Lc <- t(chol(C[cols,cols])); Z[rows,cols] <- t(forwardsolve(Lc,t(Z[rows,cols,drop=FALSE]))) } }
  Z }
# ---- truncated-normal Gibbs sampler (exact tail draws on the log scale), for the non-negative posterior
rtn0 <- function(mu,s){ lp <- pnorm(0,mu,s,lower.tail=FALSE,log.p=TRUE); max(qnorm(log(runif(1))+lp,mu,s,lower.tail=FALSE,log.p=TRUE),.Machine$double.xmin) }
tmvn_gibbs <- function(m,A,n,burn=200){ p <- length(m); x <- pmax(m,0.01); out <- matrix(NA,n,p)
  for(it in seq_len(n+burn)){ for(j in seq_len(p)){ mu <- m[j]-sum(A[j,-j]*(x[-j]-m[-j]))/A[j,j]; x[j] <- rtn0(mu,1/sqrt(A[j,j])) }
    if(it>burn) out[it-burn,] <- x }
  out }
# ---- inversion. X: (hours x monitors) rows, p columns; y: hours x monitors. Posterior in scale-factor units.
#      boot > 0: block "pairs" bootstrap of the whitened regression: day blocks are resampled with all their rows, so a missing hour stays missing.
invert <- function(X,y,psd,sigM,tau=0,Lkm=0,use=NULL,nonneg=FALSE,D=DKM,boot=0,pm=NULL,bblock=1){ if(is.null(pm)) pm <- rep(1,ncol(X))
  nm <- ncol(y); p <- ncol(X); okr <- matrix(rep(!bad_h,nm),nh,nm)&!is.na(y); if(!is.null(use)) okr <- okr&use
  y2 <- y; y2[!okr] <- NA; wz <- function(Z){ Z[!okr] <- NA; whiten(Z,sigM,tau,Lkm,D) }
  yw <- as.vector(wz(y2)); Xw <- sapply(seq_len(p),\(k) as.vector(wz(matrix(X[,k],nh,nm)))); keep <- !is.na(yw)&complete.cases(Xw)
  Xw <- Xw[keep,,drop=FALSE]; yw <- yw[keep]; A <- crossprod(Xw)+diag(1/psd^2,p); b <- crossprod(Xw,yw)+pm/psd^2
  P <- solve(A); m <- as.vector(P%*%b); out <- list(m=m,P=P,A=A)
  if(nonneg) out$draws <- tmvn_gibbs(m,A,2000)
  if(boot>0){ hr <- ((which(keep)-1L)%%nh)+1L; blk <- (dayi-1L)%/%bblock; ub <- sort(unique(blk)); rb <- match(blk[hr],ub); nb <- length(ub)
    out$boot <- matrix(replicate(boot,{ w <- tabulate(sample.int(nb,nb,TRUE),nb)[rb]; as.vector(solve(crossprod(Xw,Xw*w)+diag(1/psd^2,p),crossprod(Xw,yw*w)+pm/psd^2)) }),nrow=p) }
  out }
# ---- transport ensemble: footprints (hours x receptors x sources) per member under uncertainty U; variance of the summed enhancement at emissions E
trans_ens <- function(U,nmem=20,seed=77,rec=REC) mclapply(seq_len(nmem),\(k){ set.seed(seed*1000+k); m <- truth_met(U)
    hm <- if(U$h_rng>0) runif(NS,1-U$h_rng,1+U$h_rng) else rep(1,NS); Q <- 50*if(U$heat>1) U$heat^runif(1,-1,1) else 1
    sapply(seq_len(NS),\(i) fp(if(SRC$flare[i]) spec(i,Q) else draw_release(i,U),m,rec,hm[i]),simplify="array") },mc.cores=NCORE)
ens_var <- function(ens,E){ P <- sapply(ens,\(G) as.vector(Reduce(`+`,lapply(seq_len(NS),\(i) G[,,i]*E[,i])))); matrix(apply(P,1,var),nh,dim(ens[[1]])[2]) }
# ---- intervals and metrics. Detection of a source: unconstrained, one-sided 95% lower bound > 0; constrained, P(emission > 1 t/yr) >= 0.95
ints <- function(m,sd,el,truth,draws=NULL,boot=NULL){
  if(!is.null(draws)){ q <- apply(draws,2,quantile,c(.25,.75,.1,.9,.025,.975)); est <- apply(draws,2,median) }
  else if(!is.null(boot)){ q <- apply(boot,1,quantile,c(.25,.75,.1,.9,.025,.975)); est <- m }
  else { z <- c(-qnorm(.75),qnorm(.75),-qnorm(.9),qnorm(.9),-1.96,1.96); q <- t(sapply(seq_along(m),\(k) m[k]+z*sd[k])); q <- t(q); est <- m }
  o <- data.table(el=el,truth=truth,est=est,lo50=q[1,],hi50=q[2,],lo80=q[3,],hi80=q[4,],lo95=q[5,],hi95=q[6,])
  if(!is.null(draws)) o[,p_gt1:=colMeans(draws>1)] else if(is.null(boot)) o[,lo95_1s:=m-qnorm(.95)*sd]; o }
metrics <- function(D,by="case"){ k <- c(by,"el")
  M <- D[,.(truth=mean(truth),bias=mean(est-truth),rel_bias=mean(est-truth)/max(mean(truth),1e-9),rmse=sqrt(mean((est-truth)^2)),
      width95=median(hi95-lo95),cov50=mean(truth>=lo50&truth<=hi50),cov80=mean(truth>=lo80&truth<=hi80),cov95=mean(truth>=lo95&truth<=hi95)),by=k]
  if("lo95_1s"%in%names(D)) M <- merge(M,D[,.(false_det_onesided=if(all(truth==0)) mean(lo95_1s>0) else NA_real_),by=k],by=k)
  if("p_gt1"%in%names(D)) M <- merge(M,D[,.(false_det_pgt1=if(all(truth==0)) mean(p_gt1>=0.95) else NA_real_),by=k],by=k)
  M }
# ---- replicate driver
INV0 <- list(group="E",nonneg=FALSE,tau=0,Lkm=0,trvar=NULL,mode="none",boot=0,bblock=1,G=NULL,extra_rec=NULL,skill=TRUE,wfun=NULL,anom=NULL)
one_rep <- function(r,U,I,seed){ PS$base <- if(isTRUE(getOption("so2.paired",FALSE))) seed+r else NULL; on.exit(PS$base <- NULL); set.seed(seed+r)
  tr <- make_truth(U,I$extra_rec); nm <- NM+if(is.null(I$extra_rec)) 0 else nrow(I$extra_rec)
  yraw <- background(U,nm)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,nm),nh,nm); y <- prel(yraw,mask)
  wts <- if(!is.null(I$wfun)) I$wfun(tr$ev) else lapply(SRC$src[SRC$flare],\(s) weights(tr$ev[[s]],I$mode)); av <- attr(wts,"wvar"); names(wts) <- SRC$src[SRC$flare]
  G <- if(is.null(I$G)) G0 else I$G; X <- columns(G,wts,mask); grp <- GROUPS[[I$group]]; Xg <- agg(X,grp); psd <- grp_psd(grp)
  sm <- c(SIGM,rep(median(SIGM[4:9])*(if(is.null(I$extra_sig_k)) 1 else I$extra_sig_k),nm-NM)); sig <- matrix(rep(sm,each=nh),nh,nm); if(!is.null(I$trvar)) sig <- sqrt(sig^2+I$trvar)
  if(!is.null(av)) for(f in names(av)){ i <- match(f,SRC$src); sig <- sqrt(sig^2+(G[,1:nm,i]*NOM[[f]]*tyr)^2*av[[f]]) }   # uncertain flare activity between overpasses
  Dm <- if(nm>NM) as.matrix(dist(rbind(REC,I$extra_rec)))/1000 else DKM
  inv <- function(sig) invert(Xg,y,psd,sig,I$tau,I$Lkm,nonneg=I$nonneg,boot=I$boot,D=Dm,bblock=I$bblock)
  if(!is.null(I$anom)){ K <- dim(I$anom)[3]; p0 <- ncol(Xg)               # low-rank transport covariance: ensemble anomalies as zero-mean nuisance states
    Xa <- sapply(seq_len(K),\(k) as.vector(prel(I$anom[,,k],mask)))
    iva <- invert(cbind(Xg,Xa),y,c(psd,rep(1/sqrt(K-1),K)),sig,I$tau,I$Lkm,D=Dm,boot=I$boot,pm=c(rep(1,p0),rep(0,K)),bblock=I$bblock)
    iv <- list(m=iva$m[1:p0],P=iva$P[1:p0,1:p0,drop=FALSE],boot=if(I$boot>0) iva$boot[1:p0,,drop=FALSE] else NULL)
  } else iv <- inv(sig)
  if(isTRUE(I$vif)&&is.null(I$anom)){ ok <- mask&!is.na(y); rs <- (y-matrix(Xg%*%iv$m,nh,nm))/sig; sig <- sig*sqrt(sum(rs[ok]^2)/(sum(ok)-ncol(Xg))); iv <- inv(sig) }   # reduced chi-square inflation
  gn <- grp_nom(grp); el <- sapply(grp,paste,collapse="+"); truth <- sapply(grp,\(g) sum(tr$tm[g])); sd <- sqrt(diag(iv$P))
  agv <- list(TOTAL=rep(1,length(gn))); if(I$group=="E"){ agv$FLARES <- c(1,1,1,0,0); agv$STACKS <- c(0,0,0,1,1) }
  out <- list(gauss=cbind(ints(iv$m*gn,sd*gn,el,truth),rep=r),
    total=rbindlist(lapply(names(agv),\(a){ v <- agv[[a]]*gn; cbind(ints(sum(iv$m*v),sqrt(as.numeric(t(v)%*%iv$P%*%v)),a,sum(truth*agv[[a]])),rep=r) })))
  if(I$nonneg) out$nonneg <- cbind(ints(NULL,NULL,el,truth,draws=sweep(iv$draws,2,gn,"*")),rep=r)
  if(I$boot>0){ out$boot <- cbind(ints(iv$m*gn,NULL,el,truth,boot=iv$boot*gn),rep=r)
    out$boot_total <- rbindlist(lapply(names(agv),\(a){ v <- agv[[a]]*gn; cbind(ints(sum(iv$m*v),NULL,a,sum(truth*agv[[a]]),boot=matrix(colSums(iv$boot*v),nrow=1)),rep=r) })) }
  if(I$skill){ odd <- matrix(rep(dayi%%2==1,nm),nh,nm); trn <- mask&odd; Xh <- agg(columns(G,wts,mask,trn),grp)   # fit on odd days, score on even days; background from odd days only
    ivo <- invert(Xh,prel(yraw,mask,trn),psd,sig,I$tau,I$Lkm,use=odd,D=Dm); pt <- prel(tr$Ytr,mask,trn); pr <- matrix(Xh%*%ivo$m,nh,nm); k <- !odd&matrix(rep(!bad_h,nm),nh,nm)&!is.na(y)
    out$skill <- data.table(rep=r,r_pred=cor(pr[k],pt[k]),rmse_pred=sqrt(mean((pr[k]-pt[k])^2))) }
  out }
# run f(1..n) in parallel; a replicate that fails is run once more on its own, and the script stops if it still fails
run_reps <- function(n,f,lab="run"){ L <- mclapply(seq_len(n),f,mc.cores=NCORE); isbad <- \(x) is.null(x)||inherits(x,"try-error"); bad <- which(sapply(L,isbad))
  if(length(bad)){ message(lab,": ",length(bad)," replicate(s) failed; running them again"); for(k in bad) L[[k]] <- try(f(k),silent=TRUE)
    bad <- which(sapply(L,isbad)); if(length(bad)) stop(lab,": ",length(bad)," replicate(s) still failing: ",L[[bad[1]]]) }
  L }
# U and I are evaluated here, before any replicate sets its random streams
run_config <- function(case,U,I,nrep=200,seed=1000){ force(U); force(I); L <- run_reps(nrep,\(r) one_rep(r,U,I,seed),case)
  sapply(c("gauss","total","nonneg","boot","boot_total","skill"),\(k){ x <- rbindlist(lapply(L,`[[`,k)); if(nrow(x)) x[,case:=case][] else NULL },simplify=FALSE) }
summ <- function(res,kind="gauss"){ M <- metrics(res[[kind]]); if(!is.null(res$skill)) M <- merge(M,res$skill[,.(r_pred=mean(r_pred),rmse_pred=mean(rmse_pred)),by=case],by="case"); M[,kind:=kind]; M }
