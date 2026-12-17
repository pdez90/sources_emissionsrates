# Car-transect emission rate at Hite (step 71): ground-level Gaussian plume, crosswind-integrated (ported from satellite step 07).
#   Each 1 Hz point is rotated into wind coordinates centred on each Hite part: x downwind, y crosswind. Part k's downwind sector
#   is x_k >= X_MIN and |y_k| <= r_k + x_k tan(SECTOR_DEG), r_k its footprint radius; the transect's sector is the union.
#   Background = 5th percentile of LI-COR CH4 over the pass; CY = sum(dCH4 |dy|) over the sector [ppb m].
#   A ground source gives CY = Q sqrt(2/pi) / (U sigma_z(x)). With parts at weights w_k, the observed CY is the sum of the parts'
#   plumes, so  Q = CY rho U sqrt(pi/2) / sum_k w_k / sigma_z(xbar_k),  where xbar_k is the mean downwind distance of the points in
#   part k's own sector. A part whose sector holds < 10 points was not crossed and drops out of the sum (its plume is then not in
#   CY either), so the rate scales up by 1/(weight crossed). For a single point this is satellite step 07's formula.
#   sigma_z: Briggs urban (sig() in gaussian.R); class from MST hour and speed (day 08-17: A-B < 3 m/s, C < 5, else D; night E-F
#   < 3, else D), each transect also evaluated one class less and one more stable.
MF <- list(PASS_KM = 3, X_MIN = 0.3, SECTOR_DEG = 30, SPAN_KM = 0.6, ETHANE_MAX = 0.02, P_PA = 83500, T_K = 285)
MF$RHO <- 1e-9 * MF$P_PA/(8.314*MF$T_K) * 0.01604                    # kg CH4 per m3 per ppb
CAR_CLASSES <- c("A-B", "C", "D", "E-F")
car_stab <- function(hr, U) if (hr >= 8 && hr < 17) { if (U < 3) 1L else if (U < 5) 2L else 3L } else { if (U < 3) 4L else 3L }
sigz <- function(x_m, cls) sig(x_m, cls)$sz

