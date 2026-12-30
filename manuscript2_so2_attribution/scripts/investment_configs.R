# investment_configs.R: monitoring additions compared in investments.R and weighting_tests.R.
source("scripts/timing_functions.R"); HM <- hmm_par(c(1,6))
mid <- function(s) colMeans(xy(SRC[src%in%s]$lat,SRC[src%in%s]$lon))
BETW <- matrix((mid(c("F1","GBR"))+mid(c("H-25","SRU3")))/2,1)                       # one monitor midway between the Plant 1 flares and the stacks
PERI <- t(sapply(seq(0,300,60),\(b) 1500*c(sin(b*pi/180),cos(b*pi/180))))             # six monitors on a 1.5 km ring
Umet <- upd(REF,wd_sd=5,ws_sd=0.10); Uvert <- upd(REF,wd_sd=10,h_rng=0.10,ws_sd=0); Uall <- upd(REF,wd_sd=5,ws_sd=0,h_rng=0.10); SEVEN <- rbind(BETW,PERI)
invest_I <- function(U,ex,timing,rec=if(is.null(ex)) REC else rbind(REC,ex)){ I <- upd(INV0,tau=TAU,Lkm=LKM,G=gbar(U,rec),trvar=tvar(U,rec),extra_rec=ex,skill=FALSE)
  if(timing=="assim") I <- upd(I,wfun=assim(HM)); if(timing=="hourly") I$mode <- "hourly"; BOOT(I) }
