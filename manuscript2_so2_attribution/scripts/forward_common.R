# forward_common.R: the six forward models on one common sample of monitor-hours (hours with valid AERMOD meteorology). Builds X.
suppressMessages(library(data.table)); K_PPB <- 2.62/2.286      # the AERMOD and HYSPLIT files are in ppb at 2.62 ug/m3 per ppb; the paper uses 2.286
A <- fread("data/aermod/return/aermod_return_welby_setup.csv")[met_status=="ok"]; A[,t:=as.POSIXct(t_utc_hour_beginning,format="%Y-%m-%d %H:%M",tz="UTC")]
A0 <- A[member==0,.(t,site=as.character(site),pred=so2_ppb_predicted*K_PPB)]; AM <- A[,.(pred=mean(so2_ppb_predicted)*K_PPB),by=.(t,site=as.character(site))]; okh <- A0[,.(n=.N),by=t][n==uniqueN(A0$site)]$t
X6 <- readRDS("results/forward_models/predictions.rds"); base <- unique(X6[,.(ev,set,hi,t,site,obs)]); mk <- function(D,nm) merge(base,D,by=c("t","site"))[,model:=nm]
hy <- \(f) fread(file.path("data/hysplit",f))[,.(t=as.POSIXct(t,format="%Y-%m-%dT%H:%M:%SZ",tz="UTC"),site=as.character(site),ppb)][,.(pred=mean(ppb)*K_PPB),by=.(t,site)]
HY <- rbind(mk(hy("hysplit_selected_events.csv"),"HYSPLIT")[set!="reserved"],mk(hy("hysplit_reserved_events.csv"),"HYSPLIT")[set=="reserved"]); cl <- c("t","site","ev","set","hi","obs","pred","model")
ALL <- rbind(X6[,..cl],HY[,..cl],mk(A0,"AERMOD")[,..cl],mk(AM,"AERMOD, mean of 11 stack cases")[,..cl]); X <- merge(ALL,base[t%in%okh,.(ev,hi,site)],by=c("ev","hi","site")); stopifnot(X[,.N,by=.(set,model)][,uniqueN(N),by=set]$V1==1)