car_integral <- function(sec, y, ch4, bg) {                          # sum(dC |dy|) along the drive, ppb m
  o <- order(sec); sec <- sec[o]; y <- y[o]; ch4 <- ch4[o]; if (length(sec) < 5) return(NA_real_)
  dy <- abs(diff(y))*1000; ok <- diff(sec) <= 5; dc <- pmax((head(ch4, -1) + tail(ch4, -1))/2 - bg, 0)
  sum(dc[ok]*dy[ok])
}
# m: car points (drive, sec, lat, lon, ch4_licor, d_ch4, d_c2h6); G: hite_geometry(); W: valley_wind(); returns one row per pass
car_flux <- function(m, G, W, min_wind = 0.8, order = c("BIRCH", "CM8R")) {
  m <- copy(m)[is.finite(ch4_licor)]; m[, dist_km := dist_to_geom(G, lat, lon)]; m <- m[dist_km <= MF$PASS_KM][order(drive, sec)]
  m[, pass := paste0(drive, "_p", cumsum(c(TRUE, diff(sec) > 120))), by = drive]
  kx <- 111.2*cos(G$lat[1]*pi/180); ky <- 111.2; tn <- tan(MF$SECTOR_DEG*pi/180); main <- which.max(G$w)
  rbindlist(lapply(split(m, m$pass), function(p) {
    t0 <- median(p$sec); wi <- wind_at(W, t0, order); tm <- as.POSIXct(t0, origin = "1970-01-01", tz = TZ_MST)
    base <- data.table(pass = p$pass[1], drive = p$drive[1], time_mst = format(tm, "%Y-%m-%d %H:%M"), seconds = nrow(p),
                       closest_km = round(min(p$dist_km), 2), station = wi$station, U = wi$U, wind_from_deg = wi$wind_from_deg)
    if (is.na(wi$U)) return(base[, status := "no wind observation"])
    if (wi$U < min_wind) return(base[, status := "wind too light"])
    X <- Y <- matrix(NA_real_, nrow(p), nrow(G))
    for (k in seq_len(nrow(G))) { ex <- (p$lon - G$lon[k])*kx; ny <- (p$lat - G$lat[k])*ky
      X[, k] <- (ex*wi$u + ny*wi$v)/wi$U; Y[, k] <- (-ex*wi$v + ny*wi$u)/wi$U }
    R <- matrix(G$radius_km, nrow(p), nrow(G), byrow = TRUE)
    dsec <- X >= MF$X_MIN & abs(Y) <= R + abs(X)*tn; usec <- X <= -MF$X_MIN & abs(Y) <= R + abs(X)*tn
    dn <- rowSums(dsec) > 0; up <- rowSums(usec) > 0 & !dn
    bg <- quantile(p$ch4_licor, 0.05, names = FALSE); y1 <- Y[, main]
    base[, `:=`(background_ppb = round(bg), n_downwind = sum(dn), n_upwind = sum(up),
                upwind_CY_ppb_m = round(car_integral(p$sec[up], y1[up], p$ch4_licor[up], bg)))]
    yd <- y1[dn]; crosses <- any(sapply(seq_len(nrow(G)), function(k) { yk <- Y[dsec[, k], k]; length(yk) && min(yk) < 0 && max(yk) > 0 }))
    spans <- sum(dn) >= 10 && (crosses || diff(range(yd)) >= MF$SPAN_KM)
    if (!spans) return(base[, status := if (sum(dn)) "downwind but does not cross the plume" else "not downwind"])
    CY <- car_integral(p$sec[dn], yd, p$ch4_licor[dn], bg)
    nk <- colSums(dsec); xk <- sapply(seq_len(nrow(G)), function(k) if (nk[k] >= 10) mean(X[dsec[, k], k])*1000 else NA_real_)
    hr <- as.integer(format(tm, "%H")); cls <- car_stab(hr, wi$U)
    q <- function(cl) { s <- sum(ifelse(is.na(xk), 0, G$w/sigz(pmax(xk, 1), cl))); CY*MF$RHO*wi$U*sqrt(pi/2)/s*3600 }   # kg/h
    eth <- p[dn][is.finite(d_c2h6) & is.finite(d_ch4)]
    slope <- if (nrow(eth) >= 10 && sd(eth$d_ch4) > 0) unname(coef(lm(d_c2h6 ~ d_ch4, eth))[2]) else NA_real_
    bo <- (atan2((METHANE_OTHERS$lon - G$lon[main])*cos(G$lat[main]*pi/180), METHANE_OTHERS$lat - G$lat[main])*180/pi) %% 360
    off <- abs(angdiff(bo, wi$wind_from_deg)); d_o <- km_between(G$lat[main], G$lon[main], METHANE_OTHERS$lat, METHANE_OTHERS$lon)
    base[, `:=`(status = "downwind transect", x_mean_km = round(mean(X[dn, main]), 2), parts_crossed = paste(G$part[!is.na(xk)], collapse = "+"),
                weight_crossed = sum(G$w[!is.na(xk)]), y_span_km = round(diff(range(yd)), 2), crosses_axis = crosses,
                peak_dch4_ppb = round(max(p$ch4_licor[dn]) - bg), CY_ppb_m = round(CY), stability = CAR_CLASSES[cls],
                Q_kg_hr = round(q(cls)), Q_less_stable = round(q(max(cls - 1L, 1L))), Q_more_stable = round(q(min(cls + 1L, 4L))),
                c2h6_ch4 = round(slope, 4), ethane_free = !is.na(slope) & slope <= MF$ETHANE_MAX,
                other_source_upwind = paste(METHANE_OTHERS$facility[off <= MF$SECTOR_DEG + 15 & d_o < 4], collapse = "; "))]
  }), fill = TRUE)
}
car_flux_summary <- function(tr) {
  sm <- function(d, label) if (!nrow(d)) NULL else data.table(subset = label, n = nrow(d), n_days = uniqueN(substr(d$time_mst, 1, 10)),
    Q_median = median(d$Q_kg_hr), Q_min = min(d$Q_kg_hr), Q_max = max(d$Q_kg_hr),
    Q_median_less_stable = median(d$Q_less_stable), Q_median_more_stable = median(d$Q_more_stable),
    median_upwind_over_downwind_CY = round(median(d$upwind_CY_ppb_m/d$CY_ppb_m, na.rm = TRUE), 2))
  rbind(sm(tr, "all downwind transects"), sm(tr[ethane_free == TRUE], "ethane-free"),
        sm(tr[ethane_free == TRUE & other_source_upwind == ""], "ethane-free, no other facility upwind"),
        sm(tr[ethane_free == TRUE & other_source_upwind == "" & crosses_axis == TRUE], "... and crossing the plume axis"))
}
