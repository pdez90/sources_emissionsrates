# M_engine.R: shared simulation and inversion engine for workstream M (rules results/M/M00_rules_frozen.txt)
source("scripts/L_plume.R"); suppressMessages({library(parallel); library(quadprog)})
NCORE <- 12L
tyr <- 1e6/(365.25*86400)                        # g/s per t/yr
W <- readRDS("data/L/L05_met.rds"); W[,`:=`(wd_3001=fifelse(is.na(wd_3001),wd,wd_3001),ws_3001=fifelse(is.na(ws_3001),ws,ws_3001))]
nh <- nrow(W); hod <- as.integer(format(W$t,"%H",tz="UTC"))
ld <- as.IDate(as.Date(format(W$t,tz="America/Denver"))); dayi <- as.integer(ld-min(ld))+1L; nd <- max(dayi)
L2 <- readRDS("data/L/L02_G_central.rds"); R0 <- L2$R
REC <- xy(R0$la,R0$lo); NM <- nrow(REC)
bad_h <- is.na(W$wd)|is.na(W$ws)
# ---- sources (5)
SRC <- data.table(src=c("F1","GBR","C005","H-25","SRU3"),
  lat=c(39.80441,39.80459,39.80098,39.8035,39.8010), lon=c(-104.95129,-104.94848,-104.94685,-104.9500,-104.9455),
  flare=c(TRUE,TRUE,TRUE,FALSE,FALSE), h=c(30.5,76.2,46,45.7,45.7), d=c(NA,NA,NA,1.22,0.8), Ts=c(NA,NA,NA,850,1000), vs=c(NA,NA,NA,16.8,8))
if(isTRUE(getOption("M.nei2023pos"))){ # N8 follow-up: NEI 2023 release-point coordinates (H-25 = unit -100, SRU3 = unit -220)
  SRC[src=="H-25",`:=`(lat=39.804306,lon=-104.945188)]; SRC[src=="SRU3",`:=`(lat=39.802331,lon=-104.944633)] }
NS <- nrow(SRC)
# emissions
ce <- readRDS("data/K/cems_hourly.rds")[dupl==FALSE]
EH <- merge(W[,.(t)],ce[PVName=="H25_SO2_E"&AggName=="1 Hour Calc",.(t,v=Value*453.592/3600)],by="t",all.x=TRUE)$v; EH[is.na(EH)] <- 0.8
s3 <- merge(W[,.(t)],ce[PVName=="3SRU_CEMS_SO2VDF0",.(t,v=Value)],by="t",all.x=TRUE)$v; s3[is.na(s3)|s3<=0] <- NA
SH3 <- s3/mean(s3,na.rm=TRUE); SH3[is.na(SH3)] <- 1; SH3 <- SH3/mean(SH3[!(is.na(W$wd)|is.na(W$ws))])
NOM <- c(F1=4,GBR=2,C005=4,`H-25`=mean(EH[!bad_h])/tyr,SRU3=100)   # nominal period means, t/yr
PRIOR_SD <- c(F1=63,GBR=63,C005=63,`H-25`=0.2*NOM[["H-25"]],SRU3=100)  # t/yr
# real monitor series
O <- readRDS("data/K/K04_objects.rds"); MM <- O$M[par=="SO2"&site%in%R0$site]
Y0 <- as.matrix(dcast(merge(W[,.(t)],MM[,.(t,site,v)],by="t",all.x=TRUE),t~site,value.var="v",fun.aggregate=mean)[,R0$site,with=FALSE])
pre1 <- function(v){ ok <- !is.na(v); if(sum(ok)<200) return(v*NA); f <- approx(which(ok),v[ok],seq_along(v),rule=2)$y; v-runmed(f,169,endrule="median") }
pre <- function(M) apply(M,2,pre1)
# linear pre-processing (DEVIATION 1): subtract the 7-day centred running mean over the hours where that monitor has data; mask = logical nh x nm
# est = hours from which the running mean is estimated (default: all observed hours). Held-out splits pass the TRAINING hours only (rules
# results/P/P10/P10_rules_frozen.txt), so no withheld observation enters the background of any hour.
prel <- function(M,mask,est=mask){ out <- M; for(j in seq_len(ncol(M))){ ok <- mask[,j]; eo <- est[,j]; v <- ifelse(eo,M[,j],0)
  num <- frollsum(v,169,align="center",fill=NA); den <- frollsum(as.numeric(eo),169,align="center",fill=NA)
  num[is.na(num)] <- cumsum(v)[length(v)]; den[is.na(den)] <- sum(eo)  # edges: whole-series mean
  bg <- num/pmax(den,1); gap <- den<0.5; if(any(gap&ok)&&sum(!gap)>1) bg <- approx(which(!gap),bg[!gap],seq_along(bg),rule=2)$y   # no training hour in the window: interpolate in time
  out[,j] <- ifelse(ok,M[,j]-bg,NA) }; out }
