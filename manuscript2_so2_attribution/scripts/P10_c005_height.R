# P10: do the conclusions depend on the release height of the Plant 2 flare (C005)? Rules results/P/P10/P10_rules_addendum4.txt.
# Heights 30, 46 (default, unchanged) and 76 m, for the synthetic truth and for the inversion. Optional arg: number of cores (default 6).
options(P.sigma="trim",P.ugppb=2.286,M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); OUT <- "results/P/P10"; NR <- 200; H <- c(30,46,76)
a <- commandArgs(TRUE); NCORE <- if(length(a)) as.integer(a[1]) else 6L
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km; wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1)
SRC0 <- copy(SRC); stopifnot(SRC0[src=="C005",h]==46); set_h <- function(x){ s <- copy(SRC0); s[src=="C005",h:=x]; assign("SRC",s,envir=globalenv()) }
# truth side: C005 is at TRUTH_H only while the synthetic data are made
TRUTH_H <- 46; make_truth_h0 <- make_truth
make_truth <- function(...){ old <- SRC; on.exit(assign("SRC",old,envir=globalenv())); set_h(TRUTH_H); make_truth_h0(...) }
# inversion side, one set per assumed height
gcache <- ldG("data/N/Gbar_ref20_nei.rds"); rel <- function(x,y) max(abs(x-y))/max(abs(y))
INVH <- lapply(setNames(H,H),\(x){ set_h(x); g <- sapply(seq_len(NS),\(i) fp(spec(i),MET0,REC),simplify="array"); e <- trans_ens(REF,50,seed=909); gb <- Reduce(`+`,e)/50; rm(e)
  if(x==46){ cat("46 m rebuild, relative difference: sharp",rel(g,G0)," averaged",rel(gb,gcache),"\n"); stopifnot(rel(g,G0)<1e-9,rel(gb,gcache)<1e-9); g <- G0; gb <- gcache }
  stopifnot(rel(g[,,-3],G0[,,-3])<1e-9,rel(gb[,,-3],gcache[,,-3])<1e-9)      # only C005 may change
  o <- list(G=g,GB=gb,V0=ens_var(trans_ens(upd(REF,wd_sd=0),20,seed=313),E1),V20=ens_var(trans_ens(REF,20,seed=313),E1)); set_h(46); cat("inversion side ready:",x,"m\n"); o })
A_ <- \(k) upd(INV0,tau=TAU,Lkm=LKM,trvar=k$V0,G=k$G,skill=FALSE); B_ <- \(k) upd(INV0,tau=TAU,Lkm=LKM,trvar=k$V20,G=k$GB,skill=FALSE)
SETS <- list(`A sharp`=list(I=A_,U=REF,seed=24000),`B wind-averaged`=list(I=B_,U=REF,seed=24000),`B, SRU3 omitted`=list(I=\(k) upd(B_(k),group="D"),U=REF,seed=24000),
  `Z1 sharp, C005 zero`=list(I=\(k) upd(INV0,nonneg=TRUE,G=k$G,skill=FALSE),U=upd(REF,zero="C005"),seed=1300),`Z2 wind-averaged, C005 zero`=list(I=\(k) upd(B_(k),nonneg=TRUE),U=upd(REF,zero="C005"),seed=1300))
