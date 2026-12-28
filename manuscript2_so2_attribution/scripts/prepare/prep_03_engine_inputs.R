# Step 3: the two engine inputs that contain CCND data.
#  (a) data/L/L05_met.rds: EPA/AirNow hourly wind (data/L/L01_met.rds, shipped) + CCND wind, by the paper's L05_ccnd_wind.R (unchanged).
#  (b) data/K/K04_objects.rds: hourly SO2 at the nine monitors. In the paper this object was built by K04_event_tests.R from EPA AQS/AirNow
#      and CCND; the engine uses only element M, rows par == "SO2" at the nine sites, columns t, site, v. The release ships the EPA rows
#      (data/K/epa_so2_hourly.rds) and rebuilds the CCND rows exactly as K04 did: CCND hourly rows merged by hour with data/I/wind_hourly.rds.
# Run from the release root after prep_02.
suppressMessages(library(data.table))
source("scripts/prepare/L05_ccnd_wind.R")
W <- readRDS("data/L/L05_met.rds"); R0 <- readRDS("data/L/L02_G_central.rds")$R
cc <- readRDS("data/I/ccnd_hourly_utc.rds")[,.(net=paste0("CCND-",era),par,site,t,v,la,lo)]
wh <- readRDS("data/I/wind_hourly.rds")[,.(t=h)]
cc <- merge(cc,wh,by="t")[par=="SO2"&site%in%R0$site&t>=min(W$t)&t<=max(W$t),.(t,net,par,site,v)]
M <- rbind(readRDS("data/K/epa_so2_hourly.rds"),cc)
saveRDS(list(M=M),"data/K/K04_objects.rds"); cat("monitor rows:",nrow(M),"\n"); print(M[,.N,by=.(net,site)])
