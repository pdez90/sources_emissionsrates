# Step 170: open-path fenceline benzene and boundary-layer height (owner's review, 23 Dec 2026), modelled on step 110.
# Rules below were fixed and committed before any result of this step was seen.
# Data
#  - Suncor open-path FTIR (HB21-1189 portal; SUNCOR_FENCE_RDS, 5-min, paths A1-E2, t_mst = 5-min stamp, MST). The raw portal files
#    flag below-detection values MD; the panel build (suncor/scripts/02_build_panel.R) keeps them as reported, signed, and sets any
#    other flag to NA, and the processed panel drops the flag column and gives no detection limit. Values are in 10 ppb steps,
#    negative values included (instrument noise).
#  - Phillips 66 open-path UV-DOAS (P66_FENCE_CSV, 5-min, paths 1-6, local clock with DST converted to an instant as in step 129).
#    Values below the method detection limit are blank (NA) in the file, with the 5-min MDL given beside them (mdl_ppb).
#  - HRRR analysis HPBL (step 110 fetch, data/processed/hrrr_hpbl_2025_sites.csv.gz). No new download: each path is given the
#    already-fetched HRRR cell nearest its midpoint (the CM2/CM8 cell or the CM1/CM5/CM7 cell; distances are written out). Those
#    cells cover 2025 only, so this step uses calendar 2025 (MST) only. As in step 110, the hour [h, h+1) gets the mean of the
#    analyses at h and h+1.
#  - Wind speed: the CM8-scaled regional wind of the step-106 hourly frame, the wind used in step 110 (one value per hour, the same
#    in every site row; first run took it from CM8 rows only, which exist in 4,994 hours, so it is now taken from any row).
# Hourly values: hour-beginning label (MST); a path-hour is kept when >= 9 of its 12 5-min values are valid (as steps 129 and 131).
# Completeness per path = valid 5-min values / 5-min slots in 2025, and kept path-hours / hours in 2025.
# Detection (5-min):
#  - P66: detected = a reported value (>= the MDL); not detected = blank. Hourly mean with non-detects at 0 (lower bound) and at
#    their MDL (upper bound).
#  - Suncor: no MDL in the file, so a noise-based limit per path: sigma_path = root mean square of that path's negative 5-min values
#    in 2025 (the negative half of zero-centred noise); detected = value > 3 x sigma_path. Hourly mean as reported (negatives kept).
# Tables per facility and path: (1) completeness and limits; (2) by HPBL bin (step-110 bins <100, 100-200, 200-500, 500-1000,
#   1000-2000, >=2000 m): hours, detection frequency (share of valid 5-min values detected), mean and 95th percentile of the hourly
#   means; (3) night (19:00-06:59 MST) vs day, same statistics plus median HPBL; (4) by MST hour of day.
# Models (per facility, hourly, path fixed effects, standard errors clustered by MST calendar day, fixest), as step 110 M0-M3:
#   M0 night; M1 night + log(ws); M2 night + log(HPBL); M3 night + log(ws) + log(HPBL).
#   Outcome D (linear probability): the hour's share of valid 5-min values detected (0-1); coefficient in probability units.
#   Outcome C (detects only): log of the mean of the detected 5-min values, in path-hours with >= 1 detection.
#   Share of the night excess accounted for by mixing = 1 - beta_night(M3) / beta_night(M0) (also for M2).
# FULL-PERIOD VARIANT (BL_PERIOD=full; rules fixed and committed on 24 Dec 2026, before the step-179 HPBL data were combined or any
#   full-period result was seen): every rule above, applied to 2024-07-01 00:00 to 2026-10-01 00:00 MST (each facility contributes the
#   hours it has: Phillips 66 from July 2024, Suncor from October 2024). HPBL: the step-110 file (2025) and the step-179 file (other
#   months), same cell per path (candidate cells: the union of both files). Suncor sigma_path from that path's negative values over
#   the whole period. Wind: the step-106 frame exists for 2025 only, so the full period uses the regional wind of R/wind.R computed
#   here: Birch St where available (Oct 2025 - Jun 2026), else CM8 x CM8_SPEED_SCALE (CCND panel, through Dec 2025), hourly vector
#   mean of the 5-min values (>= 6 of 12). Hours with no wind (Jul-Sep 2026) stay in the tables. Models: M0-M3 on hours with wind
#   (as above) and, added for this variant, M0 and M2 on all hours with HPBL ("all hours").
#   Outputs in results/fenceline_boundary_layer/full/, key_numbers section "fenceline_boundary_layer_full". The 2025 run is unchanged.
# Outputs: results/fenceline_boundary_layer/ (paths_hpbl_cell.csv, completeness.csv, by_hpbl.csv, by_night.csv, by_hour.csv,
#   models.csv); key_numbers section "fenceline_boundary_layer".
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressMessages(library(fixest))
FULL <- envpath("BL_PERIOD", "2025") == "full"
OUT <- file.path(RESULTS, "fenceline_boundary_layer"); if (FULL) OUT <- file.path(OUT, "full"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
SUNCOR_FENCE <- envpath("SUNCOR_FENCE_RDS", file.path(REPO, "suncor", "processed", "fenceline_5min.rds"))
P66_FENCE <- envpath("P66_FENCE_CSV", file.path(REPO, "p66", "data", "p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz"))
stopifnot(file.exists(SUNCOR_FENCE), file.exists(P66_FENCE))
r4 <- function(D) D[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)]
Y0 <- as.numeric(as.POSIXct(if (FULL) "2024-07-01 00:00" else "2025-01-01 00:00", tz = TZ_MST)); Y1 <- as.numeric(as.POSIXct(if (FULL) "2026-10-01 00:00" else "2026-01-01 00:00", tz = TZ_MST))
NSLOT <- (Y1 - Y0)/300; NHOUR <- (Y1 - Y0)/3600

