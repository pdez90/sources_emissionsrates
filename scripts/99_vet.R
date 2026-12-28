# Step 99: vet the run. Checks data integrity, physics/unit consistency, the reference validations, internal consistency
# of the estimates, and that the headline numbers match tests/expected.json within tolerance. Exits 1 if any check fails.
# Added after the review of 28 Dec 2026 (record() merges into key_numbers.json, so a key from an older run could pass):
#   6 reconciliation: headline keys must equal the output tables they come from (results/estimates.csv for the step-30
#     estimates and intervals, and the step-86/87/99/105 tables), so a key that no longer matches its table fails;
#   7 staleness: from results/key_provenance.json (written by record()). A section is STALE when the processed inputs it was
#     computed from differ from the current files, or, in a full run (RUN_ID set, as run_all.sh does), when no step wrote it
#     in this run. STALE headline sections (expected.json, reconciliation) fail; others are listed. Sections written before
#     provenance existed are listed as "no provenance".
#   Native-data checks report SKIP, not PASS, when data/processed/ccnd_native_5min.csv.gz is absent, even if old keys exist.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
K <- load_keys(); EXP <- jsonlite::read_json(file.path(REPO, "tests", "expected.json")); fails <- character()
NATIVE <- file.exists(file.path(PROCESSED, "ccnd_native_5min.csv.gz"))
check <- function(name, ok, detail = "") { ok <- isTRUE(ok); cat(if (ok) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]"), "\n", sep = "")
  if (!ok) fails <<- c(fails, name) }
