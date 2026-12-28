# P10: event means of Sect. 4.5 and flare-day counts from public records only (rules results/P/P10/P10_rules_addendum3.txt; method as K04).
# Args: prep <folder with data/I/aqs_hourly.rds, data/K/airnow_hourly.psv, results/K/K12_cdphe_upset_listing.csv>  writes the two shipped inputs once
#       tests (default)                                                                                         needs only shipped files
library(data.table); a <- commandArgs(TRUE); PD <- "data/K/public_events"; OUT <- "results/P/P10"; LT <- "America/Denver"; utc <- function(x) as.POSIXct(format(x,tz="UTC"),tz="UTC")
if(length(a)&&a[1]=="prep"){ s <- a[2]; aq0 <- readRDS(file.path(s,"data/I/aqs_hourly.rds")); aq <- aq0[par==42401,.(site,t,v,la,lo)]
  an <- fread(file.path(s,"data/K/airnow_hourly.psv"),sep="|",header=FALSE,select=c(1:3,6,8),col.names=c("d","h","site","p","v"),colClasses=list(character=1:3))[p=="SO2"]
  an[,`:=`(t=as.POSIXct(paste(d,h),format="%m/%d/%y %H:%M",tz="UTC"),site=substr(site,3,9))]; an <- merge(an[t>max(aq0$t[aq0$par%in%c(42401,42602,88101)])&v>-10,.(site,t,v)],unique(aq[,.(site,la,lo)],by="site"),by="site")
  X <- rbind(aq,an,use.names=TRUE)[t>=as.POSIXct("2023-02-01",tz="UTC")&t<as.POSIXct("2026-12-20",tz="UTC")][order(site,t)]; saveRDS(X,file.path(PD,"epa_so2_hourly_2023_2026.rds"))
  fwrite(unique(fread(file.path(s,"results/K/K12_cdphe_upset_listing.csv"))[!is.na(event),.(event=as.IDate(event))])[order(event)],file.path(PD,"cdphe_upset_listing_dates.csv")); cat("prep: SO2 rows",nrow(X),"\n"); quit(save="no") }
# ---- event lists
mo <- fread(file.path(PD,"suncor_monthly_summaries.psv"),sep="|",na.strings="")
md <- function(x){ x <- sub(" and .*? (\\d{4})$"," \\1",x); y <- sub(".* (\\d{4})$","\\1",x); a <- sub(" \\d{4}$","",x); p <- strsplit(a,"-")[[1]]
  s <- as.Date(paste(p[1],y),"%b %d %Y"); e <- if(length(p)==1) s else if(grepl("[A-Za-z]",p[2])) as.Date(paste(p[2],y),"%b %d %Y") else as.Date(paste(sub(" .*","",p[1]),p[2],y),"%b %d %Y"); c(s,e) }
