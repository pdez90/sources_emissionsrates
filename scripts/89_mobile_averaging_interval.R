# Step 89: does temporal averaging of the CDPHE daytime mobile H2S record remove the peak-selection bias of the mobile
# inversions? (extends steps 55 and 82; ANALYSIS ONLY, the air-toxics repository is read, never written).
# For each of the four retained Hite encounters' van days (step 82) and averaging intervals of 1 s (native), 5, 10, 30
# and 60 s: block means (aligned to the clock) of H2S, position, HRRR wind and met within each van day are formed BEFORE
# the baseline and plume selection. The baseline window is kept at the same length in time (600 s half-width, >= 30 s of
# data); the plume-selection rules (>= 3 points, rise/fall tests on >= 5 points, 10-180 s duration, wind SD <= 15 deg,
# PG class B-D) are applied unchanged to the averaged rows, as the air-toxics chain would be if run on averaged data.
#   (a) peak-selected encounter flux: P08 inversion of the excess in the averaged block containing the original 1-s peak
#   (b) zeros-retained ratio: sum of excess / sum of modelled footprint over every P06 axis row of the day (repo kernel)
#   (c) peak-chain estimate: the P06-P08 chain on the averaged day (mean Q of kept plumes; "none" if no plume is kept)
#   (d) placebo: the van's own route and wind with no Hite source (Q_T = 0) and with Q_T = 25 t/yr (background from another
#       day of the same asset, as step 82; AR(1) wind error), averaged the same way: share of draws in which the chain
#       keeps a plume (a positive flux from no source) and the chain / zeros-retained ratios to Q_T.
# Reported per interval: estimates (t/yr) with the 5-95% range over draws, peak/zeros inflation, rows kept, and the share
# of the 1-s log-inflation of the chain removed by averaging alone versus by switching to the zeros-retained estimator.
# Methane: the van CH4 record (mobile_methane.RData, df_ch4) is native 1 Hz; its resolution is reported, not inverted.
# Env: AV_NSIM (100), AV_CORES (6). Outputs: results/89_mobile_averaging_interval.csv, results/mobile_audit/averaging_*.csv,
# results/paper_figs/figS_mobile_averaging_interval.png.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R")); source(TOX_P00)
OUT <- file.path(RESULTS, "mobile_audit"); FIG <- file.path(RESULTS, "paper_figs")
NSIM <- as.integer(envpath("AV_NSIM", "100")); CORES <- as.integer(envpath("AV_CORES", "6")); T0 <- Sys.time(); KS <- c(1, 5, 10, 30, 60); QTS <- c(0, 25)
TOXOUT <- envpath("TOX_OUTPUTS", path.expand("~/Downloads/Suncor"))
RP <- fread(file.path(TOXOUT, "WWTP_H2S_retained_plumes.csv")); INV <- fread(file.path(TOXOUT, "FinalFig", "WWTP_H2S_inversion_all_scenarios_METRIC_TPY.csv"))
ORIG <- merge(RP[, .(plume_id, Asset, time_at_peak = format(as.POSIXct(sub("Z$", "", sub("T", " ", as.character(time_at_peak))), tz = "UTC"), "%Y-%m-%d %H:%M:%S"))],
              INV[sens_group == "baseline", .(plume_id, Q_orig = tpy_metric)], by = "plume_id")
e <- new.env(); load(file.path(dirname(RAW_MOBILE), "mobile_hrrr.RData"), e); D <- as.data.table(e$res); rm(e); gc()
D <- D[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S_raw = as.numeric(H2S_raw), u10 = as.numeric(u10), v10 = as.numeric(v10),
           windspd = as.numeric(windspd), winddir = as.numeric(winddir), hpbl = as.numeric(hpbl), tcdc = as.numeric(tcdc), Temperature_F = as.numeric(Temperature_F), Pressure_mb = as.numeric(Pressure_mb))]