cells <- rbindlist(lapply(names(SETS),\(s) data.table(setup=s,truth_h=if(startsWith(s,"Z")) H else c(H,30,76),assumed_h=if(startsWith(s,"Z")) H else c(H,46,46))))
FL <- SRC0$src[SRC0$flare]; D <- list(); Z <- list()
for(i in seq_len(nrow(cells))){ cl <- cells[i]; S <- SETS[[cl$setup]]; TRUTH_H <- cl$truth_h; r <- run_config(cl$setup,S$U,S$I(INVH[[as.character(cl$assumed_h)]]),NR,S$seed); TRUTH_H <- 46
  g <- r$gauss[,.(rep,el,truth,est,lo95,hi95)]; tt <- r$total[,.(rep,el,truth,est,lo95,hi95)]
  if(cl$setup=="B, SRU3 omitted") tt <- rbind(tt,tt[el=="TOTAL"][,`:=`(el="TOTAL vs all five",truth=truth+NOM[["SRU3"]])])
  D[[i]] <- rbind(g,tt)[,`:=`(setup=cl$setup,truth_h=cl$truth_h,assumed_h=cl$assumed_h)]
  if(startsWith(cl$setup,"Z")) Z[[i]] <- merge(r$gauss[el=="C005",.(rep,est,d1=lo95_1s>0)],r$nonneg[el=="C005",.(rep,est_nonneg=est,d2=p_gt1>=0.95)],by="rep")[,`:=`(setup=cl$setup,assumed_h=cl$assumed_h)]
  cat(sprintf("%2d/%d %s truth %g assumed %g done %s\n",i,nrow(cells),cl$setup,cl$truth_h,cl$assumed_h,format(Sys.time(),"%H:%M:%S"))) }
