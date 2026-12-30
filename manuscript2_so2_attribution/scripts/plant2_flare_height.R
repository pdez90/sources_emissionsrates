# Do the conclusions depend on the release height of the Plant 2 flare (C005)? 30, 46 and 76 m against the 60.35 m of the source table, in the
# synthetic truth and in the inversion. Replicate k has the same emissions, wind errors and background at every height, so differences are paired.
source("scripts/setup.R"); NR <- 200; H0 <- SRC[src=="C005",h]; H <- sort(unique(c(30,46,76,H0))); SRC0 <- copy(SRC); set_h <- function(x) assign("SRC",copy(SRC0)[src=="C005",h:=x],envir=globalenv())
TRUTH_H <- H0; make_truth_ <- make_truth; make_truth <- function(...){ old <- SRC; on.exit(assign("SRC",old,envir=globalenv())); set_h(TRUTH_H); make_truth_(...) }   # C005 is at TRUTH_H only while the data are made
G20 <- readRDS(GBAR20); rel <- function(x,y) max(abs(x-y))/max(abs(y)); key <- \(x) as.character(x)
INVH <- lapply(setNames(H,key(H)),\(x){ set_h(x); g <- sapply(seq_len(NS),\(i) fp(spec(i),MET0,REC),simplify="array"); gb <- gbar(REF)
  stopifnot(rel(g[,,-3],G0[,,-3])<1e-9,rel(gb[,,-3],G20[,,-3])<1e-9); if(x==H0) stopifnot(rel(g,G0)<1e-9,rel(gb,G20)<1e-9)      # only C005 may change
  o <- list(G=g,GB=gb,V0=tvar(upd(REF,wd_sd=0)),V20=tvar(REF)); set_h(H0); cat("inversion side ready:",x,"m\n"); o })
B0 <- upd(INV0,tau=TAU,Lkm=LKM,skill=FALSE); A_ <- \(k) upd(B0,trvar=k$V0,G=k$G); B_ <- \(k) upd(B0,trvar=k$V20,G=k$GB)
SETS <- list(sharp=list(I=A_,U=REF,seed=24000),wind_averaged=list(I=B_,U=REF,seed=24000),`wind_averaged, SRU3 omitted`=list(I=\(k) upd(B_(k),group="D"),U=REF,seed=24000),
  `C005 zero, sharp`=list(I=\(k) upd(INV0,nonneg=TRUE,G=k$G,skill=FALSE),U=upd(REF,zero="C005"),seed=1300),`C005 zero, wind_averaged`=list(I=\(k) upd(B_(k),nonneg=TRUE),U=upd(REF,zero="C005"),seed=1300))
oth <- setdiff(H,H0); zero <- \(s) startsWith(s,"C005 zero"); cells <- rbindlist(lapply(names(SETS),\(s) data.table(setup=s,truth_h=if(zero(s)) H else c(H,oth),assumed_h=if(zero(s)) H else c(H,rep(H0,length(oth))))))
D <- list(); Z <- list()
for(i in seq_len(nrow(cells))){ cl <- cells[i]; S <- SETS[[cl$setup]]; TRUTH_H <- cl$truth_h; r <- run_config(cl$setup,S$U,S$I(INVH[[key(cl$assumed_h)]]),NR,S$seed); TRUTH_H <- H0; k <- c("rep","el","truth","est","lo95","hi95")
  tt <- r$total[,..k]; if(cl$setup=="wind_averaged, SRU3 omitted") tt <- rbind(tt,tt[el=="TOTAL"][,`:=`(el="TOTAL vs all five",truth=truth+NOM[["SRU3"]])])
  D[[i]] <- rbind(r$gauss[,..k],tt)[,`:=`(setup=cl$setup,truth_h=cl$truth_h,assumed_h=cl$assumed_h)]
  if(zero(cl$setup)) Z[[i]] <- merge(r$gauss[el=="C005",.(rep,est,d1=lo95_1s>0)],r$nonneg[el=="C005",.(rep,est_nonneg=est,d2=p_gt1>=0.95)],by="rep")[,`:=`(setup=cl$setup,assumed_h=cl$assumed_h)]
  cat(sprintf("%2d/%d %s truth %g assumed %g done\n",i,nrow(cells),cl$setup,cl$truth_h,cl$assumed_h)) }