# 1 data integrity
P <- load_panel(); cov <- colMeans(is.finite(P$h2s))
check("CCND panel shape 460513 x 10", identical(dim(P$h2s), c(460513L, 10L)), paste(dim(P$h2s), collapse = " x "))
check("CCND H2S coverage >= 75% at 9+ sites", sum(cov >= 0.75) >= 9, paste(round(cov, 2), collapse = " "))
check("CCND H2S non-negative (published floor)", min(P$h2s, na.rm = TRUE) >= 0, format(min(P$h2s, na.rm = TRUE)))
b <- birch_load_1min()
check("Birch 1-min spans 2025Q4-2026Q2", min(b$t) <= as.POSIXct("2025-10-01 00:05", tz = TZ_MST) && max(b$t) >= as.POSIXct("2026-06-30", tz = TZ_MST), paste(format(range(b$t)), collapse = " .. "))
check("Birch keeps sub-zero values (MD qualifier)", any(b$h2s < 0, na.rm = TRUE))
check("Birch wind speed plausible (median 0.5-3 m/s)", median(b$ws, na.rm = TRUE) > 0.5 && median(b$ws, na.rm = TRUE) < 3, sprintf("%.2f", median(b$ws, na.rm = TRUE)))
# 2 physics / units
for (s in c("CM8", "BIRCH", "CM2")) {
  bd <- bearing(SOURCES$HitePoint[1:2], ALL_SITES[[s]]); th <- bd["bearing"]*pi/180
  g <- footprint(s, 2.5*sin(th), 2.5*cos(th), 12, list(HitePoint = 1)); f <- centerline_factor(bd["dist"], 2.5, 13, H = 3)
  check(paste("centerline consistency", s), abs(g*f - 1) < 0.02, sprintf("footprint*factor=%.3f", g*f))
}
check("upwind footprint is zero", footprint("CM8", 0, -2, 12, list(HitePoint = 1)) == 0)
# calm wind has no direction: no footprint for a vector-mean speed below CALM_WS_EPS, whatever the signs of the zeros
zU <- c(0, -0, 1e-17, -1e-17, 0, 1e-7); zV <- c(0, -0, -1e-17, 1e-17, 1e-17, 0)
check("no footprint for a zero wind (footprint)", all(is.na(footprint("CM8", zU, zV, rep(12, 6), list(HitePoint = 1)))))
check("no footprint for a zero wind (footprint_points)", all(is.na(footprint_points("CM8", zU, zV, rep(12, 6), data.table(lat = SOURCES$HitePoint[1], lon = SOURCES$HitePoint[2], w = 1)))))
check("footprint kept just above the calm tolerance", is.finite(footprint("CM8", 1e-5, 0, 12, list(HitePoint = 1))))
kf <- c(list.files(file.path(REPO, "R"), "\\.R$", full.names = TRUE), list.files(file.path(REPO, "scripts"), "\\.R$", full.names = TRUE))
kf <- setdiff(kf, file.path(REPO, "scripts", "99_vet.R")); kf <- kf[vapply(kf, function(f) any(grepl("pmax(n, umin)", readLines(f, warn = FALSE), fixed = TRUE)), NA)]
nok <- kf[!vapply(kf, function(f) sum(grepl("pmax(n, umin)", readLines(f, warn = FALSE), fixed = TRUE)) <= sum(grepl("out[no_direction(U, V)] <- NA", readLines(f, warn = FALSE), fixed = TRUE)), NA)]
check("every Gaussian kernel sets calm (no-direction) winds to NA", !length(nok), if (length(nok)) paste(basename(nok), collapse = " ") else paste(length(kf), "files"))
# 3 reference validations
v <- K$validation
if (!is.null(v$clock_lag_raw_min)) {
  check("Birch clock fix: raw H2S lags own wind by ~6 h", v$clock_lag_raw_min >= 300 && v$clock_lag_raw_min <= 390, v$clock_lag_raw_min)
  check("Birch clock fix: fixed lag within 1 h", abs(v$clock_lag_fixed_min) <= 60, v$clock_lag_fixed_min)
} else cat("SKIP Birch clock diagnostic (needs the raw MT GOAT zips)\n")
check("CM4 vs Birch timing: >= 75% of 3-day windows within 30 min", v$lag_frac_within_30min >= 0.75, round(v$lag_frac_within_30min, 2))
check("CM4 gain (Deming) 0.6-0.85", v$cm4_deming_slope >= 0.6 && v$cm4_deming_slope <= 0.85, round(v$cm4_deming_slope, 3))
check("CM8 direction within 10 deg of Birch", abs(v$cm8_dir_offset_vs_birch) <= 10, round(v$cm8_dir_offset_vs_birch, 1))
check("CM8 direction stable vs DEN (-20..0 deg every quarter)", v$cm8_dir_vs_den_range[1] >= -20 && v$cm8_dir_vs_den_range[2] <= 0, paste(round(v$cm8_dir_vs_den_range, 1), collapse = ".."))
# 3b native 5-min data (Onterris)
if (NATIVE && !is.null(v$native_reproduces_published_frac)) {
  check("native 5-min: trailing 1-h mean reproduces published H2S (>= 99% within 0.02 ppb, every site)", v$native_reproduces_published_frac >= 0.99, round(v$native_reproduces_published_frac, 4))
  check("native 5-min: no negative H2S (Onterris invalidates negatives)", v$native_negatives == 0, v$native_negatives)
  check("native 5-min: CM4 gain vs Birch 0.6-0.85", v$cm4_native5_deming_slope >= 0.6 && v$cm4_native5_deming_slope <= 0.85, round(v$cm4_native5_deming_slope, 3))
  check("native 5-min: 2024 far more censored than 2025 (median zero share)", v$native_zero_share_2024_median > 0.8 && v$native_zero_share_2025_median < 0.6,
        sprintf("%.2f vs %.2f", v$native_zero_share_2024_median, v$native_zero_share_2025_median))
} else cat("SKIP native 5-min checks (", if (!NATIVE) "native file absent" else "run scripts/05_build_native.R", ")\n", sep = "")
# 4 internal consistency
q4 <- K$invert_q4_2025; yr <- K$invert_2024_2025
check("plume-conditioned Hite > zeros-retained (selection bias)", q4$plumecond_Hite_median > q4$hite_split_transport)
check("area split fits better than north-only (site spread)", q4$spread_split < q4$spread_north, sprintf("%.2f vs %.2f", q4$spread_split, q4$spread_north))
check("instrument-specific gain lowers 2025 Hite vs uniform 0.70", yr$hite_2025_transport < yr$hite_2025_transport_uniformgain, sprintf("%.1f vs %.1f", yr$hite_2025_transport, yr$hite_2025_transport_uniformgain))
if (!NATIVE) cat("SKIP native 5-min inversion check (native file absent)\n") else if (!is.null(K$invert_native5)) check("native 5-min inversion within 25% of the 1-h primary (2025 Hite)", abs(K$invert_native5$hite_2025_transport/yr$hite_2025_transport - 1) < 0.25,
      sprintf("%.1f vs %.1f", K$invert_native5$hite_2025_transport, yr$hite_2025_transport))
