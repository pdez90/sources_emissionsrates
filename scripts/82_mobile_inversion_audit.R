# Step 82: audit of the encounter-specific Hite H2S fluxes of the earlier mobile air-toxics analysis (ANALYSIS ONLY).
# Inputs, read only: the four retained plumes and their P08 inversions written by the air-toxics pipeline
# (~/Downloads/Suncor/WWTP_H2S_retained_plumes.csv; FinalFig/WWTP_H2S_inversion_all_scenarios_METRIC_TPY.csv, baseline
# scenario and the usable-scenario range) and the van record with HRRR met (mobile_hrrr.RData, as step 55). Nothing in the
# air-toxics repository, its SI, response letter or app is touched; all outputs are written here.
# For each encounter's van day (asset x site-day):
#   reproduce   the step-55 chain (P06-P08) on the real day: does it keep the same plume and give the same Q?
#   real-day    zeros-retained estimates for that day from every P06 axis point (repo kernel A_repo; P08 kernel A_p08),
#               the mean-plume ratio (0.4-4 km, <= 20 deg, off-axis corrected), the P08 inversion of the 10-min centred mean
#               excess at the peak instead of the 1-s peak, and of the encounter-mean excess
#   simulation  the van's own route and HRRR wind that day; truth Q_T (5, 10, 25, 50, 100 t/yr; repo kernel; AR(1) wind error
#               15 deg + 10 deg meander; Q_T = 0 is the no-source null, speed SD 0.3 as step 55); background = the same asset's H2S record from another
#               day, circularly shifted, rounded to integer ppb with the signal (the "all" scenario of step 67); 200 draws
#               per Q_T. Reported: the share of draws in which the chain keeps a plume, the median and 5-95% of chain Q / Q_T
#               given a kept plume, the median kept-plume chain Q, and the share of draws giving a chain Q at least as large
#               as the original value. (An implied rate by inversion of the median is not defined when the kept-plume chain
#               Q does not rise with Q_T, which is what the runs show: the kept plumes are background excursions.)
# Env: AU_NSIM (200), AU_CORES (8). Outputs: results/mobile_audit/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R")); source(TOX_P00)
OUT <- file.path(RESULTS, "mobile_audit"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NSIM <- as.integer(envpath("AU_NSIM", "200")); CORES <- as.integer(envpath("AU_CORES", "8")); T0 <- Sys.time(); QTS <- c(0, 5, 10, 25, 50, 100)
TOXOUT <- envpath("TOX_OUTPUTS", path.expand("~/Downloads/Suncor"))
RP <- fread(file.path(TOXOUT, "WWTP_H2S_retained_plumes.csv")); INV <- fread(file.path(TOXOUT, "FinalFig", "WWTP_H2S_inversion_all_scenarios_METRIC_TPY.csv"))
ORIG <- merge(RP[, .(plume_id, Asset, time_at_peak = format(as.POSIXct(sub("Z$", "", sub("T", " ", as.character(time_at_peak))), tz = "UTC"), "%Y-%m-%d %H:%M:%S"), duration_s, n_pts, peak_dH2S, dist_at_peak_km, windspd_at_peak, stability_at_peak)],
              INV[sens_group == "baseline", .(plume_id, Q_orig = tpy_metric, y_over_sigy)], by = "plume_id")
ORIG <- merge(ORIG, INV[usable == TRUE, .(Q_usable_min = min(tpy_metric), Q_usable_max = max(tpy_metric)), by = plume_id], by = "plume_id"); print(ORIG)

e <- new.env(); load(file.path(dirname(RAW_MOBILE), "mobile_hrrr.RData"), e); D <- as.data.table(e$res); rm(e); gc()
D <- D[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S_raw = as.numeric(H2S_raw), u10 = as.numeric(u10), v10 = as.numeric(v10),
           windspd = as.numeric(windspd), winddir = as.numeric(winddir), hpbl = as.numeric(hpbl), tcdc = as.numeric(tcdc),
           Temperature_F = as.numeric(Temperature_F), Pressure_mb = as.numeric(Pressure_mb))]
