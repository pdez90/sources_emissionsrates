# Step 6: averaged footprints and transport variances used by several scripts (data/cache/, about 140 MB; rebuilt from fixed seeds).
source("scripts/setup.R"); dir.create("data/cache",FALSE,TRUE); saveRDS(gbar(REF),GBAR20); cat("wind-averaged 20 deg done\n")
J <- list(); sc <- function(m,expr){ options(so2.sigma_scale=m); on.exit(options(so2.sigma_scale=1)); force(expr) }                  # diagnostics
g1 <- \(s) if(s==0) sapply(seq_len(NS),\(i) fp(spec(i),MET0,REC),simplify="array") else gbar(upd(REF,wd_sd=s))    # assumed 0 deg = the sharp plume
for(s in c(0,10,20,30,40)) J[[sprintf("G_%d_1",s)]] <- g1(s); for(s in c(0,10,20,30)) for(m in c(0.7,1.4)) J[[sprintf("G_%d_%g",s,m)]] <- sc(m,g1(s))
for(s in c(0,10,20,30)) J[[sprintf("T_%d",s)]] <- tvar(upd(REF,wd_sd=s)); saveRDS(J,"data/cache/jacobians.rds"); rm(J); cat("diagnostic Jacobians done\n")
mem <- CJ(a=c(10,20,30),wind=c("welby","lacasa"),sgm=c(0.7,1.4))                                                      # structural ensemble
L <- lapply(seq_len(nrow(mem)),\(k){ U <- upd(REF,wd_sd=mem$a[k],truth_wind=mem$wind[k]); sc(mem$sgm[k],list(G=gbar(U,n=30),T=tvar(U))) }); saveRDS(list(mem=mem,L=L),"data/cache/ensemble_members.rds"); cat("ensemble members done\n")