D <- rbindlist(D)[,err:=est-truth]; Z <- rbindlist(Z); by_ <- c("setup","truth_h","assumed_h","el")
O <- D[,.(truth=mean(truth),mean_est=mean(est),bias=mean(err),bias_se=sd(err)/sqrt(.N),rel_bias=if(mean(truth)>0) mean(err)/mean(truth) else NA_real_,rmse=sqrt(mean(err^2)),cov95=mean(truth>=lo95&truth<=hi95),n_rep=.N),by=by_]
# the table height must reproduce the headline and zero-flare rows
P <- rbind(fread("results/headline/setups_trim.csv")[,.(setup=case,el,b0=bias,r0=rmse,c0=cov95)],fread("results/intervals/nonnegativity.csv")[case=="C005 true zero"&kind=="gauss",.(setup="C005 zero, sharp",el,b0=bias,r0=rmse,c0=cov95)])
K <- merge(O[truth_h==H0&assumed_h==H0],P,by=c("setup","el")); stopifnot(nrow(K)==26,K[,max(abs(bias-b0),abs(rmse-r0),abs(cov95-c0))]<1e-9); cat(H0,"m reproduces",nrow(K),"rows of the main results\n")
set.seed(2020); IX <- replicate(2000,sample.int(NR,replace=TRUE)); rm_ <- \(e) sqrt(mean(e^2)); se <- \(v) sd(v)/sqrt(length(v)); main <- \(d) d$truth_h==H0&d$assumed_h==H0
X <- merge(D[!main(D)],D[main(D),.(setup,el,rep,e0=err)],by=c("setup","el","rep")); setorder(X,setup,truth_h,assumed_h,el,rep)
O <- merge(O,X[,.(d_bias=mean(err-e0),d_bias_se=se(err-e0),d_rmse=rm_(err)-rm_(e0),d_rmse_se=sd(apply(IX,2,\(j) rm_(err[j])-rm_(e0[j])))),by=by_],by=by_,all.x=TRUE)
W2 <- dcast(D[el%in%c("FLARES","STACKS")],setup+truth_h+assumed_h+rep~el,value.var="err")
FS <- W2[,.(flare_stack_error_cor=cor(FLARES,STACKS),share_opposite_signs=mean(sign(FLARES)!=sign(STACKS)),share_flares_high_stacks_low=mean(FLARES>0&STACKS<0)),by=.(setup,truth_h,assumed_h)]
FD <- merge(Z,Z[assumed_h==H0,.(setup,rep,a1=d1,a2=d2)],by=c("setup","rep"))[,.(mean_est=mean(est),mean_est_nonneg=mean(est_nonneg),false_det_unconstrained=mean(d1),d_unc=mean(d1-a1),d_unc_se=se(d1-a1),false_det_constrained=mean(d2),d_con=mean(d2-a2),d_con_se=se(d2-a2)),by=.(setup,assumed_h)]
x_ <- \(s,t,h,e,k="bias") O[setup==s&truth_h==t&assumed_h==h&el==e][[k]]; wa <- "wind_averaged"
RD <- unique(cells[setup=="sharp",.(truth_h,assumed_h)])[,{ t <- truth_h; h <- assumed_h; a <- x_("sharp",t,h,"TOTAL","rel_bias"); b <- x_(wa,t,h,"TOTAL","rel_bias"); f <- x_(wa,t,h,"FLARES","mean_est")/x_(wa,t,h,"FLARES","truth"); s <- x_(wa,t,h,"STACKS","rel_bias")
  r <- FS[setup==wa&truth_h==t&assumed_h==h]$flare_stack_error_cor; q <- x_(wa,t,h,"SRU3")/x_(wa,t,h,"STACKS"); o4 <- sapply(c("F1","GBR","C005","H-25"),\(e) x_("wind_averaged, SRU3 omitted",t,h,e)); z <- FD[setup=="C005 zero, sharp"&assumed_h==h]; m <- t==h
  .(sharp_total=a,averaged_total=b,holds_total=a< -0.5&abs(b)<=0.1,flare_ratio=f,stack_rel=s,err_cor=r,holds_compensation=f>=4&f<=6&s<= -0.25&s>= -0.45&r<= -0.7,sru3_share_of_deficit=q,holds_sru3=s<0&q>0.5,c005_bias_sru3_omitted=o4[["C005"]],holds_omission=o4[["C005"]]>50&which.max(o4)==3,
    false_det_unconstrained=if(m) z$false_det_unconstrained else NA_real_,false_det_constrained=if(m) z$false_det_constrained else NA_real_,holds_false_detection=if(m) z$false_det_unconstrained>=0.95&z$false_det_constrained>=0.95 else NA) },by=.(i=seq_len(nrow(unique(cells[setup=="sharp",.(truth_h,assumed_h)]))),truth_h_m=truth_h,assumed_h_m=assumed_h)][,i:=NULL]
n <- "plant2_flare_height"; put(O,n,"bias.csv"); put(FS,n,"flare_stack.csv"); put(FD,n,"false_detection.csv"); put(RD,n,"readings.csv"); put(D[el%in%c("C005","SRU3","FLARES","STACKS","TOTAL"),.(setup,truth_h,assumed_h,rep,el,truth=signif(truth,7),est=signif(est,7))],n,"reps.csv")
options(width=250); rn <- \(d) d[,lapply(.SD,\(x) if(is.numeric(x)) round(x,3) else x)]; print(rn(O[el%in%c("C005","FLARES","STACKS","TOTAL")]),nrows=200); print(rn(FD)); print(rn(RD))