setorder(D, AssetSiteDay, date); D[, grp := AssetSiteDay]
D[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]))]
D[, Stab := determine_stability_class_daytime(windspd, pmin(pmax(tcdc, 0), 100))]
D[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := mst_hour(t, 0)]
D[, tstr := format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC")]
p08_f <- function(C) { th <- pmin(abs(((C$winddir - C$wfd + 180) %% 360) - 180), 89.9); d <- C$dist_wwtp*1000
  y <- d*sin(th*pi/180); x <- pmax(d/1000*cos(th*pi/180), 0.05); g <- sig_pg(C$Stab, x)
  u <- pmax(C$windspd, 0.5); L <- pmax(C$hpbl, 50, 12.2 + 10); den <- exp(-0.5*y^2/g$sy^2)*vert(1.5, 12.2, g$sz, L)
  molm3 <- (C$Pressure_mb*100)/(8.314462618*((C$Temperature_F - 32)*5/9 + 273.15)); molm3[!is.finite(molm3) | molm3 <= 0] <- (830*100)/(8.314462618*298.15)
  f <- (1/1000*u*2*pi*g$sy*g$sz)/den*molm3*1e-6*MW_H2S/1000*SEC_YR/1000; f[!(is.finite(f) & den > 1e-20)] <- NA; f }
ORIG[, day := sapply(seq_len(.N), function(i) { k <- D[Asset == ORIG$Asset[i] & tstr == ORIG$time_at_peak[i]]; if (nrow(k)) k$AssetSiteDay[1] else NA_character_ })]
print(ORIG[, .(plume_id, time_at_peak, day)])

audit_day <- function(i) {
  o <- ORIG[i]; X <- D[AssetSiteDay == o$day]; X[, fp_model := fp_points(Latitude, Longitude, u10, v10, hr)]; X[, f08 := p08_f(X)]
  X[, obs := H2S_raw]; X <- add_baseline(X, "obs"); pk <- peak_pipeline(X, "obs")
  ax <- with(X, dist_wwtp > 0.5 & dist_wwtp <= 5 & abs(((winddir - wfd + 180) %% 360) - 180) <= 10 & Stab %in% c("B", "C", "D") & is.finite(f08) & is.finite(obs) & is.finite(base))
  ex <- X$obs - X$base; mp <- mean_plume(X, "obs")
  ex10 <- as.numeric(frollmean(fifelse(is.finite(ex), ex, NA_real_), 601, align = "center", na.rm = TRUE))
  ip <- which(X$tstr == o$time_at_peak)[1]; enc <- which(abs(as.numeric(X$t - X$t[ip])) <= o$duration_s & ax)
  real <- data.table(plume_id = o$plume_id, n_rows_day = nrow(X), n_axis = sum(ax), chain_n_kept = pk$n_kept, chain_Q_reproduced = if (pk$n_kept) paste(round(pk$Q), collapse = ";") else "none",
    zr_repo_kernel = sum(ex[ax])/sum(X$fp_model[ax])*TPY_PER_GS, zr_p08_kernel = sum(ex[ax])/sum(1/X$f08[ax]),
    mean_plume = mp[["ratio"]], mean_plume_offaxis = mp[["ratio_offaxis_corrected"]], mean_plume_n = mp[["n_axis"]],
    peak_excess = ex[ip], Q_peak_p08 = ex[ip]*X$f08[ip], ex10_at_peak = ex10[ip], Q_10min_p08 = ex10[ip]*X$f08[ip],
    encounter_mean_excess = if (length(enc)) mean(ex[enc]) else NA_real_, Q_encounter_mean = if (length(enc)) mean(ex[enc])*mean(X$f08[enc]) else NA_real_)
  # simulation on this day's route
  pool <- D[Asset == o$Asset & AssetSiteDay != o$day, .(grp, H2S_raw)]; pg <- split(pool$H2S_raw, pool$grp); pg <- pg[lengths(pg) > 600]
  sim <- rbindlist(parallel::mclapply(seq_len(NSIM), function(r) { set.seed(8200 + 1000*i + r); m <- nrow(X)
    car <- pg[[sample(length(pg), 1)]]; lag <- sample(length(car), 1); car <- car[((seq_len(m) - 1 + lag) %% length(car)) + 1]; car[!is.finite(car)] <- round(median(car, na.rm = TRUE))
    W <- rotate_wind(X$u10, X$v10, hrs_ar1(m, 0.8^(1/3600), 15) + hrs_ar1(m, exp(-1/300), 10), exp(hrs_ar1(m, 0.8^(1/3600), 0.3))); fpt <- fp_points(X$Latitude, X$Longitude, W$U, W$V, X$hr)
    rbindlist(lapply(QTS, function(Q) { cc <- Q/TPY_PER_GS*fpt; cc[!is.finite(cc)] <- 0; S <- copy(X)[, obs := round(car + cc)]; S[!is.finite(X$H2S_raw), obs := NA]
      S <- add_baseline(S, "obs"); p <- peak_pipeline(S, "obs"); data.table(Q_true = Q, rep = r, kept = p$n_kept > 0, Q_chain = if (p$n_kept) mean(p$Q) else NA_real_) })) }, mc.cores = CORES, mc.preschedule = TRUE))
  ss <- sim[, .(p_keep = mean(kept), p_ge_orig = mean(kept & Q_chain >= o$Q_orig), ratio_med = median(Q_chain/Q_true, na.rm = TRUE), ratio_p05 = quantile(Q_chain/Q_true, .05, na.rm = TRUE, names = FALSE),
                ratio_p95 = quantile(Q_chain/Q_true, .95, na.rm = TRUE, names = FALSE), Qchain_med = median(Q_chain, na.rm = TRUE)), by = Q_true][, plume_id := o$plume_id]
  # null: no Hite source at all
  list(real = real, sim = ss) }
hrs_ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }
RES <- lapply(seq_len(nrow(ORIG)), function(i) if (is.na(ORIG$day[i])) NULL else audit_day(i))
REAL <- merge(ORIG, rbindlist(lapply(RES, `[[`, "real")), by = "plume_id"); SIM <- rbindlist(lapply(RES, `[[`, "sim"))
imp <- SIM[, .(p_keep_null = p_keep[Q_true == 0], Qchain_null = Qchain_med[Q_true == 0], Qchain_at_100 = Qchain_med[Q_true == 100],
  p_ge_orig_null = p_ge_orig[Q_true == 0], p_ge_orig_at_25 = p_ge_orig[Q_true == 25], inflation_at_25 = ratio_med[Q_true == 25], p_keep_at_25 = p_keep[Q_true == 25], inflation_range_all_Q = sprintf("%.1f-%.1f", min(ratio_med, na.rm = TRUE), max(ratio_med, na.rm = TRUE))), by = plume_id]
