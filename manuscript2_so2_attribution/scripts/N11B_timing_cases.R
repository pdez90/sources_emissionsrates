# N11 part B: flare-timing cases (rules: results/N/N11_rules_frozen.txt). Exploratory, simulation only.
options(M.nei2023pos=TRUE); source("scripts/M_run.R"); source("scripts/N_interval.R"); t0 <- Sys.time()
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1)
v <- fread("data/D/viirs_overpasses.csv"); v[,t:=as.POSIXct(t,tz="UTC")]; v[,hi:=match(as.POSIXct(trunc(t,"hours")),W$t)]; v <- v[!is.na(hi)&usable==TRUE]; OV <- v[,.(clear=any(clear)),by=hi][order(hi)]
eval(parse(text=readLines("scripts/M07_viirs_sampling.R")[9:18]))      # detect(), vw() (= T2c day-fill)
OH <- OV[clear==TRUE]$hi; FL <- c("F1","GBR","C005")
sp <- fread("results/N/N01_speed_sigma.csv"); fsd <- function(ws) sp$sigma[findInterval(ws,sp$lo,all.inside=TRUE)]
Us <- upd(REF,wd_fun=fsd,tgt=list(F1=4,GBR=2,C005=4))
DUTY <- list(`rare-short`=c(0.25,2),baseline=c(1,6),frequent=c(4,12))
norm1 <- function(w){ if(sum(w[!bad_h])==0) return(rep(1,nh)); w/mean(w[!bad_h]) }
obs_det <- function(ev){ list(FG=detect(ev$F1$e[OH]+ev$GBR$e[OH]),C005=detect(ev$C005$e[OH])) }   # same detection model as M7
fill_zero <- function(ev){ d <- obs_det(ev); out <- list(); for(f in FL){ k <- if(f=="C005") d$C005 else d$FG; w <- numeric(nh); w[OH] <- as.numeric(k); out[[f]] <- norm1(w) }; out }
fill_carry <- function(ev){ d <- obs_det(ev); out <- list(); for(f in FL){ k <- as.numeric(if(f=="C005") d$C005 else d$FG); idx <- findInterval(seq_len(nh),OH)
  w <- ifelse(idx==0,mean(k),k[pmax(idx,1)]); out[[f]] <- norm1(w) }; out }
# HMM parameters from the generating process (separate simulations, not the replicate's truth)
hmm_par <- function(dc,seed=777){ set.seed(seed); U <- upd(Us,rate_mult=dc[1],dur_med=dc[2])
  S <- lapply(1:60,\(k) lapply(setNames(FL,FL),\(f) gen_events(RATE[[f]],U$tgt[[f]],U)))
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
TVs <- ens_var(trans_ens(Us,20,seed=313),E1); TV0 <- ens_var(trans_ens(upd(REF,wd_sd=0),20,seed=313),E1)
Gs <- { e <- trans_ens(Us,50,seed=909); G <- Reduce(`+`,e)/50; rm(e); invisible(gc()); G }
PL <- list(sharp=list(G=G0,tv=TV0),`wind-averaged`=list(G=Gs,tv=TVs))
cells <- c(lapply(names(DUTY),\(d) list(duty=d,zero=FALSE)),list(list(duty="baseline",zero=TRUE)))
NR <- as.integer(Sys.getenv("N11_NREP","200")); if(NR<200){ cells <- cells[2]; rf <- "/dev/null" } else rf <- "results/N/N11_timing_reps.rds"
out <- list(); reps <- list()
for(cl in cells){ dc <- DUTY[[cl$duty]]; P <- hmm_par(dc); Ut <- upd(Us,rate_mult=dc[1],dur_med=dc[2]); if(cl$zero) Ut$tgt$C005 <- 0
  cat(cl$duty,if(cl$zero) "(C005 zero)","HMM:",sprintf("%s lam %.4f mu %.3f pon %.3f pd %.2f q %.3f;",FL,sapply(P,`[`,"lam"),sapply(P,`[`,"mu"),sapply(P,`[`,"pon"),sapply(P,`[`,"pd"),sapply(P,`[`,"q")),"\n")
  TC <- list(`T0 none`=list(mode="none"),`T1 perfect hourly`=list(mode="hourly"),`T2a naive zero-fill`=list(wfun=fill_zero),
    `T2b naive carry-forward`=list(wfun=fill_carry),`T2c M7 day-fill`=list(wfun=vw("activity")),`T3 assimilation`=list(wfun=assim(P)))
  for(pn in names(PL)) for(tn in names(TC)){ I <- upd(INV0,tau=TAU,Lkm=LKM,G=PL[[pn]]$G,trvar=PL[[pn]]$tv,skill=FALSE,boot=100,bblock=1)
    if(!is.null(TC[[tn]]$mode)) I$mode <- TC[[tn]]$mode; if(!is.null(TC[[tn]]$wfun)) I$wfun <- TC[[tn]]$wfun
    lab <- paste(cl$duty,if(cl$zero) "C005=0" else "LOW",pn,tn,sep=" | "); r <- run_config(lab,Ut,I,NR,11000)
    reps[[lab]] <- list(unit=r$boot,agg=r$boot_total)
    m <- rbind(metrics(r$boot)$M,metrics(r$boot_total)$M,fill=TRUE)
    if(cl$zero){ z <- r$boot[el=="C005"]; m[el=="C005",`:=`(false_detect=mean(z$lo95>0),mean_est=mean(z$est))] }
    m[,`:=`(duty=cl$duty,truth_case=if(cl$zero) "C005 = 0" else "LOW",plume=pn,timing=tn)]; out[[lab]] <- m; cat(lab,"done",format(Sys.time()-t0),"\n") }
  if(NR>=200){ saveRDS(reps,rf); fwrite(rbindlist(out,fill=TRUE),"results/N/N11_timing_cases.csv") } }
S <- rbindlist(out,fill=TRUE); if(NR>=200) fwrite(S,"results/N/N11_timing_cases.csv"); options(width=230)
print(S[el%in%c("TOTAL","FLARES","STACKS","F1","C005"),.(duty,truth_case,plume,timing,el,rel_bias=round(rel_bias,2),rmse=round(rmse,1),cov95=round(cov95,2))],nrows=1000)
if("false_detect"%in%names(S)) print(S[!is.na(false_detect),.(plume,timing,false_detect,mean_est=round(mean_est,2))])
