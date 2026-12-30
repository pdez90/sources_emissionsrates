# HYSPLIT forward runs for H-25 (rules: data/hysplit/S00_rules_frozen.txt). Run from the folder that holds scripts/ and data/.
# Args: selected (evaluation and held-out events) | reserved (reserved events), then all (default) | test.
a <- commandArgs(TRUE); SETN <- a[1]; stopifnot(SETN%in%c("selected","reserved")); mode <- if(length(a)>1) a[2] else "all"
source("scripts/engine.R"); source("scripts/table3_models/hysplit/hysplit_functions.R")
ST <- file.path(ROOT); ens <- fread("data/aermod/inputs/stack_parameter_ensemble_50.csv")[source=="H-25"]
ensp <- fread("data/aermod/inputs/stack_parameter_ensemble_50.csv")   # exit_temp/vel per member
src <- list(lat=39.804306,lon=-104.945188)
# effective heights per hour: 50 members, the engine's Briggs rise at Welby wind and Turner class (same formula as fp())
pexp <- c(.15,.15,.20,.25,.30,.30)
heights <- function(h){ m <- MET0[h]; u10 <- max(m$ws,0.5)
  He <- sapply(seq_len(nrow(ens)),\(k){ p <- ens[k]; uh <- max(u10*(max(p$height_m,10)/10)^pexp[m$cls],1); Fb <- 9.81*p$exit_vel_m_s*p$diameter_m^2*(p$exit_temp_K-288)/(4*p$exit_temp_K)
     p$height_m+rise(Fb,uh,m$cls) }); quantile(He,c(.1,.9),names=FALSE) }