setorder(D, AssetSiteDay, date); D[, tstr := format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC")]
ORIG[, day := sapply(seq_len(.N), function(i) { k <- D[Asset == ORIG$Asset[i] & tstr == ORIG$time_at_peak[i]]; if (nrow(k)) k$AssetSiteDay[1] else NA_character_ })]
ORIG <- ORIG[!is.na(day)]; print(ORIG)

# derived columns (after averaging)
derive <- function(X) { X[, grp := AssetSiteDay]
  X[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]))]
  X[, Stab := determine_stability_class_daytime(windspd, pmin(pmax(tcdc, 0), 100))]
  X[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := mst_hour(t, 0)]; X }
# block means within a van day; H2S rounding as recorded is kept at 1 s only
avg_k <- function(X, k, col = "obs") { if (k == 1) return(copy(X))
  X <- copy(X)[, blk := floor(as.numeric(date)/k)][, `:=`(wds = sin(winddir*pi/180), wdc = cos(winddir*pi/180))]
  num <- c(col, "Latitude", "Longitude", "u10", "v10", "windspd", "hpbl", "tcdc", "Temperature_F", "Pressure_mb", "wds", "wdc")
  A <- X[, c(lapply(.SD, function(v) mean(v, na.rm = TRUE)), list(n_s = .N)), by = .(Asset, AssetSiteDay, blk), .SDcols = num]
  A[, date := as.POSIXct(blk*k + k/2, origin = "1970-01-01", tz = "UTC")][, blk := NULL]
  for (j in num) set(A, which(is.nan(A[[j]])), j, NA_real_); A[, winddir := (atan2(wds, wdc)*180/pi) %% 360][, c("wds", "wdc") := NULL]; A }
base_k <- function(X, k, col = "obs") { h <- max(1, round(600/k)); mn <- max(3, round(30/k))
  X[, c("base", "sdv") := { r <- roll_base(get(col), h = h, min_n = mn); list(r$b, r$sd) }, by = grp]
  X[, plume := is.finite(get(col)) & is.finite(base) & is.finite(sdv) & get(col) >= base + 3*sdv]; X }
p08_f <- function(C) { th <- pmin(abs(((C$winddir - C$wfd + 180) %% 360) - 180), 89.9); d <- C$dist_wwtp*1000
  y <- d*sin(th*pi/180); x <- pmax(d/1000*cos(th*pi/180), 0.05); g <- sig_pg(C$Stab, x)
  u <- pmax(C$windspd, 0.5); L <- pmax(C$hpbl, 50, 12.2 + 10); den <- exp(-0.5*y^2/g$sy^2)*vert(1.5, 12.2, g$sz, L)
  molm3 <- (C$Pressure_mb*100)/(8.314462618*((C$Temperature_F - 32)*5/9 + 273.15)); molm3[!is.finite(molm3) | molm3 <= 0] <- (830*100)/(8.314462618*298.15)
  f <- (1/1000*u*2*pi*g$sy*g$sz)/den*molm3*1e-6*MW_H2S/1000*SEC_YR/1000; f[!(is.finite(f) & den > 1e-20)] <- NA; f }
estimate <- function(X1, k, tpeak = NULL) { X <- derive(avg_k(X1, k)); X <- base_k(X, k); X[, fp_model := fp_points(Latitude, Longitude, u10, v10, hr)]
  ax <- with(X, dist_wwtp > 0.5 & dist_wwtp <= 5 & abs(((winddir - wfd + 180) %% 360) - 180) <= 10 & Stab %in% c("B", "C", "D") & is.finite(obs) & is.finite(base) & is.finite(fp_model))
  ex <- X$obs - X$base; zr <- sum(ex[ax])/sum(X$fp_model[ax])*TPY_PER_GS
  pk <- tryCatch(peak_pipeline(X, "obs"), error = function(e) list(n_kept = 0L, Q = numeric()))
  qa <- NA_real_; if (!is.null(tpeak)) { i <- which.min(abs(as.numeric(X$date) - as.numeric(as.POSIXct(tpeak, tz = "UTC")))); f <- p08_f(X[i]); qa <- ex[i]*f }
  list(zr = zr, n_axis = sum(ax), chain = if (pk$n_kept) mean(pk$Q) else NA_real_, n_kept = pk$n_kept, peak_enc = qa, n_rows = nrow(X)) }
hrs_ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }

REAL <- list(); SIM <- list()
for (i in seq_len(nrow(ORIG))) { o <- ORIG[i]; X1 <- D[AssetSiteDay == o$day][, obs := H2S_raw]
  REAL[[i]] <- rbindlist(lapply(KS, function(k) { r <- estimate(X1, k, o$time_at_peak); data.table(plume_id = o$plume_id, Q_orig = o$Q_orig, interval_s = k,
    peak_encounter = r$peak_enc, zeros_retained = r$zr, chain = r$chain, n_kept = r$n_kept, n_axis = r$n_axis, n_rows = r$n_rows) }))
  print(REAL[[i]])
  pool <- D[Asset == o$Asset & AssetSiteDay != o$day, .(grp = AssetSiteDay, H2S_raw)]; pg <- split(pool$H2S_raw, pool$grp); pg <- pg[lengths(pg) > 600]
  Xd <- derive(copy(X1))
  SIM[[i]] <- rbindlist(parallel::mclapply(seq_len(NSIM), function(r) { set.seed(8900 + 1000*i + r); m <- nrow(Xd)
    car <- pg[[sample(length(pg), 1)]]; lag <- sample(length(car), 1); car <- car[((seq_len(m) - 1 + lag) %% length(car)) + 1]; car[!is.finite(car)] <- round(median(car, na.rm = TRUE))
    W <- rotate_wind(Xd$u10, Xd$v10, hrs_ar1(m, 0.8^(1/3600), 15) + hrs_ar1(m, exp(-1/300), 10), exp(hrs_ar1(m, 0.8^(1/3600), 0.3))); fpt <- fp_points(Xd$Latitude, Xd$Longitude, W$U, W$V, Xd$hr)
    rbindlist(lapply(QTS, function(Q) { cc <- Q/TPY_PER_GS*fpt; cc[!is.finite(cc)] <- 0; S <- copy(X1)[, obs := round(car + cc)]; S[!is.finite(X1$H2S_raw), obs := NA]
      rbindlist(lapply(KS, function(k) { e <- tryCatch(estimate(S, k), error = function(e) NULL); if (is.null(e)) return(NULL)
        data.table(plume_id = o$plume_id, Q_true = Q, rep = r, interval_s = k, kept = e$n_kept > 0, chain = e$chain, zr = e$zr) })) })) }, mc.cores = CORES, mc.preschedule = TRUE))
  cat(sprintf("encounter %d done, %.1f min\n", o$plume_id, as.numeric(Sys.time() - T0, units = "mins"))) }
REAL <- rbindlist(REAL); SIM <- rbindlist(SIM)
REAL[, `:=`(infl_peak_over_zr = peak_encounter/zeros_retained, infl_chain_over_zr = chain/zeros_retained)]
q <- function(x, p) quantile(x, p, na.rm = TRUE, names = FALSE)
SS <- SIM[, .(p_keep = mean(kept), chain_med = median(chain, na.rm = TRUE), chain_p05 = q(chain, .05), chain_p95 = q(chain, .95),
              zr_med = median(zr, na.rm = TRUE), zr_p05 = q(zr, .05), zr_p95 = q(zr, .95)), by = .(plume_id, Q_true, interval_s)]
# pooled over encounters, per interval
TAB <- merge(REAL[, .(peak_encounter_mean = mean(peak_encounter, na.rm = TRUE), zeros_retained_mean = mean(zeros_retained, na.rm = TRUE),
                      chain_mean = mean(chain, na.rm = TRUE), n_days_with_plume = sum(n_kept > 0), plumes_kept = sum(n_kept), axis_rows = sum(n_axis), rows = sum(n_rows),
                      inflation_peak_over_zr = mean(peak_encounter, na.rm = TRUE)/mean(zeros_retained, na.rm = TRUE)), by = interval_s],
  SIM[, .(placebo_share_positive = mean(kept[Q_true == 0]), placebo_chain_med = median(chain[Q_true == 0], na.rm = TRUE),
          sim25_chain_ratio = median(chain[Q_true == 25], na.rm = TRUE)/25, sim25_chain_ratio_p05 = q(chain[Q_true == 25], .05)/25, sim25_chain_ratio_p95 = q(chain[Q_true == 25], .95)/25,
          sim25_zr_ratio = median(zr[Q_true == 25], na.rm = TRUE)/25, sim25_zr_ratio_p05 = q(zr[Q_true == 25], .05)/25, sim25_zr_ratio_p95 = q(zr[Q_true == 25], .95)/25,
          sim25_p_keep = mean(kept[Q_true == 25])), by = interval_s], by = "interval_s")
