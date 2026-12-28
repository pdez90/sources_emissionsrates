# P02 unit tests for M_engine_v2.R (rules results/P/P02/P02_rules_frozen.txt) -> results/P/P02/P02_unit_tests.csv
options(M.nei2023pos=TRUE); source("scripts/M_engine_v2.R"); T <- list(); add <- function(test,value,target,pass) T[[length(T)+1]] <<- data.table(test,value=signif(value,4),target,pass)
set.seed(20261228)
for(mu in c(-8,-3,0,3,8)){ d <- tmvn_gibbs(mu,matrix(1),4000); ex <- mu+dnorm(-mu)/pnorm(mu)
  add(sprintf("truncnorm mean, mu=%+d sd: draw mean",mu),mean(d),sprintf("%.4f",ex),abs(mean(d)-ex)<0.05*max(ex,0.2))
  add(sprintf("truncnorm mu=%+d sd: share of exact zeros",mu),mean(d==0),"0",mean(d==0)==0) }
d <- tmvn_gibbs(c(-8,2),matrix(c(1,0.5,0.5,1),2),4000); add("bivariate truncnorm, mu=(-8,2): min draw > 0",min(d),"> 0",min(d)>0)
# bootstrap regression test (one series, noise sd 1, independent errors): bootstrap SD / posterior SD
x <- rnorm(nh); bt <- function(miss){ y <- 2*x+rnorm(nh); if(miss) y[dayi%%5%in%c(1,3)] <- NA
  iv <- invert(matrix(x,nh,1),matrix(y,nh,1),psd=1e3,sigM=matrix(1,nh,1),boot=500,bblock=1); sd(as.vector(iv$boot))/sqrt(iv$P[1,1]) }
bt2 <- function(){ e <- as.vector(arima.sim(list(ar=exp(-1/5)),nh))*sqrt(1-exp(-2/5)); y <- 2*x+e; y[dayi%%5%in%c(1,3)] <- NA
  iv <- invert(matrix(x,nh,1),matrix(y,nh,1),psd=1e3,sigM=matrix(1,nh,1),tau=5,boot=500,bblock=1); sd(as.vector(iv$boot))/sqrt(iv$P[1,1]) }
r3 <- bt2(); add("bootstrap SD / posterior SD, AR(1) errors tau 5 h, whitened, 40% of days missing",r3,"0.9-1.1",abs(r3-1)<0.1)
r1 <- bt(TRUE); r2 <- bt(FALSE); add("bootstrap SD / posterior SD, 40% of days missing",r1,"0.9-1.1",abs(r1-1)<0.1); add("bootstrap SD / posterior SD, fully observed",r2,"0.9-1.1",abs(r2-1)<0.1)
add("ppb factor: G0 scaled by 2.62/2.286",KPPB,"1.146",abs(KPPB-1.1461)<1e-3)
add("sigma definition: all nine monitors > 0.05 ppb",min(SIGM),"> 0.05",min(SIGM)>0.05)
# detection columns appear and behave: zero-truth element, constrained draws
o <- ints(NULL,NULL,"z",0,draws=matrix(abs(rnorm(2000,0,0.1)),ncol=1)); add("P(>1 t/yr) for draws ~|N(0,0.1)|",o$p_gt1,"0",o$p_gt1==0)
o <- ints(0.5,1,"z",0); add("one-sided lower bound, m=0.5 sd=1",o$lo95_1s,"-1.145",abs(o$lo95_1s+1.1449)<1e-3)
R <- rbindlist(T); fwrite(R,"results/P/P02/P02_unit_tests.csv"); print(R); if(!all(R$pass)) stop("unit test failed")
