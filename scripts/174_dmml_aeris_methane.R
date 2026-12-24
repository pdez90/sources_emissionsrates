# Step 174: DMML (car) methane, LI-COR vs Aeris (owner's review, 24 Dec 2026: which analyser supplies CH4 for the emission
# estimates, and does the choice matter?).
# What the code does now: the car pipeline (car_methane/, copied from P. deSouza's Denver plume pipeline) reads both analysers:
#   LI-COR LI-7810 (CH4, CO2, H2O) and Aeris MIRA Ultra (dry CH4 and C2H6). LI-COR CH4 is used to detect plumes, with Aeris CH4
#   filling seconds where the LI-COR is missing (car_methane/scripts/03_plumes.R); step 71's mass balance (R/methane_flux.R) uses
#   LI-COR CH4 only, and C2H6 (Aeris) only for the ethane screen. No script or README states why the LI-COR was chosen for CH4.
# This step: (1) agreement of the two CH4 records at 1 Hz (every second with both, and the seconds within MF$PASS_KM of the plant, where step 71 forms its passes):
#   OLS slope of Aeris on LI-COR, Pearson r, median and 5th-95th percentile of Aeris - LI-COR; (2) step 71's primary variant (split
#   geometry, Birch else CM8 wind, minimum 0.8 m/s) recomputed with Aeris CH4 in place of LI-COR CH4 (same code, same wind; the ethane
#   screen keeps the file's d_ch4/d_c2h6). Transects are matched by pass; the comparison is the per-transect ratio Q_Aeris/Q_LI-COR.
# FIXED BEFORE THE RESULTS WERE SEEN: the statistics above, on all transects that are downwind in either version. No threshold or
#   decision is attached; it is reported as a sensitivity of step 71.
# Input: CAR_1HZ_FILE (version of record, 300 s background). Outputs: results/methane/dmml_aeris_vs_licor_agreement.csv,
#   dmml_aeris_vs_licor_transects.csv; key_numbers section dmml_aeris.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
for (f in c("methane_common", "methane_flux")) source(file.path(REPO, "R", paste0(f, ".R")))
OUT <- file.path(RESULTS, "methane")
if (!car_available()) { cat("SKIP step 174: car 1-Hz file not found at", CAR_1HZ_FILE, "\n"); quit(save = "no") }
m <- car_load(c("drive", "time_utc", "lat", "lon", "ch4_licor", "ch4_aeris", "c2h6", "d_ch4", "d_c2h6"))
rng <- as.POSIXct(range(m$sec), origin = "1970-01-01", tz = TZ_MST); W <- valley_wind(rng[1], rng[2]); G <- hite_geometry("split")
L <- car_flux(m, G, W, 0.8, c("BIRCH", "CM8R"))
A <- car_flux(copy(m)[, ch4_licor := ch4_aeris], G, W, 0.8, c("BIRCH", "CM8R"))
key <- c("pass", "Q_kg_hr", "CY_ppb_m", "background_ppb", "peak_dch4_ppb", "status", "time_mst", "ethane_free")
TR <- merge(L[, ..key], A[, ..key], by = "pass", suffixes = c("_licor", "_aeris"), all = TRUE)[status_licor == "downwind transect" | status_aeris == "downwind transect"]
TR[, ratio_Q_aeris_over_licor := round(Q_kg_hr_aeris/Q_kg_hr_licor, 3)]
fwrite(TR, file.path(OUT, "dmml_aeris_vs_licor_transects.csv"))
agree <- function(d, label) { d <- d[is.finite(ch4_licor) & is.finite(ch4_aeris)]; f <- lm(ch4_aeris ~ ch4_licor, d); df <- d$ch4_aeris - d$ch4_licor
  data.table(subset = label, seconds = nrow(d), slope_aeris_on_licor = unname(coef(f)[2]), intercept_ppb = unname(coef(f)[1]), r = cor(d$ch4_aeris, d$ch4_licor),
    median_diff_ppb = median(df), p05_diff_ppb = quantile(df, .05, names = FALSE), p95_diff_ppb = quantile(df, .95, names = FALSE)) }
m[, dist_km := dist_to_geom(G, lat, lon)]
AG <- rbind(agree(m, "all seconds with both analysers"), agree(m[dist_km <= MF$PASS_KM], sprintf("within %.0f km of the plant", MF$PASS_KM)))
fwrite(AG[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 5) else x)], file.path(OUT, "dmml_aeris_vs_licor_agreement.csv"))
options(width = 200); print(AG); print(TR)
ok <- TR[is.finite(ratio_Q_aeris_over_licor)]
record("dmml_aeris", seconds_both = AG$seconds[1], slope_all = round(AG$slope_aeris_on_licor[1], 4), r_all = round(AG$r[1], 4), median_diff_ppb_all = round(AG$median_diff_ppb[1], 1),
  transects_licor = sum(TR$status_licor == "downwind transect", na.rm = TRUE), transects_aeris = sum(TR$status_aeris == "downwind transect", na.rm = TRUE),
  median_ratio_Q = round(median(ok$ratio_Q_aeris_over_licor), 3), min_ratio_Q = round(min(ok$ratio_Q_aeris_over_licor), 3), max_ratio_Q = round(max(ok$ratio_Q_aeris_over_licor), 3))