ho_est <- function(mask,train) if(getOption("P.hofix",TRUE)) mask&train else mask   # P.hofix=FALSE reproduces the earlier split (background from the full record)
P0 <- pre(Y0); SIGM <- apply(P0,2,\(v){ s <- 1.4826*mad(v,na.rm=TRUE); if(s<0.05){ q <- quantile(v,c(.01,.99),na.rm=TRUE); s <- sd(v[v>=q[1]&v<=q[2]],na.rm=TRUE) }; s })
# ---- footprint with plume-height multiplier and explicit release spec
fp <- function(s,met,rec,hmult=1){ p <- src_params(s); sxy <- xy(s$lat,s$lon)
  u10 <- pmax(met$ws,0.5); uh <- pmax(u10*(pmax(p$h,10)/10)^pexp[met$cls],1)
  Fb <- 9.81*p$vs*p$d^2*(p$Ts-288)/(4*p$Ts); He <- (p$h+getOption("M.rise",1)*rise(Fb,uh,met$cls))*hmult; hm <- ifelse(met$day,1500,300)
  to <- (met$wd+180)*pi/180; ex <- sin(to); ey <- cos(to); out <- matrix(0,nrow(met),nrow(rec))
  for(j in seq_len(nrow(rec))){ dx <- rec[j,1]-sxy[1]; dy <- rec[j,2]-sxy[2]; xd <- dx*ex+dy*ey; yc <- -dx*ey+dy*ex; ok <- xd>1 & He<hm & !is.na(xd)
    sg <- sig(xd[ok],met$cls[ok]); gm <- getOption("M.sgm",1); if(gm!=1){ sg$sy <- sg$sy*gm; sg$sz <- sg$sz*gm }; hh <- He[ok]; u <- uh[ok]
    cg <- 1/(2*pi*u*sg$sy*sg$sz)*exp(-yc[ok]^2/(2*sg$sy^2))*(exp(-(3-hh)^2/(2*sg$sz^2))+exp(-(3+hh)^2/(2*sg$sz^2)))
    wm <- met$cls[ok]<=4 & sg$sz>1.6*hm[ok]; cg[wm] <- (1/(sqrt(2*pi)*u*sg$sy*hm[ok])*exp(-yc[ok]^2/(2*sg$sy^2)))[wm]
    out[ok,j] <- cg*1e6/2.62 }
  out }
spec <- function(i,Q=50){ s <- as.list(SRC[i]); if(s$flare) s$Q <- Q; s }
met_base <- function(wd=W$wd_3001,ws=W$ws_3001,shift=0L){ m <- data.table(wd=wd,ws=pmax(ws,0.5),day=W$day,el=W$el); m[is.na(wd),wd:=0]; m[is.na(ws),ws:=1]
  m[,cls:=pmin(pmax(stab(ws,el)+shift,1L),6L)]; m }
MET0 <- met_base()
G0 <- sapply(seq_len(NS),\(i) fp(spec(i),MET0,REC),simplify="array")   # nh x NM x NS, central
# ---- uncertainty settings
REF <- list(wd_sd=20,ws_sd=0.25,ar=0.8,p_stab=0.3,h_rng=0.25,heat=4,rel_ens=TRUE,bg="persistent",flare_k=1,zero=NULL,
            truth_wind="welby_perturbed")