dd <- t(sapply(mo$dates,md)); lt <- function(d,h) as.POSIXct(paste(d,h),format="%Y-%m-%d %H:%M",tz=LT)
mo[,`:=`(sd=as.Date(dd[,1],origin="1970-01-01"),ed=as.Date(dd[,2],origin="1970-01-01"),tm=format(as.POSIXct(paste("2000-01-01",toupper(time)),format="%Y-%m-%d %I:%M %p",tz="UTC"),"%H:%M"))]
mo[,start:=lt(sd,fifelse(is.na(tm),"00:00",tm))][,end:=fifelse(ed>sd,lt(ed,"23:59"),fifelse(is.na(tm),lt(sd,"23:59"),start+86400))][,`:=`(start=utc(start),end=utc(end))]
sul <- grepl("SRU|Sulfur|H-25|Tail Gas|H2S|SO2|Acid Gas",mo$title,ignore.case=TRUE); fcc <- grepl("FCC|Opacity",mo$title); con <- grepl("Boiler|CO dev|NOx",mo$title); fl <- !is.na(mo$F)&mo$F=="F"&!sul&!fcc
mk <- function(sel,o,g) mo[sel,.(outcome=o,grp=g,start,end,title,dates)]
MO <- rbind(mk(sul,"SO2","summary: sulfur"),mk(fcc,"PM25","summary: FCCU"),mk(fcc,"NO2","summary: FCCU"),mk(con,"NO2","summary: CO/NOx"),mk(fl,"SO2","summary: other flaring"),mk(fl,"PM25","summary: other flaring"))[order(grp,outcome,start)]
MO[,cm:=cummax(as.numeric(end)),by=.(grp,outcome)][,id:=cumsum(c(TRUE,as.numeric(start[-1])>cm[-.N]+6*3600)),by=.(grp,outcome)]
MO <- MO[,.(start=min(start),end=max(end),n=.N,ref=paste(unique(dates),collapse="; ")),by=.(outcome,grp,id)][as.numeric(difftime(end,start,units="days"))<=7]
nt <- fread(file.path(PD,"suncor_notices.csv"))[flare_related==1]; nt <- nt[!duplicated(win_start)]
NO <- nt[,.(outcome="SO2",grp="notice",start=utc(lt(win_start,"00:00")),end=utc(lt(win_end,"23:59")),n=1L,ref=posted_local)][,end:=pmin(end,start+7*86400-60)]
JU <- data.table(outcome="SO2",grp="June 2025 summary",start=utc(lt("2025-06-15",c("09:00","00:00"))),end=utc(lt(c("2025-06-16","2025-06-25"),c("19:00","23:59"))),n=1L,ref=c("15-16 Jun core","full 15-25 Jun"))
CD0 <- fread(file.path(PD,"cdphe_upset_reports.csv")); CD0[,`:=`(start=utc(as.POSIXct(start_local,tz=LT)),end=utc(as.POSIXct(end_local,tz=LT)))][,end:=pmin(end,start+7*86400)]
CD <- CD0[grepl("S",outcomes),.(outcome="SO2",grp="CDPHE upset report",start,end,n=1L,ref=doc)]
stated <- data.table(ref=c("Apr 12-13 2023","Apr 28-30 2023"),s2=utc(lt(c("2023-04-12","2023-04-28"),c("05:00","22:00"))),e2=utc(lt(c("2023-04-13","2023-04-30"),c("15:00","06:00"))))
build <- function(stated_ends){ E <- rbind(MO[outcome=="SO2",!"id"],JU,NO,CD); if(stated_ends) for(i in 1:2){ k <- which(E$ref==stated$ref[i]&E$n==1); stopifnot(length(k)==1,E$start[k]==stated$s2[i]); E[k,end:=stated$e2[i]] }; E[,k:=.I][] }
# ---- monitors and deviations
X <- readRDS(file.path(PD,"epa_so2_hourly_2023_2026.rds")); sun <- c(39.803,-104.948); X[,b:=(atan2((lo-sun[2])*cos(sun[1]*pi/180),la-sun[1])*180/pi)%%360]
wh <- readRDS("data/I/wind_hourly.rds")[,.(t=h,to=(atan2(u,v)*180/pi)%%360,ws=sqrt(u^2+v^2))]; X <- merge(X,wh,by="t"); X[,off:=abs((to-b+180)%%360-180)][,`:=`(hd=hour(t-7*3600),ym=format(t-7*3600,"%Y-%m"))]
hourly <- function(E){ M <- copy(X); ev <- rep(FALSE,nrow(M)); for(i in seq_len(nrow(E))) ev <- ev|(M$t>=E$start[i]&M$t<=E$end[i]); M[,ev:=ev][,ref:=mean(v[!ev]),by=.(site,hd,ym)][,dev:=v-ref]
  M[ws>=1.5&!is.na(dev),.(sd=sum(dev[off<=45]),nd=sum(off<=45),so=sum(dev[off>60]),no=sum(off>60)),by=t][order(t)] }
stat <- function(h,a,z){ i <- h$t>=a&h$t<=z; nd <- sum(h$nd[i]); no <- sum(h$no[i]); if(nd<3||no<3) c(NA,nd,no) else c(sum(h$sd[i])/nd-sum(h$so[i])/no,nd,no) }
LD <- fread(file.path(PD,"cdphe_upset_listing_dates.csv")); LX <- data.table(start=utc(lt(LD$event,"00:00")),end=utc(lt(LD$event,"23:59")))
run <- function(E,all_windows=FALSE,extra=NULL,only=NULL){ H <- hourly(E); ex <- rbind(E[,.(start,end)],extra); rbindlist(lapply(if(is.null(only)) E$k else only,\(i){ e <- E[k==i]; o <- stat(H,e$start,e$end); r <- e[,.(k,grp,ref,start,end)][,`:=`(obs=o[1],nd=o[2],no=o[3])]; if(is.na(o[1])) return(r)
    L <- as.numeric(difftime(e$end,e$start,units="secs")); set.seed(700000+i); cand <- if(all_windows) rep(e$start+(-60:60)*86400,each=24)+rep(0:23,121)*3600 else e$start+sample(-60:60,2000,TRUE)*86400+sample(0:23,2000,TRUE)*3600
    ok <- !vapply(cand,\(s) any(s<=ex$end&s+L>=ex$start),NA); free <- mean(ok); cand <- cand[ok]; if(!all_windows) cand <- head(cand,300); nv <- na.omit(vapply(cand,\(s) stat(H,s,s+L)[1],0)); if(length(nv)<50) return(r[,n_windows:=length(nv)])
    r[,`:=`(null_mean=mean(nv),null_sd=sd(nv),n_windows=length(nv),share_windows_free=free,p=(1+sum(nv>=o[1]))/(1+length(nv)))] }),fill=TRUE) }