# ---------------- 5-min records, 2025 MST ----------------
S <- as.data.table(readRDS(SUNCOR_FENCE))[, .(t = as.numeric(t_mst), path, x = benz)]
S <- S[t > Y0 & t <= Y1][, facility := "Suncor FTIR"]
sig <- S[is.finite(x) & x < 0, .(sigma_ppb = sqrt(mean(x^2)), n_neg = .N), by = path]
S <- merge(S, sig, by = "path", all.x = TRUE)[, `:=`(valid = is.finite(x), det = is.finite(x) & x > 3*sigma_ppb, lo = x, hi = x)]
G <- fread(P66_FENCE)[compound == "Benzene"][, t := as.numeric(as.POSIXct(datetime_local, tz = "America/Denver"))][t > Y0 & t <= Y1]
G <- G[, .(t, path = as.character(path), facility = "Phillips 66 UV-DOAS", x = conc_ppb_or_NA_if_below_MDL, mdl = mdl_ppb)]
G[, `:=`(valid = TRUE, det = is.finite(x), lo = fifelse(is.finite(x), x, 0), hi = fifelse(is.finite(x), x, mdl))]
F5 <- rbind(S[, .(facility, path, t, valid, det, lo, hi, x)], G[, .(facility, path, t, valid, det, lo, hi, x)])
F5[, hb := floor((t - 1)/3600)*3600]                                             # 5-min stamp ends its interval -> hour-beginning

# ---------------- hourly ----------------
FH <- F5[valid == TRUE, .(n = .N, det_frac = mean(det), mean_lo = mean(lo), mean_hi = mean(hi), mean_det = if (any(det)) mean(x[det]) else NA_real_), by = .(facility, path, hb)][n >= 9]
FH[, h := hb/3600][, hr := as.integer(format(as.POSIXct(hb, origin = "1970-01-01", tz = TZ_MST), "%H"))][, night := hr >= 19 | hr <= 6]
FH[, dayid := as.Date(as.POSIXct(hb, origin = "1970-01-01", tz = TZ_MST))]

# ---------------- HPBL cell per path, wind ----------------
P <- rbindlist(lapply(c("hrrr_hpbl_2025_sites.csv.gz", if (FULL) "hrrr_hpbl_ext_sites.csv.gz"), function(f) fread(file.path(PROCESSED, f), colClasses = list(character = "hour_utc"))))[is.finite(hpbl_m)][, hh := floor(as.numeric(as.POSIXct(hour_utc, tz = "UTC"))/3600)]
CELLS <- unique(P[, .(grid_lat, grid_lon)]); CELLS[, cell := sprintf("%.4f,%.4f", grid_lat, grid_lon)]
P[, cell := sprintf("%.4f,%.4f", grid_lat, grid_lon)]; P <- unique(P[, .(cell, hh, hpbl_m)], by = c("cell", "hh"))
sp <- fread(file.path(REPO, "data", "reference", "suncor_fenceline_paths.csv"))[, .(facility = "Suncor FTIR", path, lat = (lat1 + lat2)/2, lon = (lon1 + lon2)/2)]
pp <- fread(file.path(REPO, "data", "reference", "p66_fenceline_paths.csv"))[, .(facility = "Phillips 66 UV-DOAS", path = as.character(path), lat = (analyzer_lat + reflector_lat)/2, lon = (analyzer_lon + reflector_lon)/2)]
PC <- rbind(sp, pp)
PC[, c("cell", "cell_dist_km") := { d <- sapply(seq_len(nrow(CELLS)), function(j) sqrt(((lat - CELLS$grid_lat[j])*110.54)^2 + ((lon - CELLS$grid_lon[j])*111.32*cos(lat*pi/180))^2))
  d <- matrix(d, nrow = .N); list(CELLS$cell[apply(d, 1, which.min)], apply(d, 1, min)) }]
