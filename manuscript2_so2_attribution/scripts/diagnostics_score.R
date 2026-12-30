# diagnostics_score.R: read the development and validation replicates and compute every warning score (larger = warning). The combinations are
# logistic regressions fitted on the odd development replicates; scaling and coefficients are then fixed. Used by diagnostics.R eval and Fig. 6.
suppressMessages({library(data.table); library(pROC)}); if(!exists("put")) put <- function(x,dir,name) fwrite(x,file.path("results",dir,name))
DG <- c("D1_neg_count","D1_neg_size","D2_heldout_r","D3_wind_sens","D4_disp_disagree","D5_omit_sru3","D6_sector_ratio","D7_h25_vs_cems"); ND <- setdiff(DG,"D7_h25_vs_cems")
auc_ <- function(f,s) as.numeric(auc(roc(f,s,quiet=TRUE,direction="<")))
SC <- local({ D <- fread("results/diagnostics/development_reps.csv"); N <- fread("results/diagnostics/validation_reps.csv"); D[,fail:=abs(total/true_total-1)>0.25]; N[,fail:=abs(total/true_total-1)>0.25]
  z0 <- \(X){ Z <- as.data.frame(X[,..DG]); Z[is.na(Z)] <- 0; Z }; mu <- colMeans(z0(D)); s <- apply(z0(D),2,sd); scl <- \(X) as.data.frame(sweep(sweep(z0(X),2,mu),2,s,"/")); trn <- D$rep%%2==1
  A <- glm(fail~.,data=cbind(fail=D$fail,scl(D))[trn,],family=binomial); B <- glm(fail~.,data=cbind(fail=D$fail,scl(D)[,ND])[trn,],family=binomial)
  one <- \(X) c(lapply(setNames(DG,DG),\(d){ v <- if(d=="D2_heldout_r") -X[[d]] else X[[d]]; v[is.na(v)] <- Inf; v }),list(combined=predict(A,scl(X)),`combined without CEMS`=predict(B,scl(X)[,ND])))
  list(D=D,N=N,sD=one(D),sN=one(N)) })
