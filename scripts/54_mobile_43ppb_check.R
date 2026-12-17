# Step 54: the "43 ppb expected vs ~1 ppb observed" check on the current basis (new; nothing in R/ changed).
# CDPHE mobile-lab 1-Hz points within 2 km of Hite (0.2-2 km from the Hite centroid) with the wind from Hite (within
# 20 deg of the plume axis), modelled with the repo's Gaussian kernel (R/gaussian.R formulas, area split), against the
# observed enhancement (delivered raw H2S minus the paper's +/-10-min rolling 20th-percentile baseline).
# Winds: HRRR at the point (as the Toxics paper), and the CM8-scaled regional wind where CCND wind exists.
# Input: mobile_hrrr.RData (object `res`) beside RAW_MOBILE (private CDPHE data; only aggregates are written).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "mobile_check"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
f <- file.path(dirname(RAW_MOBILE), "mobile_hrrr.RData"); e <- new.env(); load(f, e); M <- as.data.table(e$res); rm(e)
M[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)]      # MST wall clock stored as UTC
M[, obs := as.numeric(H2S_raw) - as.numeric(baseline_H2S_raw)]
hp <- SOURCES$HitePoint; pxy <- xy(M$Latitude, M$Longitude); hxy <- xy(hp[1], hp[2])
M[, d_hite := sqrt((pxy[, 1] - hxy[1])^2 + (pxy[, 2] - hxy[2])^2)]
M <- M[d_hite >= 200 & d_hite <= 2000 & is.finite(obs)]
pxy <- xy(M$Latitude, M$Longitude); M[, brg_to_hite := (atan2(hxy[1] - pxy[, 1], hxy[2] - pxy[, 2])*180/pi) %% 360]
# vectorised version of footprint() (R/gaussian.R) for arbitrary receptor points
fp_points <- function(lat, lon, U, V, hr, parts, zr = 3, umin = 0.5, H_over = NULL) {
  n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); out <- numeric(length(U)); r <- xy(lat, lon)
  for (src in names(parts)) { s <- SOURCES[[src]]; sx <- xy(s[1], s[2]); H <- if (is.null(H_over)) s[3] else H_over
    dx <- sx[1] - r[, 1]; dy <- sx[2] - r[, 2]; brg <- (atan2(dx, dy)*180/pi) %% 360; dist <- sqrt(dx^2 + dy^2)
    dth <- angdiff(wf, brg)*pi/180; xd <- dist*cos(dth); yd <- dist*sin(dth); xd[xd <= 10] <- NA; g <- sig(xd, cls)
    cc <- parts[[src]]/(2*pi*sp*g$sy*g$sz)*exp(-yd^2/(2*g$sy^2))*(exp(-(zr - H)^2/(2*g$sz^2)) + exp(-(zr + H)^2/(2*g$sz^2)))
    cc[!is.finite(cc)] <- 0; out <- out + cc*1e6*PPB_PER_UGM3 }
  out[!is.finite(U) | !is.finite(V)] <- NA; out
}
hr <- mst_hour(M$t, 0)
# HRRR wind at the point (u10, v10 are vector-towards components)
M[, `:=`(U_h = as.numeric(u10), V_h = as.numeric(v10))]
# CM8-scaled regional wind (trailing hour) where the CCND wind exists
P <- load_panel(); t5 <- bin_end(M$t, 300); tg <- sort(unique(t5)); W <- regional_wind(P, tg); k <- match(as.numeric(t5), as.numeric(tg))
M[, `:=`(U_c = W$U[k], V_c = W$V[k])]
rows <- list(); Qs <- c(1036, 25, 21)
for (wn in c("HRRR", "CM8")) {
  U <- if (wn == "HRRR") M$U_h else M$U_c; V <- if (wn == "HRRR") M$V_h else M$V_c
  ax <- is.finite(U) & abs(angdiff(wind_from(U, V), M$brg_to_hite)) <= 20 & sqrt(U^2 + V^2) >= 0.5
  for (bas in c("current (area split, H 3 m, z 3 m)", "Toxics-paper-like (point, H 12.2 m, z 1.5 m)")) {
    parts <- if (startsWith(bas, "current")) HITE_SPLIT else list(HitePoint = 1)
    fp <- if (startsWith(bas, "current")) fp_points(M$Latitude[ax], M$Longitude[ax], U[ax], V[ax], hr[ax], parts) else fp_points(M$Latitude[ax], M$Longitude[ax], U[ax], V[ax], hr[ax], parts, zr = 1.5, H_over = 12.2)
    o <- M$obs[ax]; ok <- is.finite(fp)
    r <- list(wind = wn, model = bas, n_points = sum(ok), n_days = uniqueN(as.Date(M$t[ax][ok])), n_vehicle_days = uniqueN(M$AssetSiteDay[ax][ok]),
              obs_mean_ppb = mean(o[ok]), obs_median_ppb = median(o[ok]), obs_p95_ppb = quantile(o[ok], 0.95, names = FALSE),
              model_ppb_per_tpy = mean(fp[ok])/TPY_PER_GS)
    for (q in Qs) r[[sprintf("model_mean_ppb_at_%g", q)]] <- mean(fp[ok])*q/TPY_PER_GS
    off <- is.finite(U) & abs(angdiff(wind_from(U, V), M$brg_to_hite)) > 45 & sqrt(U^2 + V^2) >= 0.5      # control: wind not from Hite
    r$obs_mean_offaxis_ppb <- mean(M$obs[off]); r$n_offaxis <- sum(off); r$obs_excess_ppb <- r$obs_mean_ppb - r$obs_mean_offaxis_ppb
    r$Q_implied_by_ratio = mean(o[ok])/(mean(fp[ok])/TPY_PER_GS)
    r$Q_implied_by_excess = r$obs_excess_ppb/(mean(fp[ok])/TPY_PER_GS)
    rows[[length(rows) + 1]] <- as.data.table(r) } }
R <- rbindlist(rows); fwrite(R[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "mobile_43ppb_check.csv")); print(R)
