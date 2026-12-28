# L_plume.R: shared Gaussian plume functions for workstream L (rules results/L/L00_rules_frozen.txt)
suppressMessages(library(data.table))
C0 <- c(lat=39.803, lon=-104.948)
xy <- function(lat,lon) cbind(x=(lon-C0["lon"])*111.32*cos(C0["lat"]*pi/180)*1000, y=(lat-C0["lat"])*110.574*1000)
solar_elev <- function(t,lat=39.80,lon=-104.95){ d <- as.numeric(format(t,"%j",tz="UTC")); h <- as.numeric(format(t,"%H",tz="UTC"))+as.numeric(format(t,"%M",tz="UTC"))/60+0.5
  g <- 2*pi/365*(d-1+(h-12)/24); dec <- 0.006918-0.399912*cos(g)+0.070257*sin(g)-0.006758*cos(2*g)+0.000907*sin(2*g)-0.002697*cos(3*g)+0.00148*sin(3*g)
  eqt <- 229.18*(0.000075+0.001868*cos(g)-0.032077*sin(g)-0.014615*cos(2*g)-0.040849*sin(2*g)); tst <- h*60+eqt+4*lon; ha <- (tst/4-180)*pi/180
  asin(sin(lat*pi/180)*sin(dec)+cos(lat*pi/180)*cos(dec)*cos(ha))*180/pi }
# Turner class 1..6 = A..F, clear skies; overcast=TRUE shifts day one class toward D and night to D
stab <- function(u,el,overcast=FALSE){ cls <- integer(length(u))
  day <- el>=15; ins <- ifelse(el>60,1L,ifelse(el>35,2L,3L))
  tabd <- rbind(c(1,2,2),c(2,2,3),c(2,3,3),c(3,3,4),c(3,4,4))  # rows u<2,2-3,3-5,5-6,>6; cols strong,moderate,slight
  ui <- findInterval(u,c(2,3,5,6))+1L
  cls[day] <- tabd[cbind(ui[day],ins[day])]
  tabn <- c(6,6,5,4,4); cls[!day] <- tabn[ui[!day]]
  if(overcast){ cls[day] <- pmin(cls[day]+1L,4L); cls[!day] <- 4L }
  cls }
sig <- function(x,cls){ # McElroy-Pooler urban
  ab <- cls<=2; c <- cls==3; d <- cls==4; ef <- cls>=5
  sy <- ifelse(ab,0.32,ifelse(c,0.22,ifelse(d,0.16,0.11)))*x/sqrt(1+0.0004*x)
  sz <- ifelse(ab,0.24*x*sqrt(1+0.001*x),ifelse(c,0.20*x,ifelse(d,0.14*x/sqrt(1+0.0003*x),0.08*x/sqrt(1+0.0015*x))))
  list(sy=sy,sz=sz) }
pexp <- c(.15,.15,.20,.25,.30,.30)
rise <- function(Fb,u,cls,Ta=288){ s <- ifelse(cls==5,0.02,0.035)*9.81/Ta
  dun <- if(Fb<55) 21.425*Fb^0.75/u else 38.71*Fb^0.6/u; dst <- pmin(2.6*(Fb/(u*s))^(1/3),4*Fb^0.25*s^(-3/8))
  ifelse(cls>=5,dst,dun) }
# source spec: list(lat,lon,h,d,Ts,vs) or flare=TRUE with h and Q (MMBtu/h)
src_params <- function(s){ if(isTRUE(s$flare)){ Q <- s$Q*7e4; list(h=s$h+4.56e-3*Q^0.478,d=9.88e-4*sqrt(0.45*Q),Ts=1273,vs=20) } else list(h=s$h,d=s$d,Ts=s$Ts,vs=s$vs) }
# met: data.table with wd (from, deg), ws (m/s at 10 m), cls, day. rec: matrix of receptor x,y (m). Returns hours x receptors, ppb per g/s
footprint <- function(s,met,rec,zr=3){ p <- src_params(s); sxy <- xy(s$lat,s$lon)
  u10 <- pmax(met$ws,0.5); uh <- u10*(pmax(p$h,10)/10)^pexp[met$cls]; uh <- pmax(uh,1)
  Fb <- 9.81*p$vs*p$d^2*(p$Ts-288)/(4*p$Ts); He <- p$h+rise(Fb,uh,met$cls); hm <- ifelse(met$day,1500,300)
  to <- (met$wd+180)*pi/180; ex <- sin(to); ey <- cos(to)
  out <- matrix(0,nrow(met),nrow(rec))
  for(j in seq_len(nrow(rec))){ dx <- rec[j,1]-sxy[1]; dy <- rec[j,2]-sxy[2]
    xd <- dx*ex+dy*ey; yc <- -dx*ey+dy*ex; ok <- xd>1 & He<hm & !is.na(xd)
    sg <- sig(xd[ok],met$cls[ok]); hh <- He[ok]; u <- uh[ok]
    cg <- 1/(2*pi*u*sg$sy*sg$sz)*exp(-yc[ok]^2/(2*sg$sy^2))*(exp(-(zr-hh)^2/(2*sg$sz^2))+exp(-(zr+hh)^2/(2*sg$sz^2)))
    wm <- met$cls[ok]<=4 & sg$sz>1.6*hm[ok]; cg[wm] <- (1/(sqrt(2*pi)*u*sg$sy*hm[ok])*exp(-yc[ok]^2/(2*sg$sy^2)))[wm]
    out[ok,j] <- cg*1e6/2.62 }
  out }
