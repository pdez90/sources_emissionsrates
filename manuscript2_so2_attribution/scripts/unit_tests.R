# Unit tests of the engine. Writes results/unit_tests/unit_tests.csv and stops if any test fails.
source("scripts/setup.R"); T <- list(); add <- function(test,value,target,pass) T[[length(T)+1]] <<- data.table(test,value=if(is.numeric(value)) as.character(signif(value,5)) else as.character(value),target,pass)
# ---- sources: independent forward projection (latitude, longitude -> NAD83 / UTM 13N) of the converted positions
fwd <- function(lat,lon,zone=13){ a <- 6378137; f <- 1/298.257222101; e2 <- f*(2-f); ep <- e2/(1-e2); p <- lat*pi/180; l <- (lon-(6*zone-183))*pi/180; N <- a/sqrt(1-e2*sin(p)^2); T <- tan(p)^2; C <- ep*cos(p)^2; A <- l*cos(p)   # Snyder (1987)
  M <- a*((1-e2/4-3*e2^2/64-5*e2^3/256)*p-(3*e2/8+3*e2^2/32+45*e2^3/1024)*sin(2*p)+(15*e2^2/256+45*e2^3/1024)*sin(4*p)-35*e2^3/3072*sin(6*p))
  c(500000+0.9996*N*(A+(1-T+C)*A^3/6+(5-18*T+T^2+72*C-58*ep)*A^5/120),0.9996*(M+N*tan(p)*(A^2/2+(5-T+9*C+4*C^2)*A^4/24+(61-58*T+T^2+600*C-330*ep)*A^6/720))) }
tb <- fread("data/source_table.csv")
if("utm_e_m"%in%names(tb)){ k <- tb[!is.na(utm_e_m)]; d <- sapply(seq_len(nrow(k)),\(i) max(abs(fwd(k$lat[i],k$lon[i])-c(k$utm_e_m[i],k$utm_n_m[i])))); add("source positions: largest difference from the reported UTM coordinates after projecting back (m)",max(d),"< 0.02",max(d)<0.02)
  add("source heights F1, GBR, C005, H-25, SRU3 (m)",paste(SRC$h,collapse=" "),"30.48 76.2 60.35 45.72 45.72",identical(SRC$h,c(30.48,76.2,60.35,45.72,45.72)))
  dd <- xy(SRC$lat,SRC$lon); u <- xy(k$lat,k$lon); add("distance F1 to C005 in the engine's local coordinates against UTM (m)",sqrt(sum((u[1,]-u[2,])^2))-sqrt(diff(k$utm_e_m[1:2])^2+diff(k$utm_n_m[1:2])^2),"within 2",abs(sqrt(sum((u[1,]-u[2,])^2))-sqrt(diff(k$utm_e_m[1:2])^2+diff(k$utm_n_m[1:2])^2))<2) }
# ---- footprint: against the plume equation written out for one hour, 1 g/s
h <- which(!bad_h&MET0$cls==4&MET0$ws>3)[1]; s <- spec(4); to <- (MET0$wd[h]+180)*pi/180; sx <- xy(s$lat,s$lon); r1 <- matrix(sx+2000*c(sin(to),cos(to)),1); u <- MET0$ws[h]*(s$h/10)^0.25; Fb <- 9.81*s$vs*s$d^2*(s$Ts-288)/(4*s$Ts); He <- s$h+21.425*Fb^0.75/u
sy <- 0.16*2000/sqrt(1.8); sz <- 0.14*2000/sqrt(1.6); hand <- 1e6/(2*pi*u*sy*sz)*(exp(-(3-He)^2/(2*sz^2))+exp(-(3+He)^2/(2*sz^2)))/2.286; v <- fp(s,MET0[h],r1)[1,1]
add("H-25 plume centreline, 2 km downwind, neutral hour: engine / hand calculation",v/hand,"1",abs(v/hand-1)<1e-6)
add("measurement-error SD, all nine monitors (minimum, ppb)",min(SIGM),"> 0.05",min(SIGM)>0.05)
# ---- truncated-normal sampler and detection rules
set.seed(20261228)
for(mu in c(-8,-3,0,3,8)){ d <- tmvn_gibbs(mu,matrix(1),4000); ex <- mu+dnorm(-mu)/pnorm(mu); add(sprintf("truncated normal, mu = %+d sd: draw mean",mu),mean(d),sprintf("%.4f",ex),abs(mean(d)-ex)<0.05*max(ex,0.2)); add(sprintf("truncated normal, mu = %+d sd: share of exact zeros",mu),mean(d==0),"0",mean(d==0)==0) }
d <- tmvn_gibbs(c(-8,2),matrix(c(1,0.5,0.5,1),2),4000); add("bivariate truncated normal, mu = (-8, 2): smallest draw",min(d),"> 0",min(d)>0)
o <- ints(NULL,NULL,"z",0,draws=matrix(abs(rnorm(2000,0,0.1)),ncol=1)); add("P(> 1 t/yr) for draws |N(0, 0.1)|",o$p_gt1,"0",o$p_gt1==0); o <- ints(0.5,1,"z",0); add("one-sided lower bound, mean 0.5, sd 1",o$lo95_1s,"-1.1449",abs(o$lo95_1s+1.1449)<1e-3)
# ---- bootstrap against the known posterior SD, one series with noise SD 1
x <- rnorm(nh); bt <- function(miss,tau=0){ e <- if(tau>0) as.vector(arima.sim(list(ar=exp(-1/tau)),nh))*sqrt(1-exp(-2/tau)) else rnorm(nh); y <- 2*x+e; if(miss) y[dayi%%5%in%c(1,3)] <- NA
  iv <- invert(matrix(x,nh,1),matrix(y,nh,1),psd=1e3,sigM=matrix(1,nh,1),tau=tau,boot=500); sd(as.vector(iv$boot))/sqrt(iv$P[1,1]) }
