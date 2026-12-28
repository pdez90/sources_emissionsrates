# Read all CCND workbooks to one hourly table (value stamped nearest each clock hour), then set each file's clock against AQS NO2.
library(data.table); library(readxl)
fs <- list.files("data/I/community/ccnd",pattern="xlsx$",full.names=TRUE); want <- c(SO2="^SO2",NO2="^NO2",H2S="^H2S( |-|_)?(1|$)",PM25="^PM2\\.?5( |-|_)?(1|Hour)",BENZ="^Benz[a-z]*( |-|_)?(1|$)",WS="^WS",WD="^WD")
rd <- function(f){ sh <- excel_sheets(f); q <- sub(".*CCND_(Q._20..).*","\\1",f)
 rbindlist(lapply(names(want),\(k){ s <- grep(want[k],trimws(sh),value=TRUE,ignore.case=TRUE)[1]; if(is.na(s)){message(q," no ",k);return(NULL)}
  x <- as.data.table(suppressWarnings(suppressMessages(read_excel(f,s,guess_max=20000,na=c("","#N/A","NA","N/A"))))); nm <- names(x)
  if(grepl("^CM",nm[1])) {message(q," ",k," first columns: ",paste(head(nm,12),collapse="|")); print(head(x,3))}
  d <- x[[1]]; if(is.character(d)){ e <- suppressWarnings(as.POSIXct(as.numeric(d)*86400,origin="1899-12-30",tz="UTC")); p <- as.POSIXct(d,format="%Y-%m-%d %H:%M:%S",tz="UTC"); p[is.na(p)] <- as.POSIXct(d[is.na(p)],format="%Y-%m-%d",tz="UTC"); d <- fifelse(is.na(p),e,p) }
  if(!inherits(d,"POSIXct")) {message(q," ",k," odd date col ",nm[1]," ",class(d)[1]); d <- suppressWarnings(as.POSIXct(as.numeric(d)*86400,origin="1899-12-30",tz="UTC"))}
  if(inherits(x[[2]],"POSIXct")&&!grepl("CM",nm[2])){ h <- as.numeric(x[[2]])%%86400; d <- as.POSIXct(floor(as.numeric(d)/86400)*86400+h,origin="1970-01-01",tz="UTC")}
  cm <- grep("CM ?[0-9]+",nm); if(!length(cm)) {message(q," ",k," cols: ",paste(head(nm,12),collapse="|"));return(NULL)}
  y <- rbindlist(lapply(cm,\(i) data.table(loc=d,site=sub(".*?CM ?([0-9]+).*","CM\\1",nm[i],perl=TRUE),v=suppressWarnings(as.numeric(x[[i]]))))); y <- y[!is.na(loc)&!is.na(v)]
  y[,`:=`(par=k,q=q)]
  if(k%in%c("WS","WD")) y[v>=0][,.(v=if(k=="WS") mean(v) else (atan2(mean(sin(v*pi/180)),mean(cos(v*pi/180)))*180/pi)%%360),by=.(par,q,site,h=as.POSIXct(floor(as.numeric(loc)/3600)*3600,origin="1970-01-01",tz="UTC"))]
  else {y[,sec:=round(as.numeric(loc))%%3600]; y[sec<60|sec>3540,.(v=mean(v)),by=.(par,q,site,h=as.POSIXct(round(as.numeric(loc)/3600)*3600,origin="1970-01-01",tz="UTC"))]} })) }
z <- rbindlist(lapply(fs,rd),use.names=TRUE); saveRDS(z,"data/I/ccnd_local.rds"); print(dcast(z[,.N,by=.(q,par)],q~par,value.var="N"))
# clock: lag L (hours to add to the local stamp to match the AQS hour-beginning UTC) per file and daylight/standard part
a <- readRDS("data/I/aqs_hourly.rds")[par==42602&site%in%c("0013001","0310026","0310028"),.(a=mean(v)),by=t]
n <- z[par=="NO2",.(v=median(v)),by=.(q,h)]; n[,dst:=as.POSIXlt(as.POSIXct(format(h),tz="America/Denver"))$isdst==1]
L <- rbindlist(lapply(3:9,\(k) merge(n[,.(q,dst,v,t=h+k*3600)],a,by="t")[,.(lag=k,r=cor(v,a,method="spearman"),n=.N),by=.(q,dst)])); W <- L[n>150][order(q,dst,-r),.(lag=lag[1],r=round(r[1],2),r2=round(r[2],2),lag2=lag[2],n=n[1]),by=.(q,dst)]
W[,`:=`(yr=substr(q,4,7))]; print(W[order(yr,q)]); fwrite(W,"results/I/I08_ccnd_clock.csv")
