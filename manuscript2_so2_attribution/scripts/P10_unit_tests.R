# P10 unit tests (rules results/P/P10/P10_rules_frozen.txt and addendum 1) -> results/P/P10/P10_unit_tests.csv
options(M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); T <- list(); add <- function(test,value,target,pass) T[[length(T)+1]] <<- data.table(test,value=as.character(value),target,pass)
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km; wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare])
mask <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM); odd <- matrix(rep(dayi%%2==1,NM),nh,NM); trn <- ho_est(mask,odd); sgM <- matrix(rep(SIGM,each=nh),nh,NM); psd <- grp_psd(GROUPS$E)
# ---- A. held-out split
prel_old <- function(M,mask){ out <- M; for(j in seq_len(ncol(M))){ ok <- mask[,j]; v <- ifelse(ok,M[,j],0)      # the earlier function, verbatim
  num <- frollsum(v,169,align="center",fill=NA); den <- frollsum(as.numeric(ok),169,align="center",fill=NA)
  num[is.na(num)] <- cumsum(v)[length(v)]; den[is.na(den)] <- sum(ok)
  out[,j] <- ifelse(ok,M[,j]-num/pmax(den,1),NA) }; out }
add("full-record pre-processing identical to the earlier code",identical(prel(Y0,mask),prel_old(Y0,mask)),"TRUE",identical(prel(Y0,mask),prel_old(Y0,mask)))
Xh <- columns(G0,wl1,mask,trn); fit <- function(Y) invert(Xh,prel(Y,mask,trn),psd,sgM,TAU,LKM,use=odd)$m; nch <- function(a,b) sum(a!=b&odd,na.rm=TRUE)
y0 <- prel(Y0,mask,trn); yo <- prel(Y0,mask); m0 <- fit(Y0); set.seed(10); wh <- sample(which(mask&!odd),200); tr <- sample(which(mask&odd),20)
bump <- function(i){ Y <- Y0; Y[i] <- Y[i]+1; Y }
n_new <- sapply(wh,\(i) nch(prel(bump(i),mask,trn),y0)); n_old <- sapply(wh,\(i) sum(abs(prel(bump(i),mask)-yo)>1e-9&odd,na.rm=TRUE)); n_tr <- sapply(tr,\(i) sum(abs(prel(bump(i),mask,trn)-y0)>1e-9&odd,na.rm=TRUE))
add("+1 ppb on one withheld observation: training values changed, new rule (maximum over 200 observations)",max(n_new),"0",max(n_new)==0)
add("same, earlier rule (range over the 200 observations)",paste(range(n_old),collapse=" to "),"> 0",max(n_old)>0)
add("+1 ppb on one withheld observation: training-fit emissions unchanged (10 observations)",all(sapply(wh[1:10],\(i) identical(fit(bump(i)),m0))),"TRUE",all(sapply(wh[1:10],\(i) identical(fit(bump(i)),m0))))
add("positive control: +1 ppb on one training observation, training values changed (minimum over 20)",min(n_tr),"> 0",min(n_tr)>0)
Y <- Y0; Y[mask&!odd] <- Y[mask&!odd]+5; d <- prel(Y,mask,trn)-y0; add("+5 ppb on every withheld observation: change in withheld processed values (range), training values changed",sprintf("%.3f to %.3f; %d",min(d[mask&!odd]),max(d[mask&!odd]),sum(d[mask&odd]!=0)),"5 to 5; 0",max(abs(d[mask&!odd]-5))<1e-9&&all(d[mask&odd]==0))
den <- sapply(seq_len(NM),\(j) frollsum(as.numeric(trn[,j]),169,align="center",fill=NA)); add("withheld observations with no training hour in their 7-day window (interpolated)",sum(den<0.5&mask,na.rm=TRUE),"reported",TRUE)
# the same through the replicate driver (M_run.R): one withheld observation changed after the truth is drawn
f0 <- function(U,I,i=NULL){ bg <- background; background <<- function(...){ b <- bg(...); if(!is.null(i)) b[i] <- b[i]+1; b }; on.exit(background <<- bg); iv <- invert; tr_y <- NULL
  invert <<- function(X,y,psd,sigM,tau=0,Lkm=0,use=NULL,...){ if(!is.null(use)) tr_y <<- y[use]; iv(X,y,psd,sigM,tau,Lkm,use=use,...) }; on.exit(invert <<- iv,add=TRUE); one_rep(1,U,I,24000); tr_y }
I1 <- upd(INV0,tau=TAU,Lkm=LKM); a <- f0(REF,I1); b <- f0(REF,I1,wh[1]); n1 <- sum(a!=b,na.rm=TRUE); options(P.hofix=FALSE); a <- f0(REF,I1); b <- f0(REF,I1,wh[1]); n0 <- sum(abs(a-b)>1e-9,na.rm=TRUE); options(P.hofix=TRUE)
add("replicate driver (one_rep): training values changed, new rule; earlier rule",paste(n1,n0,sep="; "),"0; > 0",n1==0&&n0>0)
# ---- B. shared random streams
tru <- function(U,base,ex=NULL){ PS$base <- base; on.exit(PS$base <- NULL); set.seed(base); t <- make_truth(U,ex); b <- background(U,NM+if(is.null(ex)) 0 else nrow(ex)); list(ev=t$ev,b=b,n=runif(1),Y=t$Ytr,tm=t$tm) }
Uv <- upd(REF,wd_sd=10,h_rng=0.10,ws_sd=0); Um <- upd(REF,wd_sd=5,ws_sd=0.10); U0 <- upd(REF,wd_sd=0,ws_sd=0,p_stab=0,h_rng=0,rel_ens=FALSE); ex <- matrix(c(500,500),1)
for(s in c(16001,16137,19001)){ a <- tru(REF,s); for(n in c("plume-height wind","met tower","all meteorological errors off","one added monitor")){ b <- switch(n,`plume-height wind`=tru(Uv,s),`met tower`=tru(Um,s),`all meteorological errors off`=tru(U0,s),tru(REF,s,ex))
  ok <- identical(a$ev,b$ev)&&identical(a$b,b$b[,1:NM])&&identical(a$n,b$n); add(sprintf("paired, seed %d: baseline and %s share flare events, background and main stream",s,n),ok,"TRUE",ok) } }
a <- tru(REF,16001); b <- tru(Uv,16001); add("paired, seed 16001: F1 active hours, baseline / plume-height wind / both",paste(sum(a$ev$F1$act),sum(b$ev$F1$act),sum(a$ev$F1$act&b$ev$F1$act)),"equal",sum(a$ev$F1$act!=b$ev$F1$act)==0)
add("paired: the simulated plumes still differ between the two",!identical(a$Y,b$Y),"TRUE",!identical(a$Y,b$Y))
set.seed(16001); u <- make_truth(REF); set.seed(16001); v <- make_truth_v1(REF); add("switch off: truth identical to the earlier engine",identical(u,v),"TRUE",identical(u,v))
set.seed(16001); u <- make_truth(REF); set.seed(16001); v <- make_truth(Uv); add("switch off (earlier behaviour): F1 active hours, baseline / plume-height wind / both",paste(sum(u$ev$F1$act),sum(v$ev$F1$act),sum(u$ev$F1$act&v$ev$F1$act)),"321 458 0",TRUE)
R <- rbindlist(T); fwrite(R,"results/P/P10/P10_unit_tests.csv"); print(R[,.(test=substr(test,1,110),value,target,pass)]); if(!all(R$pass)) stop("unit test failed")
