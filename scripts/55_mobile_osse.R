# Step 55: mobile-route OSSE (see results/mobile_osse/README_mobile_osse.md). Known Hite emission (25 t/yr, area split) on
# the real CDPHE van routes and times (1 Hz, 2023-02 to 2025-06) with HRRR wind, run through a faithful reimplementation
# of the Toxics-paper peak chain (R/mobile_osse.R) and a mean-plume ratio estimator. Env: MOSSE_NREP (30), MOSSE_CORES (6).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R")); source(TOX_P00)            # Toxics P00 helpers (read only): stability ladder
OUT <- file.path(RESULTS, "mobile_osse"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("MOSSE_NREP", "30")); CORES <- as.integer(envpath("MOSSE_CORES", "6")); T0 <- Sys.time()
e <- new.env(); load(file.path(dirname(RAW_MOBILE), "mobile_hrrr.RData"), e); D <- as.data.table(e$res); rm(e); gc()
D <- D[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S_raw = as.numeric(H2S_raw), baseline_H2S_raw, sd_H2S_raw, plume_H2S_raw,
           u10 = as.numeric(u10), v10 = as.numeric(v10), windspd = as.numeric(windspd), winddir = as.numeric(winddir), hpbl = as.numeric(hpbl),
           tcdc = as.numeric(tcdc), Temperature_F = as.numeric(Temperature_F), Pressure_mb = as.numeric(Pressure_mb))]
setorder(D, AssetSiteDay, date); D[, grp := AssetSiteDay]
D[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]))]
D[, Stab := determine_stability_class_daytime(windspd, pmin(pmax(tcdc, 0), 100))]
D[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := mst_hour(t, 0)]
D[, fp_model := fp_points(Latitude, Longitude, u10, v10, hr)]                    # estimator kernel, HRRR wind
avail <- is.finite(D$H2S_raw)

# ---- real-data check of the reimplementation --------------------------------------------------------------------
Rs <- copy(D)[, `:=`(base = baseline_H2S_raw, sdv = sd_H2S_raw, plume = plume_H2S_raw)]
r_stored <- peak_pipeline(Rs, "H2S_raw"); mp_real <- mean_plume(Rs, "H2S_raw")
Rr <- add_baseline(copy(D), "H2S_raw"); r_recomp <- peak_pipeline(Rr, "H2S_raw")
agree <- mean((Rr$plume == Rs$plume)[avail]); bdiff <- median(abs(Rr$base - Rs$base)[avail], na.rm = TRUE)
REAL <- data.table(check = c("stored baseline/flags", "recomputed baseline/flags"), n_flagged = c(r_stored$n_flagged, r_recomp$n_flagged),
                   n_kept = c(r_stored$n_kept, r_recomp$n_kept), Q_mean = c(mean(r_stored$Q), mean(r_recomp$Q)), Q_median = c(median(r_stored$Q), median(r_recomp$Q)),
                   flag_agreement = c(1, agree), median_abs_baseline_diff = c(0, bdiff),
                   mean_plume_ratio = c(mp_real["ratio"], NA), mean_plume_offaxis_corrected = c(mp_real["ratio_offaxis_corrected"], NA), n_axis = c(mp_real["n_axis"], NA))
fwrite(REAL, file.path(OUT, "mobile_real_data_check.csv")); print(REAL); print(r_stored$peaks)
rm(Rs, Rr); gc()

# ---- scenarios ------------------------------------------------------------------------------------------------------
SC <- list(list(name = "M0_perfect", carrier = FALSE, wind = FALSE, fil = FALSE, var = "none"),
           list(name = "M1_noise_quantised", carrier = TRUE, wind = FALSE, fil = FALSE, var = "none"),
           list(name = "M2_wind_meander", carrier = TRUE, wind = TRUE, fil = FALSE, var = "none"),
           list(name = "M3_filaments", carrier = TRUE, wind = TRUE, fil = TRUE, var = "none"),
           list(name = "M4_lognormal", carrier = TRUE, wind = TRUE, fil = TRUE, var = "lognorm"),
           list(name = "M5_onoff20", carrier = TRUE, wind = TRUE, fil = TRUE, var = "onoff"))