ar1 <- function(n,r,s){ e <- numeric(n); z <- rnorm(n,0,s*sqrt(1-r^2)); e[1] <- rnorm(1,0,s); for(i in 2:n) e[i] <- r*e[i-1]+z[i]; e }
draw_release <- function(i,U){ s <- as.list(SRC[i]); if(!U$rel_ens||s$flare) return(s)
  ang <- runif(1,0,2*pi); r <- 200*sqrt(runif(1)); s$lat <- s$lat+r*cos(ang)/110574; s$lon <- s$lon+r*sin(ang)/(111320*cos(s$lat*pi/180)); s$h <- s$h*runif(1,.8,1.2)
  if(s$src=="H-25"){ s$Ts <- runif(1,700,900); s$vs <- runif(1,8,20) } else { s$Ts <- runif(1,900,1100); s$vs <- runif(1,3,15); s$d <- runif(1,.24,1.5) }
  s }
truth_met <- function(U){ wd0 <- W$wd_3001; ws0 <- W$ws_3001
  if(U$truth_wind=="lacasa"){ wd0 <- fifelse(is.na(W$wd_0026),wd0,W$wd_0026); ws0 <- fifelse(is.na(W$ws_0026),ws0,W$ws_0026) }
  if(U$truth_wind=="ccnd"){ wd0 <- fifelse(is.na(W$wd_ccnd),wd0,W$wd_ccnd); ws0 <- fifelse(is.na(W$ws_ccnd),ws0,W$ws_ccnd) }
  wd <- (wd0+if(!is.null(U$wd_fun)) ar1(nh,U$ar,1)*U$wd_fun(pmax(fifelse(is.na(ws0),1,ws0),0.5)) else if(U$wd_sd>0) ar1(nh,U$ar,U$wd_sd) else 0)%%360; ws <- ws0*if(U$ws_sd>0) exp(ar1(nh,U$ar,U$ws_sd)) else 1
  sh <- if(U$p_stab>0) sample(c(-1L,0L,1L),nd,TRUE,prob=c(U$p_stab/2,1-U$p_stab,U$p_stab/2))[dayi] else 0L
  m <- met_base(wd,ws); m[,cls:=pmin(pmax(stab(ws,el)+sh,1L),6L)]; m }
# flare events
gen_events <- function(rate_m,target_tyr,U){ rm_ <- if(is.null(U$rate_mult)) 1 else U$rate_mult; dm_ <- if(is.null(U$dur_med)) 6 else U$dur_med
  n <- if(target_tyr<=0) 0L else rpois(1,rate_m*rm_*nh/730); st <- sample.int(nh,n); du <- pmin(pmax(round(rlnorm(n,log(dm_),1)),1),72); mg <- rlnorm(n,0,1)
  ql <- if(U$heat>1) sample(1:3,n,TRUE,prob=c(1,1,1)) else rep(2L,n); e <- numeric(nh); q <- rep(2L,nh); act <- logical(nh)
  for(k in seq_len(n)){ ix <- st[k]:min(nh,st[k]+du[k]-1); e[ix] <- e[ix]+mg[k]; q[ix] <- ql[k]; act[ix] <- TRUE }
  if(target_tyr>0 && sum(e)>0) e <- e*target_tyr*tyr/mean(e) else e <- e*0
  list(e=e,ql=q,act=act,st=st,du=du,mg=mg) }
