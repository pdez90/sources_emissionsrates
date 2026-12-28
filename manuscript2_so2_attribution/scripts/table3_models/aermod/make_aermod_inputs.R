# Writes AERMOD control files (one per member) and HOUREMIS files for the H-25 forward comparison.
# Usage (from the handover folder):  Rscript make_aermod_inputs.R <SFC file> <PFL file> [members, default "0"] [urban_pop, default 0 = rural]
#   e.g. Rscript make_aermod_inputs.R met/den.SFC met/den.PFL "0,1,2,3,4,5,6,7,8,9,10"
# Needs R packages data.table and sf. Writes runs/m<member>/aermod.inp and runs/m<member>/h25_houremis.txt.
# Time convention: AERMET/AERMOD hours are hour-ENDING 1-24 on the met file clock. Set MET_UTC_OFFSET to that clock's offset
# from UTC (-7 for Mountain Standard Time, the usual AERMET setting). CEMS hour-beginning UTC t -> AERMOD hour-ending (t + 1 h + offset).
suppressMessages({library(data.table); library(sf)})
a <- commandArgs(TRUE); if(length(a)<2) stop("usage: Rscript make_aermod_inputs.R <SFC> <PFL> [members] [urban_pop]")
SFC <- normalizePath(a[1]); PFL <- normalizePath(a[2]); MEM <- if(length(a)>=3) as.integer(strsplit(a[3],",")[[1]]) else 0L
UPOP <- if(length(a)>=4) as.numeric(a[4]) else 0; MET_UTC_OFFSET <- as.numeric(Sys.getenv("MET_UTC_OFFSET","-7"))
src <- fread("sources.csv")[source=="H-25"]; ens <- fread("stack_parameter_ensemble_50.csv")[source=="H-25"]
rec <- fread("receptors.csv"); em <- fread("hourly_emissions_model_windows.csv")
em[,t:=as.POSIXct(t_utc_hour_beginning,format="%Y-%m-%d %H:%M",tz="UTC")]
utm <- function(lat,lon) st_coordinates(st_transform(st_sfc(lapply(seq_along(lat),\(i) st_point(c(lon[i],lat[i]))),crs=4326),32613))
R <- utm(rec$lat,rec$lon)
# AERMOD period: whole span of the model windows, on the met clock; HOUREMIS needs every hour (zero outside the windows)
tl <- em$t + 3600 + MET_UTC_OFFSET*3600                     # hour-ending, met clock
full <- seq(min(tl),max(tl),by=3600)
lab <- function(x){ h <- as.integer(format(x,"%H",tz="UTC")); d <- x; d[h==0] <- d[h==0]-86400; h[h==0] <- 24L
  data.table(yy=format(d,"%y",tz="UTC"),mm=format(d,"%m",tz="UTC"),dd=format(d,"%d",tz="UTC"),hh=sprintf("%02d",h)) }
q <- setNames(em$h25_g_per_s,format(tl,"%Y%m%d%H",tz="UTC"))
for(m in MEM){
  p <- if(m==0) src[,.(lat,lon,height_m,diameter_m,exit_temp_K,exit_vel_m_s)] else ens[member==m,.(lat,lon,height_m,diameter_m,exit_temp_K,exit_vel_m_s)]
  if(!nrow(p)) stop("no member ",m); S <- utm(p$lat,p$lon); d <- file.path("runs",sprintf("m%02d",m)); dir.create(d,recursive=TRUE,showWarnings=FALSE)
  L <- lab(full); qs <- q[format(full,"%Y%m%d%H",tz="UTC")]; qs[is.na(qs)] <- 0
  writeLines(sprintf("SO HOUREMIS %s %s %s %s H25 %.5f %.1f %.2f",L$yy,L$mm,L$dd,L$hh,qs,p$exit_temp_K,p$exit_vel_m_s),file.path(d,"h25_houremis.txt"))
  s0 <- lab(full[1]); s1 <- lab(full[length(full)])
  inp <- c("CO STARTING",sprintf("CO TITLEONE  Suncor H-25 forward comparison (N6), member %d",m),"CO MODELOPT  CONC FLAT","CO AVERTIME  1",
    "CO POLLUTID  SO2","CO RUNORNOT  RUN", if(UPOP>0) sprintf("CO URBANOPT  %.0f",UPOP),"CO FINISHED","",
    "SO STARTING",sprintf("SO LOCATION  H25 POINT %.2f %.2f 0.0",S[1],S[2]),
    sprintf("SO SRCPARAM  H25 1.0 %.2f %.1f %.2f %.3f",p$height_m,p$exit_temp_K,p$exit_vel_m_s,p$diameter_m),
    if(UPOP>0) "SO URBANSRC  H25","SO HOUREMIS  h25_houremis.txt H25","SO SRCGROUP  ALL","SO FINISHED","",
    "RE STARTING",sprintf("RE DISCCART  %.2f %.2f 0.0 0.0 %.1f",R[,1],R[,2],rec$model_receptor_height_m),"RE FINISHED","",
    "ME STARTING",paste("ME SURFFILE ",SFC),paste("ME PROFFILE ",PFL),"ME SURFDATA  00000 2025","ME UAIRDATA  00000 2025","ME PROFBASE  0.0 METERS",
    sprintf("ME STARTEND  %s %s %s %s  %s %s %s %s",s0$yy,s0$mm,s0$dd,s0$hh,s1$yy,s1$mm,s1$dd,s1$hh),"ME FINISHED","",
    "OU STARTING","OU POSTFILE  1 ALL PLOT h25_hourly.plt","OU FINISHED")
  writeLines(inp,file.path(d,"aermod.inp")) }
fwrite(data.table(site=rec$site,x_utm13n=R[,1],y_utm13n=R[,2]),"runs/receptor_utm.csv")
cat("wrote",length(MEM),"member(s) under runs/; met clock offset",MET_UTC_OFFSET,"h; period",format(full[1]),"to",format(full[length(full)]),"(met clock, hour-ending)\n")
cat("Edit ME SURFDATA / UAIRDATA station ids and PROFBASE to match your AERMET files before running.\n")
