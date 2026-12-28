# P03: intervals and non-negativity with the corrected engine (rules results/P/P02/P02_rules_frozen.txt + addendum 1).
# Args: part (b | d | pt)  engine (v2 | v1).  v1 = all P02 fixes switched off (old engine, but replicate failures stop the run).
a <- commandArgs(TRUE); part <- a[1]; eng <- a[2]; OUT <- "results/P/P03"; dir.create(OUT,FALSE,TRUE)
if(eng=="v1") options(P.sigma="double",P.ugppb=2.62,P.bootfix=FALSE,P.tmvnfix=FALSE)
options(M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1)
tag <- function(M,...) { M[,engine:=eng]; for(k in names(list(...))) set(M,j=k,value=list(...)[[k]]); M }
if(part=="b"){ I1 <- upd(INV0,nonneg=TRUE)      # N22b: same configurations, seeds, replicate counts
  R1 <- list(ref=run_config("reference",REF,I1,200,1100),zGBR=run_config("GBR true zero",upd(REF,zero="GBR"),I1,200,1200),zC005=run_config("C005 true zero",upd(REF,zero="C005"),I1,200,1300))
  S <- rbindlist(lapply(R1,\(r) rbind(summ(r,"gauss"),summ(r,"nonneg"),fill=TRUE)),fill=TRUE); fwrite(tag(S),sprintf("%s/P03b_nonneg_%s.csv",OUT,eng)) }
if(part=="d"){ G20 <- ldG("data/N/Gbar_ref20_nei.rds"); T20 <- ens_var(trans_ens(REF,20,seed=313),E1); NR <- 1000
  r <- run_config("block 1 d",REF,upd(INV0,tau=TAU,Lkm=LKM,G=G20,trvar=T20,boot=100,bblock=1,skill=FALSE),NR,14000)     # N22d
  O <- rbind(metrics(rbind(r$boot,r$boot_total,fill=TRUE))$M[,method:="(a) block bootstrap 1 d"],metrics(rbind(r$gauss,r$total,fill=TRUE))$M[,method:="Gaussian posterior (transport variance)"],fill=TRUE)
  rm(r); gc(); E <- trans_ens(REF,20,seed=313); A <- simplify2array(lapply(E,\(G) Reduce(`+`,lapply(seq_len(NS),\(i) G[,,i]*E1[,i])))); A <- sweep(A,c(1,2),apply(A,c(1,2),mean)); rm(E); gc()
  r <- run_config("low-rank",REF,upd(INV0,tau=TAU,Lkm=LKM,G=G20,trvar=NULL,anom=A,skill=FALSE),NR,14000)                     # N04b, NEI positions
  O <- rbind(O,metrics(rbind(r$gauss,r$total,fill=TRUE))$M[,method:="(b) ensemble: low-rank transport covariance (20 members)"],fill=TRUE)
  fwrite(tag(O),sprintf("%s/P03d_coverage_%s.csv",OUT,eng)); print(O[,.(method,el,cov95=round(cov95,3),w95=round(width95,1))]) }
if(part=="pt"){ AO <- upd(REF,wd_sd=0,ws_sd=0,p_stab=0,h_rng=0,heat=1,rel_ens=FALSE)    # perfect transport (M01c), three error/timing setups
  V <- list(`M01c: white noise, exact flare timing, diagonal R`=list(U=upd(AO,bg="white"),I=upd(INV0,mode="exact",boot=100,skill=FALSE)),
    `persistent background, exact flare timing, tau and L`=list(U=AO,I=upd(INV0,mode="exact",tau=TAU,Lkm=LKM,boot=100,skill=FALSE)),
    `paper configuration: persistent background, flare timing unknown, tau and L`=list(U=AO,I=upd(INV0,tau=TAU,Lkm=LKM,boot=100,skill=FALSE)))
  O <- rbindlist(lapply(names(V),\(n){ r <- run_config(n,V[[n]]$U,V[[n]]$I,200,2000)
    rbind(metrics(rbind(r$gauss,r$total,fill=TRUE))$M[,interval:="Gaussian posterior"],metrics(rbind(r$boot,r$boot_total,fill=TRUE))$M[,interval:="block bootstrap 1 d"],fill=TRUE) }),fill=TRUE)
  fwrite(tag(O),sprintf("%s/P03pt_perfect_transport_%s.csv",OUT,eng)); print(O[el%in%c("F1","GBR","C005","H-25","SRU3","TOTAL"),.(case,interval,el,rel_bias=round(rel_bias,3),cov95=round(cov95,3))]) }
cat("P03",part,eng,"finished\n")
