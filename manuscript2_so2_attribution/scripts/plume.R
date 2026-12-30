# plume.R: Gaussian plume functions (coordinates, stability, dispersion, plume rise, source parameters).
suppressMessages(library(data.table))
C0 <- c(lat=39.803, lon=-104.948)
xy <- function(lat,lon) cbind(x=(lon-C0["lon"])*111.32*cos(C0["lat"]*pi/180)*1000, y=(lat-C0["lat"])*110.574*1000)
# Turner class 1..6 = A..F, clear skies
stab <- function(u,el){ cls <- integer(length(u))
  day <- el>=15; ins <- ifelse(el>60,1L,ifelse(el>35,2L,3L))
  tabd <- rbind(c(1,2,2),c(2,2,3),c(2,3,3),c(3,3,4),c(3,4,4))  # rows u<2,2-3,3-5,5-6,>6; columns strong, moderate, slight insolation
  ui <- findInterval(u,c(2,3,5,6))+1L
  cls[day] <- tabd[cbind(ui[day],ins[day])]
  tabn <- c(6,6,5,4,4); cls[!day] <- tabn[ui[!day]]
  cls }
sig <- function(x,cls){ # McElroy-Pooler urban dispersion
  ab <- cls<=2; c <- cls==3; d <- cls==4
  sy <- ifelse(ab,0.32,ifelse(c,0.22,ifelse(d,0.16,0.11)))*x/sqrt(1+0.0004*x)
  sz <- ifelse(ab,0.24*x*sqrt(1+0.001*x),ifelse(c,0.20*x,ifelse(d,0.14*x/sqrt(1+0.0003*x),0.08*x/sqrt(1+0.0015*x))))
  list(sy=sy,sz=sz) }
pexp <- c(.15,.15,.20,.25,.30,.30)      # wind-profile exponents by class
rise <- function(Fb,u,cls,Ta=288){      # Briggs buoyant rise; Fb is one number per call, u and cls are hourly
  s <- ifelse(cls==5,0.02,0.035)*9.81/Ta
  dun <- if(Fb<55) 21.425*Fb^0.75/u else 38.71*Fb^0.6/u; dst <- pmin(2.6*(Fb/(u*s))^(1/3),4*Fb^0.25*s^(-3/8))
  ifelse(cls>=5,dst,dun) }
# source: list(lat,lon,h,d,Ts,vs), or flare=TRUE with tip height h and heat release Q (MMBtu/h); flares become an effective stack
src_params <- function(s){ if(isTRUE(s$flare)){ Q <- s$Q*7e4; list(h=s$h+4.56e-3*Q^0.478,d=9.88e-4*sqrt(0.45*Q),Ts=1273,vs=20) } else list(h=s$h,d=s$d,Ts=s$Ts,vs=s$vs) }
