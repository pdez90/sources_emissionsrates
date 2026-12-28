# M7: realistic VIIRS night sampling (simulation only; overpass times and cloud flags from our own granule list, no VNF data).
source("scripts/M_run.R"); t0 <- Sys.time(); set.seed(707)
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); TVr <- ens_var(trans_ens(REF,20,seed=313),nominal_e(wl1))
v <- fread("data/D/viirs_overpasses.csv"); v[,t:=as.POSIXct(t,tz="UTC")]; v[,hi:=match(as.POSIXct(trunc(t,"hours")),W$t)]
v <- v[!is.na(hi)&usable==TRUE]; OV <- v[,.(clear=any(clear)),by=hi][order(hi)]
cat("Night overpasses in the study period:",nrow(OV),"; clear:",sum(OV$clear),"; nights with >=1 clear overpass:",uniqueN(dayi[OV[clear==TRUE]$hi]),"of",nd,"\n")
# detection model: flare must be active at the overpass hour; p(detect) = plogis(log2(e/e50)), e50 = median active-hour emission of that flare
detect <- function(e){ a <- e>0; if(!any(a)) return(rep(FALSE,length(e))); e50 <- median(e[a]); a & (runif(length(e))<plogis(log2(pmax(e,1e-12)/e50))) }
vw <- function(kind,err=NA){ function(ev){
  oh <- OV[clear==TRUE]$hi; out <- list()
  blend <- ev$F1$e+ev$GBR$e                                     # F1 and GBR are one VIIRS detection
  for(g in list(c("F1","GBR"),"C005")){ e <- if(length(g)==2) blend else ev[[g]]$e; det <- detect(e[oh])
    sig <- switch(kind,activity=as.numeric(det),heat=ifelse(det,e[oh]*rlnorm(length(oh),0,log(err)),0),volume=ifelse(det,e[oh]*rlnorm(length(oh),0,log(err)),0))
    dsum <- tapply(sig,dayi[oh],max); dd <- as.integer(names(dsum))
    w <- rep(NA_real_,nd); w[dd] <- dsum; fill <- mean(dsum); w[is.na(w)] <- fill          # nights without a clear overpass: mean
    w <- w[dayi]; if(sum(w[!bad_h])==0) w <- rep(1,nh); w <- w/mean(w[!bad_h]); for(s in g) out[[s]] <- w }
  out[SRC$src[SRC$flare]] } }
Ir <- upd(INV0,tau=TAU,Lkm=LKM,trvar=TVr)
cfg <- list("no VIIRS (constant flare means)"=Ir,
  "VIIRS activity only (detected / not detected)"=upd(Ir,wfun=vw("activity")),
  "VIIRS radiant heat as relative constraint (x2)"=upd(Ir,wfun=vw("heat",2)),
  "VIIRS calibrated volume (x1.5, flare scale prior 40%)"=upd(Ir,wfun=vw("volume",1.5),flare_psd=0.4),
  "reference: perfect hourly timing (M6)"=upd(Ir,mode="hourly"))
out <- list(); tots <- list()
for(n in names(cfg)){ r <- run_config(n,REF,cfg[[n]],200,7000); out[[n]] <- summ(r); tots[[n]] <- summ(list(gauss=r$total,skill=r$skill)); cat(n,"done",format(Sys.time()-t0),"\n") }
S <- rbindlist(out); TT <- rbindlist(tots)
cat("\nPer source (t/yr):\n"); print(fmt(S)[,.(case,el,truth,bias,rel_bias,rmse,width95,cov50,cov95,p_misrank,pair_mis,r_pred)],nrows=300)
cat("\nRefinery total:\n"); print(fmt(TT)[,.(case,truth,bias,rel_bias,rmse,width95,cov95,r_pred)])
fwrite(S,"results/M/M7_viirs.csv"); fwrite(TT,"results/M/M7_total.csv")
