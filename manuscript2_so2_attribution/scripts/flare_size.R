# Flare size: low, intermediate and inventory-scale flares, three plume models, with and without a zero GBR flare. Arg: trim | mad.
R_ <- commandArgs(TRUE); options(so2.error_rule=if(length(R_)) R_[1] else "trim"); source("scripts/setup.R"); st <- 0.907185   # short ton -> t
SZ <- list(LOW=list(F1=4,GBR=2,C005=4),INTERMEDIATE=list(F1=15,GBR=1,C005=3),INVENTORY=list(F1=50.4*st,GBR=0.16*st,C005=2.3*st)); Us <- upd(REF,wd_fun=fsd)
PL <- list(sharp=list(T=REF,G=G0,V=tvar(upd(REF,wd_sd=0))),`wind-averaged 20`=list(T=REF,G=readRDS(GBAR20),V=tvar(REF)),`speed-dependent`=list(T=Us,G=gbar(Us),V=tvar(Us))); out <- list(); cr <- list()
for(sn in names(SZ)) for(pn in names(PL)) for(z in c("all on","GBR true zero")){ lab <- paste(sn,pn,z,sep=" | "); U <- upd(PL[[pn]]$T,tgt=SZ[[sn]]); if(z!="all on") U <- upd(U,zero="GBR")
  r <- run_config(lab,U,BOOT(upd(INV0,tau=TAU,Lkm=LKM,G=PL[[pn]]$G,trvar=PL[[pn]]$V,skill=FALSE)),200,15000); m <- metrics(rbind(r$boot,r$boot_total)); g <- metrics(rbind(r$gauss,r$total))
  m[,`:=`(size=sn,plume=pn,variant=z,gauss_cov95=g$cov95[match(m$el,g$el)])]; if(z!="all on"){ gg <- r$gauss[el=="GBR"]; m[el=="GBR",false_det_gauss_onesided:=mean(gg$lo95_1s>0)] }; out[[lab]] <- m
  cr[[lab]] <- cbind(data.table(size=sn,plume=pn,variant=z),cor_flare_stack_err=flare_stack(r,lab)$cor_flare_stack); cat(lab,"done\n") }
put(rbindlist(out,fill=TRUE)[,error_rule:=RULE],"flare_size",sprintf("flare_size_%s.csv",RULE)); put(rbindlist(cr)[,error_rule:=RULE],"flare_size",sprintf("flare_stack_cor_%s.csv",RULE))