for(k in list(list("40% of days missing",TRUE,0),list("fully observed",FALSE,0),list("AR(1) errors, tau 5 h, 40% of days missing",TRUE,5))){ r <- bt(k[[2]],k[[3]]); add(paste0("bootstrap SD / posterior SD, ",k[[1]]),r,"0.9 to 1.1",abs(r-1)<0.1) }
# ---- held-out split: withheld (even-day) observations must not reach the training data
odd <- matrix(rep(dayi%%2==1,NM),nh,NM); trn <- mask0&odd; sg <- matrix(rep(SIGM,each=nh),nh,NM); psd <- grp_psd(GROUPS$E); Xh <- columns(G0,wl1,mask0,trn); fit <- \(Y) invert(Xh,prel(Y,mask0,trn),psd,sg,TAU,LKM,use=odd)$m
y0 <- prel(Y0,mask0,trn); m0 <- fit(Y0); set.seed(10); wh <- sample(which(mask0&!odd),200); tr <- sample(which(mask0&odd),20); bump <- \(i){ Y <- Y0; Y[i] <- Y[i]+1; Y }
n <- sapply(wh,\(i) sum(prel(bump(i),mask0,trn)!=y0&odd,na.rm=TRUE)); add("+1 ppb on one withheld observation: training values changed (maximum over 200)",max(n),"0",max(n)==0)
ok <- all(sapply(wh[1:10],\(i) identical(fit(bump(i)),m0))); add("the same: training-fit emissions unchanged (10 observations)",ok,"TRUE",ok)
n <- sapply(tr,\(i) sum(abs(prel(bump(i),mask0,trn)-y0)>1e-9&odd,na.rm=TRUE)); add("positive control, +1 ppb on one training observation: training values changed (minimum over 20)",min(n),"> 0",min(n)>0)
Y <- Y0; Y[mask0&!odd] <- Y[mask0&!odd]+5; d <- prel(Y,mask0,trn)-y0; add("+5 ppb on every withheld observation: smallest and largest change in withheld values; training values changed",sprintf("%.3f, %.3f; %d",min(d[mask0&!odd]),max(d[mask0&!odd]),sum(d[mask0&odd]!=0)),"5, 5; 0",max(abs(d[mask0&!odd]-5))<1e-9&&all(d[mask0&odd]==0))
one <- function(i=NULL){ bg <- background; background <<- function(...){ b <- bg(...); if(!is.null(i)) b[i] <- b[i]+1; b }; iv <- invert; got <- NULL; invert <<- function(X,y,psd,sigM,tau=0,Lkm=0,use=NULL,...){ if(!is.null(use)) got <<- y[use]; iv(X,y,psd,sigM,tau,Lkm,use=use,...) }
  on.exit({ background <<- bg; invert <<- iv }); one_rep(1,REF,upd(INV0,tau=TAU,Lkm=LKM),24000); got }
n <- sum(one()!=one(wh[1]),na.rm=TRUE); add("the same through one simulated replicate: training values changed",n,"0",n==0)
# ---- paired random streams: configurations that share a seed share flare events and background
tru <- function(U,base,ex=NULL){ PS$base <- base; on.exit(PS$base <- NULL); set.seed(base); t <- make_truth(U,ex); b <- background(U,NM+if(is.null(ex)) 0 else nrow(ex)); list(ev=t$ev,b=b,n=runif(1),Y=t$Ytr) }
CF <- list(`plume-height wind`=list(upd(REF,wd_sd=10,h_rng=0.10,ws_sd=0)),`met tower`=list(upd(REF,wd_sd=5,ws_sd=0.10)),`all transport errors off`=list(upd(REF,wd_sd=0,ws_sd=0,p_stab=0,h_rng=0,rel_ens=FALSE)),`one added monitor`=list(REF,matrix(c(500,500),1)))
for(s in c(16001,16137,19001)){ a <- tru(REF,s); for(n in names(CF)){ b <- do.call(tru,c(list(CF[[n]][[1]],s),if(length(CF[[n]])>1) list(CF[[n]][[2]]))); ok <- identical(a$ev,b$ev)&&identical(a$b,b$b[,1:NM])&&identical(a$n,b$n); add(sprintf("paired streams, seed %d: existing network and %s share events, background and main stream",s,n),ok,"TRUE",ok) } }
b <- tru(CF[[1]][[1]],19001); add("paired streams: the plumes of the two still differ",!identical(a$Y,b$Y),"TRUE",!identical(a$Y,b$Y))
R <- rbindlist(T); put(R,"unit_tests","unit_tests.csv"); options(width=200); print(R[,.(test=substr(test,1,115),value,target,pass)]); cat(sum(R$pass),"of",nrow(R),"tests pass\n"); if(!all(R$pass)) stop("unit test failed")
