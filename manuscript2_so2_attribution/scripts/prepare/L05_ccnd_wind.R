# L05 prep: hourly CCND wind record (rules addendum L5)
library(data.table)
z <- readRDS("data/I/ccnd_local.rds")[par%in%c("WS","WD")&h>=as.POSIXct("2025-03-31",tz="UTC")]
w <- dcast(z,site+h~par,value.var="v",fun.aggregate=mean)
W <- readRDS("data/L/L01_met.rds")
dd <- function(a,b) median(abs(((a-b)+180)%%360-180),na.rm=TRUE)
lag <- sapply(4:8,\(L){ m <- merge(w[!site%in%c("CM2","CM6"),.(t=h+L*3600,WD,WS)],W[,.(t,wd_3001,ws_3001)],by="t"); m[WS>1.5&ws_3001>1.5,dd(WD,wd_3001)] }); names(lag) <- 4:8
L <- as.integer(names(which.min(lag))); cat("Median direction difference from Welby by clock lag:",paste(names(lag),round(lag),collapse="; "),"-> lag",L,"\n")
w[,t:=h+L*3600]; v <- w[!site%in%c("CM2","CM6")&!is.na(WD)&!is.na(WS),.(wd_ccnd=(atan2(mean(sin(WD*pi/180)),mean(cos(WD*pi/180)))*180/pi)%%360,ws_ccnd=mean(WS),n_ccnd=.N),by=t]
W <- merge(W,v,by="t",all.x=TRUE); cat("L-period hours with CCND wind:",W[!is.na(wd_ccnd),.N],"from",format(min(W[!is.na(wd_ccnd)]$t)),"to",format(max(W[!is.na(wd_ccnd)]$t)),"\n")
cat("CCND record vs Welby: median direction difference",round(W[ws_ccnd>1.5&ws_3001>1.5,dd(wd_ccnd,wd_3001)]),"deg; median speed ratio",round(W[,median(ws_ccnd/ws_3001,na.rm=TRUE)],2),"\n")
cat("For comparison, La Casa vs Welby:",round(W[ws_0026>1.5&ws_3001>1.5,dd(wd_0026,wd_3001)]),"deg\n")
saveRDS(W,"data/L/L05_met.rds")
