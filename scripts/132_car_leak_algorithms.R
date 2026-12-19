# Step 132: street-leak emission algorithms applied to the car survey, as a labelled OUT-OF-RANGE comparison (not Hite estimates).
# The two algorithms were calibrated on controlled releases of natural gas from street-level point sources measured from a car
# within ~75 m; Hite is a ~1 km plant 0.3-3 km from the roads, so their outputs here only show how far outside their calibration
# the Hite transects lie. Step 71's mass balance remains the car estimate.
# Methods
#  Car 1-Hz record: CAR_1HZ_FILE (merged_1hz.csv, 300 s version of record built by car_methane/). LI-COR CH4 (ppb).
#  Backgrounds, each algorithm its own, on each drive's 1-s series (gaps up to 10 s interpolated for the window statistics only):
#   - Weller et al. 2019 (PLoS ONE; as given in Maazallahi et al. 2020, ACP 20, 14717, Eq. 1): background = median of CH4 within
#     +/-2.5 min; a peak is a run of points >= 10% above background (Weller's "elevated reading"; assumption stated here);
#     rE [L/min] = exp((ln(max enhancement, ppm) + 0.988) / 0.817).
#   - Tettenborn et al. 2025 (AMT 18, 3569, Eq. 12 with Eq. 2): background = 10th percentile in a centred 5-min window; a peak is a
#     run of points above 102% of background; [CH4]area = sum over the peak of enhancement (ppm) x distance driven (m), in ppm m;
#     rE [L/min] = exp(1.292 ln([CH4]area) - 2.377). Tettenborn cap estimates at 200 L/min.
#  Peak width (m): distance driven over the run containing the transect's or plume's largest enhancement.
#  L/min -> kg/h: x 60/1000 x rho_CH4, rho at 0 degC and 101.325 kPa (0.7168 kg/m3; standard litres assumed).
#  Calibration ranges flagged: releases 0.15-120 L/min (Tettenborn) measured within 75 m of the source; Maazallahi exclude
#  enhancements longer than 160 m; Tettenborn cap 200 L/min.
#  (1) The four downwind Hite transects of step 71's primary variant ("split, Birch else CM8, min 0.8"), passes rebuilt as in
#      R/methane_flux.R (car points within 3 km of the Hite parts, split at gaps > 120 s), beside step 71's rates.
#  (2) Context only: distribution of both estimates over the car file's plumes (plume_id) whose peak (each algorithm's own
#      definition, within the plume window) is narrower than 160 m and has GPS; no source attribution.
# Outputs: results/car_leak_algorithms/hite_transects.csv, plume_distribution.csv; record("car_leak_algorithms").
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "methane_common.R"))
OUT <- file.path(RESULTS, "car_leak_algorithms"); dir.create(OUT, showWarnings = FALSE)
if (!car_available()) { cat("SKIP step 132: car 1-Hz file not found at", CAR_1HZ_FILE, "\n"); quit(save = "no") }
RHO <- 101325 * 0.01604 / (8.314 * 273.15)                                  # kg/m3, CH4 at 0 degC, 1 atm
lpm_kgh <- function(x) x * 60 / 1000 * RHO
weller   <- function(max_ppm) exp((log(max_ppm) + 0.988) / 0.817)
tettenb  <- function(area) exp(1.292 * log(area) - 2.377)

m <- fread(CAR_1HZ_FILE, select = c("drive", "time_utc", "lat", "lon", "ch4_licor", "plume_id"), colClasses = list(character = "time_utc"))
m[, sec := as.numeric(as.POSIXct(time_utc, format = "%Y-%m-%dT%H:%M:%OSZ", tz = "UTC"))]; setorder(m, drive, sec)
# window statistics on a complete 1-s grid per drive
bgs <- function(sec, x) {
  g <- seq(min(sec), max(sec)); xi <- rep(NA_real_, length(g)); xi[match(sec, g)] <- x
  ok <- which(is.finite(xi)); if (length(ok) < 301) return(list(med = rep(NA_real_, length(x)), q10 = rep(NA_real_, length(x))))
  f <- approx(ok, xi[ok], seq_along(g), rule = 2)$y
  gapl <- diff(c(0, ok, length(g) + 1)) - 1; far <- rep(FALSE, length(g))       # points inside interpolated gaps > 10 s
  for (j in which(gapl > 10)) far[(c(0, ok)[j] + 1):(c(0, ok)[j] + gapl[j])] <- TRUE
  med <- runmed(f, 301, endrule = "median"); q10 <- caTools::runquantile(f, 301, 0.1, endrule = "quantile")
  med[far] <- NA; q10[far] <- NA; i <- match(sec, g); list(med = med[i], q10 = as.numeric(q10)[i])
}
m[is.finite(ch4_licor), c("bg_w", "bg_t") := bgs(sec, ch4_licor), by = drive]
m[, step_m := c(NA, 1000 * km_between(head(lat, -1), head(lon, -1), tail(lat, -1), tail(lon, -1))), by = drive]
m[, step_m := fifelse(c(NA, diff(sec)) <= 2, step_m, NA_real_), by = drive]

