# Step 3: (a) hourly SO2 at the nine monitors (data/so2_monitors_hourly.rds; EPA + CCND) and (b) CCND wind beside Welby wind (data/ccnd/wind_pairs.rds).
suppressMessages(library(data.table)); W <- readRDS("data/met_hourly.rds"); R0 <- fread("data/monitors.csv",colClasses=list(character="site"))
wh <- readRDS("data/wind_hourly.rds")[,.(t=h)]; cc <- merge(readRDS("data/ccnd/ccnd_so2_utc.rds"),wh,by="t")[site%in%R0$site&t>=min(W$t)&t<=max(W$t),.(t,site,v)]
M <- rbind(readRDS("data/epa_so2_hourly.rds")[site%in%R0$site,.(t,site,v)],cc); saveRDS(M,"data/so2_monitors_hourly.rds"); print(M[,.N,by=site])
# CCND wind: clock lag against Welby, then the mean of the usable CCND stations (CM2 and CM6 left out)
w <- dcast(readRDS("data/ccnd/ccnd_local.rds")[par%in%c("WS","WD")&h>=as.POSIXct("2025-03-31",tz="UTC")],site+h~par,value.var="v",fun.aggregate=mean); dd <- function(a,b) median(abs(((a-b)+180)%%360-180),na.rm=TRUE)
lag <- sapply(4:8,\(L){ m <- merge(w[!site%in%c("CM2","CM6"),.(t=h+L*3600,WD,WS)],W[,.(t,wd_3001,ws_3001)],by="t"); m[WS>1.5&ws_3001>1.5,dd(WD,wd_3001)] }); L <- (4:8)[which.min(lag)]; cat("CCND wind clock: +",L,"h\n")
w[,t:=h+L*3600]; v <- w[!site%in%c("CM2","CM6")&!is.na(WD)&!is.na(WS),.(wd_ccnd=(atan2(mean(sin(WD*pi/180)),mean(cos(WD*pi/180)))*180/pi)%%360,ws_ccnd=mean(WS)),by=t]
saveRDS(merge(W[,.(t,wd_3001,ws_3001)],v,by="t",all.x=TRUE),"data/ccnd/wind_pairs.rds")
