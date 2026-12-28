# P10: source groupings A-E with the corrected engine (rules results/P/P10/P10_rules_addendum2.txt). Settings and seeds as P06 (trim, 2.286).
# Writes P10_groupings.csv (bias, RMSE per element), P10_groupings_verdicts.csv and P10_groupings_reps.csv (one row per replicate and sum).
options(P.sigma="trim",P.ugppb=2.286,M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); OUT <- "results/P/P10"; SEED <- 24000; NR <- 200
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1); tvar <- function(U) ens_var(trans_ens(U,20,seed=313),E1)
V0 <- tvar(upd(REF,wd_sd=0)); V20 <- tvar(REF); G20 <- ldG("data/N/Gbar_ref20_nei.rds")
SET <- list(W=upd(INV0,tau=TAU,Lkm=LKM,trvar=V20,G=G20),S1=upd(INV0,tau=TAU,Lkm=LKM,trvar=V0))
lab <- c(A="whole refinery",B="flares | stacks",C="F1+GBR | C005 | H-25+SRU3",D="F1, GBR, C005, H-25 (SRU3 omitted)",E="all five separately")
FL <- SRC$src[SRC$flare]; ALL5 <- sum(NOM); R <- list()
for(s in names(SET)) for(g in names(lab)){ r <- run_config(paste(s,g),REF,upd(SET[[s]],group=g),NR,SEED)
  x <- r$gauss[,.(rep,el,truth,est)][!el%in%c("FLARES","STACKS","TOTAL")]; mem <- strsplit(x$el,"+",fixed=TRUE)
  x[,cls:=sapply(mem,\(m) if(all(m%in%FL)) "FLARES" else if(!any(m%in%FL)) "STACKS" else "MIXED")]; stopifnot(x[,uniqueN(rep)]==NR)
  y <- if(g%in%c("B","C","E")) x[,.(truth=sum(truth),est=sum(est)),by=.(rep,el=cls)] else NULL
  tt <- x[,.(el="TOTAL",truth=sum(truth),est=sum(est)),by=rep]; z <- if(g=="D") x[,.(el="TOTAL vs all five sources",truth=sum(truth)+NOM[["SRU3"]],est=sum(est)),by=rep] else NULL
  if(g=="B") x <- x[0]   # its elements are the two sums
  R[[paste(s,g)]] <- rbind(x[,.(rep,el,truth,est)],y,tt,z)[,`:=`(setup=s,grouping=g,contents=lab[[g]])]; cat(s,g,"done\n") }
D <- rbindlist(R)[,err:=est-truth]
O <- D[,.(truth=mean(truth),bias=mean(err),bias_se=sd(err)/sqrt(.N),error_sd=sd(err),rmse=sqrt(mean(err^2)),n_rep=.N),by=.(setup,grouping,contents,el)]
S <- dcast(D[el%in%c("FLARES","STACKS","TOTAL")],setup+grouping+rep~el,value.var="err"); set.seed(1919); I <- replicate(2000,sample.int(NR,replace=TRUE)); rm_ <- \(e) sqrt(mean(e^2)); se <- \(v) sd(v)/sqrt(length(v))
V <- rbindlist(lapply(split(S,by=c("setup","grouping"),sorted=TRUE),\(d){ e <- S[setup==d$setup[1]&grouping=="E"][order(rep)]; d <- d[order(rep)]; k <- !anyNA(d$FLARES)
  bs <- apply(I,2,\(i) rm_(e$TOTAL[i])-rm_(d$TOTAL[i])); pres <- if(k) mean(d$FLARES)>2*se(d$FLARES)&&mean(d$STACKS)< -2*se(d$STACKS) else NA
  gain <- \(a,b){ s1 <- sign(mean(a)); s2 <- sign(mean(b)); q <- s1*a-s2*b; c(mean(q),sd(q)/sqrt(length(q))) }; gf <- if(k) gain(e$FLARES,d$FLARES) else c(NA,NA); gs <- if(k) gain(e$STACKS,d$STACKS) else c(NA,NA)
  data.table(setup=d$setup[1],grouping=d$grouping[1],contents=lab[[d$grouping[1]]],flare_bias=mean(d$FLARES),stack_bias=mean(d$STACKS),total_bias=mean(d$TOTAL),total_rmse=rm_(d$TOTAL),
    flare_stack_error_cor=if(k) cor(d$FLARES,d$STACKS) else NA_real_,share_flares_high_stacks_low=if(k) mean(d$FLARES>0&d$STACKS<0) else NA_real_,compensating_error_present=pres,
    flare_abs_bias_reduction_vs_E=gf[1],flare_reduction_se=gf[2],stack_abs_bias_reduction_vs_E=gs[1],stack_reduction_se=gs[2],reduces=if(k) pres&&gf[1]>2*gf[2]&&gs[1]>2*gs[2] else NA,removes=if(k) !pres else NA,
    total_rmse_gain_vs_E=if(d$grouping[1]=="D") NA_real_ else rm_(e$TOTAL)-rm_(d$TOTAL),gain_se=if(d$grouping[1]=="D") NA_real_ else sd(bs)) }))
# reference check: E must reproduce the P06 headline rows
P <- fread("results/P/P06/P06_trim_2.286.csv"); chk <- merge(O[grouping=="E",.(setup,el,bias,rmse)],P[,.(setup=case,el,b0=bias,r0=rmse)],by=c("setup","el")); stopifnot(nrow(chk)==16,max(abs(chk$bias-chk$b0),abs(chk$rmse-chk$r0))<1e-9)
fwrite(O,file.path(OUT,"P10_groupings.csv")); fwrite(V,file.path(OUT,"P10_groupings_verdicts.csv")); fwrite(D[el%in%c("FLARES","STACKS","TOTAL"),.(setup,grouping,rep,el,truth,est)],file.path(OUT,"P10_groupings_reps.csv"))
options(width=250); print(O[,lapply(.SD,\(x) if(is.numeric(x)) round(x,2) else x)],nrows=80); print(V[,lapply(.SD,\(x) if(is.numeric(x)) round(x,2) else x)]); cat("E reproduces P06; P10 groupings finished\n")
