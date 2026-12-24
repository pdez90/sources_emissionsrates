# Step 171: mobile methane near Hite and boundary-layer height (owner's review, 23 Dec 2026). Rules fixed and committed before any
# result of this step was seen.
# (1) CDPHE daytime mobile labs (2023-2025; step 60's primary estimator, rebuilt here and checked against step 60's stored point
#     estimate): 5-s CH4 bins, excess over the rolling 20-min 10th percentile within each lab-day, Hite-only axis vs off-axis
#     control sectors in the HRRR wind frame, CH4 hotspots + WNW stretch masked, zeros-retained Q = (sum of axis excess - n_axis x
#     control mean) / sum of repo-kernel footprints. Each 5-s bin gets the HRRR analysis HPBL and 10 m wind already joined to every
#     1-Hz row in mobile_hrrr.RData (the Toxics HRRR join that step 93 ports; hourly analysis at the nearest 3 km cell), averaged
#     in the bin. HPBL terciles: cut points = tertiles of HPBL over the Hite-only axis bins. Within each tercile the axis bins are
#     compared with the control bins of the same tercile; day-block bootstrap (2000 draws, axis and control days resampled
#     separately), percentile 95% interval. Same for terciles of HRRR wind speed, and for day vs night (night = 19:00-06:59 MST).
#     n = axis bins, axis days, control bins, control days per cell.
# (2) CDPHE evening surveys (8 Dec 2025, 9 Mar 2026, 8 Jun 2026, 24 Aug 2026; step 69): CH4 Hite-only excess minus control per night
#     (night_sector_excess.csv). Step 69 computes no CH4 emission rate (H2S only), so none is given here. HPBL: the HRRR cell nearest Hite
#     from the step-110 fetch (2025) and the step-179 fetch (Jul-Dec 2024, Jan-Sep 2026), so every night has HPBL; a night outside
#     both is reported as having none.
# (3) DMML car transects, October 2025 (step 71 primary variant: split Hite geometry, Birch else CM8 wind, minimum 0.8 m/s): per
#     downwind transect peak excess, crosswind integral, Q (kg/h), wind speed U; HPBL from the step-110 cell nearest Hite,
#     interpolated linearly in time between the hourly analyses; night by the same 19:00-06:59 MST rule; tercile by the cut points
#     of (1).
# The report states plainly whether night sampling is too thin: a cell with fewer than 5 independent days (or transects) is
# flagged "too few to conclude".
# Inputs: RAW_MOBILE folder (mobile_methane.csv, mobile_hrrr.RData; private), results of steps 60, 69, 71, step-110 and step-179 HPBL files.
# Outputs: results/methane_boundary_layer/ (daytime_by_tercile.csv, evening_surveys.csv, dmml_transects.csv, summary.csv);
#   key_numbers section "methane_boundary_layer".
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R"))
OUT <- file.path(RESULTS, "methane_boundary_layer"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
SUN <- dirname(RAW_MOBILE); set.seed(171); NB <- 2000; MW_CH4 <- 16.04; MWH <- 34.08
r4 <- function(D) D[, lapply(.SD, function(x) if (is.double(x) && !inherits(x, "POSIXt")) signif(x, 4) else x)]
MINDAYS <- 5

# ---------------- (1) rebuild step 60's bins (same code path as scripts/60_mobile_methane_signature.R, CH4 only) ----------------
M <- fread(file.path(SUN, "mobile_methane.csv"), select = c("Asset", "date", "ch4_ppm"))[is.finite(ch4_ppm)]
M[, t5 := as.POSIXct(floor(as.numeric(as.POSIXct(date, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))/5)*5, origin = "1970-01-01", tz = "UTC")]
M <- M[, .(ch4 = 1000*mean(ch4_ppm)), by = .(Asset, t5)]
e <- new.env(); load(file.path(SUN, "mobile_hrrr.RData"), e); R <- as.data.table(e$res); rm(e); gc()
R <- R[, .(Asset, AssetSiteDay, date, Latitude, Longitude, u10 = as.numeric(u10), v10 = as.numeric(v10), hpbl = as.numeric(hpbl))]
R[, t5 := as.POSIXct(floor(as.numeric(date)/5)*5, origin = "1970-01-01", tz = "UTC")]
A <- R[, .(lat = mean(Latitude), lon = mean(Longitude), u = mean(u10), v = mean(v10), hpbl = mean(hpbl, na.rm = TRUE), grp = AssetSiteDay[1]), by = .(Asset, t5)]
rm(R); gc()
J <- merge(A, M, by = c("Asset", "t5")); setorder(J, grp, t5)
J <- J[sqrt(((lon + 105.104331)*111320*cos(39.785359*pi/180))^2 + ((lat - 39.785359)*110540)^2) > 100]
J[, tm := as.POSIXct(format(t5, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := as.POSIXlt(t5, tz = "UTC")$hour]
rq <- function(x, k = 241) { if (all(!is.finite(x))) return(x); y <- nafill(nafill(x, "locf"), "nocb")
  if (length(y) >= k) as.numeric(caTools::runquantile(y, k, 0.1, endrule = "quantile")) else rep(quantile(y, .1, names = FALSE), length(y)) }
J[, dch4 := ch4 - rq(ch4), by = grp]
geo <- function(src, lat, lon) { s <- SOURCES[[src]]; dx <- (s[2] - lon)*111320*cos(s[1]*pi/180); dy <- (s[1] - lat)*111320; list(d = sqrt(dx^2 + dy^2), b = (atan2(dx, dy)*180/pi) %% 360) }
gH <- geo("HitePoint", J$lat, J$lon); gS <- geo("Suncor", J$lat, J$lon); J[, `:=`(dH = gH$d, bH = gH$b, dS = gS$d, bS = gS$b)]
dist_to <- function(la, lo) sqrt(((J$lat - la)*111320)^2 + ((J$lon - lo)*111320*cos(la*pi/180))^2)
HS <- data.table(lat = c(39.823, 39.84175, 39.78202), lon = c(-104.974, -104.91224, -104.98355))
J[, mask_hot := Reduce(`|`, lapply(seq_len(nrow(HS)), function(i) dist_to(HS$lat[i], HS$lon[i]) <= 500))]
J[, mask_wnw := abs(lon + 104.978) <= 0.0035 & lat > 39.805 & lat < 39.835]
wfH <- wind_from(J$u, J$v)
classify <- function(wf, a = 20, dlo = 300, dhi = 3000) { aH <- abs(angdiff(wf, J$bH)); aS <- abs(angdiff(wf, J$bS))
  fifelse(J$dH >= dlo & J$dH <= dhi & aH <= a & aS > 30, "Hite only",
  fifelse(J$dS >= dlo & J$dS <= dhi & aS <= a & aH > 30, "Suncor only",
  fifelse(J$dH <= dhi & aH <= a & aS <= a, "both",
  fifelse(pmin(J$dH, J$dS) >= dlo & pmin(J$dH, J$dS) <= dhi & aH > 60 & aS > 60, "control", NA_character_)))) }
J[, `:=`(sec = classify(wfH), keep = !mask_hot & !mask_wnw, day = as.Date(tm), ws = sqrt(u^2 + v^2), night = hr >= 19 | hr <= 6)]
ax0 <- J$keep & !is.na(J$sec) & J$sec == "Hite only" & is.finite(J$dch4)
J[, fpH := NA_real_][which(ax0), fpH := fp_points(lat, lon, u, v, hr)]
J[, axis := ax0 & is.finite(fpH) & fpH > 0][, ctl := keep & !is.na(sec) & sec == "control" & is.finite(dch4)]
conv <- MWH/MW_CH4
Qf <- function(ia, ic) (sum(J$dch4[ia]) - length(ia)*mean(J$dch4[ic]))/sum(J$fpH[ia]*conv)*TPY_PER_GS
q_all <- Qf(which(J$axis), which(J$ctl))
ref <- fread(file.path(RESULTS, "methane", "methane_hite_emission.csv"))[variant == "HRRR wind, hotspots + WNW masked" & tracer == "ch4"]
cat(sprintf("rebuilt Q %.1f t/yr (step 60 stored %.1f); axis bins %d (stored %d)\n", q_all, ref$Q_tpy, sum(J$axis), ref$n_axis))
stopifnot(abs(q_all/ref$Q_tpy - 1) < 0.001, sum(J$axis) == ref$n_axis)

cell_est <- function(a, c0, label, group) { ia <- which(J$axis & a); ic <- which(J$ctl & c0)
  base <- data.table(grouping = label, cell = group, n_axis_bins = length(ia), axis_days = uniqueN(J$day[ia]), n_ctl_bins = length(ic), ctl_days = uniqueN(J$day[ic]),
    median_hpbl_m = median(J$hpbl[ia], na.rm = TRUE), median_ws_ms = median(J$ws[ia], na.rm = TRUE))
  if (length(ia) < 5 || length(ic) < 5) return(base)
  da <- split(ia, J$day[ia]); dc <- split(ic, J$day[ic])
  ex <- function(ia, ic) mean(J$dch4[ia]) - mean(J$dch4[ic])
  B <- replicate(NB, { i <- unlist(da[sample(length(da), replace = TRUE)]); j <- unlist(dc[sample(length(dc), replace = TRUE)]); c(ex(i, j), Qf(i, j)) })
  cbind(base, data.table(excess_minus_ctl_ppb = ex(ia, ic), ex_lo = quantile(B[1, ], .025, names = FALSE), ex_hi = quantile(B[1, ], .975, names = FALSE),
    Q_tpy = Qf(ia, ic), Q_lo = quantile(B[2, ], .025, names = FALSE), Q_hi = quantile(B[2, ], .975, names = FALSE))) }
cutH <- quantile(J$hpbl[J$axis], c(1/3, 2/3), na.rm = TRUE, names = FALSE); cutW <- quantile(J$ws[J$axis], c(1/3, 2/3), na.rm = TRUE, names = FALSE)
J[, tH := cut(hpbl, c(-Inf, cutH, Inf), labels = c("T1 low", "T2 mid", "T3 high"))][, tW := cut(ws, c(-Inf, cutW, Inf), labels = c("T1 low", "T2 mid", "T3 high"))]
D1 <- rbind(cell_est(rep(TRUE, nrow(J)), rep(TRUE, nrow(J)), "all", "all"),
  rbindlist(lapply(levels(J$tH), function(k) cell_est(!is.na(J$tH) & J$tH == k, !is.na(J$tH) & J$tH == k, "HPBL tercile", k)), fill = TRUE),
  rbindlist(lapply(levels(J$tW), function(k) cell_est(!is.na(J$tW) & J$tW == k, !is.na(J$tW) & J$tW == k, "HRRR wind-speed tercile", k)), fill = TRUE),
  rbindlist(lapply(c(FALSE, TRUE), function(k) cell_est(J$night == k, J$night == k, "day/night", if (k) "night" else "day")), fill = TRUE), fill = TRUE)
D1[, tercile_bounds := fcase(grouping == "HPBL tercile", sprintf("%.0f / %.0f m", cutH[1], cutH[2]), grouping == "HRRR wind-speed tercile", sprintf("%.2f / %.2f m/s", cutW[1], cutW[2]), default = "")]
D1[, conclusion := fifelse(pmin(axis_days, ctl_days) < MINDAYS, "too few days to conclude", "")]
fwrite(r4(D1), file.path(OUT, "daytime_by_tercile.csv"))

# ---------------- HPBL at the cell nearest Hite (step-110 and step-179 fetches) ----------------
P <- rbindlist(lapply(c("hrrr_hpbl_2025_sites.csv.gz", "hrrr_hpbl_ext_sites.csv.gz"), function(f) if (file.exists(file.path(PROCESSED, f))) fread(file.path(PROCESSED, f), colClasses = list(character = "hour_utc"))))[is.finite(hpbl_m)]
P[, d := sqrt(((grid_lat - SOURCES$HitePoint[1])*110.54)^2 + ((grid_lon - SOURCES$HitePoint[2])*111.32*cos(SOURCES$HitePoint[1]*pi/180))^2)]
PH <- unique(P[d == min(d), .(tt = as.numeric(as.POSIXct(hour_utc, tz = "UTC")), hpbl_m, d)], by = "tt")[order(tt)]
hp_at <- function(t) approx(PH$tt, PH$hpbl_m, xout = as.numeric(t), rule = 1)$y
cat(sprintf("Hite HPBL cell %.2f km from HitePoint\n", PH$d[1]))

# ---------------- (2) evening surveys ----------------
INV <- fread(file.path(RESULTS, "night_mobile", "night_inventory.csv"), colClasses = list(character = c("night", "start_mst", "end_mst")))
SEC <- fread(file.path(RESULTS, "night_mobile", "night_sector_excess.csv"), colClasses = list(character = "night"))[tracer == "dch4"]
E2 <- rbindlist(lapply(INV$night, function(nn) { iv <- INV[night == nn]; t0 <- as.POSIXct(iv$start_mst, tz = TZ_MST); t1 <- as.POSIXct(iv$end_mst, tz = TZ_MST)
  hh <- seq(ceiling(as.numeric(t0)/3600)*3600, floor(as.numeric(t1)/3600)*3600, 3600); hv <- if (length(hh)) hp_at(hh) else NA_real_
  s <- SEC[night == nn]; hite <- s[sector == "Hite only"]; ct <- s[sector == "control"]
  data.table(night = nn, asset = iv$asset, start_mst = iv$start_mst, end_mst = iv$end_mst, hite_only_bins = if (nrow(hite)) hite$n_5s else 0L, hite_only_blocks = if (nrow(hite)) hite$blocks else 0L,
    hite_only_excess_ppb = if (nrow(hite)) hite$excess else NA_real_, control_excess_ppb = if (nrow(ct)) ct$excess else NA_real_,
    median_hpbl_m = if (all(is.na(hv))) NA_real_ else median(hv, na.rm = TRUE), hpbl_source = if (all(is.na(hv))) "none (outside the step-110 and step-179 fetches)" else sprintf("HRRR cell nearest Hite (steps 110/179), %d hourly analyses", sum(is.finite(hv)))) }))
E2[, hite_minus_control_ppb := hite_only_excess_ppb - control_excess_ppb][, emission_estimate := "not computed (step 69 estimates H2S only)"]
fwrite(r4(E2), file.path(OUT, "evening_surveys.csv"))

# ---------------- (3) DMML transects ----------------
CT <- fread(file.path(RESULTS, "methane", "methane_car_flux_transects.csv"), colClasses = list(character = "time_mst"))[variant == "split, Birch else CM8, min 0.8"]
CT[, tt := as.POSIXct(time_mst, tz = TZ_MST)][, hr := as.integer(format(tt, "%H"))][, night := hr >= 19 | hr <= 6][, hpbl_m := hp_at(tt)]
CT[, hpbl_tercile := as.character(cut(hpbl_m, c(-Inf, cutH, Inf), labels = c("T1 low", "T2 mid", "T3 high")))]
E3 <- CT[, .(drive, time_mst, night, U_ms = U, wind_from_deg, stability, hpbl_m, hpbl_tercile, background_ppb, peak_dch4_ppb, CY_ppb_m, Q_kg_hr, ethane_free)]
fwrite(r4(E3), file.path(OUT, "dmml_transects.csv"))

# ---------------- summary ----------------
SM <- rbind(D1[grouping %in% c("HPBL tercile", "day/night"), .(survey = "CDPHE daytime labs 2023-2025", grouping, cell, n = axis_days, n_unit = "axis days", median_hpbl_m,
              excess_ppb = excess_minus_ctl_ppb, estimate = sprintf("%.0f (%.0f to %.0f) t/yr", Q_tpy, Q_lo, Q_hi), conclusion)],
  E2[, .(survey = "CDPHE evening surveys", grouping = "night", cell = night, n = hite_only_blocks, n_unit = "Hite-only 15-min blocks", median_hpbl_m, excess_ppb = hite_minus_control_ppb,
              estimate = emission_estimate, conclusion = "one night per survey; too few to conclude")],
  E3[, .(survey = "DMML car Oct 2025", grouping = "transect", cell = sprintf("%s %s", drive, fifelse(night, "night", "day")), n = 1L, n_unit = "transect", median_hpbl_m = hpbl_m,
              excess_ppb = peak_dch4_ppb, estimate = sprintf("%.0f kg/h", Q_kg_hr), conclusion = sprintf("HPBL tercile %s; 4 transects in all: too few to conclude", hpbl_tercile))], fill = TRUE)
fwrite(r4(SM), file.path(OUT, "summary.csv"))
options(width = 220); print(D1); print(E2); print(E3)
g <- function(k) D1[cell == k]
record("methane_boundary_layer", rebuilt_Q_tpy = round(q_all, 1), hpbl_tercile_cut1_m = round(cutH[1]), hpbl_tercile_cut2_m = round(cutH[2]),
  Q_T1 = signif(g("T1 low")[grouping == "HPBL tercile"]$Q_tpy, 4), Q_T2 = signif(g("T2 mid")[grouping == "HPBL tercile"]$Q_tpy, 4), Q_T3 = signif(g("T3 high")[grouping == "HPBL tercile"]$Q_tpy, 4),
  days_T1 = g("T1 low")[grouping == "HPBL tercile"]$axis_days, days_T2 = g("T2 mid")[grouping == "HPBL tercile"]$axis_days, days_T3 = g("T3 high")[grouping == "HPBL tercile"]$axis_days,
  daytime_night_axis_bins = g("night")$n_axis_bins, daytime_night_axis_days = g("night")$axis_days, dmml_transects = nrow(E3), dmml_night_transects = sum(E3$night),
  evening_with_hpbl = sum(is.finite(E2$median_hpbl_m)))
