# P07: one row per number printed in manuscript 2, under the final settings (one trimmed SD for all nine monitors, 2.286 ug/m3 per ppb)
# and the single-MAD variant where it was run.
# Writes results/P/P07/P07_paper_numbers.csv. Reads only result files; numbers that cannot be traced to a result file say so.
suppressMessages({library(data.table); library(pROC)}); dir.create("results/P/P07",FALSE,TRUE); P8 <- "results/P/P08"
rows <- list(); add <- function(sec,q,old,new,mad1=NA,src="",note="") rows[[length(rows)+1]] <<- data.table(section=sec,quantity=q,old_printed=as.character(old),
  new_trimmed_sd=as.character(new),new_single_mad=as.character(mad1),source_file=src,note=note)
rf <- function(f) if(file.exists(f)) fread(f) else NULL
pc <- function(x,d=0) if(length(x)==0||all(is.na(x))) NA_character_ else sprintf(paste0("%+.",d,"f%%"),100*x)
pu <- function(x,d=0) if(length(x)==0||all(is.na(x))) NA_character_ else sprintf(paste0("%.",d,"f%%"),100*x)   # unsigned share
nm <- function(x,d=0) if(length(x)==0||all(is.na(x))) NA_character_ else sprintf(paste0("%.",d,"f"),x)
sg <- function(x,d=0) if(length(x)==0||all(is.na(x))) NA_character_ else sprintf(paste0("%+.",d,"f"),x)
rng <- function(x,f=pc,d=0) if(length(x)==0||all(is.na(x))) NA_character_ else paste(f(min(x),d),"to",f(max(x),d))
S <- list(trim=rf(file.path(P8,"P08_setups_trim.csv")),mad1=rf(file.path(P8,"P08_setups_mad1.csv")))
FS <- list(trim=rf(file.path(P8,"P08_setups_flare_stack_trim.csv")),mad1=rf(file.path(P8,"P08_setups_flare_stack_mad1.csv")))
sv <- function(k,cs,e,col="rel_bias") { d <- S[[k]]; if(is.null(d)) return(NA_real_); d[case==cs&el==e][[col]][1] }
fs <- function(k,cs,col) { d <- FS[[k]]; if(is.null(d)) return(NA_real_); d[case==cs][[col]][1] }
P5i <- fread("results/P/P05/P05_investments_v2.csv"); P5t <- fread("results/P/P05/P05_timing_cases_v2.csv")
P3d <- fread("results/P/P03/P03d_coverage_v2.csv"); P3b <- fread("results/P/P03/P03b_nonneg_v2.csv"); P3p <- fread("results/P/P03/P03pt_perfect_transport_v2.csv")
P4p <- fread("results/P/P04/P04_N18_performance_v2.csv"); P4n <- fread("results/P/P04/P04_N10_performance_v2.csv"); P4c <- fread("results/P/P04/P04_N18_calibration_v2.csv")
sk <- fread("results/N/aermod_return/N17_skill.csv")

# ---------------- ABSTRACT
add("Abstract","reserved-set rank correlation, range over models","0.08 to 0.18","0.08 to 0.18 (unchanged)",NA,"results/N/aermod_return/N17_skill.csv","Spearman ranks do not depend on the engine or the ppb factor")
add("Abstract","refinery-total bias, reference Gaussian (S1)","-93%",pc(sv("trim","S1","TOTAL")),pc(sv("mad1","S1","TOTAL")),"results/P/P08/P08_setups_<rule>.csv")
add("Abstract","total bias range across three transport-error representations (S0, S1, S2)","-49 to -93%",
  rng(sapply(c("S0","S1","S2"),\(k) sv("trim",k,"TOTAL"))),rng(sapply(c("S0","S1","S2"),\(k) sv("mad1",k,"TOTAL"))),"results/P/P08/P08_setups_<rule>.csv","S0 measurement error only, S1 reference, S2 true wind spread")
add("Abstract","total bias, wind-averaged 20 deg (W)","-3%",pc(sv("trim","W","TOTAL")),pc(sv("mad1","W","TOTAL")),"results/P/P08/P08_setups_<rule>.csv")
add("Abstract","flare-sum bias, W (t/yr; 'nearly fivefold')","+38 t/yr (nearly fivefold)",
  sprintf("%s t/yr (x%.1f of truth)",sg(sv("trim","W","FLARES","bias")),1+sv("trim","W","FLARES","bias")/sv("trim","W","FLARES","truth")),
  sprintf("%s t/yr (x%.1f)",sg(sv("mad1","W","FLARES","bias")),1+sv("mad1","W","FLARES","bias")/sv("mad1","W","FLARES","truth")),"results/P/P08/P08_setups_<rule>.csv")