MH <- fread(file.path(ST,sprintf("plan/model_hours_%s.csv",SETN))); MH[,t:=as.POSIXct(t,tz="UTC")]; MH <- unique(MH,by="t")[order(t)]
MH[,win:=cumsum(c(1,diff(as.numeric(t))>3600))]
WIN <- MH[,.(start=min(t)-3*3600,end=max(t),sets=paste(unique(set),collapse="+"),n=.N),by=win]
metfile <- function(tt) sprintf("%s_%02d-%02d_hrrr_den",format(tt,"%Y%m%d",tz="UTC"),(as.integer(format(tt,"%H",tz="UTC"))%/%6)*6,(as.integer(format(tt,"%H",tz="UTC"))%/%6)*6+5)
NL <- 5   # vertical line discretised into 5 equally spaced release heights between H_lo and H_hi, equal mass (rules, addendum)
run_window <- function(w){ wi <- WIN[win==w]; hrs <- seq(wi$start,wi$end,by=3600); nh <- length(hrs)+0L
  mf <- unique(sapply(hrs,metfile)); mp <- file.path(ST,"met_crop",mf); if(!all(file.exists(mp))) return(data.table(win=w,status="met missing"))
  hi <- match(hrs,W$t); if(anyNA(hi)) return(data.table(win=w,status="hour outside the met record"))
  HH <- t(sapply(hi,heights)); emi <- EH[hi]*3600
  d <- file.path(ST,paste0("runs_",SETN),sprintf("w%03d",w)); dir.create(d,showWarnings=FALSE,recursive=TRUE)
  for(f in c("hycs_std","ASCDATA.CFG","LANDUSE.ASC","ROUGLEN.ASC","TERRAIN.ASC")) file.copy(file.path(EXE,f),d,overwrite=TRUE)
  zl <- t(apply(HH,1,\(r) seq(r[1],r[2],length.out=NL)))
  ctl <- c(format(wi$start,"%y %m %d %H",tz="UTC"),as.character(NL),sprintf("%.6f %.6f %.1f",src$lat,src$lon,zl[1,]),as.character(nh),"0","10000.0",
    as.character(length(mp)),unlist(lapply(mp,\(f) c(paste0(dirname(f),"/"),basename(f)))),"1","SO2","1.0",as.character(nh),"00 00 00 00 00",
    "1","39.800 -104.950","0.0050 0.0050","0.250 0.250","./","cdump","1","10","00 00 00 00 00","00 00 00 00 00","00 01 00",
    "1","0.0 0.0 0.0","0.0 0.0 0.0 0.0 0.0","0.0 0.0 0.0","0.0","0.0")
  writeLines(ctl,file.path(d,"CONTROL")); np <- 2500L*nh
  writeLines(c("&SETUP",sprintf("numpar = %d,",np),"maxpar = 200000,","initd = 0,","kmixd = 0,","kmix0 = 150,","isot = 0,","efile = 'EMITIMES',","/"),file.path(d,"SETUP.CFG"))
  em <- c("YYYY MM DD HH    DURATION(hhhh) #RECORDS","YYYY MM DD HH MM DURATION(hhmm) LAT LON HGT(m) RATE(/h) AREA(m2) HEAT(w)")
  for(k in seq_along(hrs)){ ts <- format(hrs[k],"%Y %m %d %H",tz="UTC"); em <- c(em,sprintf("%s 0001 %d",ts,NL),
    sprintf("%s 00 0100 %.6f %.6f %.1f %.6e 0.0 0.0",ts,src$lat,src$lon,zl[k,],emi[k]/NL)) }
  writeLines(em,file.path(d,"EMITIMES"))
  t0 <- Sys.time(); s <- run_hysplit(d); if(s!=0||!file.exists(file.path(d,"cdump"))) return(data.table(win=w,status=paste("hysplit exit",s)))
  cd <- read_cdump(file.path(d,"cdump")); rec <- fread("data/aermod/inputs/receptors.csv")
  out <- rbindlist(lapply(seq_along(hrs),\(k){ x <- cd[hr==as.integer(format(hrs[k],"%H",tz="UTC"))&dy==as.integer(format(hrs[k],"%d",tz="UTC"))]
    rec[,.(win=w,t=hrs[k],site,ppb=sapply(seq_len(.N),\(j){ if(!nrow(x)) return(0); i <- which(abs(x$lat-lat[j])<=0.0025&abs(x$lon-lon[j])<=0.0025); if(length(i)) max(x$conc[i])*1e9/2620 else 0 }))] }))
  out[,`:=`(H_lo=HH[match(t,hrs),1],H_hi=HH[match(t,hrs),2],g_s=EH[match(t,W$t)],status="ok",secs=as.numeric(Sys.time()-t0,units="secs"))]
  unlink(file.path(d,c("hycs_std","LANDUSE.ASC","ROUGLEN.ASC","TERRAIN.ASC"))); out }
if(mode=="test"){ w <- 999L; WIN <- rbind(WIN,data.table(win=w,start=as.POSIXct("2026-05-11 06:00",tz="UTC"),end=as.POSIXct("2026-05-11 11:00",tz="UTC"),sets="test",n=6L)); r <- run_window(w); print(r[,.(status,secs)][1]); print(r[,.(t,site,round(ppb,2),H_lo,H_hi)][order(t)]); quit() }
done_f <- file.path(ST,sprintf("results/hysplit_%s_events.csv",SETN)); dir.create(dirname(done_f),showWarnings=FALSE)
prev <- if(file.exists(done_f)) fread(done_f) else data.table(win=integer(0),status=character(0))
todo <- setdiff(WIN$win,prev[status=="ok"]$win); res <- list()
for(w in todo){ r <- tryCatch(run_window(w),error=\(e) data.table(win=w,status=conditionMessage(e))); if(r$status[1]=="ok") res[[length(res)+1]] <- r; cat(w,r$status[1],"\n") }
ALL <- rbind(prev[status=="ok"],rbindlist(res),fill=TRUE); fwrite(ALL,done_f); fwrite(WIN,file.path(ST,sprintf("plan/windows_%s.csv",SETN))); cat("windows ok:",uniqueN(ALL$win),"of",nrow(WIN),"\n")
