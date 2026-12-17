# Mobile-route OSSE: synthetic Hite H2S along the real CDPHE van routes, run through a faithful data.table
# reimplementation of the Toxics-paper plume chain (script 10 rolling baseline + plume flag; P05/P06 geometry, distance
# and stability; P07 plume acceptance; P08 Gaussian inversion, baseline scenario) and through a mean-plume ratio estimator.
# The Toxics repo is only read (its P00_met_helpers.R is sourced for the stability ladder). Sourced by scripts/55_mobile_osse.R.
TOX_P00 <- path.expand(Sys.getenv("TOX_P00", "~/Downloads/AirToxics_Colorado_new/plume_scripts/P00_met_helpers.R"))
WWTF <- c(lat = 39.81000446758592, lon = -104.95562509611672)        # P05/P06/P08 source point
MW_H2S <- 34.08; SEC_YR <- 365.25*24*3600

# ---- geometry (P05): bearing from receptor to source = the wind direction that puts the receptor downwind ---------
wind_from_dir <- function(lat, lon, src_lat, src_lon) { rad <- pi/180; phi1 <- lat*rad; phi2 <- src_lat*rad; dlon <- (src_lon - lon)*rad
  x <- sin(dlon)*cos(phi2); y <- cos(phi1)*sin(phi2) - sin(phi1)*cos(phi2)*cos(dlon); (atan2(x, y)*180/pi + 360) %% 360 }
hav_km <- function(lat, lon, lat0, lon0) { r <- pi/180; a <- sin((lat - lat0)*r/2)^2 + cos(lat*r)*cos(lat0*r)*sin((lon - lon0)*r/2)^2; 2*6378137*asin(sqrt(a))/1000 }

# ---- script 10: +/-600 s rolling 20th percentile and SD (min 30 values), plume if x >= b + 3 sd -----------------------
# 1-Hz records (99% of steps <= 2 s): the +/-600 s window is taken as +/-600 rows; checked against the stored flags.
roll_base <- function(x, h = 600, min_n = 30) {
  n <- length(x); k <- 2*h + 1; ok <- is.finite(x); y <- x; y[!ok] <- NA
  lo <- pmax(1, seq_len(n) - h); hi <- pmin(n, seq_len(n) + h)
  cs <- c(0, cumsum(ok)); cnt <- cs[hi + 1] - cs[lo]
  s1 <- c(0, cumsum(ifelse(ok, x, 0))); s2 <- c(0, cumsum(ifelse(ok, x^2, 0)))
  m <- (s1[hi + 1] - s1[lo])/cnt; v <- ((s2[hi + 1] - s2[lo]) - cnt*m^2)/(cnt - 1); sd <- sqrt(pmax(v, 0))
  q <- if (all(x[ok] == round(x[ok]))) roll_q20_int(x, lo, hi, cnt) else if (n >= k) as.numeric(caTools::runquantile(y, k, 0.20, endrule = "quantile", align = "center", type = 7)) else rep(quantile(y, 0.2, na.rm = TRUE, names = FALSE), n)
  q[cnt < min_n] <- NA; sd[cnt < min_n] <- NA
  list(b = q, sd = sd)
}
# exact type-7 20th percentile over windows [lo, hi] for integer-valued x, from rolling counts of (x <= v)
roll_q20_int <- function(x, lo, hi, cnt, vmin = -15, vmax = 60) {
  ok <- is.finite(x); xv <- pmin(pmax(x, vmin), vmax); h <- (cnt - 1)*0.2 + 1; k1 <- floor(h); fr <- h - k1; k2 <- pmin(k1 + 1, cnt)
  o1 <- rep(NA_real_, length(x)); o2 <- o1
  for (v in vmin:vmax) { cs <- c(0, cumsum(ok & xv <= v)); C <- cs[hi + 1] - cs[lo]
    s <- is.na(o1) & C >= k1; o1[s] <- v; s <- is.na(o2) & C >= k2; o2[s] <- v
    if (!anyNA(o2[cnt > 0])) break }
  q <- o1 + fr*(o2 - o1); q[cnt == 0] <- NA; q
}
rotate_wind <- function(U, V, dth, sf) { th <- dth*pi/180; list(U = sf*(U*cos(th) + V*sin(th)), V = sf*(V*cos(th) - U*sin(th))) }
add_baseline <- function(D, col = "obs") {
  D[, c("base", "sdv") := { r <- roll_base(get(col)); list(r$b, r$sd) }, by = grp]
  D[, plume := is.finite(get(col)) & is.finite(base) & is.finite(sdv) & get(col) >= base + 3*sdv]
  D
}

