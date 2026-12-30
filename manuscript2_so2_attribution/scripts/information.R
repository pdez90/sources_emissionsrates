# Information content (degrees of freedom for signal, posterior SD) on the real data mask, and simulated error, for nine combinations of
# flare timing (none, satellite, hourly) and error model; share of negative estimates in the unconstrained inversion. Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim"); source("scripts/setup.R"); set.seed(202)
cfg <- CJ(md=c("none","sat","hourly"),Rk=c("measurement","measurement + transport","correlated measurement + transport"),sorted=FALSE)
tr <- make_truth(REF); wl <- lapply(setNames(nm=c("none","sat","hourly")),\(md) sapply(FL,\(s) weights(tr$ev[[s]],md),simplify=FALSE)); ens <- trans_ens(REF,20)
psd <- PRIOR_SD/NOM; Y <- prel(Y0,mask0)
info <- function(md,Rk){ X <- columns(G0,wl[[md]],mask0); sig <- matrix(rep(SIGM,each=nh),nh,NM); if(Rk!="measurement") sig <- sqrt(sig^2+ens_var(ens,nominal_e(wl[[md]])))
  k <- startsWith(Rk,"correlated"); P <- invert(X,Y,psd,sig,if(k) TAU else 0,if(k) LKM else 0)$P; A <- diag(NS)-P%*%diag(1/psd^2)
  data.table(timing=md,errors=Rk,DOFS=sum(diag(A)),t(setNames(sqrt(diag(P))*NOM,paste0("post_sd_",SRC$src)))) }
O <- rbindlist(Map(info,cfg$md,cfg$Rk)); print(O); put(O[,error_rule:=RULE],"information",sprintf("information_%s.csv",RULE))
TV <- tvar(REF); S <- rbindlist(lapply(seq_len(nrow(cfg)),\(k){ I <- upd(INV0,mode=cfg$md[k]); if(cfg$Rk[k]!="measurement") I$trvar <- TV; if(startsWith(cfg$Rk[k],"correlated")) I <- upd(I,tau=TAU,Lkm=LKM)
  r <- run_config(paste(cfg$md[k],cfg$Rk[k],sep=" | "),REF,I,200,2000); cat(k,"done\n"); summ(r) }),fill=TRUE); put(S[,error_rule:=RULE],"information",sprintf("simulated_error_%s.csv",RULE))
r <- run_config("reference",REF,INV0,200,1100); put(r$gauss[,.(share_negative=mean(est<0)),by=el][,error_rule:=RULE],"information",sprintf("negative_share_%s.csv",RULE))