lab <- c(`Apr 12-13 2023`="12-13 April 2023",`Apr 28-30 2023`="28-30 April 2023",`2026-05-08 13:42:03 MDT`="8-10 May 2026 notice")
E <- build(TRUE); key <- E[ref%in%names(lab)&grp%in%c("summary: sulfur","notice")]; stopifnot(nrow(key)==3); R <- run(E); fam <- R$grp!="CDPHE upset report"&!is.na(R$p); R[fam,q:=p.adjust(p,"BH")]; R[!is.na(p),q_with_cdphe:=p.adjust(p,"BH")]
fwrite(R[order(start)][,`:=`(start=format(start,"%Y-%m-%dT%H:%MZ"),end=format(end,"%Y-%m-%dT%H:%MZ"))],file.path(OUT,"P10_event_tests_all.csv")); R <- R[order(k)]
E4 <- build(FALSE); R4 <- run(E4); R4[grp!="CDPHE upset report"&!is.na(p),q:=p.adjust(p,"BH")]; Rc <- run(E,TRUE); Rc[grp!="CDPHE upset report"&!is.na(p),q:=p.adjust(p,"BH")]; Rd <- run(E,FALSE,LX); Rd[grp!="CDPHE upset report"&!is.na(p),q:=p.adjust(p,"BH")]
pick <- function(r,v,qn="q") r[k%in%key$k,.(event=lab[ref],version=v,start_local=format(start,"%Y-%m-%d %H:%M",tz=LT),end_local=format(end,"%Y-%m-%d %H:%M",tz=LT),obs_ppb=obs,downwind_hours=nd,other_hours=no,null_mean,null_sd,n_windows,share_windows_free,p,q=get(qn),family=sum(!is.na(r[[qn]])))]
S <- rbind(pick(R,"main"),pick(R4,"(a) April windows to end of last date"),pick(R,"(b) CDPHE reports in the q family","q_with_cdphe"),pick(Rc,"(c) every distinct comparison window"),pick(Rd,"(d) also avoiding CDPHE listing dates")); fwrite(S,file.path(OUT,"P10_event_tests.csv"))
# ---- flare days
s <- fread("results/D/s2_timeseries.csv")[clear==TRUE,.(t=as.POSIXct(datetime,tz="UTC"),lit=Suncor,m=pmax(R_B_Plant1_west,R_C_Plant2_SW,R_D_Plant1_tall),sen="S2")]
l <- fread("results/D/landsat_timeseries.csv")[,.(t=as.POSIXct(t,tz="UTC"),lit=(B|C|D),m=pmax(R_B,R_C,R_D),sen="L")]
x <- rbind(s,l); x[,g:=0L]; x[lit==TRUE,g:=1L+(m>=median(m)),by=sen]; x[,d:=as.Date(t-7*3600)]; F <- x[g==2&d>=as.Date("2025-05-15"),.(sensors=paste(unique(sen),collapse="+"),max_ratio=max(m)),by=d][order(d)]
w <- rbind(MO[,.(start,end)],NO[,.(start,end)],JU[,.(start,end)])[,.(a=as.Date(start-86400),b=as.Date(end+86400))]; u <- CD0[,.(a=as.Date(format(start,tz=LT))-1,b=as.Date(format(end,tz=LT))+1)]
F[,`:=`(suncor=vapply(d,\(z) any(z>=w$a&z<=w$b),NA),cdphe=vapply(d,\(z) any(z>=u$a&z<=u$b),NA))][,unmatched:=!suncor&!cdphe]; fwrite(F,file.path(OUT,"P10_flare_days.csv"))
options(width=230); print(S[,lapply(.SD,\(v) if(is.numeric(v)) signif(v,4) else v)]); cat("\nStrong-flare days since 15 May 2025:",nrow(F),"; unmatched:",sum(F$unmatched),"\nP10 event tests finished\n")
