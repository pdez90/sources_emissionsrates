# P06: headline sharp-plume (S1) and wind-averaged (W) refinery-total biases under three measurement-error definitions x two ppb factors,
# plus SRU3 omitted from the state (group D) under S1 and W. Rules P02 + addendum 3. Args: sigma (double|mad1|trim) ugppb (2.62|2.286)
a <- commandArgs(TRUE); options(P.sigma=a[1],P.ugppb=as.numeric(a[2]),M.nei2023pos=TRUE); source("scripts/M_engine_v2.R")
OUT <- "results/P/P06"; dir.create(OUT,FALSE,TRUE); SEED <- 24000
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1); tvar <- function(U) ens_var(trans_ens(U,20,seed=313),E1)
V0 <- tvar(upd(REF,wd_sd=0)); V20 <- tvar(REF); G20 <- ldG("data/N/Gbar_ref20_nei.rds")
SET <- list(S1=upd(INV0,tau=TAU,Lkm=LKM,trvar=V0), W=upd(INV0,tau=TAU,Lkm=LKM,trvar=V20,G=G20))
SET$`S1, SRU3 omitted (group D)` <- upd(SET$S1,group="D"); SET$`W, SRU3 omitted (group D)` <- upd(SET$W,group="D")
O <- rbindlist(lapply(names(SET),\(k){ r <- run_config(k,REF,SET[[k]],200,SEED); rbind(summ(r),summ(list(gauss=r$total,skill=r$skill)),fill=TRUE)[,case:=k] }),fill=TRUE)
O[,`:=`(sigma=a[1],ug_per_ppb=as.numeric(a[2]))]; fwrite(O,sprintf("%s/P06_%s_%s.csv",OUT,a[1],a[2]))
print(O[el%in%c("TOTAL","C005","GBR","F1","H-25"),.(case,el,bias=round(bias,2),rel_bias=round(rel_bias,4))]); cat("P06 finished\n")
