# Satellite flare timing: three duty cycles and a zero Plant 2 flare, two plume models, six treatments; speed-dependent wind error in truth and inversion.
source("scripts/setup.R"); source("scripts/timing_functions.R"); t0 <- Sys.time()
Us <- upd(REF,wd_fun=fsd,tgt=list(F1=4,GBR=2,C005=4)); DUTY <- list(`rare-short`=c(0.25,2),typical=c(1,6),frequent=c(4,12))    # event-rate multiplier, median duration (h)
PL <- list(sharp=list(G=G0,tv=tvar(upd(REF,wd_sd=0))),`wind-averaged`=list(G=gbar(Us),tv=tvar(Us))); PP <- lapply(DUTY,hmm_par)
CL <- c(lapply(names(DUTY),\(d) list(duty=d,zero=FALSE)),list(list(duty="typical",zero=TRUE))); out <- list()
TM <- function(P) list(none=list(mode="none"),`perfect hourly`=list(mode="hourly"),`zero between overpasses`=list(wfun=fill_zero),`carry last state forward`=list(wfun=fill_carry),`whole-day fill`=list(wfun=fill_day),`uncertain between overpasses`=list(wfun=assim(P)))
for(cl in CL) for(pn in names(PL)) for(keep in c(FALSE,TRUE)) for(tn in names(TM(NULL))){ if(keep&&!tn%in%c("zero between overpasses","carry last state forward","whole-day fill")) next
  KEEP_OFF <- keep; dc <- DUTY[[cl$duty]]; Ut <- upd(Us,rate_mult=dc[1],dur_med=dc[2]); if(cl$zero) Ut$tgt$C005 <- 0
  I <- do.call(upd,c(list(BOOT(upd(INV0,tau=TAU,Lkm=LKM,G=PL[[pn]]$G,trvar=PL[[pn]]$tv,skill=FALSE))),TM(PP[[cl$duty]])[[tn]]))
  lab <- paste(cl$duty,if(cl$zero) "C005 = 0" else "all on",pn,tn,if(keep) "kept inactive" else "constant activity",sep=" | "); r <- run_config(lab,Ut,I,200,11000); m <- metrics(rbind(r$boot,r$boot_total)); g <- metrics(rbind(r$gauss,r$total))
  if(cl$zero){ z <- r$boot[el=="C005"]; q <- r$gauss[el=="C005"]; m[el=="C005",`:=`(false_detect=mean(z$lo95>0),false_detect_gauss_onesided=mean(q$lo95_1s>0),mean_est=mean(z$est))] }
  out[[lab]] <- m[,`:=`(duty=cl$duty,truth_case=if(cl$zero) "C005 = 0" else "all on",plume=pn,timing=tn,if_never_detected=if(keep) "kept inactive" else "constant activity",gauss_cov95=g$cov95[match(m$el,g$el)])]
  put(rbindlist(out,fill=TRUE),"timing","timing_cases.csv"); cat(lab,"done",format(Sys.time()-t0),"\n") }
