# M5c: forward validation of H-25 plume predictions against real SO2 (no inversion). Hours were fixed in M05a before SO2 was read.
source("scripts/M_engine.R")
H <- fread("results/M/M5_selected_hours.csv"); H[,t:=as.POSIXct(t,tz="UTC")]
CT <- fread("results/M/M5_contrast_hours.csv"); CT[,t:=as.POSIXct(t,tz="UTC")]
ih <- which(SRC$src=="H-25"); sH <- spec(ih); rec <- REC
EHs <- EH                                                    # g/s
# ---------- model 1: Gaussian plume (hourly, steady state)
Pp <- fp(sH,MET0,rec)*EHs
# ---------- puff model with time-varying winds
puff_run <- function(rel_hours,wfun,dt=360,track_h=4){ # rel_hours: indices of hours with releases; wfun(i_hour, frac) -> list(u,v) at plume height, cls
  C <- matrix(0,nh,NM); p <- src_params(sH); s0 <- xy(sH$lat,sH$lon)
  steps_h <- 3600/dt
  for(i in rel_hours){ q <- EHs[i]*dt                      # grams per puff
    for(k in 0:(steps_h-1)){ x <- s0[1]; y <- s0[2]; dist <- 0; t_rel <- (i-1)+k/steps_h
      w0 <- wfun(i,k/steps_h); if(is.null(w0)) next
      Fb <- 9.81*p$vs*p$d^2*(p$Ts-288)/(4*p$Ts); He <- p$h+rise(Fb,max(w0$sp,1),w0$cls); hm <- if(W$day[i]) 1500 else 300; if(He>=hm) next
      for(st in 1:(track_h*steps_h)){ tt <- t_rel+st/steps_h; hi <- floor(tt)+1; if(hi>nh) break; w <- wfun(hi,tt-floor(tt)); if(is.null(w)) break
        x <- x+w$u*dt; y <- y+w$v*dt; dist <- dist+sqrt(w$u^2+w$v^2)*dt
        sg <- sig(max(dist,1),w$cls); dx <- rec[,1]-x; dy <- rec[,2]-y; r2 <- dx^2+dy^2
        cz <- exp(-(3-He)^2/(2*sg$sz^2))+exp(-(3+He)^2/(2*sg$sz^2)); if(w$cls<=4 && sg$sz>1.6*hm) cz <- sqrt(2*pi)*sg$sz/hm
        c <- q/((2*pi)^1.5*sg$sy^2*sg$sz)*exp(-r2/(2*sg$sy^2))*cz      # g/m3 instantaneous
        C[hi,] <- C[hi,]+c*1e6/2.62/steps_h } } }           # hour-average ppb
  C }
lin <- function(a,b,f) a+(b-a)*f
uv <- function(wd,ws){ to <- (wd+180)*pi/180; list(u=ws*sin(to),v=ws*cos(to)) }
pH <- function(cls) pexp[cls]
wf_welby <- function(i,f){ j <- min(i+1,nh); if(is.na(W$wd_3001[i])||is.na(W$ws_3001[i])) return(NULL)
  a <- uv(W$wd_3001[i],W$ws_3001[i]); b <- if(is.na(W$wd_3001[j])) a else uv(W$wd_3001[j],W$ws_3001[j]); cls <- MET0$cls[i]
  sc <- (45.7/10)^pH(cls); u <- lin(a$u,b$u,f)*sc; v <- lin(a$v,b$v,f)*sc; list(u=u,v=v,sp=sqrt(u^2+v^2),cls=cls) }