# ---- P06 + P07 + P08 (baseline scenario) --------------------------------------------------------------------------
circ_sd_deg <- function(th) { th <- th[is.finite(th)]; if (length(th) < 2) return(NA_real_); C <- mean(cos(th*pi/180)); S <- mean(sin(th*pi/180)); R <- sqrt(C^2 + S^2)
  if (!is.finite(R) || R <= 0) return(180); sqrt(-2*log(R))*180/pi }
sig_pg <- function(CAT, x_km) { X <- pmax(x_km, 1e-6)*1000
  sy <- ifelse(CAT %in% c("A", "B"), 0.32, ifelse(CAT == "C", 0.22, ifelse(CAT == "D", 0.16, ifelse(CAT %in% c("E", "F"), 0.11, NA))))*X*(1 + 0.0004*X)^(-0.5)
  sz <- ifelse(CAT %in% c("A", "B"), 0.24*X*(1 + 0.001*X)^0.5, ifelse(CAT == "C", 0.20*X, ifelse(CAT == "D", 0.14*X*(1 + 0.0003*X)^(-0.5), ifelse(CAT %in% c("E", "F"), 0.08*X*(1 + 0.0015*X)^(-0.5), NA))))
  list(sy = sy, sz = sz) }
vert <- function(z, H, s, L) { v <- exp(-0.5*((z - H)/s)^2) + exp(-0.5*((z + H)/s)^2)
  for (n in 1:20) v <- v + exp(-0.5*((z - H + 2*n*L)/s)^2) + exp(-0.5*((z + H + 2*n*L)/s)^2) + exp(-0.5*((z - H - 2*n*L)/s)^2) + exp(-0.5*((z + H - 2*n*L)/s)^2)
  wm <- s > 1.6*L; v[wm] <- sqrt(2*pi)*s[wm]/L[wm]; v }
peak_pipeline <- function(D, col = "obs") {
  S <- D[dist_wwtp > 0.5 & dist_wwtp <= 5 & abs(((winddir - wfd + 180) %% 360) - 180) <= 10]            # P06
  S <- S[is.finite(get(col)) & is.finite(base) & get(col) >= 0 & base >= 0][, dH2S := get(col) - base]   # P07 step 0
  pts <- S[plume == TRUE][order(Asset, date)]
  if (!nrow(pts)) return(list(n_flagged = 0L, n_kept = 0L, Q = numeric(), funnel = NULL))
  pts[, newp := { dt <- c(NA, diff(as.numeric(date))); is.na(dt) | dt > 120 | c(TRUE, Asset[-1] != Asset[-.N]) }][, pid := cumsum(newp)]
  nflag <- uniqueN(pts$pid); keep_n <- pts[, .N, by = pid][N >= 3, pid]; pts <- pts[pid %in% keep_n]
  if (!nrow(pts)) return(list(n_flagged = nflag, n_kept = 0L, Q = numeric(), funnel = NULL))
  E <- pts[order(pid, date), { k <- which.max(dH2S); x <- dH2S[is.finite(dH2S)]; st <- Stab[!is.na(Stab)]
    .(duration_s = as.numeric(max(date)) - as.numeric(min(date)), n_pts = .N, n_unique_t = uniqueN(date), peak = max(dH2S), med = median(dH2S),
      el = if (length(x) >= 2) median(head(x, 2)) else NA_real_, er = if (length(x) >= 2) median(tail(x, 2)) else NA_real_,
      wsd = circ_sd_deg(winddir), nwv = uniqueN(winddir[is.finite(winddir)]),
      stab = if (length(st)) names(sort(table(st), decreasing = TRUE))[1] else NA_character_, row = .I[k]) }, by = pid]
  E[, `:=`(pass_peak = peak >= 1, pass_rise = fifelse(n_pts >= 5, is.finite(peak - el) & peak - el >= 0.3, TRUE),
           pass_fall = fifelse(n_pts >= 5, is.finite(peak - er) & peak - er >= 0.3, TRUE), pass_prom = (peak - med) >= 0.2,
           pass_dur = duration_s >= 10 & duration_s <= 180, pass_wind = fifelse(nwv >= 2, is.finite(wsd) & wsd <= 15, TRUE),
           pass_stab = !is.na(stab) & stab %in% c("B", "C", "D"))]
  E[, keep := pass_peak & pass_rise & pass_fall & pass_prom & pass_dur & pass_wind & pass_stab]
  C <- pts[E[keep == TRUE, row]]
  if (!nrow(C)) return(list(n_flagged = nflag, n_kept = 0L, Q = numeric(), funnel = E))
  # P08 baseline: reflections, H 12.2 m, wind x1, x x1, CAT +0, theta as measured, sigma_y x1, z 1.5 m
  th <- pmin(abs(((C$winddir - C$wfd + 180) %% 360) - 180), 89.9); d <- C$dist_wwtp*1000
  y <- d*sin(th*pi/180); x <- pmax(d/1000*cos(th*pi/180), 0.05); g <- sig_pg(C$Stab, x)
  u <- pmax(C$windspd, 0.5); L <- pmax(C$hpbl, 50, 12.2 + 10); den <- exp(-0.5*y^2/g$sy^2)*vert(1.5, 12.2, g$sz, L)
  molm3 <- (C$Pressure_mb*100)/(8.314462618*((C$Temperature_F - 32)*5/9 + 273.15)); molm3[!is.finite(molm3) | molm3 <= 0] <- (830*100)/(8.314462618*298.15)
  Q <- (C$dH2S/1000*u*2*pi*g$sy*g$sz)/den*molm3*1e-6*MW_H2S/1000*SEC_YR/1000
  ok <- is.finite(Q) & Q >= 0 & den > 1e-20
  list(n_flagged = nflag, n_kept = sum(ok), Q = Q[ok], funnel = E, peaks = C[ok, .(date, Asset, dist_wwtp, dH2S, Stab, theta = th[ok], y_sigy = (y/g$sy)[ok])])
}

