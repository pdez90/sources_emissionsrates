# Forward predictions of H-25 SO2 at the nine monitors for the event hours (no inversion): Gaussian plume, wind-averaged plume (10 and 20 degrees)
# and a Gaussian puff model with hourly changing Welby winds. Writes results/forward_models/predictions.rds (contains CCND observations; not redistributed).
source("scripts/setup.R"); ih <- which(SRC$src=="H-25"); sH <- spec(ih)
puff_run <- function(rel_hours,wfun,dt=360,track_h=4){ C <- matrix(0,nh,NM); p <- src_params(sH); s0 <- xy(sH$lat,sH$lon); steps_h <- 3600/dt
  for(i in rel_hours){ q <- EH[i]*dt                              # grams per puff
    for(k in 0:(steps_h-1)){ x <- s0[1]; y <- s0[2]; dist <- 0; t_rel <- (i-1)+k/steps_h; w0 <- wfun(i,k/steps_h); if(is.null(w0)) next
      Fb <- 9.81*p$vs*p$d^2*(p$Ts-288)/(4*p$Ts); He <- p$h+rise(Fb,max(w0$sp,1),w0$cls); hm <- if(W$day[i]) 1500 else 300; if(He>=hm) next
      for(st in 1:(track_h*steps_h)){ tt <- t_rel+st/steps_h; hi <- floor(tt)+1; if(hi>nh) break; w <- wfun(hi,tt-floor(tt)); if(is.null(w)) break
        x <- x+w$u*dt; y <- y+w$v*dt; dist <- dist+sqrt(w$u^2+w$v^2)*dt; sg <- sig(max(dist,1),w$cls); r2 <- (REC[,1]-x)^2+(REC[,2]-y)^2
        cz <- exp(-(3-He)^2/(2*sg$sz^2))+exp(-(3+He)^2/(2*sg$sz^2)); if(w$cls<=4 && sg$sz>1.6*hm) cz <- sqrt(2*pi)*sg$sz/hm
        C[hi,] <- C[hi,]+q/((2*pi)^1.5*sg$sy^2*sg$sz)*exp(-r2/(2*sg$sy^2))*cz*1e6/UGPPB/steps_h } } }          # hour-average ppb
  C }
uv <- function(wd,ws){ to <- (wd+180)*pi/180; list(u=ws*sin(to),v=ws*cos(to)) }; lin <- function(a,b,f) a+(b-a)*f
wf_welby <- function(i,f){ j <- min(i+1,nh); if(is.na(W$wd_3001[i])||is.na(W$ws_3001[i])) return(NULL)
  a <- uv(W$wd_3001[i],W$ws_3001[i]); b <- if(is.na(W$wd_3001[j])) a else uv(W$wd_3001[j],W$ws_3001[j]); cls <- MET0$cls[i]
  sc <- (sH$h/10)^pexp[cls]; u <- lin(a$u,b$u,f)*sc; v <- lin(a$v,b$v,f)*sc; list(u=u,v=v,sp=sqrt(u^2+v^2),cls=cls) }
Yobs <- prel(Y0,mask0); rd <- \(f) fread(file.path("data/h25_events",f))[,t:=as.POSIXct(t,tz="UTC")]
H <- rbind(rd("selected_hours.csv")[,.(t,set,ev=paste0(substr(set,1,1),"_",ev))],rd("reserved_hours.csv")[,.(t,set="reserved",ev=paste0("r_",ev))]); H[,i:=match(t,W$t)]
avgH <- function(sd,nmem=50){ U <- upd(REF,wd_sd=sd); L <- mclapply(seq_len(nmem),\(k){ set.seed(505000+k); m <- truth_met(U); fp(draw_release(ih,U),m,REC,runif(1,1-U$h_rng,1+U$h_rng)) },mc.cores=NCORE); Reduce(`+`,L)/nmem*EH }
rel <- sort(unique(unlist(lapply(H$i,\(i) (i-3):(i+3))))); rel <- rel[rel>=1&rel<=nh]
models <- list(`Gaussian plume`=G0[,,ih]*EH,`Wind-averaged 10`=avgH(10),`Wind-averaged 20`=avgH(20),Puff=puff_run(rel,wf_welby))
X <- rbindlist(lapply(unique(H$ev),\(e){ ii <- H[ev==e]$i; w <- sort(unique(c(ii,ii+1,ii+2,ii+3))); w <- w[w<=nh]; rbindlist(lapply(names(models),\(mn) data.table(ev=e,set=H[ev==e]$set[1],model=mn,hi=rep(w,NM),site=rep(R0$site,each=length(w)),pred=as.vector(models[[mn]][w,]),obs=as.vector(Yobs[w,])))) }))[!is.na(obs)]
dir.create("results/forward_models",FALSE,TRUE); X[,t:=W$t[hi]]; saveRDS(X,"results/forward_models/predictions.rds"); cat(uniqueN(X$ev),"events,",nrow(X)/length(models),"monitor-hours\n")