# HRRR winds at plume height (grid-relative -> earth-relative rotation for the Lambert grid, n = sin(38.5 deg))
HR <- if(file.exists("data/M/hrrr_refinery_point.csv")) fread("data/M/hrrr_refinery_point.csv") else NULL
if(!is.null(HR)){ HR[,t:=as.POSIXct(t,tz="UTC")]; HW <- dcast(HR,t~field,value.var="value",fun.aggregate=mean)
  ang <- sin(38.5*pi/180)*(-104.948+97.5)*pi/180
  rot <- function(u,v) list(u=u*cos(ang)+v*sin(ang),v=-u*sin(ang)+v*cos(ang))
  zs <- HW[["HGT:surface"]]; lev <- c("825 mb","800 mb","775 mb","750 mb")
  HWp <- HW[,{ z <- c(10,80,sapply(lev,\(l) get(paste0("HGT:",l))-`HGT:surface`)); uu <- c(`UGRD:10 m above ground`,`UGRD:80 m above ground`,sapply(lev,\(l) get(paste0("UGRD:",l))))
    vv <- c(`VGRD:10 m above ground`,`VGRD:80 m above ground`,sapply(lev,\(l) get(paste0("VGRD:",l)))); ok <- !is.na(z)&!is.na(uu)&z>0
    .(z=list(z[ok]),u=list(uu[ok]),v=list(vv[ok])) },by=t]
  HWp[,hi:=match(t,W$t)]
  r10 <- rot(HW[["UGRD:10 m above ground"]],HW[["VGRD:10 m above ground"]]); wd_h <- (atan2(-r10$u,-r10$v)*180/pi)%%360; ws_h <- sqrt(r10$u^2+r10$v^2)
  ii <- match(HW$t,W$t); dd <- abs(((wd_h-W$wd_3001[ii]+180)%%360)-180); k <- W$ws_3001[ii]>=2&!is.na(dd)
  cat(sprintf("HRRR 10 m vs Welby wind: hours %d; direction |diff| median %.0f deg (ws>=2 m/s, n=%d); speed HRRR/Welby median %.2f\n",length(ii),median(dd[k]),sum(k),median(ws_h/W$ws_3001[ii],na.rm=TRUE))) }
wf_hrrr <- function(i,f){ k <- which(HWp$hi==i); if(!length(k)) return(wf_welby(i,f)); cls <- MET0$cls[i]
  zz <- HWp$z[[k]]; if(length(zz)<2) return(wf_welby(i,f)); p <- src_params(sH); zt <- p$h+100   # nominal plume level ~ stack + 100 m
  u <- approx(zz,HWp$u[[k]],zt,rule=2)$y; v <- approx(zz,HWp$v[[k]],zt,rule=2)$y; r <- rot(u,v); list(u=r$u,v=r$v,sp=sqrt(r$u^2+r$v^2),cls=cls) }
sel <- match(H$t,W$t); rel <- sort(unique(unlist(lapply(sel,\(i) (i-3):(i+3)))))   # releases from 3 h before to 3 h after each selected hour
rel_all <- which(EHs>=0)  # (not used)
cat("Running puff (Welby)...\n"); Pw <- puff_run(rel,wf_welby)
Ph <- if(!is.null(HR)) { cat("Running puff (HRRR)...\n"); puff_run(rel,wf_hrrr) } else NULL
# restrict the steady plume to the same releases for a fair comparison: plume prediction only at selected hours (+3 h windows)
# ---------- observed (pre-processed, linear filter)
mask0 <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM); Yobs <- prel(Y0,mask0)
win <- function(ev) { i <- match(H[ev==evv]$t,W$t); unique(c(sapply(0:3,\(k) i+k))) }
models <- list(plume=Pp,puff_welby=Pw); if(!is.null(Ph)) models$puff_hrrr <- Ph
rows <- list(); evrows <- list()
for(evv in unique(H$ev)){ i <- match(H[ev==evv]$t,W$t); w <- sort(unique(c(i,i+1,i+2,i+3))); w <- w[w<=nh]; set <- H[ev==evv]$set[1]
  ob <- Yobs[w,,drop=FALSE]
  for(mn in names(models)){ pr <- models[[mn]][w,,drop=FALSE]
    io <- colSums(pmax(ob,0),na.rm=TRUE); ip <- colSums(pr)
    pk_p <- apply(pr,2,which.max); pk_o <- apply(ob,2,\(v) if(all(is.na(v))) NA else which.max(v))
    hitm <- which(apply(pr,2,max)>0.5)
    evrows[[length(evrows)+1]] <- data.table(ev=evv,set=set,model=mn,hours=length(i),start=W$t[i[1]],
      pred_int=sum(ip),obs_int=sum(io),top_pred=R0$site[which.max(ip)],top_obs=R0$site[which.max(io)],
      n_mon_pred=sum(ip>1),n_mon_obs=sum(io>3),arrival_lag_h=if(length(hitm)) median(pk_o[hitm]-pk_p[hitm],na.rm=TRUE) else NA_real_)
    rows[[length(rows)+1]] <- data.table(ev=evv,set=set,model=mn,hi=rep(w,NM),site=rep(R0$site,each=length(w)),pred=as.vector(pr),obs=as.vector(ob)) } }