# ---- mean-plume ratio estimator (all points 0.4-4 km within 20 deg of the axis, HRRR wind, repo kernel) --------------
mean_plume <- function(D, col = "obs") {
  m <- D$dist_wwtp >= 0.4 & D$dist_wwtp <= 4 & is.finite(D[[col]]) & is.finite(D$base)
  ax <- m & abs(((D$winddir - D$wfd + 180) %% 360) - 180) <= 20; off <- m & abs(((D$winddir - D$wfd + 180) %% 360) - 180) > 45
  e <- D[[col]] - D$base; p <- D$fp_model
  okp <- ax & is.finite(p) & p > 0
  c(ratio = sum(e[okp])/sum(p[okp])*TPY_PER_GS, ratio_offaxis_corrected = (sum(e[okp]) - sum(okp)*mean(e[off]))/sum(p[okp])*TPY_PER_GS, n_axis = sum(okp))
}

# vectorised repo kernel (R/gaussian.R formulas) at arbitrary receptor points; parts = named source fractions
fp_points <- function(lat, lon, U, V, hr, parts = HITE_SPLIT, zr = 3, umin = 0.5) {
  n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); out <- numeric(length(U)); r <- xy(lat, lon)
  for (src in names(parts)) { s <- SOURCES[[src]]; sx <- xy(s[1], s[2]); H <- s[3]
    dx <- sx[1] - r[, 1]; dy <- sx[2] - r[, 2]; brg <- (atan2(dx, dy)*180/pi) %% 360; dist <- sqrt(dx^2 + dy^2)
    dth <- angdiff(wf, brg)*pi/180; xd <- dist*cos(dth); yd <- dist*sin(dth); xd[xd <= 10] <- NA; g <- sig(xd, cls)
    cc <- parts[[src]]/(2*pi*sp*g$sy*g$sz)*exp(-yd^2/(2*g$sy^2))*(exp(-(zr - H)^2/(2*g$sz^2)) + exp(-(zr + H)^2/(2*g$sz^2)))
    cc[!is.finite(cc)] <- 0; out <- out + cc*1e6*PPB_PER_UGM3 }
  out[!is.finite(U) | !is.finite(V)] <- NA; out
}
