# N12: rerun of the N7 satellite-timing rows with N11 T3 assimilation (rules: results/N/N12_rules_frozen.txt). Exploratory.
options(M.nei2023pos=TRUE); source("scripts/M_run.R"); source("scripts/N_interval.R")
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1); mask0 <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM)
part <- "invest"
if(part=="invest"){
  xyr <- function(la,lo) xy(la,lo)
  p1 <- colMeans(rbind(xyr(SRC[src=="F1"]$lat,SRC[src=="F1"]$lon),xyr(SRC[src=="GBR"]$lat,SRC[src=="GBR"]$lon)))
  st <- colMeans(rbind(xyr(SRC[src=="H-25"]$lat,SRC[src=="H-25"]$lon),xyr(SRC[src=="SRU3"]$lat,SRC[src=="SRU3"]$lon)))
  BETW <- matrix((p1+st)/2,1); PERI <- t(sapply(seq(0,300,60),\(b) 1500*c(sin(b*pi/180),cos(b*pi/180))))
  cat("between-groups monitor (m from centre):",round(BETW),"\n")
  v <- fread("data/D/viirs_overpasses.csv"); v[,t:=as.POSIXct(t,tz="UTC")]; v[,hi:=match(as.POSIXct(trunc(t,"hours")),W$t)]; v <- v[!is.na(hi)&usable==TRUE]; OV <- v[,.(clear=any(clear)),by=hi][order(hi)]
  eval(parse(text=readLines("scripts/M07_viirs_sampling.R")[9:18]))
  Umet <- upd(REF,wd_sd=5,ws_sd=0.10); Uvert <- upd(REF,wd_sd=10,h_rng=0.10,ws_sd=0)
  gb <- function(U,rec){ e <- trans_ens(U,50,seed=909,rec=rec); G <- Reduce(`+`,e)/50; rm(e); invisible(gc()); G }
  OH <- OV[clear==TRUE]$hi; FL <- c("F1","GBR","C005")
norm1 <- function(w){ if(sum(w[!bad_h])==0) return(rep(1,nh)); w/mean(w[!bad_h]) }
obs_det <- function(ev){ list(FG=detect(ev$F1$e[OH]+ev$GBR$e[OH]),C005=detect(ev$C005$e[OH])) }   # same detection model as M7
fill_zero <- function(ev){ d <- obs_det(ev); out <- list(); for(f in FL){ k <- if(f=="C005") d$C005 else d$FG; w <- numeric(nh); w[OH] <- as.numeric(k); out[[f]] <- norm1(w) }; out }
fill_carry <- function(ev){ d <- obs_det(ev); out <- list(); for(f in FL){ k <- as.numeric(if(f=="C005") d$C005 else d$FG); idx <- findInterval(seq_len(nh),OH)
  w <- ifelse(idx==0,mean(k),k[pmax(idx,1)]); out[[f]] <- norm1(w) }; out }
# HMM parameters from the generating process (separate simulations, not the replicate's truth)
hmm_par <- function(dc,seed=777){ set.seed(seed); U <- upd(REF,rate_mult=dc[1],dur_med=dc[2])
  S <- lapply(1:60,\(k) lapply(setNames(FL,FL),\(f) gen_events(RATE[[f]],NOM[[f]]*U$flare_k,U)))
  P <- lapply(setNames(FL,FL),\(f){ a <- unlist(lapply(S,\(s) s[[f]]$act)); r <- rle(a); D <- mean(r$lengths[r$values]); pon <- mean(a)
     pd <- mean(unlist(lapply(S,\(s){ e <- if(f=="C005") s$C005$e else s$F1$e+s$GBR$e; a2 <- s[[f]]$act[OH]; d <- detect(e[OH]); if(any(a2)) d[a2] else NULL })))
     c(lam=sum(head(r$values,-1)==FALSE & tail(r$values,-1)==TRUE)/sum(!a),mu=1/D,pon=pon,pd=pd) })
  for(f in c("F1","GBR")){ o <- setdiff(c("F1","GBR"),f); P[[f]]["q"] <- P[[f]]["pd"]*P[[o]]["pon"] }; P$C005["q"] <- 1e-4; P }
fb <- function(obs,p){ # obs: NA except at OH (0/1); 2-state forward-backward, returns P(on)
  A <- matrix(c(1-p["lam"],p["lam"],p["mu"],1-p["mu"]),2,byrow=TRUE); al <- matrix(0,nh,2); a <- c(1-p["pon"],p["pon"])
  for(h in seq_len(nh)){ if(h>1) a <- as.vector(al[h-1,]%*%A); if(!is.na(obs[h])) a <- a*(if(obs[h]==1) c(p["q"],p["pd"]) else c(1-p["q"],1-p["pd"])); a <- a/sum(a); al[h,] <- a }
  b <- c(1,1); po <- numeric(nh); po[nh] <- al[nh,2]
  for(h in (nh-1):1){ e <- if(is.na(obs[h+1])) c(1,1) else if(obs[h+1]==1) c(p["q"],p["pd"]) else c(1-p["q"],1-p["pd"]); b <- as.vector(A%*%(e*b)); b <- b/sum(b); g <- al[h,]*b; po[h] <- g[2]/sum(g) }
  po }
assim <- function(P){ function(ev){ d <- obs_det(ev); out <- list(); vr <- list()
  for(f in FL){ ob <- rep(NA_real_,nh); ob[OH] <- as.numeric(if(f=="C005") d$C005 else d$FG); po <- fb(ob,P[[f]]); k <- 1/mean(po[!bad_h])
    out[[f]] <- po*k; vr[[f]] <- k^2*(po*exp(1)-po^2) }
  attr(out,"wvar") <- vr; out } }
  P <- hmm_par(c(1,6)); print(P)
  cfgs <- list(baseline=list(U=REF,ex=NULL,t="none"),
    `satellite flare timing (assimilated)`=list(U=REF,ex=NULL,t="assim"), `satellite flare timing (perfect hourly, upper bound)`=list(U=REF,ex=NULL,t="hourly"),
    `met tower + timing (assimilated)`=list(U=Umet,ex=NULL,t="assim"), `met tower + timing (perfect hourly, upper bound)`=list(U=Umet,ex=NULL,t="hourly"),
    `all (assimilated timing)`=list(U=Umet,ex=rbind(BETW,PERI),t="assim"), `all (perfect hourly timing, upper bound)`=list(U=Umet,ex=rbind(BETW,PERI),t="hourly"))
  out <- list()
  for(n in names(cfgs)){ c <- cfgs[[n]]; rec <- if(is.null(c$ex)) REC else rbind(REC,c$ex)
    E1r <- E1; G <- gb(c$U,rec); TVc <- ens_var(trans_ens(c$U,20,seed=313,rec=rec),E1)
    I <- upd(INV0,tau=TAU,Lkm=LKM,G=G,trvar=TVc,extra_rec=c$ex,skill=FALSE); if(c$t=="assim") I <- upd(I,wfun=assim(P)); if(c$t=="hourly") I$mode <- "hourly"
    ic <- interval_cfg(I,c$U,rec); r <- run_config(n,c$U,ic$I,200,16000); tb <- pick_tables(r,ic$kind)
    j <- tb$unit[,.(all5=all(truth>=lo95&truth<=hi95)),by=rep][,mean(all5)]
    m <- rbind(metrics(tb$unit)$M,metrics(tb$agg)$M); m[,`:=`(config=n,interval=ic$method,joint_cov95_all5=j)]; out[[n]] <- m; cat(n,"done\n") }
  S <- rbindlist(out); fwrite(S,"results/N/N12_investments_timing.csv")
  N7 <- fread("results/N/N07_investments.csv"); bad <- c("satellite flare timing (VIIRS activity)","met tower + timing","all")
  M <- rbind(N7[!config%in%c(bad,"baseline")][,source_run:="N7"],S[,source_run:="N12"],fill=TRUE); fwrite(M,"results/N/N12_investments_full.csv")
  b7 <- N7[config=="baseline"&el%in%c("TOTAL","STACKS","FLARES","H-25","SRU3","F1")]; b12 <- S[config=="baseline"&el%in%b7$el]
  print(merge(b7[,.(el,rmse7=rmse,cov7=cov95,joint7=joint_cov95_all5)],b12[,.(el,rmse12=rmse,cov12=cov95,joint12=joint_cov95_all5)],by="el")); options(width=220)
  print(S[el%in%c("TOTAL","FLARES","STACKS","H-25","SRU3","F1","C005"),.(config,el,rel_bias=round(rel_bias,2),rmse=round(rmse,1),w95=round(width95,1),cov95=round(cov95,2),joint=round(joint_cov95_all5,2))],nrows=500) }
