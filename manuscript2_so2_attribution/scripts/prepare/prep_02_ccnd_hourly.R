# Step 2: CCND workbooks -> hourly UTC tables. Runs the paper's loader unchanged (I08_ccnd_load.R: data/I/ccnd_local.rds and the clock check
# results/I/I08_ccnd_clock.csv against EPA NO2), then the CCND clock/era step of the paper's I09_ccnd_test.R (copied verbatim below,
# lines 5-24 of that script; the CCND site coordinates are those published by CCND) -> data/I/ccnd_hourly_utc.rds. Run from the release root.
suppressMessages({library(data.table); library(readxl)}); dir.create("results/I",FALSE,TRUE)
src <- readLines("scripts/prepare/I08_ccnd_load.R")
src <- sub('readRDS("data/I/aqs_hourly.rds")','readRDS("data/I/aqs_no2_hourly.rds")',src,fixed=TRUE)   # release ships only the AQS NO2 rows I08 uses
eval(parse(text=src)); rm(list=ls())
suppressMessages({library(data.table); library(readxl)})
sun <- c(39.803,-104.948); brg <- function(la,lo) (atan2((lo-sun[2])*cos(sun[1]*pi/180), la-sun[1])*180/pi)%%360
# ---- verbatim from I09_ccnd_test.R lines 5-24
z <- readRDS("data/I/ccnd_local.rds")[!(q=="Q1_2026"&par=="BENZ")]
f <- list.files("data/I/community/ccnd",pattern="Q1_2026",full.names=TRUE)[1]; s <- grep("^Benz.*1",excel_sheets(f),value=TRUE)[1]
b <- as.data.table(suppressMessages(read_excel(f,s,col_names=FALSE,skip=2))); hd <- unlist(suppressMessages(read_excel(f,s,col_names=FALSE,n_max=2))[2,]); k <- grep("ppb",hd)
b <- rbindlist(lapply(k,\(i) data.table(par="BENZ",q="Q1_2026",site=sub(".*(CM[0-9]+).*","\\1",hd[i]),d=as.numeric(b[[i-1]])*86400,v=suppressWarnings(as.numeric(b[[i]])))))[!is.na(d)&!is.na(v)]
b[,h:=as.POSIXct(round(d/3600)*3600-25569*86400,origin="1970-01-01",tz="UTC")]; b <- b[,.(v=mean(v)),by=.(par,q,site,h)]
z <- rbind(z,b)[h>=as.POSIXct("2021-08-01",tz="UTC")&h<as.POSIXct("2026-04-02",tz="UTC")]; dst <- as.POSIXlt(as.POSIXct(format(z$h,"%Y-%m-%d %H:%M:%S"),format="%Y-%m-%d %H:%M:%S",tz="America/Denver"))$isdst==1; dst[is.na(dst)] <- TRUE
z[,L:=fifelse(dst,5,6)]; z[dst&q%in%c("Q4_2023","Q1_2024","Q4_2024"),L:=6]; z[par%in%c("WS","WD"),L:=L+1]; z[,t:=h+L*3600]
co <- fread("site,la,lo
CM1,39.80164,-104.90882
CM2,39.79630,-104.95727
CM3,39.82736,-104.90193
CM4,39.82893,-104.93499
CM5,39.81457,-104.91928
CM6,39.78436,-104.95663
CM7,39.80888,-104.91545
CM8,39.81560,-104.94503
CM9,39.78455,-104.96264
CM10,39.82027,-104.93662"); co[,`:=`(km=round(sqrt(((la-39.803)*111)^2+((lo+104.948)*85.4)^2),1),b=brg(la,lo))]; print(co)
z <- merge(z[!par%in%c("WS","WD"),.(v=mean(v)),by=.(par,site,t)],co,by="site"); z <- z[!(par=="NO2"&year(t)==2024)]; z[,era:=fifelse(t>=as.POSIXct("2025-01-01 07:00",tz="UTC"),"new","lowcost")]
z <- z[era=="lowcost"|site%in%paste0("CM",c(1,2,6,7,8,10))]; saveRDS(z,"data/I/ccnd_hourly_utc.rds")
# ---- end of verbatim block
cat("CCND hourly rows:",nrow(z),"\n")
