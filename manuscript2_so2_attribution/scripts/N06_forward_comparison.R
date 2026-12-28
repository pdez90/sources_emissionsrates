# N6 forward comparison on H-25 (rules: N00 section N6 + addenda A, B). NEI 2023 geometry. Reserved-set SO2 is read here for the first time.
options(M.nei2023pos=TRUE); source("scripts/M_engine.R"); set.seed(606)
ih <- which(SRC$src=="H-25"); sH <- spec(ih); rec <- REC; EHs <- EH
eval(parse(text=readLines("scripts/M05c_forward_validation.R")[10:29]))   # puff_run, lin, uv, pH, wf_welby (unchanged from M5c)
mask0 <- !is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM); Yobs <- prel(Y0,mask0)
H5 <- fread("results/M/M5_selected_hours.csv")[,.(t=as.POSIXct(t,tz="UTC"),set,ev=paste0("M5_",ev))]
HR <- fread("results/N/N00_reserved_hours.csv")[,.(t=as.POSIXct(t,tz="UTC"),set="reserved",ev=paste0("R_",ev))]
H <- rbind(H5,HR); H[,i:=match(t,W$t)]
avgH <- function(sd,nmem=50){ U <- upd0(REF,wd_sd=sd); L <- mclapply(seq_len(nmem),\(k){ set.seed(505000+k); m <- truth_met(U); fp(draw_release(ih,U),m,REC,runif(1,1-U$h_rng,1+U$h_rng)) },mc.cores=NCORE); Reduce(`+`,L)/nmem }
upd0 <- function(b,...){ a <- list(...); for(n in names(a)) b[n] <- list(a[[n]]); b }
rel <- sort(unique(unlist(lapply(H$i,\(i) (i-3):(i+3))))); rel <- rel[rel>=1&rel<=nh]
models <- list(`sharp plume`=fp(sH,MET0,rec)*EHs, `wind-averaged 10 deg`=avgH(10)*EHs, `wind-averaged 20 deg`=avgH(20)*EHs)
cat("puff...\n"); models$`puff (Welby winds)` <- puff_run(rel,wf_welby)
rows <- list(); evr <- list()
for(e in unique(H$ev)){ ii <- H[ev==e]$i; w <- sort(unique(c(ii,ii+1,ii+2,ii+3))); w <- w[w<=nh]; s <- H[ev==e]$set[1]; ob <- Yobs[w,,drop=FALSE]
  for(mn in names(models)){ pr <- models[[mn]][w,,drop=FALSE]; io <- colSums(pmax(ob,0),na.rm=TRUE); ip <- colSums(pr)
    evr[[length(evr)+1]] <- data.table(ev=e,set=s,model=mn,pred_int=sum(ip),obs_int=sum(io),top_pred=R0$site[which.max(ip)],top_obs=R0$site[which.max(io)])
    rows[[length(rows)+1]] <- data.table(ev=e,set=s,model=mn,hi=rep(w,NM),site=rep(R0$site,each=length(w)),pred=as.vector(pr),obs=as.vector(ob)) } }
X <- rbindlist(rows)[!is.na(obs)]; E <- rbindlist(evr); saveRDS(list(X=X,E=E),"results/N/N06_predictions.rds")
met <- function(D) D[,.(events=uniqueN(ev),monitor_hours=.N,n_obs_gt2=sum(obs>2),spearman=suppressWarnings(cor(pred,obs,method="spearman")),pearson=suppressWarnings(cor(pred,obs)),
   obs_when_hit=mean(obs[pred>0.5]),n_hit=sum(pred>0.5),obs_when_zero=mean(obs[pred<0.05]))]
S <- X[,met(.SD),by=.(set,model)]
ID <- E[,.(correct_top_monitor=sum(top_pred==top_obs),obs_over_pred=sum(obs_int)/sum(pred_int)),by=.(set,model)]
S <- merge(S,ID,by=c("set","model")); fwrite(S,"results/N/N06_skill.csv"); options(width=230); print(S[order(set,model),lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)])
# ranking rule: 90% event-block bootstrap (1000) of Spearman difference, per set
mn <- names(models); B <- 1000
rk <- rbindlist(lapply(c("reserved","evaluation","held_out"),\(st){ D <- X[set==st]; evs <- unique(D$ev); Ds <- split(D,by="ev")
  bs <- replicate(B,{ smp <- sample(evs,length(evs),TRUE); Z <- rbindlist(Ds[smp]); sapply(mn,\(m) with(Z[model==m],suppressWarnings(cor(pred,obs,method="spearman")))) })
  rbindlist(combn(mn,2,simplify=FALSE,FUN=\(p){ d <- bs[p[1],]-bs[p[2],]; q <- quantile(d,c(.05,.95),na.rm=TRUE)
    data.table(set=st,model_x=p[1],model_y=p[2],spearman_diff=S[set==st&model==p[1]]$spearman-S[set==st&model==p[2]]$spearman,lo90=q[1],hi90=q[2],
      verdict=fifelse(q[1]>0,paste(p[1],"beats",p[2]),fifelse(q[2]<0,paste(p[2],"beats",p[1]),"cannot rank"))) })) }))
fwrite(rk,"results/N/N06_ranking.csv"); print(rk[,lapply(.SD,\(z) if(is.numeric(z)) round(z,3) else z)])