add("Abstract","stack-sum bias, W (t/yr)","-42",sg(sv("trim","W","STACKS","bias")),sg(sv("mad1","W","STACKS","bias")),"results/P/P08/P08_setups_<rule>.csv")
b0 <- P5i[config=="baseline"&el=="TOTAL"]; sgl <- c("met tower (5 deg, 10%)","vertically resolved wind (10 deg, height 10%, speed known)","+1 monitor between source groups","+6 perimeter monitors (1.5 km ring)","satellite flare timing (assimilated)")
imp <- P5i[config%in%sgl&el=="TOTAL",.(config,better_total=rmse<b0$rmse,better_joint=joint_cov95_all5>b0$joint_cov95_all5)]
add("Abstract","'wind at plume height the only single addition that improved both the total and joint coverage'","holds (old)",
  sprintf("does not hold: additions improving both = %s; plume-height wind total RMSE %.1f vs %.1f but joint coverage %.3f vs %.3f",
    if(any(imp$better_total&imp$better_joint)) paste(imp[better_total&better_joint]$config,collapse="; ") else "none",
    P5i[config==sgl[2]&el=="TOTAL"]$rmse,b0$rmse,P5i[config==sgl[2]&el=="TOTAL"]$joint_cov95_all5,b0$joint_cov95_all5),NA,"results/P/P05/P05_investments_v2.csv")
