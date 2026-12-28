# P10: overall robust SD of the CCND-minus-Welby wind-direction difference, all speeds, same definition as P02_speed_sigma_single_mad.csv
# (N01: hours with both speeds >= 0.5 m/s; single MAD x 1.4826; per record = divided by sqrt(2)). Must reproduce the four speed bins first.
library(data.table); W <- readRDS("data/L/L05_met.rds"); s <- fread("results/P/P02/P02_speed_sigma_single_mad.csv")
B <- W[!is.na(wd_ccnd)&!is.na(wd_3001)&ws_ccnd>=0.5&ws_3001>=0.5]; B[,`:=`(d=((wd_ccnd-wd_3001+180)%%360)-180,level=as.character(cut(ws_3001,c(0,2,4,6,Inf),right=FALSE,labels=c("<2","2-4","4-6",">=6"))))]
f <- function(x) list(n=length(x),sd_difference=mad(x),sigma_per_record=mad(x)/sqrt(2))      # mad() already includes 1.4826
b <- B[,f(d),by=level][match(s$level,level)]; stopifnot(identical(as.integer(b$n),as.integer(s$n)),max(abs(b$sigma_per_record-s$sigma))<0.01)
k <- B[ws_3001>=2&ws_ccnd>=2]
O <- rbind(b[,rule:="speed bin"],B[,f(d)][,`:=`(level="all speeds",rule="both >= 0.5 m/s")],k[,f(d)][,`:=`(level="all speeds >= 2 m/s",rule="both >= 2 m/s")],fill=TRUE)
fwrite(O,"results/P/P10/P10_wind_difference_overall.csv"); print(O)