check("CM8-scaled wind reproduces Birch-wind Q4 Hite within 30%", abs(yr$hite_q4_cm8wind_transport/q4$hite_split_transport - 1) < 0.3, sprintf("%.1f vs %.1f", yr$hite_q4_cm8wind_transport, q4$hite_split_transport))
mp <- K$multipollutant_2025
if (!is.null(mp)) {
  check("null-source test: Hite H2S ratio estimate >= 2x the median null-point estimate", mp$hite_h2s >= 2*mp$h2s_null_median, sprintf("%.1f vs null %.1f", mp$hite_h2s, mp$h2s_null_median))
  check("highway CO per km of carriageway plausible (5-100 t/km/yr)", mp$highways_co_t_per_km > 5 && mp$highways_co_t_per_km < 100, sprintf("%.1f", mp$highways_co_t_per_km))
  check("refinery benzene from plume chemistry within 3x of CDPHE TAC 2024", mp$refinery_benz_plume/mp$refinery_benz_tac2024 > 1/3 && mp$refinery_benz_plume/mp$refinery_benz_tac2024 < 3,
        sprintf("%.2f vs %.2f", mp$refinery_benz_plume, mp$refinery_benz_tac2024))
}
if (file.exists(file.path(RESULTS, "descriptive_ccnd_by_site_year.csv"))) { D <- fread(file.path(RESULTS, "descriptive_ccnd_by_site_year.csv"))
  check("descriptive: 9 species summarised", uniqueN(D$species) == 9, uniqueN(D$species)) }
pc <- K$plume_chemistry_2025
if (!is.null(pc)) {
  check("2025 plume chemistry: >= 40 Hite and >= 5 refinery (Suncor) transport events (geometry only)", pc$n_hite_geom_transport >= 40 && pc$n_refinery_geom_transport >= 5,
        paste(pc$n_hite_geom_transport, pc$n_refinery_geom_transport))
  check("traffic screen changes 2025 Hite H2S by < 10%", abs(pc$hite_traffic/K$invert_2024_2025$hite_2025_transport - 1) < 0.1, sprintf("%.1f", pc$hite_traffic))
}
us <- K$unknown_source_2025
if (!is.null(us)) { d <- bearing(SOURCES$HitePoint, c(us$peak_lat_no_cm6_cm9, us$peak_lon_no_cm6_cm9))["dist"]
  check("unknown-source scan: best extra source within 1.5 km of Hite (same peak with and without CM6/CM9)", d < 1500 &&
        us$peak_lat_all == us$peak_lat_no_cm6_cm9 && us$peak_lon_all == us$peak_lon_no_cm6_cm9, sprintf("%.0f m", d)) }
# 6 reconciliation: keys against the tables they come from
E <- fread(file.path(RESULTS, "estimates.csv")); E[is.na(period), period := ""]; E[is.na(geometry), geometry := ""]
ev <- function(part_, target_, regime_, period_ = "", col = "site_median", geometry_ = NULL) { r <- E[part == part_ & target == target_ & regime == regime_ & period == period_]
  if (!is.null(geometry_)) r <- r[geometry == geometry_]; if (nrow(r)) as.numeric(r[[col]][1]) else NA_real_ }
rec <- function(name, key, tab, tol = 1e-5) { key <- if (is.null(key)) NA_real_ else as.numeric(key)
  check(paste("key = table:", name), length(key) == 1 && is.finite(key) && is.finite(tab) && abs(key - tab) <= tol*max(1, abs(tab)), sprintf("key %s, table %s", format(key), format(tab))) }