REAL <- merge(REAL, imp, by = "plume_id", all.x = TRUE)
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(REAL), file.path(OUT, "mobile_audit_encounters.csv")); fwrite(num(SIM), file.path(OUT, "mobile_audit_simulation.csv")); print(num(REAL)); print(num(SIM))
SUMM <- data.table(quantity = c("original facility mean (four encounters, baseline P08)", "original range of the four", "mean of the per-day zeros-retained (repo kernel)",
                                "mean of the per-day mean-plume (off-axis corrected)", "mean of the 10-min-mean P08 inversions", "share of no-source draws whose kept plume gives Q >= original (mean over encounters)"),
                   value = c(mean(REAL$Q_orig), sprintf("%.0f-%.0f", min(REAL$Q_orig), max(REAL$Q_orig)), mean(REAL$zr_repo_kernel), mean(REAL$mean_plume_offaxis), mean(REAL$Q_10min_p08), mean(REAL$p_ge_orig_null, na.rm = TRUE)))
fwrite(SUMM, file.path(OUT, "mobile_audit_summary.csv")); print(SUMM)
record("mobile_audit", n_encounters = nrow(REAL), orig_mean = mean(REAL$Q_orig), zr_mean = mean(REAL$zr_repo_kernel), q10min_mean = mean(REAL$Q_10min_p08),
       p_keep_null_mean = mean(REAL$p_keep_null, na.rm = TRUE), inflation_at_25_median = median(REAL$inflation_at_25, na.rm = TRUE), nsim = NSIM)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