RATE <- c(F1=2,GBR=1,C005=1)
# ---- one synthetic truth: returns true enhancement matrix (nh x NM), true means (t/yr), events
make_truth <- function(U,extra_rec=NULL,tx=NULL){ m <- truth_met(U); rec <- if(is.null(extra_rec)) REC else rbind(REC,extra_rec)
  m2 <- NULL; if(isTRUE(U$indep_extra)&&!is.null(extra_rec)){ st <- .Random.seed; m2 <- truth_met(U); assign(".Random.seed",st,envir=.GlobalEnv) }   # N19 H3
  fpr <- function(sp,rr,hmi) if(is.null(m2)) fp(sp,m[rr],rec,hmi) else cbind(fp(sp,m[rr],REC,hmi),fp(sp,m2[rr],extra_rec,hmi))
  Ytr <- matrix(0,nh,nrow(rec)); ev <- list(); tm <- numeric(NS); names(tm) <- SRC$src
  Ytx <- if(is.null(tx)) NULL else matrix(0,length(tx$h),nrow(tx$rec[[1]]))
  txadd <- function(sp,ef,hmi){ if(is.null(tx)) return(invisible()); for(k in seq_along(tx$h)){ h <- tx$h[k]; if(ef(h)>0) Ytx[k,] <<- Ytx[k,]+fp(sp(h),m[h],tx$rec[[k]],hmi)[1,]*ef(h) } }
  hm <- if(U$h_rng>0) runif(NS,1-U$h_rng,1+U$h_rng) else rep(1,NS)
  for(i in seq_len(NS)){ s <- SRC$src[i]
    if(SRC$flare[i]){ tgt <- if(!is.null(U$tgt)) U$tgt[[s]] else NOM[[s]]*U$flare_k; if(!is.null(U$zero)&&s%in%U$zero) tgt <- 0
      e <- gen_events(RATE[[s]],tgt,U); if(!is.null(U$upset)&&U$upset$src==s){ uh <- U$upset$h; e$e[uh] <- e$e[uh]+U$upset$tonnes*1e6/(length(uh)*3600); e$act[uh] <- TRUE }; ev[[s]] <- e; Qs <- if(U$heat>1) 50*U$heat^c(-1,0,1) else c(50,50,50)
      for(q in unique(e$ql[e$e>0])){ rr <- which(e$ql==q&e$e>0); f <- fpr(spec(i,Qs[q]),rr,hm[i]); Ytr[rr,] <- Ytr[rr,]+f*e$e[rr] }
      txadd(\(h) spec(i,Qs[e$ql[h]]),\(h) e$e[h],hm[i])
      tm[s] <- mean(e$e[!bad_h])/tyr
    } else { e <- (if(s=="H-25") EH else NOM[["SRU3"]]*tyr*SH3)*(if(is.null(U$stack_k)) 1 else U$stack_k); dr <- draw_release(i,U); Ytr <- Ytr+fpr(dr,seq_len(nh),hm[i])*e; tm[s] <- mean(e[!bad_h])/tyr
      txadd(\(h) dr,\(h) e[h],hm[i]) } }
  list(Ytr=Ytr,tm=tm,ev=ev,Ytx=Ytx) }
background <- function(U,ncol=NM){ if(U$bg=="none") return(matrix(0,nh,ncol))
  if(U$bg=="white") return(matrix(rnorm(nh*ncol,0,rep(c(SIGM,rep(median(SIGM[4:9]),ncol-NM)),each=nh)),nh,ncol))
  sh <- sample(30:180,1)*24; idx <- ((seq_len(nh)-1+sh)%%nh)+1; B <- Y0[idx,]; if(ncol>NM) B <- cbind(B,matrix(rnorm(nh*(ncol-NM),0,median(SIGM[4:9])),nh,ncol-NM)); B }
# ---- timing weights for flares
s2 <- fread("results/D/s2_timeseries.csv")[clear==TRUE,.(d=as.IDate(ld))]; lsat <- fread("results/D/landsat_timeseries.csv")[cl_B==FALSE&cl_C==FALSE&cl_D==FALSE,.(d=as.IDate(as.Date(substr(t,1,10))))]
PASS <- unique(rbind(s2,lsat)$d); PASSI <- as.integer(PASS[PASS>=min(ld)&PASS<=max(ld)]-min(ld))+1L
weights <- function(e,mode){ if(mode=="none") return(rep(1,nh))
  if(mode=="hourly"){ w <- as.numeric(e$act) }
  else if(mode=="exact"){ w <- e$e }
  else if(mode=="volume"){ w <- e$e*rlnorm(nh,0,log(2))[match(dayi,dayi)] }   # timing + relative volume, x2 error per day
  else { de <- as.numeric(tapply(e$e,dayi,sum)); act <- de>0
    if(mode=="sat"){ p <- mean(act[PASSI]); w <- rep(p,nd); w[PASSI] <- as.numeric(act[PASSI]) }
    if(mode=="night"){ obs <- runif(nd)>0.3; w <- de*rlnorm(nd,0,0.7); w[!obs] <- mean(act[obs])*mean(w[obs&act]) }
    w <- as.numeric(w)[dayi] }
  if(sum(w[!bad_h])==0) w <- rep(1,nh); w/mean(w[!bad_h]) }