k <- K$invert_2024_2025
rec("invert_2024_2025.hite_2025_transport (estimates.csv B 2025)", k$hite_2025_transport, ev("B_cm8wind", "Hite", "transport", "2025"))
rec("invert_2024_2025.hite_2025_all", k$hite_2025_all, ev("B_cm8wind", "Hite", "all", "2025"))
rec("invert_2024_2025.refinery_2025_transport", k$refinery_2025_transport, ev("B_cm8wind", "Refinery", "transport", "2025"))
rec("invert_2024_2025.suncor_2025_transport", k$suncor_2025_transport, ev("B_cm8wind", "Suncor", "transport", "2025"))
rec("invert_2024_2025.asphalt_2025_transport", k$asphalt_2025_transport, ev("B_cm8wind", "Asphalt", "transport", "2025"))
rec("invert_2024_2025.hite_2024_transport", k$hite_2024_transport, ev("B_cm8wind", "Hite", "transport", "2024"))
rec("invert_2024_2025.hite_q4_cm8wind_transport", k$hite_q4_cm8wind_transport, ev("B_cm8wind", "Hite", "transport", "Q4_2025"))
rec("invert_2024_2025.hite_2025_transport_uniformgain", k$hite_2025_transport_uniformgain, ev("B_cm8wind", "Hite", "transport", "2025", "median_uniformgain"))
rec("invert_2024_2025.hite_2025_transport_t101_sites", k$hite_2025_transport_t101_sites, ev("B_cm8wind", "Hite", "transport", "2025", "median_t101_sites"))
k <- K$invert_q4_2025
rec("invert_q4_2025.hite_split_transport (estimates.csv A)", k$hite_split_transport, ev("A_Q4_2025_birchwind", "Hite", "transport", geometry_ = "split"))
rec("invert_q4_2025.hite_split_all", k$hite_split_all, ev("A_Q4_2025_birchwind", "Hite", "all", geometry_ = "split"))
rec("invert_q4_2025.hite_split_transport_uniformgain", k$hite_split_transport_uniformgain, ev("A_Q4_2025_birchwind", "Hite", "transport_uniformgain0.7", geometry_ = "split"))
rec("invert_q4_2025.refinery_transport", k$refinery_transport, ev("A_Q4_2025_birchwind", "Refinery", "transport"))
for (tg in c("hite", "refinery")) for (b in c("lo", "hi")) { tab <- ev("B_cm8wind", if (tg == "hite") "Hite" else "Refinery", "transport", "2025", paste0("ci_", b))
  rec(sprintf("event_exclusion.%s_%s_primary = 2025 transport interval (estimates.csv)", tg, b), K$event_exclusion[[sprintf("%s_%s_primary", tg, b)]], tab)
  rec(sprintf("t101_aggregation.%s_%s_5min = 2025 transport interval (estimates.csv)", tg, b), K$t101_aggregation[[sprintf("%s_%s_5min", tg, b)]], tab) }
if (NATIVE && "C_native5min" %in% E$part) { rec("invert_native5.hite_2025_transport", K$invert_native5$hite_2025_transport, ev("C_native5min", "Hite", "transport", "2025"))
  rec("invert_native5.refinery_2025_transport", K$invert_native5$refinery_2025_transport, ev("C_native5min", "Refinery", "transport", "2025"))
} else cat("SKIP native rows of estimates.csv (", if (!NATIVE) "native file absent" else "no C_native5min rows", ")\n", sep = "")
f <- file.path(RESULTS, "placebo", "placebo_summary.csv"); if (file.exists(f)) { PS <- fread(f)
  rec("placebo_summary 'Hite estimate' = estimates.csv (1 decimal)", as.numeric(PS[quantity %like% "^Hite estimate"]$value), round(ev("B_cm8wind", "Hite", "transport", "2025"), 1), 1e-9)
  ci <- as.numeric(strsplit(PS[quantity == "Hite 95% day-bootstrap"]$value, "-")[[1]])
  rec("placebo_summary Hite interval = estimates.csv (1 decimal)", ci[1] + 1000*ci[2], round(ev("B_cm8wind", "Hite", "transport", "2025", "ci_lo"), 1) + 1000*round(ev("B_cm8wind", "Hite", "transport", "2025", "ci_hi"), 1), 1e-9) }
f <- file.path(RESULTS, "transport_plausibility", "transport_harmonised_estimates.csv"); if (file.exists(f)) { TH <- fread(f)
  rec("transport_plausibility.harm_base = transport_harmonised_estimates.csv", K$transport_plausibility$harm_base, TH[transport == "base"]$Q, 5e-3)
  rec("transport_plausibility.harm_aermod = transport_harmonised_estimates.csv", K$transport_plausibility$harm_aermod, TH[transport == "AERMOD"]$Q, 5e-3)
  rec("aermod_osse_harmonised.real_aermod = transport_harmonised_estimates.csv (same estimator)", K$aermod_osse_harmonised$real_aermod, TH[transport == "AERMOD"]$Q, 5e-3) }
