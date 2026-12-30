# setup.R: engine plus the settings shared by all analyses.
source("scripts/engine.R")
cs <- fread("results/settings/error_correlation.csv"); TAU <- cs$tau_h; LKM <- cs$L_km                      # residual correlation scales
FL <- SRC$src[SRC$flare]; wl1 <- setNames(rep(list(rep(1,nh)),3),FL); E1 <- nominal_e(wl1)                 # constant flare weights, nominal emissions
mask0 <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM)
speed_sd <- fread("results/settings/wind_direction_sd_by_speed.csv"); fsd <- function(ws) speed_sd$sigma[findInterval(ws,speed_sd$lo,all.inside=TRUE)]
tvar <- function(U,rec=REC) ens_var(trans_ens(U,20,seed=313,rec=rec),E1)                                   # transport variance, 20 members
gbar <- function(U,rec=REC,n=50){ e <- trans_ens(U,n,seed=909,rec=rec); G <- Reduce(`+`,e)/n; rm(e); invisible(gc()); G }   # wind-averaged footprints, 50 members
GBAR20 <- "data/cache/wind_averaged_20deg.rds"
anomalies <- function(U,rec=REC){ E <- trans_ens(U,20,seed=313,rec=rec); A <- simplify2array(lapply(E,\(G) Reduce(`+`,lapply(seq_len(NS),\(i) G[,,i]*E1[,i])))); sweep(A,c(1,2),apply(A,c(1,2),mean)) }
# the four inversions compared throughout, all with correlated errors
std_setups <- function(){ V0 <- tvar(upd(REF,wd_sd=0)); V20 <- tvar(REF); B <- upd(INV0,tau=TAU,Lkm=LKM)
  list(sharp_measurement_only=B,sharp=upd(B,trvar=V0),sharp_true_spread=upd(B,trvar=V20),wind_averaged=upd(B,trvar=V20,G=readRDS(GBAR20))) }
both <- function(r,lab) rbind(summ(r),summ(list(gauss=r$total,skill=r$skill)),fill=TRUE)[,case:=lab]
flare_stack <- function(r,lab){ t <- dcast(r$total,rep~el,value.var=c("est","truth")); eF <- t$est_FLARES-t$truth_FLARES; eS <- t$est_STACKS-t$truth_STACKS
  j <- r$gauss[,.(a=all(truth>=lo95&truth<=hi95)),by=rep]; data.table(case=lab,cor_flare_stack=cor(eF,eS),opposite_sign=mean(sign(eF)!=sign(eS)),joint_cov95=mean(j$a)) }
BOOT <- function(I) upd(I,boot=100,bblock=1)                                                              # interval method: 1-day block bootstrap, 100 resamples
put <- function(x,dir,name){ d <- file.path("results",dir); dir.create(d,FALSE,TRUE); fwrite(x,file.path(d,name)) }
