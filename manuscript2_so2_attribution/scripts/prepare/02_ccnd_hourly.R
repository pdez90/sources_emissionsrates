# Step 2: CCND workbooks -> hourly UTC tables of SO2 and wind (data/ccnd/), with a check of each file's clock against EPA NO2.
suppressMessages({library(data.table); library(readxl)}); dir.create("results/settings",FALSE,TRUE)
fs <- list.files("data/ccnd/workbooks",pattern="xlsx$",full.names=TRUE); want <- c(SO2="^SO2",NO2="^NO2",WS="^WS",WD="^WD")
rd <- function(f){ sh <- excel_sheets(f); q <- sub(".*CCND_(Q._20..).*","\\1",f)
 rbindlist(lapply(names(want),\(k){ s <- grep(want[k],trimws(sh),value=TRUE,ignore.case=TRUE)[1]; if(is.na(s)){message(q," no ",k);return(NULL)}
  x <- as.data.table(suppressWarnings(suppressMessages(read_excel(f,s,guess_max=20000,na=c("","#N/A","NA","N/A"))))); nm <- names(x)
  d <- x[[1]]; if(is.character(d)){ e <- suppressWarnings(as.POSIXct(as.numeric(d)*86400,origin="1899-12-30",tz="UTC")); p <- as.POSIXct(d,format="%Y-%m-%d %H:%M:%S",tz="UTC"); p[is.na(p)] <- as.POSIXct(d[is.na(p)],format="%Y-%m-%d",tz="UTC"); d <- fifelse(is.na(p),e,p) }
  if(!inherits(d,"POSIXct")) d <- suppressWarnings(as.POSIXct(as.numeric(d)*86400,origin="1899-12-30",tz="UTC"))
  if(inherits(x[[2]],"POSIXct")&&!grepl("CM",nm[2])){ h <- as.numeric(x[[2]])%%86400; d <- as.POSIXct(floor(as.numeric(d)/86400)*86400+h,origin="1970-01-01",tz="UTC")}
  cm <- grep("CM ?[0-9]+",nm); if(!length(cm)) {message(q," ",k,": no monitor columns");return(NULL)}
  y <- rbindlist(lapply(cm,\(i) data.table(loc=d,site=sub(".*?CM ?([0-9]+).*","CM\\1",nm[i],perl=TRUE),v=suppressWarnings(as.numeric(x[[i]]))))); y <- y[!is.na(loc)&!is.na(v)]
  y[,`:=`(par=k,q=q)]                                         # wind: mean of the clock hour; gases: the value stamped nearest each clock hour
  if(k%in%c("WS","WD")) y[v>=0][,.(v=if(k=="WS") mean(v) else (atan2(mean(sin(v*pi/180)),mean(cos(v*pi/180)))*180/pi)%%360),by=.(par,q,site,h=as.POSIXct(floor(as.numeric(loc)/3600)*3600,origin="1970-01-01",tz="UTC"))]
  else {y[,sec:=round(as.numeric(loc))%%3600]; y[sec<60|sec>3540,.(v=mean(v)),by=.(par,q,site,h=as.POSIXct(round(as.numeric(loc)/3600)*3600,origin="1970-01-01",tz="UTC"))]} })) }
z <- rbindlist(lapply(fs,rd),use.names=TRUE); saveRDS(z,"data/ccnd/ccnd_local.rds")
# clock: hours to add to the local stamp to match the EPA hour-beginning UTC, per file, daylight and standard time separately
a <- readRDS("data/aqs_no2_hourly.rds")[par==42602&site%in%c("0013001","0310026","0310028"),.(a=mean(v)),by=t]
n <- z[par=="NO2",.(v=median(v)),by=.(q,h)]; n[,dst:=as.POSIXlt(as.POSIXct(format(h),tz="America/Denver"))$isdst==1]
L <- rbindlist(lapply(3:9,\(k) merge(n[,.(q,dst,v,t=h+k*3600)],a,by="t")[,.(lag=k,r=cor(v,a,method="spearman"),n=.N),by=.(q,dst)])); K <- L[n>150][order(q,dst,-r),.(lag=lag[1],r=round(r[1],2),r2=round(r[2],2),lag2=lag[2],n=n[1]),by=.(q,dst)]
fwrite(K,"results/settings/ccnd_clock_check.csv"); print(K)
# SO2 to UTC (local daylight time: +5 h, standard time: +6 h, from the check above; +6 h in all seasons for three files)
z <- z[par=="SO2"]; dst <- as.POSIXlt(as.POSIXct(format(z$h,"%Y-%m-%d %H:%M:%S"),format="%Y-%m-%d %H:%M:%S",tz="America/Denver"))$isdst==1; dst[is.na(dst)] <- TRUE
z[,L:=fifelse(dst,5,6)]; z[dst&q%in%c("Q4_2023","Q1_2024","Q4_2024"),L:=6]; z[,t:=h+L*3600]
z <- z[t>=as.POSIXct("2025-01-01 07:00",tz="UTC")&h<as.POSIXct("2026-04-02",tz="UTC")&site%in%paste0("CM",c(1,2,6,7,8,10)),.(v=mean(v)),by=.(par,site,t)]
saveRDS(z,"data/ccnd/ccnd_so2_utc.rds"); cat("CCND SO2 rows:",nrow(z),"\n")