E <- rbindlist(evrows); X <- rbindlist(rows)[!is.na(obs)]
X[,`:=`(day=W$day[hi],ws=W$ws_3001[hi],cls=MET0$cls[hi])]; X[,`:=`(tod=fifelse(day,"day","night"),wsb=fifelse(ws<3,"<3 m/s",">=3 m/s"),stb=fcase(cls<=3,"A-C",cls==4,"D",default="E-F"))]
ev_sum <- function(D) D[,.(monitor_hours=.N,obs_when_pred_hit=round(mean(obs[pred>0.5]),2),n_hit=sum(pred>0.5),obs_when_pred_zero=round(mean(obs[pred<0.05]),2),
   enh_diff=round(mean(obs[pred>0.5])-mean(obs[pred<0.05]),2),r=round(suppressWarnings(cor(pred,obs)),3),
   false_pos=round(mean(obs[pred>0.5]<0.5),2),false_neg=round(mean(pred[obs>2]<0.05),2),n_obs_gt2=sum(obs>2))]
cat("\nMonitor-hour skill (event windows = selected hours + 3 h):\n")
S1 <- X[,ev_sum(.SD),by=.(set,model)]; print(S1)
S2 <- X[set=="evaluation",ev_sum(.SD),by=.(model,split=tod)]; S3 <- X[set=="evaluation",ev_sum(.SD),by=.(model,split=wsb)]; S4 <- X[set=="evaluation",ev_sum(.SD),by=.(model,split=stb)]
cat("\nEvaluation set split by time of day, wind speed, stability:\n"); print(rbind(S2,S3,S4))
cat("\nPer event:\n"); print(E[order(set,ev,model),.(set,ev,start,hours,model,pred_int=round(pred_int,1),obs_int=round(obs_int,1),top_pred,top_obs,n_mon_pred,n_mon_obs,arrival_lag_h)],nrows=200)
cat("\nCorrect-monitor identification (top predicted = top observed):\n"); print(E[,.(events=.N,correct_top=sum(top_pred==top_obs),ratio_obs_to_pred_integral=round(sum(obs_int)/sum(pred_int),2)),by=.(set,model)])
# contrast sets: observed enhancement at monitors the plume model says are downwind of H-25, vs downwind of the flares
fl <- which(SRC$flare); Pf <- Reduce(`+`,lapply(fl,\(i) fp(spec(i),MET0,rec)))   # unit flare footprints summed
CTm <- CT[,{ i <- match(t,W$t); ob <- Yobs[i,,drop=FALSE]; ph <- fp(sH,MET0[i],rec); pf <- Pf[i,,drop=FALSE]
  .(hours=.N,obs_downwind_H25=round(mean(ob[ph>0.01],na.rm=TRUE),2),obs_downwind_flares=round(mean(ob[pf>0.01],na.rm=TRUE),2),obs_upwind_all=round(mean(ob[ph<1e-4&pf<1e-4],na.rm=TRUE),2)) },by=set]
cat("\nContrast sets (operating records only):\n"); print(CTm)
fwrite(S1,"results/M/M5_skill.csv"); fwrite(rbind(S2,S3,S4),"results/M/M5_skill_splits.csv"); fwrite(E,"results/M/M5_events.csv"); fwrite(CTm,"results/M/M5_contrast.csv")