D <- rbindlist(D)[,err:=est-truth]; Z <- rbindlist(Z); by_ <- c("setup","truth_h","assumed_h","el")
O <- D[,.(truth=mean(truth),mean_est=mean(est),bias=mean(err),bias_se=sd(err)/sqrt(.N),rel_bias=if(mean(truth)>0) mean(err)/mean(truth) else NA_real_,rmse=sqrt(mean(err^2)),cov95=mean(truth>=lo95&truth<=hi95),n_rep=.N),by=by_]
# checks against the headline and P03b rows
P <- rbind(fread("results/P/P06/P06_trim_2.286.csv")[,.(case,el,b0=bias,r0=rmse,c0=cov95)],fread("results/P/P03/P03b_nonneg_v2.csv")[case=="C005 true zero"&kind=="gauss",.(case,el,b0=bias,r0=rmse,c0=cov95)])
mp <- c(S1="A sharp",W="B wind-averaged",`W, SRU3 omitted (group D)`="B, SRU3 omitted",`C005 true zero`="Z1 sharp, C005 zero"); P[,setup:=mp[case]]
K <- merge(O[truth_h==46&assumed_h==46],P[!is.na(setup)],by=c("setup","el")); stopifnot(nrow(K)==26,K[,max(abs(bias-b0),abs(rmse-r0),abs(cov95-c0))]<1e-9)
z46 <- Z[setup=="Z1 sharp, C005 zero"&assumed_h==46]; p3 <- fread("results/P/P03/P03b_nonneg_v2.csv")[case=="C005 true zero"&el=="C005"]; stopifnot(mean(z46$d1)==p3[kind=="gauss"]$false_det_onesided,mean(z46$d2)==p3[kind=="nonneg"]$false_det_pgt1)
cat("46 m reproduces",nrow(K),"published rows and both false-detection shares\n")
# paired differences from matched 46 m
set.seed(2020); IX <- replicate(2000,sample.int(NR,replace=TRUE)); rm_ <- \(e) sqrt(mean(e^2)); se <- \(v) sd(v)/sqrt(length(v))
B0 <- D[truth_h==46&assumed_h==46,.(setup,el,rep,e0=err)]; X <- merge(D[!(truth_h==46&assumed_h==46)],B0,by=c("setup","el","rep")); setorder(X,setup,truth_h,assumed_h,el,rep)
DF <- X[,.(d_bias=mean(err-e0),d_bias_se=se(err-e0),d_rmse=rm_(err)-rm_(e0),d_rmse_se=sd(apply(IX,2,\(j) rm_(err[j])-rm_(e0[j])))),by=by_]; O <- merge(O,DF,by=by_,all.x=TRUE)
W2 <- dcast(D[el%in%c("FLARES","STACKS")],setup+truth_h+assumed_h+rep~el,value.var="err")
FS <- W2[,.(flare_stack_error_cor=cor(FLARES,STACKS),share_opposite_signs=mean(sign(FLARES)!=sign(STACKS)),share_flares_high_stacks_low=mean(FLARES>0&STACKS<0)),by=.(setup,truth_h,assumed_h)]
FD <- merge(Z,Z[assumed_h==46,.(setup,rep,a1=d1,a2=d2)],by=c("setup","rep"))[,.(mean_est=mean(est),mean_est_nonneg=mean(est_nonneg),false_det_unconstrained=mean(d1),d_unc=mean(d1-a1),d_unc_se=se(d1-a1),false_det_constrained=mean(d2),d_con=mean(d2-a2),d_con_se=se(d2-a2)),by=.(setup,assumed_h)]
# readings (H5)
v <- \(s,t,h,e,k="bias") O[setup==s&truth_h==t&assumed_h==h&el==e][[k]]; cc <- unique(cells[setup=="A sharp",.(truth_h,assumed_h)])
RD <- cc[,{ a <- v("A sharp",truth_h,assumed_h,"TOTAL","rel_bias"); b <- v("B wind-averaged",truth_h,assumed_h,"TOTAL","rel_bias"); f <- v("B wind-averaged",truth_h,assumed_h,"FLARES","mean_est")/v("B wind-averaged",truth_h,assumed_h,"FLARES","truth")
  s <- v("B wind-averaged",truth_h,assumed_h,"STACKS","rel_bias"); r <- FS[setup=="B wind-averaged"][.BY,on=c("truth_h","assumed_h")]$flare_stack_error_cor; q <- v("B wind-averaged",truth_h,assumed_h,"SRU3")/v("B wind-averaged",truth_h,assumed_h,"STACKS")
  o4 <- sapply(c("F1","GBR","C005","H-25"),\(e) v("B, SRU3 omitted",truth_h,assumed_h,e)); z <- if(truth_h==assumed_h) FD[startsWith(setup,"Z1")&assumed_h==.BY$assumed_h] else NULL
  .(sharp_total=a,averaged_total=b,C1=a< -0.5&abs(b)<=0.1,flare_ratio=f,stack_rel=s,err_cor=r,C2=f>=4&f<=6&s<= -0.25&s>= -0.45&r<= -0.7,sru3_share_of_deficit=q,C3=q>0.5,c005_bias_sru3_omitted=o4[["C005"]],C4=o4[["C005"]]>50&which.max(o4)==3,
    fd_unc=if(is.null(z)) NA_real_ else z$false_det_unconstrained,fd_con=if(is.null(z)) NA_real_ else z$false_det_constrained,C5=if(is.null(z)) NA else z$false_det_unconstrained>=0.95&z$false_det_constrained>=0.95) },by=.(truth_h,assumed_h)]
fwrite(O,file.path(OUT,"P10_c005_height.csv")); fwrite(FS,file.path(OUT,"P10_c005_height_flare_stack.csv")); fwrite(FD,file.path(OUT,"P10_c005_height_false_detection.csv")); fwrite(RD,file.path(OUT,"P10_c005_height_verdicts.csv"))
fwrite(D[el%in%c("C005","SRU3","FLARES","STACKS","TOTAL"),.(setup,truth_h,assumed_h,rep,el,truth=signif(truth,7),est=signif(est,7))],file.path(OUT,"P10_c005_height_reps.csv"))
options(width=240); rn <- \(d,k=3) d[,lapply(.SD,\(x) if(is.numeric(x)) round(x,k) else x)]
print(rn(O[,.(setup,truth_h,assumed_h,el,bias,bias_se,rel_bias,rmse,cov95,d_bias,d_bias_se,d_rmse,d_rmse_se)]),nrows=200); print(rn(FS)); print(rn(FD)); print(rn(RD)); cat("P10 C005 height finished\n")
