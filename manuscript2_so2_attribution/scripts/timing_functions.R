# timing_functions.R: what a night-time satellite sensor would see of each flare, and five ways to turn it into hourly flare weights.
v <- fread("data/satellite/viirs_overpasses.csv"); v[,t:=as.POSIXct(t,tz="UTC")]; v[,hi:=match(as.POSIXct(trunc(t,"hours")),W$t)]; v <- v[!is.na(hi)&usable==TRUE]
OH <- v[,.(clear=any(clear)),by=hi][order(hi)][clear==TRUE]$hi                 # hours with a clear night overpass
KEEP_OFF <- FALSE                                                              # a flare never detected: FALSE = constant activity, TRUE = kept inactive
norm1 <- function(w){ if(sum(w[!bad_h])==0) return(rep(if(KEEP_OFF) 0 else 1,nh)); w/mean(w[!bad_h]) }
# detection needs the flare to be active in the overpass hour; probability 50% at the median active-hour emission. F1 and GBR are one detection.
detect <- function(e){ a <- e>0; if(!any(a)) return(rep(FALSE,length(e))); e50 <- median(e[a]); a & (runif(length(e))<plogis(log2(pmax(e,1e-12)/e50))) }
obs_det <- function(ev) list(FG=detect(ev$F1$e[OH]+ev$GBR$e[OH]),C005=detect(ev$C005$e[OH]))
per_flare <- function(d,f) as.numeric(if(f=="C005") d$C005 else d$FG)
fill_zero <- function(ev){ d <- obs_det(ev); sapply(FL,\(f){ w <- numeric(nh); w[OH] <- per_flare(d,f); norm1(w) },simplify=FALSE) }
fill_carry <- function(ev){ d <- obs_det(ev); sapply(FL,\(f){ k <- per_flare(d,f); idx <- findInterval(seq_len(nh),OH); norm1(ifelse(idx==0,mean(k),k[pmax(idx,1)])) },simplify=FALSE) }
fill_day <- function(ev){ d <- obs_det(ev); sapply(FL,\(f){ x <- tapply(per_flare(d,f),dayi[OH],max); w <- rep(mean(x),nd); w[as.integer(names(x))] <- x; norm1(w[dayi]) },simplify=FALSE) }
# two-state hidden Markov model per flare; its parameters come from separate simulations of the event process, not from the replicate's truth
hmm_par <- function(dc,seed=777){ set.seed(seed); U <- upd(REF,rate_mult=dc[1],dur_med=dc[2])
  S <- lapply(1:60,\(k) lapply(setNames(FL,FL),\(f) gen_events(RATE[[f]],NOM[[f]]*U$flare_k,U)))
  P <- lapply(setNames(FL,FL),\(f){ a <- unlist(lapply(S,\(s) s[[f]]$act)); r <- rle(a); D <- mean(r$lengths[r$values]); pon <- mean(a)
     pd <- mean(unlist(lapply(S,\(s){ e <- if(f=="C005") s$C005$e else s$F1$e+s$GBR$e; a2 <- s[[f]]$act[OH]; d <- detect(e[OH]); if(any(a2)) d[a2] else NULL })))
     c(lam=sum(head(r$values,-1)==FALSE & tail(r$values,-1)==TRUE)/sum(!a),mu=1/D,pon=pon,pd=pd) })
  for(f in c("F1","GBR")){ o <- setdiff(c("F1","GBR"),f); P[[f]]["q"] <- P[[f]]["pd"]*P[[o]]["pon"] }; P$C005["q"] <- 1e-4; P }
fb <- function(obs,p){ # forward-backward; obs is NA except at overpass hours (0/1); returns P(active) for every hour
  A <- matrix(c(1-p["lam"],p["lam"],p["mu"],1-p["mu"]),2,byrow=TRUE); al <- matrix(0,nh,2); a <- c(1-p["pon"],p["pon"])
  for(h in seq_len(nh)){ if(h>1) a <- as.vector(al[h-1,]%*%A); if(!is.na(obs[h])) a <- a*(if(obs[h]==1) c(p["q"],p["pd"]) else c(1-p["q"],1-p["pd"])); a <- a/sum(a); al[h,] <- a }
  b <- c(1,1); po <- numeric(nh); po[nh] <- al[nh,2]
  for(h in (nh-1):1){ e <- if(is.na(obs[h+1])) c(1,1) else if(obs[h+1]==1) c(p["q"],p["pd"]) else c(1-p["q"],1-p["pd"]); b <- as.vector(A%*%(e*b)); b <- b/sum(b); g <- al[h,]*b; po[h] <- g[2]/sum(g) }
  po }
assim <- function(P) function(ev){ d <- obs_det(ev); out <- list(); vr <- list()     # weight = P(active); its uncertainty is added to the observation error
  for(f in FL){ ob <- rep(NA_real_,nh); ob[OH] <- per_flare(d,f); po <- fb(ob,P[[f]]); k <- 1/mean(po[!bad_h]); out[[f]] <- po*k; vr[[f]] <- k^2*(po*exp(1)-po^2) }
  attr(out,"wvar") <- vr; out }