add("Abstract","zero between overpasses: flare-sum bias, typical duty cycle","about 93% low",pc(P5t[duty=="baseline"&truth_case=="LOW"&plume=="wind-averaged"&timing=="T2a naive zero-fill"&no_detection=="constant (v1)"&el=="FLARES"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv")
for(st in c("all_nei","mixed")){ x <- P4p[set==st&family=="POOLED"&diagnostic=="logistic combination (all)"]; fam <- P4p[set==st&family!="POOLED"&diagnostic=="logistic combination (all)"]
  add("Abstract",sprintf("diagnostics: pooled AUC, combined score (%s positions)",st),"0.90",nm(x$AUC,2),NA,"results/P/P04/P04_N18_performance_v2.csv")
  add("Abstract",sprintf("diagnostics: conditions where combined AUC < 0.70 (%s)",st),"2 of 13",sprintf("%d of 13 (%s)",sum(fam$AUC<0.70),paste(fam[AUC<0.70]$family,collapse=", ")),NA,"results/P/P04/P04_N18_performance_v2.csv") }
add("Abstract","record length; H-25 mean","19 months; 27.7 t/yr","19 months; 27.7 t/yr (unchanged)",NA,"results/P/P01/P01_11_period_counts.csv; P01_05","engine-independent")

# ---------------- 2.7 and Table 2
pt <- P3p[grepl("^paper",case)]; m1 <- P3p[grepl("^M01c",case)]
add("2.7","perfect transport: bias and coverage","zero bias, 92 to 96% coverage",
  sprintf("M01c (white noise, exact timing): bias %s, posterior coverage %s; paper configuration: total bias %s, posterior coverage %s, corrected bootstrap %s",
    rng(m1[interval=="Gaussian posterior"&el%in%c("F1","GBR","C005","H-25","SRU3","TOTAL")]$rel_bias,pc,1),rng(m1[interval=="Gaussian posterior"]$cov95,pu),
    pc(pt[interval=="Gaussian posterior"&el=="TOTAL"]$rel_bias,1),rng(pt[interval=="Gaussian posterior"]$cov95,pu),rng(pt[interval=="block bootstrap 1 d"]$cov95,pu)),NA,"results/P/P03/P03pt_perfect_transport_v2.csv","the printed claim holds only for the white-noise exact-timing setup")
add("Table 2","A: 20 deg, Gaussian, no timing - total bias (range by error model S0-S2)","-93% (-49 to -93%)",
  sprintf("%s (%s)",pc(sv("trim","S1","TOTAL")),rng(sapply(c("S0","S1","S2"),\(k) sv("trim",k,"TOTAL")))),sprintf("%s (%s)",pc(sv("mad1","S1","TOTAL")),rng(sapply(c("S0","S1","S2"),\(k) sv("mad1",k,"TOTAL")))),"results/P/P08/P08_setups_<rule>.csv")
add("Table 2","B: 20 deg, wind-averaged - total bias","-3 to -5%",pc(sv("trim","W","TOTAL")),pc(sv("mad1","W","TOTAL")),"results/P/P08/P08_setups_<rule>.csv","old range end -5% not traced to a single file; new value is W")
tw <- P5t[truth_case=="LOW"&plume=="wind-averaged"&el=="TOTAL"&no_detection=="constant (v1)"]
add("Table 2","C: speed-dependent, wind-averaged, no timing - total bias (3 duty cycles)","-12 to -14%",rng(tw[timing=="T0 none"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("Table 2","D: speed-dependent, wind-averaged, any timing - total bias, typical and frequent","-23 to -31%",rng(tw[timing!="T0 none"&duty!="rare-short"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("Table 2","D: same, rare-short","-2 to -28%",rng(tw[timing!="T0 none"&duty=="rare-short"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv","constant-activity fallback; kept-off variant in the same file (no_detection = kept inactive)")

# ---------------- 3.1 and Table 3
s3 <- sk[,.(set,model,spearman)]
for(m in unique(s3$model)) add("Table 3",sprintf("Spearman evaluation/held-out/reserved: %s",m),paste(nm(s3[model==m]$spearman,2),collapse="/"),"unchanged",NA,"results/N/aermod_return/N17_skill.csv","rank statistic; unaffected by the ppb factor or the engine")
add("3.1","hardest-hit monitor: reserved events (13 to 17 of 31; HYSPLIT 10)","13 to 17 of 31 (HYSPLIT 10)","unchanged",NA,"not traced to a result file on this machine","location of predicted maxima does not depend on the ppb factor")
add("3.1","observed / AERMOD ratio","2.4 to 12.5","2.1 to 10.9 if the ratio uses AERMOD ppb at 2.62 (divide by 1.146)",NA,"not traced to a result file on this machine","derived, not recomputed")
add("3.1","monitor-hours above 2 ppb (11, 1, 7)","11, 1, 7","not recomputed",NA,"not traced to a result file on this machine","if these are predicted ppb, counts can only rise under 2.286")
for(k in c("trim","mad1")) assign(paste0("RR_",k),rf(file.path(P8,sprintf("P08_real_by_assumed_size_%s.csv",k))))
add("3.1","real record: H-25 estimate across assumed wind error 0-45 deg (t/yr)","-1 to -17",rng(RR_trim$H25_est,sg),rng(RR_mad1$H25_est,sg),"results/P/P08/P08_real_by_assumed_size_<rule>.csv")
add("3.1","real record: total across assumed wind error (t/yr)","-7 to +34",rng(RR_trim$total_est,sg),rng(RR_mad1$total_est,sg),"results/P/P08/P08_real_by_assumed_size_<rule>.csv")
add("3.1","real record: withheld-day skill r","-0.01 to 0.04",rng(RR_trim$r_even_days,nm,3),rng(RR_mad1$r_even_days,nm,3),"results/P/P08/P08_real_by_assumed_size_<rule>.csv")

# ---------------- 3.2 and Table 4
for(k in c("trim","mad1")) assign(paste0("GR_",k),rf(file.path(P8,sprintf("P08_wind_grid_S1_%s.csv",k))))
old4 <- c(`0`="+6/-13/+6",`5`="-19/-49/+2",`10`="-5/-121/-29",`20`="+11/-170/-93",`30`="-16/-166/-116",`45`="-51/-150/-121")
g3 <- function(G,w) if(is.null(G)) NA else paste(sapply(c("H-25","SRU3","TOTAL"),\(e) sprintf("%+.0f",100*G[wd==w&el==e]$rel_bias[1])),collapse="/")
for(w in c(0,5,10,20,30,45)) add("Table 4",sprintf("bias %% H-25/SRU3/total, true wind error %d deg",w),old4[[as.character(w)]],g3(GR_trim,w),g3(GR_mad1,w),"results/P/P08/P08_wind_grid_S1_<rule>.csv")
for(x in list(c("S0","69% low (measurement error only)"),c("S1","93% low (reference)"),c("S2","49% low (true wind spread)")))
  add("3.2",sprintf("total bias at 20 deg, %s",x[1]),x[2],pc(sv("trim",x[1],"TOTAL")),pc(sv("mad1",x[1],"TOTAL")),"results/P/P08/P08_setups_<rule>.csv")
for(k in c("trim","mad1")) assign(paste0("NC_",k),rf(file.path(P8,sprintf("P08_no_correlation_%s.csv",k))))
ncv <- function(N) if(is.null(N)) NA else paste(sapply(c("S0","S1","S2"),\(s) sprintf("%.0f%%",-100*N[case==paste(s,"no error correlation")&el=="TOTAL"]$rel_bias[1])),collapse=", ")
add("3.2","total low with error correlations off (S0, S1, S2; 100 reps)","55%, 43%, 16%",ncv(NC_trim),ncv(NC_mad1),"results/P/P08/P08_no_correlation_<rule>.csv")
for(k in c("trim","mad1")) assign(paste0("TF_",k),rf(file.path(P8,sprintf("P08_transport_factors_S1_%s.csv",k))))
tf <- function(T,e,f=pc) if(is.null(T)) NA else rng(T[el==e&kind=="gauss"&!grepl("^reference",case)]$rel_bias,f)
add("3.2","other transport errors: total bias range","90 to 94% low",tf(TF_trim,"TOTAL"),tf(TF_mad1,"TOTAL"),"results/P/P08/P08_transport_factors_S1_<rule>.csv")
add("3.2","other transport errors: SRU3 bias range (spread at most 11 points)","spread <= 11 points",tf(TF_trim,"SRU3"),tf(TF_mad1,"SRU3"),"results/P/P08/P08_transport_factors_S1_<rule>.csv")
add("3.2","other transport errors: H-25 bias range","7% low to 22% high",tf(TF_trim,"H-25"),tf(TF_mad1,"H-25"),"results/P/P08/P08_transport_factors_S1_<rule>.csv")
for(k in c("trim","mad1")) assign(paste0("IN_",k),rf(file.path(P8,sprintf("P08_information_%s.csv",k))))
add("3.2","DOFS across nine configurations (of 5)","4.90 to 5.00",if(!is.null(IN_trim)) rng(IN_trim$DOFS,nm,2) else NA,if(!is.null(IN_mad1)) rng(IN_mad1$DOFS,nm,2) else NA,"results/P/P08/P08_information_<rule>.csv")
add("3.2","posterior SD across nine configurations (t/yr)","0 to 3",if(!is.null(IN_trim)) rng(as.numeric(unlist(strsplit(IN_trim$post_sd_tyr," "))),nm,1) else NA,if(!is.null(IN_mad1)) rng(as.numeric(unlist(strsplit(IN_mad1$post_sd_tyr," "))),nm,1) else NA,"results/P/P08/P08_information_<rule>.csv","range over five sources x nine configurations")
for(k in c("trim","mad1")) assign(paste0("NI_",k),rf(file.path(P8,sprintf("P08_nine_configs_%s.csv",k))))
ni <- function(N,col,f=nm,d=1) if(is.null(N)) NA else rng(N[el%in%c("F1","GBR","C005","H-25","SRU3")][[col]],f,d)
add("3.2","per-source RMSE across nine configurations (t/yr)","1.3 to 85",ni(NI_trim,"rmse"),ni(NI_mad1,"rmse"),"results/P/P08/P08_nine_configs_<rule>.csv")
add("3.2","posterior coverage across nine configurations","0 to 19%",ni(NI_trim,"cov95",pu,0),ni(NI_mad1,"cov95",pu,0),"results/P/P08/P08_nine_configs_<rule>.csv")
cv <- function(m,e) P3d[case==fifelse(grepl("low-rank",m),"low-rank","block 1 d")&method==m&el==e]$cov95[1]
add("3.2","total covered by Gaussian posterior","7%",pu(cv("Gaussian posterior (transport variance)","TOTAL")),NA,"results/P/P03/P03d_coverage_v2.csv")
add("3.2","total covered by ensemble","74%","not rerun",NA,"results/N/N04c_coverage.csv (old)","74% is the N04c structural-ensemble equal-weight mixture (old engine, old positions), not rerun; the low-rank ensemble covers the total in 2.9% (P03d)")
add("3.2","total covered by 1-day bootstrap","80%",pu(cv("(a) block bootstrap 1 d","TOTAL")),NA,"results/P/P03/P03d_coverage_v2.csv")
add("3.2","SRU3 covered by bootstrap","40%",pu(cv("(a) block bootstrap 1 d","SRU3")),NA,"results/P/P03/P03d_coverage_v2.csv")
P6 <- list(trim=rf("results/P/P06/P06_trim_2.286.csv"),mad1=rf("results/P/P06/P06_mad1_2.286.csv"))
add("3.2","SRU3 omitted: C005 (Plant 2 flare) bias, wind-averaged W (t/yr; truth 4)","+69",sg(P6$trim[case=="W, SRU3 omitted (group D)"&el=="C005"]$bias[1]),sg(P6$mad1[case=="W, SRU3 omitted (group D)"&el=="C005"]$bias[1]),"results/P/P06/P06_<rule>_2.286.csv",
  sprintf("reference S1: %s t/yr",sg(P6$trim[case=="S1, SRU3 omitted (group D)"&el=="C005"]$bias[1])))
for(k in c("trim","mad1")) assign(paste0("NG_",k),rf(file.path(P8,sprintf("P08_negative_share_%s.csv",k))))
add("3.2","GBR estimate negative (share of simulations)","64%",if(!is.null(NG_trim)) pu(NG_trim[el=="GBR"]$share_negative) else NA,if(!is.null(NG_mad1)) pu(NG_mad1[el=="GBR"]$share_negative) else NA,"results/P/P08/P08_negative_share_<rule>.csv")
gz <- P3b[case=="GBR true zero"&el=="GBR"]; cz <- P3b[case=="C005 true zero"&el=="C005"]
add("3.2","GBR = 0: bias added by the non-negativity constraint (t/yr)","11.5",nm(gz[kind=="nonneg"]$bias-gz[kind=="gauss"]$bias,1),NA,"results/P/P03/P03b_nonneg_v2.csv")
add("3.2","GBR = 0: false detection without -> with constraint","35% -> 54%",sprintf("one-sided unconstrained %s; constrained P(>1 t/yr)>=0.95 %s",pu(gz[kind=="gauss"]$false_det_onesided),pu(gz[kind=="nonneg"]$false_det_pgt1,1)),NA,"results/P/P03/P03b_nonneg_v2.csv","old rule (interval excludes 0) is an artefact of the sampler")
add("3.2","C005 = 0: falsely detected, with or without constraint","98%",sprintf("%s / %s",pu(cz[kind=="gauss"]$false_det_onesided,1),pu(cz[kind=="nonneg"]$false_det_pgt1,1)),NA,"results/P/P03/P03b_nonneg_v2.csv")

# ---------------- 3.3, Table 5, Table 6
add("3.3","total bias range S1 to W","-93% to -3%",paste(pc(sv("trim","S1","TOTAL")),"to",pc(sv("trim","W","TOTAL"))),paste(pc(sv("mad1","S1","TOTAL")),"to",pc(sv("mad1","W","TOTAL"))),"results/P/P08/P08_setups_<rule>.csv")
add("3.3","total RMSE S1 to W (t/yr)","129 to 26",paste(nm(sv("trim","S1","TOTAL","rmse")),"to",nm(sv("trim","W","TOTAL","rmse"))),paste(nm(sv("mad1","S1","TOTAL","rmse")),"to",nm(sv("mad1","W","TOTAL","rmse"))),"results/P/P08/P08_setups_<rule>.csv")
old5 <- list(F1="+27/+9",GBR="-40/+29",C005="+52/+1",`H-25`="+3/-4",SRU3="-170/-39",FLARES="+38/+38",STACKS="-167/-42",TOTAL="-129 (-93%)/-4 (-3%)")
t5 <- function(k,e){ if(is.null(S[[k]])) return(NA); a <- sv(k,"S1",e,"bias"); b <- sv(k,"W",e,"bias"); if(e=="TOTAL") sprintf("%+.0f (%s)/%+.0f (%s)",a,pc(sv(k,"S1",e)),b,pc(sv(k,"W",e))) else sprintf("%+.0f/%+.0f",a,b) }
for(e in names(old5)) add("Table 5",sprintf("mean bias t/yr Gaussian/wind-averaged: %s",fifelse(e=="C005","Plant 2 flare (C005)",e)),old5[[e]],t5("trim",e),t5("mad1",e),"results/P/P08/P08_setups_<rule>.csv")
add("3.3","W: flare and stack errors of opposite sign; correlation","90%, r = -0.79",sprintf("%s, r = %.2f",pu(fs("trim","W","opposite_sign")),fs("trim","W","cor_flare_stack")),sprintf("%s, r = %.2f",pu(fs("mad1","W","opposite_sign")),fs("mad1","W","cor_flare_stack")),"results/P/P08/P08_setups_flare_stack_<rule>.csv")
for(k in c("trim","mad1")){ assign(paste0("FZ_",k),rf(file.path(P8,sprintf("P08_flare_size_%s.csv",k)))); assign(paste0("FC_",k),rf(file.path(P8,sprintf("P08_flare_stack_cor_%s.csv",k)))) }
old6 <- list(LOW="10; +39/55; -42/54; -3/23; 0.83",INTERMEDIATE="19; +37/63; -41/57; -4/32; 0.80",INVENTORY="48; +27/115; -36/85; -9/70; 0.77")
t6 <- function(Z,sz){ if(is.null(Z)) return(NA); z <- Z[size==sz&plume=="wind-averaged 20"&variant=="all on"]; g <- \(e,c) z[el==e][[c]][1]
  sprintf("%.0f; %+.0f/%.0f; %+.0f/%.0f; %+.0f/%.0f; %.2f",g("FLARES","truth"),g("FLARES","bias"),g("FLARES","rmse"),g("STACKS","bias"),g("STACKS","rmse"),g("TOTAL","bias"),g("TOTAL","rmse"),g("TOTAL","cov95")) }
for(sz in names(old6)) add("Table 6",sprintf("wind-averaged 20 deg, %s flares: true flare sum; flare bias/RMSE; stack bias/RMSE; total bias/RMSE; total coverage",sz),old6[[sz]],t6(FZ_trim,sz),t6(FZ_mad1,sz),"results/P/P08/P08_flare_size_<rule>.csv","coverage = corrected 1-day bootstrap")
f6 <- function(Z,pl,e,col="bias",f=sg) if(is.null(Z)) NA else rng(Z[plume==pl&variant=="all on"&el==e][[col]],f)
add("3.3","SRU3 deficit across flare sizes, wind-averaged (t/yr)","-34 to -37",f6(FZ_trim,"wind-averaged 20","SRU3"),f6(FZ_mad1,"wind-averaged 20","SRU3"),"results/P/P08/P08_flare_size_<rule>.csv")
add("3.3","flare-stack error correlation across flare sizes, wind-averaged","-0.75 to -0.89",if(!is.null(FC_trim)) rng(FC_trim[plume=="wind-averaged 20"&variant=="all on"]$cor_flare_stack_err,nm,2) else NA,if(!is.null(FC_mad1)) rng(FC_mad1[plume=="wind-averaged 20"&variant=="all on"]$cor_flare_stack_err,nm,2) else NA,"results/P/P08/P08_flare_stack_cor_<rule>.csv")
add("3.3","speed-dependent wind error: total low","10 to 16%",f6(FZ_trim,"speed-dependent","TOTAL","rel_bias",pc),f6(FZ_mad1,"speed-dependent","TOTAL","rel_bias",pc),"results/P/P08/P08_flare_size_<rule>.csv","single-MAD speed sigma (P02)")
add("3.3","reference Gaussian: total low","95 to 99%",f6(FZ_trim,"sharp","TOTAL","rel_bias",pc),f6(FZ_mad1,"sharp","TOTAL","rel_bias",pc),"results/P/P08/P08_flare_size_<rule>.csv")

# ---------------- 3.4, Table 7
add("3.4","flares active; share of active hours at a clear night overpass","1 to 3%; 8%","unchanged",NA,"results/N/N11A_timing_audit.csv","generator and overpass schedule do not depend on the engine")
tl <- c("T0 none"="none","T1 perfect hourly"="perfect hourly","T2a naive zero-fill"="zero between overpasses","T2b naive carry-forward"="carry forward","T3 assimilation"="uncertain between overpasses")
old7 <- c(none="+530 (0.55)/+491 (0.50)/+509 (0.51)",`perfect hourly`="-5 (0.07)/-23 (0.41)/+19 (0.80)",`zero between overpasses`="+237 (0.51)/-93 (0.01)/-101 (0.01)",
  `carry forward`="+486 (0.56)/-77 (0.22)/-47 (0.70)",`uncertain between overpasses`="+389 (0.76)/+60 (0.85)/+75 (0.81)")
fl <- P5t[truth_case=="LOW"&plume=="wind-averaged"&el=="FLARES"]
t7 <- function(tn,fb) paste(sapply(c("rare-short","baseline","frequent"),\(d){ z <- fl[duty==d&timing==tn&no_detection==fb]; if(!nrow(z)) z <- fl[duty==d&timing==tn&no_detection=="constant (v1)"]; sprintf("%+.0f (%.2f)",100*z$rel_bias,z$cov95) }),collapse="/")
for(tn in names(tl)){ kept <- if(tn%in%c("T2a naive zero-fill","T2b naive carry-forward")) sprintf("; rare-short with no detection kept off: %s",{z <- fl[duty=="rare-short"&timing==tn&no_detection=="kept inactive"]; sprintf("%+.0f (%.2f)",100*z$rel_bias,z$cov95)}) else ""
  add("Table 7",sprintf("flare bias %% (coverage) rare-short/typical/frequent: %s",tl[[tn]]),old7[[tl[[tn]]]],t7(tn,"constant (v1)"),NA,"results/P/P05/P05_timing_cases_v2.csv",paste0("fallback when no detection: constant activity (as the paper)",kept)) }
add("3.4","share of flare mass in zero-weight hours (hourly zero-fill)","about 95%","94 to 96% (unchanged; weights do not depend on the engine)",NA,"results/P/P01/P01_08_zero_fill_mass_share.csv")
bl <- fl[duty=="baseline"&no_detection=="constant (v1)"]
add("3.4","flare RMSE, typical duty: none -> uncertain between overpasses (t/yr)","78 to about 14",sprintf("%.0f to %.0f",bl[timing=="T0 none"]$rmse,bl[timing=="T3 assimilation"]$rmse),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("3.4","coverage with uncertain-between-overpasses, typical/frequent","about 0.8",paste(nm(fl[timing=="T3 assimilation"&duty%in%c("baseline","frequent")&no_detection=="constant (v1)"]$cov95,2),collapse="/"),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("3.4","flares overestimated with uncertain-between-overpasses, typical/frequent","60 to 75%",rng(fl[timing=="T3 assimilation"&duty%in%c("baseline","frequent")&no_detection=="constant (v1)"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("3.4","total low with timing (any T1-T3, typical/frequent)","23 to 31%",rng(tw[timing!="T0 none"&duty!="rare-short"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("3.4","total low without timing","12 to 14%",rng(tw[timing=="T0 none"]$rel_bias),NA,"results/P/P05/P05_timing_cases_v2.csv")
z0 <- P5t[truth_case=="C005 = 0"&el=="C005"&plume=="wind-averaged"&no_detection=="constant (v1)"]
add("3.4","zero flare (C005 = 0) estimated at (t/yr), wind-averaged","15 to 31",rng(z0$mean_est,nm),NA,"results/P/P05/P05_timing_cases_v2.csv")
add("3.4","zero flare: interval excluded zero","19 to 36%",rng(z0$false_detect,pu),NA,"results/P/P05/P05_timing_cases_v2.csv","corrected bootstrap; Gaussian one-sided rule gives higher shares (P05)")

# ---------------- 3.5, Table 8
dmap <- c(D5_omit_sru3="omission (D5)",D1_neg_size="negatives (D1 size)",D2_heldout_r="withheld skill (D2)",D3_wind_sens="wind-error sensitivity (D3)",`logistic combination (all)`="combined")
old8 <- c(`omission (D5)`="0.90/0.87",`negatives (D1 size)`="0.87/0.88",`withheld skill (D2)`="0.86/0.78",`wind-error sensitivity (D3)`="0.83/0.84",combined="0.91/0.90 (0.89 to 0.91)")
for(d in names(dmap)) for(st in c("all_nei","mixed")){ dev <- if(st=="all_nei") "nei" else "old"; x <- P4p[set==st&family=="POOLED"&diagnostic==d]
  add("Table 8",sprintf("AUC development/independent: %s (%s)",dmap[[d]],st),old8[[dmap[[d]]]],sprintf("%.2f/%.2f (%.2f to %.2f)",P4n[development_geometry==dev&diagnostic==d]$AUC_test,x$AUC,x$AUC_lo,x$AUC_hi),NA,"results/P/P04/P04_N10_performance_v2.csv; P04_N18_performance_v2.csv") }
for(st in c("all_nei","mixed")){ f <- P4p[set==st&family!="POOLED"&diagnostic=="logistic combination (all)"]; ok <- f[AUC>=0.70]
  add("3.5",sprintf("combined: AUC range in conditions that held; number held (%s)",st),"0.87 to 0.98 in 11 conditions",sprintf("%s in %d conditions",rng(ok$AUC,nm,2),nrow(ok)),NA,"results/P/P04/P04_N18_performance_v2.csv")
  add("3.5",sprintf("narrow true plume (P1): AUC; share of failures missed (%s)",st),"0.40; 91%",sprintf("%.2f; %s",f[family=="P1"]$AUC,pu(f[family=="P1"]$miss)),NA,"results/P/P04/P04_N18_performance_v2.csv")
  add("3.5",sprintf("fixed 10 deg wind error (W2): AUC (%s)",st),"0.68",nm(f[family=="W2"]$AUC,2),NA,"results/P/P04/P04_N18_performance_v2.csv")
  add("3.5",sprintf("false alarms overall (other conditions); stacks halved S2 (%s)",st),"5% to 15%; 83%",sprintf("%s; %s",rng(f[family!="S2"]$false_alarm,pu),pu(f[family=="S2"]$false_alarm)),NA,"results/P/P04/P04_N18_performance_v2.csv")
  add("3.5",sprintf("calibration slope (%s)",st),"0.52",nm(P4c[set==st]$cal_slope,2),NA,"results/P/P04/P04_N18_calibration_v2.csv") }
# attribution among stacks (N10 secondary definition) with the frozen combination, recomputed here from the P04 replicates
dg <- c("D1_neg_count","D1_neg_size","D2_heldout_r","D3_wind_sens","D4_disp_disagree","D5_omit_sru3","D6_sector_ratio","D7_h25_vs_cems")
for(st in list(c("all_nei","nei","sim_nei"),c("mixed","old","sim_old"))){ D <- fread(sprintf("results/P/P04/P04_N10_sim_replicates_%s.csv",st[2])); D[,fail:=abs(total/true_total-1)>0.25]; trn <- D$rep%%2==1
  Z0 <- as.data.frame(D[,..dg]); Z0[is.na(Z0)] <- 0; mu <- colMeans(Z0); sdv <- apply(Z0,2,sd); scl <- function(X){ Z <- as.data.frame(X[,..dg]); Z[is.na(Z)] <- 0; as.data.frame(sweep(sweep(Z,2,mu),2,sdv,"/")) }
  fit <- suppressWarnings(glm(fail~.,data=cbind(fail=D$fail,scl(D))[trn,],family=binomial))
  N <- rbind(fread(sprintf("results/P/P04/P04_N18_replicates_%s.csv",st[3])),fread("results/P/P04/P04_N18_replicates_simG_nei.csv"),fill=TRUE)
  fs2 <- !(abs(N$H25/N$true_H25-1)<=0.5&abs(N$SRU3/N$true_SRU3-1)<=0.5); a <- as.numeric(auc(roc(fs2,predict(fit,scl(N)),quiet=TRUE,direction="<")))
  add("3.5",sprintf("attribution among stacks (H-25 or SRU3 off by > 50%%): pooled AUC of the combined score (%s)",st[1]),"0.62",nm(a,2),NA,"results/P/P04/P04_N18_replicates_*.csv (computed in P07)") }
for(g in c("nei","old")){ R <- fread(sprintf("results/P/P04/P04_real_diagnostics_%s.csv",g))[assumed_sd==20]
  lab <- if(g=="nei") "NEI positions" else "original positions"
  add("3.5",sprintf("real record, assumed 20 deg (%s): negatives, size relative to total",lab),"171%",pu(R$D1_neg_size),if(g=="nei"&&!is.null(rf(file.path(P8,"P08_real_diagnostics_nei_mad1.csv")))) pu(rf(file.path(P8,"P08_real_diagnostics_nei_mad1.csv"))[assumed_sd==20]$D1_neg_size) else NA,"results/P/P04/P04_real_diagnostics_*.csv")
  add("3.5",sprintf("real record (%s): withheld r",lab),"-0.003",nm(R$D2_heldout_r,3),NA,"results/P/P04/P04_real_diagnostics_*.csv")
  add("3.5",sprintf("real record (%s): change when SRU3 omitted, primary / secondary definition",lab),"413%",sprintf("%s / %s",pc(R$D5_omit_sru3),pc(R$D5_secondary)),NA,"results/P/P04/P04_real_diagnostics_*.csv","primary: change in the retained sources; secondary: omitted fit vs full five-source total")
  add("3.5",sprintf("real record (%s): H-25 estimate (t/yr)",lab),"-12.9",sg(R$H25,1),NA,"results/P/P04/P04_real_diagnostics_*.csv") }

# ---------------- 3.6, Table 9, Table 10
old9 <- list(baseline=c("Existing","26 (0.76); 25; 25; 48; 0.17"),`met tower (5 deg, 10%)`=c("Tower","22 (0.57); 6; 20; 35; 0.10"),
  `vertically resolved wind (10 deg, height 10%, speed known)`=c("Plume-height wind","18 (0.72); 9; 21; 37; 0.30"),`+1 monitor between source groups`=c("Between monitor","27 (0.70); 12; 23; 68; 0.03"),
  `+6 perimeter monitors (1.5 km ring)`=c("Six perimeter","19 (0.72); 18; 22; 49; 0.07"),`satellite flare timing (assimilated)`=c("Timing","30 (0.45); 10; 21; 41; 0.17"),
  `met tower + timing (assimilated)`=c("Tower + timing","23 (0.45); 6; 25; 33; 0.10"),`met tower + timing + 7 added monitors, no plume-height wind (assimilated timing)`=c("All additions (no plume-height wind)","31 (0.23); 5; 16; 45; 0.00"),
  `everything incl. plume-height wind (assimilated timing)`=c("NEW: everything incl. plume-height wind","new row"))
for(cf in names(old9)){ z <- P5i[config==cf]; g <- \(e,c) z[el==e][[c]][1]
  add("Table 9",sprintf("%s: total RMSE (coverage); F1; H-25; SRU3 RMSE; joint coverage",old9[[cf]][1]),old9[[cf]][2],
    sprintf("%.0f (%.2f); %.0f; %.0f; %.0f; %.2f",g("TOTAL","rmse"),g("TOTAL","cov95"),g("F1","rmse"),g("H-25","rmse"),g("SRU3","rmse"),z$joint_cov95_all5[1]),NA,"results/P/P05/P05_investments_v2.csv") }
cs3 <- function(cf) P5i[config==cf&el=="SRU3"]$cov95
add("3.6","SRU3 individual coverage: existing, plume-height wind, all additions","0.34, 0.55, 0.09",paste(nm(c(cs3("baseline"),cs3(names(old9)[3]),cs3(names(old9)[8])),2),collapse=", "),NA,"results/P/P05/P05_investments_v2.csv")
add("3.6","other four sources: individual coverage range (existing)","0.79 to 0.85",rng(P5i[config=="baseline"&el%in%c("F1","GBR","C005","H-25")]$cov95,nm,2),NA,"results/P/P05/P05_investments_v2.csv")
ER <- rf(file.path(P8,"P08_rep_errors_seed16000_trim.csv"))
if(!is.null(ER)){ a <- ER[config=="baseline"][order(rep)]$eT; b <- ER[config=="V plume-height wind"][order(rep)]$eT; set.seed(1919)
  bs <- replicate(2000,{ i <- sample.int(length(a),replace=TRUE); sqrt(mean(a[i]^2))-sqrt(mean(b[i]^2)) })
  add("3.6","paired total-RMSE difference existing minus plume-height wind (SE)","5.0 (1.9)",sprintf("%.1f (%.1f)",sqrt(mean(a^2))-sqrt(mean(b^2)),sd(bs)),NA,"results/P/P08/P08_rep_errors_seed16000_trim.csv")
  add("3.6","total bias in both (t/yr)","4 to 5 low",sprintf("%+.1f and %+.1f",mean(a),mean(b)),NA,"results/P/P08/P08_rep_errors_seed16000_trim.csv") }
for(k in c("trim","mad1")) assign(paste0("VI_",k),rf(file.path(P8,sprintf("P08_variance_identity_seed16000_%s.csv",k))))
t10 <- function(V,cf){ if(is.null(V)) return(NA); z <- V[config==cf]; sprintf("flares %+.0f, %.0f; stacks %+.0f, %.0f; r %.2f; total %+.0f, %.0f",z$F_bias,z$F_sd,z$S_bias,z$S_sd,z$corFS,z$T_bias,z$T_sd) }
add("Table 10","existing: flare-sum bias, SD; stack-sum bias, SD; correlation; total bias, SD","+36, 44; -41, 38; -0.81; -5, 26",t10(VI_trim,"baseline"),t10(VI_mad1,"baseline"),"results/P/P08/P08_variance_identity_seed16000_<rule>.csv")
add("Table 10","all additions (no plume-height wind): same","+5, 16; -9, 39; -0.65; -4, 31",t10(VI_trim,"met tower + timing + 7 added monitors, no plume-height wind"),t10(VI_mad1,"met tower + timing + 7 added monitors, no plume-height wind"),"results/P/P08/P08_variance_identity_seed16000_<rule>.csv")
add("Table 10","NEW: everything incl. plume-height wind: same","new row",t10(VI_trim,"everything incl. plume-height wind"),t10(VI_mad1,"everything incl. plume-height wind"),"results/P/P08/P08_variance_identity_seed16000_<rule>.csv")
add("Table 10","tower + timing: stack-sum SD","24",if(!is.null(VI_trim)) nm(VI_trim[config=="H4 order1 M+T"]$S_sd) else NA,if(!is.null(VI_mad1)) nm(VI_mad1[config=="H4 order1 M+T"]$S_sd) else NA,"results/P/P08/P08_variance_identity_seed16000_<rule>.csv")
for(k in c("trim","mad1")) assign(paste0("WT_",k),rf(file.path(P8,sprintf("P08_weighting_tests_seed19000_%s.csv",k))))
wt <- function(W){ if(is.null(W)) return(NA); b <- W[config=="baseline"]; a <- W[config=="all"]; h <- W[grepl("^H",config)]
  sprintf("share of the RMSE gain lost to 'all' that is recovered: %s; total coverage all %.2f, tests %s; 95%% width baseline/all = %.1fx",
    paste(sprintf("%s %.2f",sub(" .*","",h$config),h$back_fraction),collapse=", "),a$cov95_total,rng(h$cov95_total,nm,2),b$width95_total/a$width95_total) }
add("3.6","weighting tests: doubled added-monitor error / correlated transport error recover about three quarters; coverage near 0.2; interval narrowed about fourfold","~0.75; ~0.2; ~4x",wt(WT_trim),wt(WT_mad1),"results/P/P08/P08_weighting_tests_seed19000_<rule>.csv","seed 19000 as N19")
add("4.2","W: total within 5% while flares overestimated nearly fivefold","within 5%; ~5x",sprintf("total %s; flares x%.1f",pc(sv("trim","W","TOTAL")),1+sv("trim","W","FLARES","bias")/sv("trim","W","FLARES","truth")),
  sprintf("total %s; flares x%.1f",pc(sv("mad1","W","TOTAL")),1+sv("mad1","W","FLARES","bias")/sv("mad1","W","FLARES","truth")),"results/P/P08/P08_setups_<rule>.csv")
O <- rbindlist(rows); O[,row:=.I]; setcolorder(O,"row"); O[,old_printed:=NULL]; setnames(O,c("new_trimmed_sd","new_single_mad"),c("value_trimmed_sd","value_single_mad")); fwrite(O,"results/P/P07/P07_paper_numbers.csv"); cat(nrow(O),"rows\n")