l1 <- log(TAB[interval_s == 1]$sim25_chain_ratio); TAB[, share_bias_removed_by_averaging := (l1 - log(sim25_chain_ratio))/l1]
TAB[, share_bias_removed_by_estimator_switch := (l1 - log(TAB[interval_s == 1]$sim25_zr_ratio))/l1]
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(TAB), file.path(RESULTS, "89_mobile_averaging_interval.csv")); fwrite(num(REAL), file.path(OUT, "averaging_real_by_encounter.csv")); fwrite(num(SS), file.path(OUT, "averaging_simulation.csv"))
print(num(REAL)); print(num(TAB))
# methane resolution
mres <- tryCatch({ e <- new.env(); load(file.path(dirname(RAW_MOBILE), "mobile_methane.RData"), e); M <- as.data.table(e$df_ch4); setorder(M, Asset, date)
  dt <- M[, .(d = diff(as.numeric(date))), by = Asset]$d; rr <- M[, .(r = mean(diff(ch4_ppm) == 0, na.rm = TRUE), rr = mean(diff(ch4_ppm_raw) == 0, na.rm = TRUE))]
  data.table(median_step_s = median(dt), share_1s = mean(dt == 1), share_repeat_ch4_ppm = rr$r, share_repeat_ch4_raw = rr$rr) }, error = function(e) NULL); print(mres)
if (!is.null(mres)) fwrite(num(mres), file.path(OUT, "averaging_methane_resolution.csv"))
# figure
png(file.path(FIG, "figS_mobile_averaging_interval.png"), width = 1900, height = 800, res = 200); par(mfrow = c(1, 2), mar = c(4, 4.5, 2, 1))
yl <- range(c(TAB$sim25_chain_ratio_p05, TAB$sim25_chain_ratio_p95, TAB$sim25_zr_ratio_p05, TAB$sim25_zr_ratio_p95, 0.1), na.rm = TRUE); yl[1] <- max(yl[1], 0.05)
plot(TAB$interval_s, TAB$sim25_chain_ratio, log = "xy", type = "b", pch = 16, col = "#c0392b", ylim = yl, xlab = "averaging interval (s)", ylab = "estimate / true (Q_T = 25 t/yr)", main = "Known-source simulation", cex.main = 0.9)
arrows(TAB$interval_s, TAB$sim25_chain_ratio_p05, TAB$interval_s, TAB$sim25_chain_ratio_p95, angle = 90, code = 3, length = 0.03, col = "#c0392b")
lines(TAB$interval_s*1.05, TAB$sim25_zr_ratio, type = "b", pch = 15, col = "#2c7fb8"); arrows(TAB$interval_s*1.05, TAB$sim25_zr_ratio_p05, TAB$interval_s*1.05, TAB$sim25_zr_ratio_p95, angle = 90, code = 3, length = 0.03, col = "#2c7fb8")
abline(h = 1, lty = 3); legend("topright", c("peak chain (kept plumes)", "zeros-retained"), col = c("#c0392b", "#2c7fb8"), pch = c(16, 15), lty = 1, cex = 0.7, bg = "white")
plot(TAB$interval_s, TAB$placebo_share_positive, log = "x", type = "b", pch = 16, ylim = c(0, 1), xlab = "averaging interval (s)", ylab = "share of no-source draws with a kept plume", main = "Placebo (no Hite source)", cex.main = 0.9)
dev.off()
record("mobile_averaging", intervals = paste(KS, collapse = ","), nsim = NSIM, chain_ratio_1s = TAB[interval_s == 1]$sim25_chain_ratio, chain_ratio_60s = TAB[interval_s == 60]$sim25_chain_ratio,
       zr_ratio_1s = TAB[interval_s == 1]$sim25_zr_ratio, placebo_1s = TAB[interval_s == 1]$placebo_share_positive, placebo_60s = TAB[interval_s == 60]$placebo_share_positive)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
