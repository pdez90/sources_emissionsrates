# Converts AERMOD POSTFILE output (runs/m*/h25_hourly.plt) to the return CSV, keeping only model-window hours.
# Usage: Rscript postfile_to_return_csv.R [run_id, default "aermod"]   -> aermod_return_<run_id>.csv in the handover folder
suppressMessages(library(data.table)); a <- commandArgs(TRUE); RUN <- if(length(a)) a[1] else "aermod"
MET_UTC_OFFSET <- as.numeric(Sys.getenv("MET_UTC_OFFSET","-7"))
ru <- fread("runs/receptor_utm.csv"); em <- fread("hourly_emissions_model_windows.csv")
keep <- as.POSIXct(em$t_utc_hour_beginning,format="%Y-%m-%d %H:%M",tz="UTC")
out <- rbindlist(lapply(list.files("runs",pattern="^m[0-9]+$",full.names=TRUE),\(d){ f <- file.path(d,"h25_hourly.plt"); if(!file.exists(f)) return(NULL)
  x <- fread(cmd=paste("grep -v '^\\*'",shQuote(f)),header=FALSE)[,1:9]; setnames(x,c("x","y","conc","zelev","zhill","zflag","ave","grp","dt"))
  dt <- x$dt          # YYMMDDHH, hour-ending, met clock
  s <- sprintf("%08d",as.integer(dt)); hh <- as.integer(substr(s,7,8)); day <- as.POSIXct(paste0("20",substr(s,1,6)),format="%Y%m%d",tz="UTC")
  t_end_met <- day + hh*3600; t_utc_hb <- t_end_met - 3600 - MET_UTC_OFFSET*3600
  x[,site:=ru$site[mapply(\(a,b) which.min((ru$x_utm13n-a)^2+(ru$y_utm13n-b)^2),x,y)]]
  data.table(run_id=RUN,member=as.integer(sub("^m","",basename(d))),t_utc_hour_beginning=format(t_utc_hb,"%Y-%m-%d %H:%M",tz="UTC"),site=x$site,
             so2_ugm3_predicted=x$conc,so2_ppb_predicted=x$conc/2.62)[as.POSIXct(t_utc_hour_beginning,format="%Y-%m-%d %H:%M",tz="UTC") %in% keep] }))
f <- sprintf("aermod_return_%s.csv",RUN); fwrite(out,f); cat("wrote",f,":",nrow(out),"rows,",uniqueN(out$member),"member(s)\n")