fwrite(PC[, `:=`(lat = round(lat, 5), lon = round(lon, 5), cell_dist_km = round(cell_dist_km, 2))], file.path(OUT, "paths_hpbl_cell.csv"))
FH <- merge(FH, PC[, .(facility, path, cell)], by = c("facility", "path"))
k0 <- paste(P$cell, P$hh); FH[, hpbl := rowMeans(cbind(P$hpbl_m[match(paste(cell, h), k0)], P$hpbl_m[match(paste(cell, h + 1), k0)]), na.rm = TRUE)][!is.finite(hpbl), hpbl := NA_real_]
if (!FULL) { W <- unique(readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025" & is.finite(ws), .(h, ws)]); stopifnot(!anyDuplicated(W$h))
} else { PN <- load_panel(); b5 <- birch_five_min()
  WW <- rbind(data.table(t = as.numeric(PN$t), u = PN$u[, "CM8"]*CM8_SPEED_SCALE, v = PN$v[, "CM8"]*CM8_SPEED_SCALE, src = 2L), data.table(t = as.numeric(b5$t), u = b5$u, v = b5$v, src = 1L))[is.finite(u) & is.finite(v) & t > Y0 & t <= Y1]
  WW[, h := floor((t - 1)/3600)]; WW <- WW[, .(u = mean(u), v = mean(v), n = .N), by = .(h, src)][n >= 6][order(h, src)][!duplicated(h)]   # Birch first where it has the hour
  W <- WW[, .(h, ws = sqrt(u^2 + v^2))]; rm(PN, b5); gc() }
FH[, ws := W$ws[match(h, W$h)]]
BR <- c(0, 100, 200, 500, 1000, 2000, Inf); FH[, bin := cut(hpbl, BR, right = FALSE, labels = c("<100", "100-200", "200-500", "500-1000", "1000-2000", ">=2000"))]

# ---------------- (1) completeness ----------------
CP <- F5[, .(valid_5min = sum(valid), detected_5min = sum(det)), by = .(facility, path)][, completeness_5min := valid_5min/NSLOT]
CP <- merge(CP, FH[, .(hours_kept = .N, hours_with_hpbl = sum(is.finite(hpbl))), by = .(facility, path)], by = c("facility", "path"))[, completeness_hours := hours_kept/NHOUR]
CP <- merge(CP, sig, by = "path", all.x = TRUE); CP[facility != "Suncor FTIR", c("sigma_ppb", "n_neg") := NA]
CP <- merge(CP, G[, .(mdl_median_ppb = median(mdl, na.rm = TRUE), mdl_p95_ppb = quantile(mdl, .95, na.rm = TRUE, names = FALSE), mdl_missing = sum(!is.finite(mdl))), by = path], by = "path", all.x = TRUE)
CP[, detection_rule := fifelse(facility == "Suncor FTIR", sprintf("5-min value > 3 x %.1f ppb", sigma_ppb), "reported value (>= 5-min MDL)")]
setorder(CP, facility, path); fwrite(r4(CP), file.path(OUT, "completeness.csv"))

# ---------------- (2)-(4) tables ----------------
stat <- function(D) D[, .(hours = .N, det_freq = sum(det_frac*n)/sum(n), mean_ppb = mean(mean_lo), p95_ppb = quantile(mean_lo, .95, names = FALSE),
  mean_ppb_nd_at_mdl = mean(mean_hi, na.rm = TRUE), median_hpbl_m = median(hpbl, na.rm = TRUE))]
FB <- FH[is.finite(hpbl)]
T2 <- rbind(FB[, stat(.SD), by = .(facility, path, bin)], FB[, stat(.SD), by = .(facility, bin)][, path := "all"])[order(facility, path, bin)]
T3 <- rbind(FB[, stat(.SD), by = .(facility, path, night)], FB[, stat(.SD), by = .(facility, night)][, path := "all"])[order(facility, path, night)]
T4 <- rbind(FB[, stat(.SD), by = .(facility, path, hour_mst = hr)], FB[, stat(.SD), by = .(facility, hour_mst = hr)][, path := "all"])[order(facility, path, hour_mst)]
T2[facility == "Suncor FTIR", mean_ppb_nd_at_mdl := NA]; T3[facility == "Suncor FTIR", mean_ppb_nd_at_mdl := NA]; T4[facility == "Suncor FTIR", mean_ppb_nd_at_mdl := NA]
fwrite(r4(T2), file.path(OUT, "by_hpbl.csv")); fwrite(r4(T3), file.path(OUT, "by_night.csv")); fwrite(r4(T4), file.path(OUT, "by_hour.csv"))

# ---------------- (5) models ----------------
M <- FB[is.finite(ws) & ws > 0][, `:=`(lws = log(pmax(ws, 0.1)), lh = log(hpbl))]
fm <- list(M0 = ~ night | path, M1 = ~ night + lws | path, M2 = ~ night + lh | path, M3 = ~ night + lws + lh | path)
fmA <- list(M0 = ~ night | path, M2 = ~ night + lh | path)
fit1 <- function(D, yv, lab, fm = get("fm", envir = globalenv())) rbindlist(lapply(names(fm), function(k) { f <- feols(as.formula(paste(yv, paste(as.character(fm[[k]]), collapse = ""))), D, cluster = ~dayid); ct <- coeftable(f)
  data.table(outcome = lab, model = k, term = rownames(ct), estimate = ct[, 1], se_day_cluster = ct[, 2], n = nobs(f), days = uniqueN(D$dayid), r2_within = fitstat(f, "wr2")[[1]]) }))
MD <- rbindlist(lapply(unique(M$facility), function(fa) { D <- M[facility == fa]; Dc <- D[is.finite(mean_det) & mean_det > 0][, lc := log(mean_det)]
  X <- rbind(fit1(D, "det_frac", "D: share of 5-min values detected (LPM)"), if (nrow(Dc) >= 50 && uniqueN(Dc$path) >= 1) fit1(Dc, "lc", "C: log mean of detected values")[, facility := fa], fill = TRUE)[, hours := "with wind"]
  if (FULL) { A <- FB[facility == fa][, lh := log(hpbl)]; Ac <- A[is.finite(mean_det) & mean_det > 0][, lc := log(mean_det)]
    X <- rbind(X, rbind(fit1(A, "det_frac", "D: share of 5-min values detected (LPM)", fmA), if (nrow(Ac) >= 50) fit1(Ac, "lc", "C: log mean of detected values", fmA), fill = TRUE)[, hours := "all hours"], fill = TRUE) }
  X[, facility := fa] }))
MD[, b0 := estimate[model == "M0" & term == "nightTRUE"], by = .(facility, outcome, hours)]
MD[term == "nightTRUE", share_of_M0_night := estimate/b0][term == "nightTRUE", share_accounted_by_mixing := 1 - estimate/b0][, b0 := NULL]
setcolorder(MD, "facility"); fwrite(r4(if (FULL) MD else MD[, !"hours"]), file.path(OUT, "models.csv"))
options(width = 220); print(CP); print(T3[path == "all"]); print(T2[path == "all"]); print(MD[term == "nightTRUE"])

g <- function(fa, oc, mo) MD[hours == "with wind" & facility == fa & grepl(oc, outcome) & model == mo & term == "nightTRUE"]
rec <- list()
for (fa in unique(MD$facility)) { a <- if (grepl("Suncor", fa)) "suncor" else "p66"; N <- T3[facility == fa & path == "all"]
  rec[[paste0(a, "_hours")]] <- nrow(FB[facility == fa]); rec[[paste0(a, "_det_freq_night")]] <- round(N[night == TRUE, det_freq], 4); rec[[paste0(a, "_det_freq_day")]] <- round(N[night == FALSE, det_freq], 4)
  for (oc in c("D", "C")) if (nrow(g(fa, oc, "M0"))) { rec[[paste0(a, "_", oc, "_night_M0")]] <- signif(g(fa, oc, "M0")$estimate, 4); rec[[paste0(a, "_", oc, "_night_M3")]] <- signif(g(fa, oc, "M3")$estimate, 4)
    rec[[paste0(a, "_", oc, "_share_mixing_M3")]] <- round(g(fa, oc, "M3")$share_accounted_by_mixing, 3) } }
if (FULL) { rec$first_hour <- format(as.POSIXct(min(FB$hb), origin = "1970-01-01", tz = TZ_MST), "%Y-%m-%d %H:%M"); rec$last_hour <- format(as.POSIXct(max(FB$hb), origin = "1970-01-01", tz = TZ_MST), "%Y-%m-%d %H:%M")
  for (fa in unique(MD$facility)) for (oc in c("D", "C")) { a <- if (grepl("Suncor", fa)) "suncor" else "p66"; z <- MD[hours == "all hours" & facility == fa & grepl(oc, outcome) & term == "nightTRUE"]
    if (nrow(z)) { rec[[paste0(a, "_", oc, "_night_M0_allhours")]] <- signif(z[model == "M0"]$estimate, 4); rec[[paste0(a, "_", oc, "_share_mixing_M2_allhours")]] <- round(z[model == "M2"]$share_accounted_by_mixing, 3) } } }
do.call(record, c(list(if (FULL) "fenceline_boundary_layer_full" else "fenceline_boundary_layer"), rec))