# ---- design columns: nominal enhancement for each source (scale-factor states)
# G: nh x nm x NS footprints for inversion; wts: list of flare weight vectors
columns <- function(G,wts,mask,est=mask){ sapply(seq_len(NS),\(i){ s <- SRC$src[i]; e <- if(s=="H-25") EH else if(s=="SRU3") NOM[["SRU3"]]*tyr*SH3 else NOM[[s]]*tyr*wts[[s]]
  as.vector(prel(G[,,i]*e,mask,est)) }) }
# grouping (aggregation): list of character vectors
GROUPS <- list(E=as.list(SRC$src), D=list("F1","GBR","C005","H-25"), C=list(c("F1","GBR"),"C005",c("H-25","SRU3")),
               B=list(c("F1","GBR","C005"),c("H-25","SRU3")), A=list(SRC$src))
agg <- function(X,grp){ sapply(grp,\(g) rowSums(X[,match(g,SRC$src),drop=FALSE])) }
grp_nom <- function(grp) sapply(grp,\(g) sum(NOM[g]))
grp_psd <- function(grp,k=1) sapply(grp,\(g) sqrt(sum(PRIOR_SD[g]^2))/sum(NOM[g]))*k
# ---- whitening: Z is nh x nm matrix (one obs series per column). sig: nh x nm sd matrix. tau h, Lkm, D distance matrix (km)
DKM <- as.matrix(dist(REC))/1000
whiten <- function(Z,sig,tau=0,Lkm=0,D=DKM){ Z <- Z/sig
  if(tau>0){ r <- exp(-1/tau); Zl <- rbind(NA,Z[-nrow(Z),,drop=FALSE]); ok <- !is.na(Zl)&!is.na(Z); Z[ok] <- (Z[ok]-r*Zl[ok])/sqrt(1-r^2) }
  if(Lkm>0){ C <- exp(-D/Lkm); pat <- apply(!is.na(Z),1,\(v) paste(as.integer(v),collapse=""))
    for(p in unique(pat)){ cols <- which(strsplit(p,"")[[1]]=="1"); if(length(cols)<2) next; rows <- which(pat==p)
      Lc <- t(chol(C[cols,cols])); Z[rows,cols] <- t(forwardsolve(Lc,t(Z[rows,cols,drop=FALSE]))) } }
  Z }
# ---- inversion. X: (nh*nm) x p columns (pre-processed), y: nh x nm pre-processed obs. Returns posterior in scale-factor units
invert <- function(X,y,psd,sigM,tau=0,Lkm=0,use=NULL,nonneg=FALSE,D=DKM,boot=0,pm=NULL,bblock=1){ if(is.null(pm)) pm <- rep(1,ncol(X))
  nm <- ncol(y); p <- ncol(X); okr <- matrix(rep(!bad_h,nm),nh,nm)&!is.na(y); if(!is.null(use)) okr <- okr&use
  y2 <- y; y2[!okr] <- NA
  wz <- function(Z){ Z[!okr] <- NA; whiten(Z,sigM,tau,Lkm,D) }
  yw <- as.vector(wz(y2)); Xw <- sapply(seq_len(p),\(k) as.vector(wz(matrix(X[,k],nh,nm)))); keep <- !is.na(yw)&complete.cases(Xw)
  Xw <- Xw[keep,,drop=FALSE]; yw <- yw[keep]; A <- crossprod(Xw)+diag(1/psd^2,p); b <- crossprod(Xw,yw)+pm/psd^2
  P <- solve(A); m <- as.vector(P%*%b); out <- list(m=m,P=P,A=A,Fi=crossprod(Xw),psd=psd)
  if(nonneg){ out$map <- solve.QP(A,as.vector(b),diag(p),rep(0,p))$solution; out$draws <- tmvn_gibbs(m,A,2000) }
  if(boot>0){ res <- y2-matrix(X%*%m,nh,nm); blk <- (dayi-1)%/%bblock; ds <- split(seq_len(nh),blk); nb <- length(ds); bm <- replicate(boot,{ smp <- sample(nb,nb,TRUE); r2 <- res[unlist(ds[smp])[seq_len(nh)],,drop=FALSE]; r2[is.na(r2)] <- 0
      ys <- matrix(X%*%m,nh,nm)+r2; ysw <- as.vector(wz(ys))[keep]; ysw[is.na(ysw)] <- 0; as.vector(P%*%(crossprod(Xw,ysw)+pm/psd^2)) }); out$boot <- bm }
  out }
