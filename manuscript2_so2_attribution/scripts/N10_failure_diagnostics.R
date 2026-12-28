# N10: can a failed inversion be recognised without knowing the truth? (rules: N00 addendum A)
source("scripts/M_run.R"); part <- commandArgs(TRUE)[1]
cs <- fread("results/M/M3_corr_scales.csv"); TAU <- cs$tau_h; LKM <- cs$L_km
wl1 <- setNames(rep(list(rep(1,nh)),3),SRC$src[SRC$flare]); E1 <- nominal_e(wl1)
CACHE <- "data/N/N10_jacobians.rds"
gb <- function(s,sgm=1){ options(M.sgm=sgm); on.exit(options(M.sgm=1))
  if(s==0) return(sapply(seq_len(NS),\(i) fp(spec(i),MET0,REC),simplify="array"))
  e <- trans_ens(upd(REF,wd_sd=s),50,seed=909); G <- Reduce(`+`,e)/50; rm(e); gc(); G }
if(!file.exists(CACHE)){ J <- list()
  for(s in c(0,10,20,30,40)) J[[sprintf("G_%d_1",s)]] <- gb(s)
  for(s in c(0,10,20,30)) for(m in c(0.7,1.4)) J[[sprintf("G_%d_%g",s,m)]] <- gb(s,m)
  for(s in c(0,10,20,30)) J[[sprintf("T_%d",s)]] <- ens_var(trans_ens(upd(REF,wd_sd=s),20,seed=313),E1)
  saveRDS(J,CACHE); cat("Jacobians cached\n") }
J <- readRDS(CACHE)
sect_all <- floor(((W$wd_3001+22.5)%%360)/45)+1
diagnose <- function(y,mask,a,yraw){ # a = assumed size (0,10,20,30); yraw = unprocessed observations, for the held-out split (P10)
  odd <- matrix(rep(dayi%%2==1,NM),nh,NM); sig <- sqrt(matrix(rep(SIGM,each=nh),nh,NM)^2+J[[sprintf("T_%d",a)]]); psd <- grp_psd(GROUPS$E); gn <- grp_nom(GROUPS$E)
  fit <- function(G,drop=NULL,use=NULL){ X <- columns(G,wl1,mask); p <- psd; if(!is.null(drop)){ X[,drop] <- 0; p[drop] <- 1e-3 }
    iv <- invert(X,y,p,sig,TAU,LKM,use=use); list(est=iv$m*gn,X=X,iv=iv) }
  b <- fit(J[[sprintf("G_%d_1",a)]]); est <- b$est
  trn <- ho_est(mask,odd); yh <- prel(yraw,mask,trn); Xh <- columns(J[[sprintf("G_%d_1",a)]],wl1,mask,trn); pr <- matrix(Xh%*%invert(Xh,yh,psd,sig,TAU,LKM,use=odd)$m,nh,NM); k <- !odd&mask&!is.na(yh)
  p10 <- fit(J[[sprintf("G_%d_1",a+10)]])$est; s07 <- fit(J[[sprintf("G_%d_0.7",a)]])$est; s14 <- fit(J[[sprintf("G_%d_1.4",a)]])$est
  nos <- fit(J[[sprintf("G_%d_1",a)]],drop=5)$est
  res <- y-matrix(b$X%*%b$iv$m,nh,NM); ok <- mask&!is.na(y); sc <- rep(sect_all,NM)[ok]; rr <- res[ok]
  mu <- tapply(rr,sc,mean); nn <- tapply(rr,sc,length); between <- sum(nn*(mu-mean(rr))^2,na.rm=TRUE)/(sum(!is.na(mu))-1); within <- var(rr)
  tot <- sum(est)
  data.table(F1=est[1],GBR=est[2],C005=est[3],H25=est[4],SRU3=est[5],total=tot,
    D1_neg_count=sum(est<0), D1_neg_size=sum(pmax(-est,0))/max(abs(tot),1),
    D2_heldout_r=cor(pr[k],yh[k]),
    D3_wind_sens=abs(sum(p10)-tot)/max(abs(tot),1),
    D4_disp_disagree=abs(sum(s14)-sum(s07))/max(abs(tot),1),
    D5_omit_sru3=abs(sum(nos)-tot)/max(abs(tot),1),
    D6_sector_ratio=between/within,
    D7_h25_vs_cems=abs(est[4]/NOM[["H-25"]]-1)) }