f <- file.path(RESULTS, "osse", "aermod_osse_harmonised_calibration.csv"); if (file.exists(f)) { OC <- fread(f)
  rec("aermod_osse_harmonised.ag_implied_hourly_step87 = calibration csv", K$aermod_osse_harmonised$ag_implied_hourly_step87, OC[id == "AG"]$Q_true_implied, 5e-4)
  rec("aermod_osse_harmonised.aa_implied = calibration csv", K$aermod_osse_harmonised$aa_implied, OC[id == "AA"]$Q_true_implied, 5e-4) }
f <- file.path(RESULTS, "community_burden", "attributable_exposure_network.csv"); if (file.exists(f)) { AN <- fread(f)[summary %like% "pooled" & window == "all hours"]
  rec("attributable_exposure.pooled_hite_pct_of_conc = network csv", K$attributable_exposure$pooled_hite_pct_of_conc, AN$hite_pct_of_conc, 5e-4)
  rec("attributable_exposure.pooled_pct_conc_in_transport = network csv", K$attributable_exposure$pooled_pct_conc_in_transport, AN$pct_conc_in_eligible_transport, 5e-4) }
RECON <- c("invert_2024_2025", "invert_q4_2025", "event_exclusion", "t101_aggregation", "transport_plausibility", "aermod_osse_harmonised", "attributable_exposure", if (NATIVE) "invert_native5")
# 7 staleness, from results/key_provenance.json
PV <- if (file.exists(PROVFILE)) jsonlite::read_json(PROVFILE) else list(); CUR <- input_hashes(); RUN <- Sys.getenv("RUN_ID")
HEAD_SEC <- union(names(EXP), RECON); nprov <- character(); stale <- character()
for (sec in names(K)) { e <- PV[[sec]]
  if (is.null(e)) { nprov <- c(nprov, sec); next }
  why <- character()
  for (sc in names(e)) { h <- e[[sc]]$inputs; com <- intersect(names(h), names(CUR)); bad <- com[unlist(h[com]) != unlist(CUR[com])]
    if (length(bad)) why <- c(why, sprintf("%s: inputs changed since (%s)", sc, paste(bad, collapse = ", "))) }
  if (nzchar(RUN) && !any(sapply(e, function(x) identical(x$run_id, RUN)))) why <- c(why, sprintf("not written in run %s", RUN))
  if (length(why)) { stale <- c(stale, sec)
    if (sec %in% HEAD_SEC) check(paste("headline section not stale:", sec), FALSE, paste(why, collapse = "; ")) else cat("STALE ", sec, "  [", paste(why, collapse = "; "), "]\n", sep = "") }
  else if (sec %in% HEAD_SEC) check(paste("headline section not stale:", sec), TRUE, paste(unique(sapply(e, function(x) x$run_id)), collapse = ", ")) }
if (length(nprov)) cat(sprintf("NO PROVENANCE %d section(s), written before key_provenance.json existed: %s\n", length(nprov), paste(nprov, collapse = ", ")))
cat(sprintf("staleness: %d section(s) stale, %d with provenance, %d without%s\n", length(stale), length(PV), length(nprov), if (nzchar(RUN)) paste0("; run ", RUN) else "; no RUN_ID (ad hoc run: run-membership not checked)"))
# 5 regression against expected values
for (sec in names(EXP)) for (k in names(EXP[[sec]])) {
  e <- EXP[[sec]][[k]]; got <- K[[sec]][[k]]
  if ((sec == "invert_native5" || grepl("native", k)) && !NATIVE) { cat("SKIP expected", sec, k, "(native 5-min file absent)\n"); next }
  check(sprintf("expected %s.%s = %s +/- %.0f%%", sec, k, format(e[[1]]), 100*e[[2]]), !is.null(got) && abs(got - e[[1]]) <= e[[2]]*abs(e[[1]]) + 1e-9, paste("got", format(got)))
}
cat(sprintf("\n%d failure(s)\n", length(fails))); quit(status = if (length(fails)) 1 else 0)