tmvn_gibbs <- function(m,A,n,burn=200){ p <- length(m); x <- pmax(m,0.01); out <- matrix(NA,n,p)
  for(it in seq_len(n+burn)){ for(j in seq_len(p)){ mu <- m[j]-sum(A[j,-j]*(x[-j]-m[-j]))/A[j,j]; s <- 1/sqrt(A[j,j]); a <- pnorm(0,mu,s)
      u <- runif(1,min(a,1-1e-12),1); x[j] <- max(qnorm(u,mu,s),0) }
    if(it>burn) out[it-burn,] <- x }
  out }
# ---- metrics from a replicate table: cols case, rep, el, truth, est, lo50,hi50,lo80,hi80,lo95,hi95 (t/yr)
metrics <- function(D,by="case"){
  M <- D[,.(truth=mean(truth),bias=mean(est-truth),rel_bias=mean(est-truth)/max(mean(truth),1e-9),rmse=sqrt(mean((est-truth)^2)),
      width95=median(hi95-lo95),cov50=mean(truth>=lo50&truth<=hi50),cov80=mean(truth>=lo80&truth<=hi80),cov95=mean(truth>=lo95&truth<=hi95),
      false_det=if(all(truth==0)) mean(lo95>0) else NA_real_),by=c(by,"el")]
  rk <- D[truth>0,.(misrank=!identical(order(-truth),order(-est)),pair=if(.N>1){u <- upper.tri(diag(.N)); mean((sign(outer(truth,truth,"-"))!=sign(outer(est,est,"-")))[u])} else NA_real_),by=c(by,"rep")]
  list(M=M,R=rk[,.(p_misrank=mean(misrank),pairwise_misorder=mean(pair)),by=by]) }
ints <- function(m,sd,el,truth,draws=NULL,boot=NULL){
  if(!is.null(draws)){ q <- apply(draws,2,quantile,c(.25,.75,.1,.9,.025,.975)); est <- apply(draws,2,median) }
  else if(!is.null(boot)){ q <- apply(boot,1,quantile,c(.25,.75,.1,.9,.025,.975)); est <- m }
  else { z <- c(-qnorm(.75),qnorm(.75),-qnorm(.9),qnorm(.9),-1.96,1.96); q <- t(sapply(seq_along(m),\(k) m[k]+z*sd[k])); q <- t(q); est <- m }
  data.table(el=el,truth=truth,est=est,lo50=q[1,],hi50=q[2,],lo80=q[3,],hi80=q[4,],lo95=q[5,],hi95=q[6,]) }
# ---- transport ensemble: footprints (nh x nm x NS) per member under uncertainty U, emissions not included
trans_ens <- function(U,nmem=20,seed=77,rec=REC){ mclapply(seq_len(nmem),\(k){ set.seed(seed*1000+k); m <- truth_met(U)
    hm <- if(U$h_rng>0) runif(NS,1-U$h_rng,1+U$h_rng) else rep(1,NS); Q <- 50*if(U$heat>1) U$heat^runif(1,-1,1) else 1
    sapply(seq_len(NS),\(i) fp(if(SRC$flare[i]) spec(i,Q) else draw_release(i,U),m,rec,hm[i]),simplify="array") },mc.cores=NCORE) }
nominal_e <- function(wts) sapply(seq_len(NS),\(i){ s <- SRC$src[i]; if(s=="H-25") EH else if(s=="SRU3") NOM[["SRU3"]]*tyr*SH3 else NOM[[s]]*tyr*wts[[s]] })
ens_var <- function(ens,E){ P <- sapply(ens,\(G) as.vector(Reduce(`+`,lapply(seq_len(NS),\(i) G[,,i]*E[,i])))); matrix(apply(P,1,var),nh,dim(ens[[1]])[2]) }
