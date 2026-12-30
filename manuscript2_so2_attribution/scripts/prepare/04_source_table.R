# Step 4: the source table used by the engine, data/source_table.csv.
# Positions and heights of F1, C005 (the Plant 2 flare), H-25 and SRU3 come from a 2021 dispersion-modelling report that took its stack data from the
# facility's permit forms. They are given there as NAD83 / UTM zone 13N and are converted here to longitude and latitude; NAD83 and WGS84 are treated
# as equal (about 1 m). GBR is not in that list and keeps the position and height given below. Exit conditions of the stacks:
#   H-25  1.22 m, 850 K, 16.8 m/s. The report has 1.22 m, 838.71 K, 16.15 m/s. The values here are those of the AERMOD and HYSPLIT runs of Table 3,
#         and every run in this folder uses them, so that all models describe the same stack.
#   SRU3  0.8 m, 8 m/s, 1000 K. The report has 0.25 m, 2.94 m/s, 1042.04 K, written to data/source_table_sensitivity.csv and tested in sru3_stack.R.
suppressMessages(library(data.table))
utm_to_lonlat <- function(E,N,zone){ # Krueger series, GRS80 ellipsoid (NAD83), northern hemisphere, degrees
  a <- 6378137; f <- 1/298.257222101; n <- f/(2-f); A <- a/(1+n)*(1+n^2/4+n^4/64); xi <- N/(0.9996*A); et <- (E-500000)/(0.9996*A)
  b <- c(n/2-2*n^2/3+37*n^3/96,n^2/48+n^3/15,17*n^3/480); j <- 1:3
  x1 <- xi-sum(b*sin(2*j*xi)*cosh(2*j*et)); e1 <- et-sum(b*cos(2*j*xi)*sinh(2*j*et)); chi <- asin(sin(x1)/cosh(e1))
  d <- c(2*n-2*n^2/3-2*n^3,7*n^2/3-8*n^3/5,56*n^3/15); c(lon=(6*zone-183)+atan2(sinh(e1),cos(x1))*180/pi,lat=(chi+sum(d*sin(2*j*chi)))*180/pi) }
S <- fread("src,utm_e_m,utm_n_m,flare,h,d,Ts,vs
F1,504174,4406060,TRUE,30.48,,,
GBR,,,TRUE,76.2,,,
C005,504590,4405681,TRUE,60.35,,,
H-25,504692,4406039,FALSE,45.72,1.22,850,16.8
SRU3,504740,4405820,FALSE,45.72,0.8,1000,8")
for(i in which(!is.na(S$utm_e_m))){ q <- utm_to_lonlat(S$utm_e_m[i],S$utm_n_m[i],13); set(S,i,"lat",round(q[["lat"]],7)); set(S,i,"lon",round(q[["lon"]],7)) }
S[src=="GBR",`:=`(lat=39.80459,lon=-104.94848)]; S[,position_source:=fifelse(src=="GBR","mapped from imagery, not surveyed","2021 modelling report, NAD83 / UTM 13N")]
if(requireNamespace("sf",quietly=TRUE)){ k <- S[!is.na(utm_e_m)]; q <- sf::sf_project("EPSG:26913","EPSG:4269",as.matrix(k[,.(utm_e_m,utm_n_m)])); m <- max(abs(q[,1]-k$lon)*85500,abs(q[,2]-k$lat)*111000)
  cat(sprintf("largest difference from the PROJ conversion: %.4f m\n",m)); stopifnot(m<0.02) }
setcolorder(S,c("src","lat","lon")); fwrite(S,"data/source_table.csv"); fwrite(data.table(src="SRU3",h=45.72,d=0.25,Ts=1042.04,vs=2.94),"data/source_table_sensitivity.csv"); print(S)