if(part=="sim"){
  set.seed(1010); NR <- 1000; tr_s <- sample(c(5,10,20,30,45),NR,TRUE); as_s <- sample(c(0,10,20,30),NR,TRUE)
  L <- mclapply(seq_len(NR),\(r){ set.seed(101000+r); U <- upd(REF,wd_sd=tr_s[r]); tr <- make_truth(U)
    yraw <- background(U,NM)+tr$Ytr; mask <- !is.na(yraw)&matrix(rep(!bad_h,NM),nh,NM); y <- prel(yraw,mask)
    d <- diagnose(y,mask,as_s[r],yraw); cbind(data.table(rep=r,true_sd=tr_s[r],assumed_sd=as_s[r],true_total=sum(tr$tm),true_H25=tr$tm[["H-25"]],true_SRU3=tr$tm[["SRU3"]]),d) },mc.cores=NCORE)
  bad <- sapply(L,inherits,"try-error"); if(any(bad)) message(sum(bad)," failed: ",L[[which(bad)[1]]]); D <- rbindlist(L[!bad])
  fwrite(D,"results/N/N10_sim_replicates.csv"); cat("replicates:",nrow(D),"\n") }
if(part=="eval"){ suppressMessages(library(pROC))
  D <- fread("results/N/N10_sim_replicates.csv")
  D[,acc_total:=abs(total/true_total-1)<=0.25]; D[,acc_stacks:=abs(H25/true_H25-1)<=0.5&abs(SRU3/true_SRU3-1)<=0.5]
  # direction: larger value = warning, except held-out skill (lower = warning)
  dg <- c("D1_neg_count","D1_neg_size","D2_heldout_r","D3_wind_sens","D4_disp_disagree","D5_omit_sru3","D6_sector_ratio","D7_h25_vs_cems")
  sgn <- ifelse(dg=="D2_heldout_r",-1,1); names(sgn) <- dg; trn <- D$rep%%2==1; tst <- !trn
  ev <- function(score,fail,lab,target){ s_tr <- score[trn]; f_tr <- fail[trn]; th <- sort(unique(s_tr)); yj <- sapply(th,\(t) mean(s_tr[f_tr]>=t)+mean(s_tr[!f_tr]<t)-1); t0 <- th[which.max(yj)]
    s <- score[tst]; f <- fail[tst]; a <- if(length(unique(f))==2) as.numeric(auc(roc(f,s,quiet=TRUE,direction="<"))) else NA
    data.table(target=target,diagnostic=lab,threshold=t0,AUC_test=a,sensitivity_test=mean(s[f]>=t0),specificity_test=mean(s[!f]<t0),failure_rate_test=mean(f)) }
  out <- list()
  for(tg in c("acc_total","acc_stacks")){ fail <- !D[[tg]]
    for(d in dg){ sc <- sgn[d]*D[[d]]; sc[is.na(sc)] <- max(sc,na.rm=TRUE); out[[length(out)+1]] <- ev(sc,fail,d,tg) }
    Z <- as.data.frame(D[,..dg]); Z[is.na(Z)] <- 0; Z <- as.data.frame(scale(Z)); fitl <- glm(fail~.,data=cbind(fail=fail,Z)[trn,],family=binomial)
    out[[length(out)+1]] <- ev(predict(fitl,newdata=Z),fail,"logistic combination (all)",tg)
    nd <- setdiff(dg,"D7_h25_vs_cems"); fitm <- glm(fail~.,data=cbind(fail=fail,Z[,nd])[trn,],family=binomial)
    out[[length(out)+1]] <- ev(predict(fitm,newdata=Z[,nd]),fail,"logistic combination (without CEMS check D7)",tg)
    out[[length(out)+1]] <- ev(as.numeric(D$D1_neg_count>0)+as.numeric(D$D2_heldout_r<0.1),fail,"simple: any negative + held-out r<0.1",tg) }
  O <- rbindlist(out); fwrite(O,"results/N/N10_diagnostic_performance.csv"); options(width=200); print(O[,lapply(.SD,\(z) if(is.numeric(z)) round(z,2) else z)])
  saveRDS(list(D=D),"results/N/N10_eval.rds") }
if(part=="real"){
  RW <- as.POSIXct(fread("results/N/N00_reserved_hours.csv")$t,tz="UTC"); resv <- W$t%in%unique(as.POSIXct(unlist(lapply(-3:3,\(k) as.numeric(RW)+k*3600)),origin="1970-01-01",tz="UTC"))
  mask0 <- !is.na(Y0)&matrix(rep(!bad_h&!resv,NM),nh,NM); y <- prel(Y0,mask0)
  out <- rbindlist(lapply(c(0,10,20,30),\(a) cbind(data.table(assumed_sd=a),diagnose(y,mask0,a,Y0))))
  fwrite(out,"results/N/N10_real_diagnostics.csv"); options(width=220); print(out[,lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)])
  D <- fread("results/N/N10_sim_replicates.csv"); D[,acc_total:=abs(total/true_total-1)<=0.25]
  q <- D[,lapply(.SD,\(z) quantile(z,.5,na.rm=TRUE)),by=acc_total,.SDcols=patterns("^D[0-9]")]; cat("\nSimulation medians by accuracy (total within 25%):\n"); print(q[,lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)]) }
