# Step 5: two settings estimated from the measured data. (a) time and distance scales of the residual correlation of the pre-processed SO2 series;
# (b) wind-direction error by wind speed, from hourly CCND-minus-Welby differences (robust SD divided by sqrt(2) for one record).
source("scripts/engine.R"); dir.create("results/settings",FALSE,TRUE); E0 <- prel(Y0,!is.na(Y0)&matrix(rep(!bad_h,NM),nh,NM)); lagv <- 1:48
ac <- sapply(seq_len(NM),\(j) acf(E0[,j],lag.max=48,na.action=na.pass,plot=FALSE)$acf[-1]); tau <- apply(ac,2,\(a){ k <- which(a>0.05&lagv<=24); if(length(k)<2) NA else -1/coef(lm(log(a[k])~0+lagv[k])) })
cm <- cor(E0,use="pairwise.complete.obs"); pr <- which(upper.tri(cm),arr.ind=TRUE); sp <- data.table(d=DKM[pr],r=cm[pr]); L <- coef(nls(r~exp(-d/L),sp[r>0],start=list(L=1)))[["L"]]
fwrite(data.table(tau_h=median(tau,na.rm=TRUE),L_km=L,tau_by_monitor=paste(round(tau,1),collapse=" ")),"results/settings/error_correlation.csv")
B <- readRDS("data/ccnd/wind_pairs.rds")[!is.na(wd_ccnd)&!is.na(wd_3001)&ws_ccnd>=0.5&ws_3001>=0.5]; B[,d:=((wd_ccnd-wd_3001+180)%%360)-180]; br <- c(0,2,4,6,Inf)
f <- \(x) list(n=length(x),sd_difference=mad(x),sigma=round(mad(x)/sqrt(2),2)); S <- B[,f(d),keyby=.(k=findInterval(ws_3001,br))][,.(level=c("<2","2-4","4-6",">=6")[k],lo=br[k],hi=br[k+1],n,sd_difference,sigma)]
fwrite(S,"results/settings/wind_direction_sd_by_speed.csv")
O <- rbind(B[,f(d)][,level:="both speeds >= 0.5 m/s"],B[ws_3001>=2&ws_ccnd>=2,f(d)][,level:="both speeds >= 2 m/s"]); setcolorder(O,"level"); fwrite(O,"results/settings/wind_direction_sd_overall.csv")
print(fread("results/settings/error_correlation.csv")); print(S); print(O)
