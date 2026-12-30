# HYSPLIT helpers: crop ARL met, write HYSPLIT forward CONTROL/SETUP, read binary cdump. HYSPLIT binaries from the official STILT repo (bin/macos_x64),
# run under Rosetta with an x86_64 libgfortran already on this Mac (DYLD_FALLBACK_LIBRARY_PATH; nothing installed).
ROOT <- Sys.getenv("HYSPLIT_ROOT","hysplit_work")   # working folder: plan/, met_crop/, runs/, results/, stilt_repo/exe (HYSPLIT binaries); EXE <- file.path(ROOT,"stilt_repo/exe")
Sys.setenv(DYLD_FALLBACK_LIBRARY_PATH="/opt/gfortran/lib/gcc/x86_64-apple-darwin20.0/14.2.0:/opt/gfortran/lib")
BOX <- c(lat0=39.30,lon0=-105.60,lat1=40.30,lon1=-104.30)   # about 110 x 110 km around the refinery
crop_met <- function(infile,outfile,levels=NA){ wd <- tempfile("xg",tmpdir=file.path(ROOT,"runs")); dir.create(wd); file.copy(file.path(EXE,"xtrct_grid"),wd)
  nz <- if(is.na(levels)) "" else levels
  inp <- c(paste0(dirname(infile),"/"),basename(infile),paste(BOX["lat0"],BOX["lon0"]),paste(BOX["lat1"],BOX["lon1"]),if(is.na(levels)) 50 else levels)
  writeLines(inp,file.path(wd,"input")); st <- system(sprintf("cd '%s' && DYLD_FALLBACK_LIBRARY_PATH='%s' ./xtrct_grid < input > xtrct.log 2>&1",wd,Sys.getenv("DYLD_FALLBACK_LIBRARY_PATH")))
  ok <- st==0 && file.exists(file.path(wd,"extract.bin")); if(ok) file.rename(file.path(wd,"extract.bin"),outfile); log <- readLines(file.path(wd,"xtrct.log")); unlink(wd,recursive=TRUE); list(ok=ok,log=log) }
write_run <- function(dir,start,hours,src,met_files,emit,grid=list(clat=39.80,clon=-104.95,dlat=0.005,dlon=0.005,span=0.25,lev=10),numpar=5000){
  dir.create(dir,showWarnings=FALSE,recursive=TRUE); for(f in c("hycs_std","ASCDATA.CFG","LANDUSE.ASC","ROUGLEN.ASC","TERRAIN.ASC")) file.copy(file.path(EXE,f),dir,overwrite=TRUE)
  s <- as.POSIXlt(start,tz="UTC")
  ctl <- c(format(start,"%y %m %d %H",tz="UTC"),"1",sprintf("%.5f %.5f %.1f",src$lat,src$lon,src$hgt),as.character(hours),"0","10000.0",
    as.character(length(met_files)),unlist(lapply(met_files,\(f) c(paste0(dirname(f),"/"),basename(f)))),
    "1","SO2","1.0",as.character(hours),"00 00 00 00 00",
    "1",sprintf("%.3f %.3f",grid$clat,grid$clon),sprintf("%.4f %.4f",grid$dlat,grid$dlon),sprintf("%.3f %.3f",grid$span,grid$span),"./","cdump",
    "1",as.character(grid$lev),"00 00 00 00 00","00 00 00 00 00","00 01 00",
    "1","0.0 0.0 0.0","0.0 0.0 0.0 0.0 0.0","0.0 0.0 0.0","0.0","0.0")
  writeLines(ctl,file.path(dir,"CONTROL"))
  writeLines(c("&SETUP",sprintf("numpar = %d,",numpar),sprintf("maxpar = %d,",numpar*(hours+1)),"initd = 0,","kmixd = 0,","kmix0 = 150,","isot = 0,","efile = 'EMITIMES',","/"),file.path(dir,"SETUP.CFG"))
  # EMITIMES: hourly emission rate (g/h) at the effective height for each hour
  em <- c("YYYY MM DD HH    DURATION(hhhh) #RECORDS","YYYY MM DD HH MM DURATION(hhmm) LAT LON HGT(m) RATE(/h) AREA(m2) HEAT(w)",
    as.vector(rbind(sprintf("%s 0001 1",format(emit$t,"%Y %m %d %H",tz="UTC")),
    sprintf("%s 00 0100 %.5f %.5f %.1f %.6e 0.0 0.0",format(emit$t,"%Y %m %d %H",tz="UTC"),src$lat,src$lon,emit$hgt,emit$g_per_h))))
  writeLines(em,file.path(dir,"EMITIMES")) }
run_hysplit <- function(dir) system(sprintf("cd '%s' && DYLD_FALLBACK_LIBRARY_PATH='%s' ./hycs_std > hysplit.log 2>&1",dir,Sys.getenv("DYLD_FALLBACK_LIBRARY_PATH")))
read_cdump <- function(f){ con <- file(f,"rb"); on.exit(close(con)); rec <- function(){ n <- readBin(con,"integer",1,size=4,endian="big"); if(!length(n)) return(NULL); r <- readBin(con,"raw",n); readBin(con,"integer",1,size=4,endian="big"); r }
  ri <- function(r,o,n=1) readBin(r[(o+1):(o+4*n)],"integer",n,size=4,endian="big"); rf <- function(r,o,n=1) readBin(r[(o+1):(o+4*n)],"numeric",n,size=4,endian="big")
  r1 <- rec(); nloc <- ri(r1,24); pk <- ri(r1,28)
  for(i in seq_len(nloc)) rec(); r3 <- rec(); nlat <- ri(r3,0); nlon <- ri(r3,4); dlat <- rf(r3,8); dlon <- rf(r3,12); lat0 <- rf(r3,16); lon0 <- rf(r3,20)
  r4 <- rec(); nlev <- ri(r4,0); r5 <- rec(); npol <- ri(r5,0); out <- list()
  repeat{ a <- rec(); if(is.null(a)) break; b <- rec(); t1 <- ri(a,0,6)   # sample START time (hour-beginning label)
    for(l in seq_len(nlev*npol)){ r <- rec(); lev <- ri(r,4); nxy <- if(pk==1) ri(r,8) else 0;
      if(pk==1 && nxy>0){ m <- matrix(r[13:(12+8*nxy)],nrow=8); ix <- readBin(as.vector(m[1:2,]),"integer",nxy,size=2,endian="big"); iy <- readBin(as.vector(m[3:4,]),"integer",nxy,size=2,endian="big"); cc <- readBin(as.vector(m[5:8,]),"numeric",nxy,size=4,endian="big")
        out[[length(out)+1]] <- data.table::data.table(yr=t1[1],mo=t1[2],dy=t1[3],hr=t1[4],lev=lev,lat=lat0+(iy-1)*dlat,lon=lon0+(ix-1)*dlon,conc=cc) } } }
  data.table::rbindlist(out) }