# largest-enhancement run in a set of rows: returns max enhancement (ppm), width (m), area (ppm m), n points
peak_stats <- function(d, bg, frac) {
  enh <- d$ch4_licor - bg; above <- is.finite(enh) & d$ch4_licor > frac * bg
  if (!any(above)) return(list(max_ppm = NA_real_, width_m = NA_real_, area_ppm_m = NA_real_, n = 0L))
  r <- rle(above); id <- rep(seq_along(r$lengths), r$lengths); k <- which(above)[which.max(enh[above])]
  run <- id == id[k] & above; s <- d$step_m[run]; s[1] <- 0
  list(max_ppm = enh[k] / 1000, width_m = sum(s, na.rm = TRUE), area_ppm_m = sum(enh[run] / 1000 * s, na.rm = TRUE), n = sum(run))
}
both <- function(d) {
  w <- peak_stats(d, d$bg_w, 1.10); t <- peak_stats(d, d$bg_t, 1.02)
  data.table(weller_max_enh_ppm = w$max_ppm, weller_peak_width_m = w$width_m, weller_lpm = weller(w$max_ppm),
             tettenborn_max_enh_ppm = t$max_ppm, tettenborn_peak_width_m = t$width_m, tettenborn_area_ppm_m = t$area_ppm_m,
             tettenborn_lpm = tettenb(t$area_ppm_m))
}
conv <- function(D) D[, `:=`(weller_kg_h = lpm_kgh(weller_lpm), tettenborn_kg_h = lpm_kgh(pmin(tettenborn_lpm, 200)),
                             tettenborn_capped = tettenborn_lpm > 200)][]

# ---------------- (1) the four Hite transects ----------------
CT <- fread(file.path(RESULTS, "methane", "methane_car_flux_transects.csv"))[variant == "split, Birch else CM8, min 0.8"]
K <- m[is.finite(ch4_licor) & !is.na(lat)]; GG <- hite_geometry("split"); K[, dist_km := dist_to_geom(GG, lat, lon)]
K <- K[dist_km <= 3][order(drive, sec)][, pass := paste0(drive, "_p", cumsum(c(TRUE, diff(sec) > 120))), by = drive]
K[, time_mst := format(as.POSIXct(median(sec), origin = "1970-01-01", tz = TZ_MST), "%Y-%m-%d %H:%M"), by = pass]
K <- K[CT[, .(drive, time_mst)], on = .(drive, time_mst), nomatch = 0]; stopifnot(uniqueN(K$pass) == nrow(CT))
H <- conv(K[, both(.SD), by = .(drive, time_mst)])
H <- CT[, .(drive, time_mst, closest_km, step71_Q_kg_hr = Q_kg_hr, ethane_free)][H, on = .(drive, time_mst)]
H[, outside_calibration := paste(c("distance > 75 m"[isTRUE(closest_km > 0.075)],
                                   "peak > 160 m"[isTRUE(max(weller_peak_width_m, tettenborn_peak_width_m, na.rm = TRUE) > 160)],
                                   "rate > 120 L/min"[isTRUE(max(weller_lpm, tettenborn_lpm, na.rm = TRUE) > 120)],
                                   "Tettenborn cap 200 L/min applied"[isTRUE(tettenborn_capped)],
                                   "no point >= 10% above the Weller background"[!is.finite(weller_lpm)]), collapse = "; "), by = .(drive, time_mst)]
H[, label := "street-leak algorithm applied outside its calibration range; NOT a Hite emission estimate"]
fwrite(H[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)], file.path(OUT, "hite_transects.csv")); print(H)

# ---------------- (2) context: car plumes narrower than 160 m ----------------
P <- m[!is.na(plume_id) & is.finite(ch4_licor)][, c(both(.SD), .(has_gps = all(!is.na(lat)))), by = plume_id]; P <- conv(P)
n_pl <- nrow(P)
sm <- function(lpm, kgh, keep, alg) { x <- lpm[keep]; k <- kgh[keep]
  data.table(algorithm = alg, n_plumes = length(x), lpm_p10 = quantile(x, .1), lpm_median = median(x), lpm_p90 = quantile(x, .9),
             kg_h_median = median(k), share_over_120_lpm = mean(x > 120)) }
D <- rbind(sm(P$weller_lpm, P$weller_kg_h, P$has_gps & is.finite(P$weller_lpm) & P$weller_peak_width_m < 160, "Weller 2019 (max enhancement)"),
           sm(P$tettenborn_lpm, P$tettenborn_kg_h, P$has_gps & is.finite(P$tettenborn_lpm) & P$tettenborn_area_ppm_m > 0 & P$tettenborn_peak_width_m < 160,
              "Tettenborn 2025 (peak area)"))
D[, `:=`(plumes_in_file = n_pl, note = "car plumes with GPS whose peak is narrower than 160 m; no source attribution")]
fwrite(D[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)], file.path(OUT, "plume_distribution.csv")); print(D)
record("car_leak_algorithms", n_transects = nrow(H), plumes_in_file = n_pl,
       weller_lpm_hite_range = paste(signif(range(H$weller_lpm), 3), collapse = "-"),
       tettenborn_lpm_hite_range = paste(signif(range(H$tettenborn_lpm), 3), collapse = "-"),
       weller_plume_median_lpm = D$lpm_median[1], tettenborn_plume_median_lpm = D$lpm_median[2])
