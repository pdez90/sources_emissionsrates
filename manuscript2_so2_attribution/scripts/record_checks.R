# Counts quoted in the text: study period, wind coverage, missing H-25 emissions, monitor error SDs, and flare activity seen by the satellites.
source("scripts/setup.R"); source("scripts/timing_functions.R"); Wr <- readRDS("data/met_hourly.rds"); tz <- "America/Denver"; k <- !bad_h; D <- "record_checks"
put(data.table(first_utc=format(min(W$t),"%Y-%m-%d %H:%M"),last_utc=format(max(W$t),"%Y-%m-%d %H:%M"),hours=nh,calendar_months_local=uniqueN(format(W$t[-(1:7)],"%Y-%m",tz=tz)),welby_valid=sum(!is.na(Wr$wd_3001)&!is.na(Wr$ws_3001)),filled_from_other_sites=sum((is.na(Wr$wd_3001)|is.na(Wr$ws_3001))&k),invalid=sum(bad_h),h25_mean_tyr=NOM[["H-25"]]),D,"period.csv")
raw <- merge(W[,.(t)],ce[PVName=="H25_SO2_E"&AggName=="1 Hour Calc",.(t,v=Value)],by="t",all.x=TRUE)$v
put(data.table(month=format(W$t,"%Y-%m",tz=tz)[k],miss=is.na(raw[k]))[,.(wind_valid_hours=.N,missing=sum(miss),share=round(mean(miss),3)),by=month],D,"h25_missing_by_month.csv")
put(data.table(site=R0$site,trimmed_sd=apply(P0,2,trimsd),mad_sd=apply(P0,2,mad,na.rm=TRUE)),D,"monitor_error_sd.csv")
Us <- upd(REF,wd_fun=fsd,tgt=list(F1=4,GBR=2,C005=4)); DUTY <- list(`rare-short`=c(0.25,2),typical=c(1,6),frequent=c(4,12))
O <- rbindlist(lapply(names(DUTY),\(dn){ U <- upd(Us,rate_mult=DUTY[[dn]][1],dur_med=DUTY[[dn]][2]); rbindlist(run_reps(200,\(r){ set.seed(11000+r); tr <- make_truth(U); invisible(background(U,NM)); d <- obs_det(tr$ev)
  rbindlist(lapply(FL,\(f){ e <- tr$ev[[f]]$e; w <- numeric(nh); w[OH] <- per_flare(d,f); data.table(duty=dn,src=f,share0=sum(e[k&w==0])/sum(e[k]),none=sum(w)==0,act=mean(e[k]>0),seen=if(any(e>0)) mean(which(e>0)%in%OH) else NA_real_) })) })) }))
put(O[,.(emission_share_in_zero_weight_hours=mean(share0,na.rm=TRUE),reps_with_no_detection=mean(none),active_hour_share=mean(act),share_of_active_hours_at_clear_overpass=mean(seen,na.rm=TRUE)),by=.(duty,src)],D,"flare_activity.csv")
for(f in list.files("results/record_checks",full.names=TRUE)){ cat(basename(f),"\n"); print(fread(f)) }