QT <- as.numeric(envpath("MOSSE_Q", "25"))
hrs <- seq(as.POSIXct(format(min(D$t), "%Y-%m-%d 00:00:00"), tz = TZ_MST), max(D$t) + 3600, by = 3600); hidx <- findInterval(as.numeric(D$t), as.numeric(hrs))
ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }
gidx <- split(seq_len(nrow(D)), D$grp)
one_rep <- function(r) {
  set.seed(5500 + r); n <- nrow(D)
  # random components
  z <- rnorm(length(hrs)); ln <- exp(z - 0.5); ln <- ln/mean(ln)
  on <- logical(length(hrs)); on[1] <- runif(1) < 0.2; u <- runif(length(hrs)); for (h in 2:length(hrs)) on[h] <- if (on[h - 1]) u[h] > 0.5 else u[h] < 0.125
  oo <- as.numeric(on); oo <- oo/mean(oo)
  dirE <- numeric(n); spdE <- numeric(n); fI <- numeric(n); fA <- numeric(n); carrier <- rep(NA_real_, n)
  for (ix in gidx) { m <- length(ix)
    dirE[ix] <- ar1(m, 0.8^(1/3600), 15) + ar1(m, exp(-1/300), 10); spdE[ix] <- ar1(m, 0.8^(1/3600), 0.3)
    fI[ix] <- ar1(m, exp(-1/10), 1); fA[ix] <- ar1(m, exp(-1/5), 1)
    x <- D$H2S_raw[ix]; lag <- if (m > 7200) sample(1800:(m - 1800), 1) else max(1, m %/% 2); y <- x[((seq_len(m) - 1 + lag) %% m) + 1]
    y[!is.finite(y)] <- round(median(x, na.rm = TRUE)); carrier[ix] <- y }
  gam <- 0.6; F <- as.numeric(fI > qnorm(1 - gam))/gam*exp(0.6*fA - 0.18)
  W <- rotate_wind(D$u10, D$v10, dirE, exp(spdE)); fp_true <- fp_points(D$Latitude, D$Longitude, W$U, W$V, D$hr)
  fstats <- c(F_p99 = quantile(F, 0.99, names = FALSE), F_max10min_over_mean = mean(sapply(split(F, ceiling(seq_along(F)/600)), max)))
  rows <- list()
  for (sc in SC) { if (sc$name == "M0_perfect" && r > 1) next              # deterministic: replicate 1 only
    fp <- if (sc$wind) fp_true else D$fp_model; ef <- switch(sc$var, none = 1, lognorm = ln[hidx], onoff = oo[hidx])
    conc <- QT*ef/TPY_PER_GS*fp*(if (sc$fil) F else 1); conc[!is.finite(conc)] <- 0
    obs <- if (sc$carrier) round(carrier + conc) else conc; obs[!avail] <- NA
    S <- D[, .(grp, Asset, date, dist_wwtp, wfd, winddir, windspd, hpbl, Stab, Temperature_F, Pressure_mb, fp_model)][, obs := obs]
    S <- add_baseline(S, "obs"); pk <- peak_pipeline(S, "obs"); mp <- mean_plume(S, "obs")
    rows[[length(rows) + 1]] <- data.table(scenario = sc$name, replicate = r, Q_true = QT, n_flagged = pk$n_flagged, n_kept = pk$n_kept,
      peak_mean = if (length(pk$Q)) mean(pk$Q) else NA_real_, peak_median = if (length(pk$Q)) median(pk$Q) else NA_real_, peak_max = if (length(pk$Q)) max(pk$Q) else NA_real_,
      meanplume = mp[["ratio"]], meanplume_offaxis = mp[["ratio_offaxis_corrected"]], n_axis = mp[["n_axis"]], F_p99 = fstats[1], F_max10 = fstats[2])
  }
  rbindlist(rows)
}
if (Sys.getenv("MOSSE_SUMMARY_ONLY") == "1") R <- fread(file.path(OUT, "mobile_osse_recovery.csv")) else {
R <- rbindlist(parallel::mclapply(seq_len(NREP), function(r) tryCatch(one_rep(r), error = function(e) data.table(scenario = "ERROR", replicate = r, err = conditionMessage(e))), mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
if ("err" %in% names(R)) print(R[!is.na(err)]); R <- R[scenario != "ERROR"]
fwrite(R, file.path(OUT, "mobile_osse_recovery.csv")) }
R[, n_kept := as.numeric(n_kept)]
S <- R[, .(n = .N, kept_median = median(n_kept), kept_p05 = quantile(n_kept, .05), kept_p95 = quantile(n_kept, .95), kept_mean = mean(n_kept), frac_reps_no_plume = mean(n_kept == 0),
           peak_ratio_median = median(peak_mean/Q_true, na.rm = TRUE), peak_ratio_p05 = quantile(peak_mean/Q_true, .05, na.rm = TRUE), peak_ratio_p95 = quantile(peak_mean/Q_true, .95, na.rm = TRUE),
           frac_reps_peak_ge_471 = mean(peak_mean >= 471, na.rm = TRUE), frac_reps_peak_ge_1036 = mean(peak_mean >= 1036, na.rm = TRUE),
           meanplume_ratio_median = median(meanplume/Q_true), meanplume_p05 = quantile(meanplume/Q_true, .05), meanplume_p95 = quantile(meanplume/Q_true, .95),
           meanplume_offaxis_ratio_median = median(meanplume_offaxis/Q_true), F_p99 = median(F_p99), F_max10 = median(F_max10)), by = scenario]
fwrite(S[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "mobile_osse_summary.csv")); print(S)
cat(sprintf("runtime %.1f min, %d replicates\n", as.numeric(Sys.time() - T0, units = "mins"), NREP))
