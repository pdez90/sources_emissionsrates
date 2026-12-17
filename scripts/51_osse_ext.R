# Step 51: OSSE extension (see results/osse/README_osse.md, "Extension"). Adds to step 50:
#  (1) zeros noise: native 5-min values shifted per site so the share of exact zeros equals the real 2025 share;
#  (2) a truth from a different dispersion setup (enlarged Hite area, sigma_y x1.5, sigma_z x1.25, no night E-F class);
#  (3) 30-deg wind error at Q = 5 and 50 t/yr, so the 30-deg calibration can be refitted;
#  (4) a wind error measured from CM8-scaled vs Birch wind in Q4 2025 (written to osse_wind_error_cm8_vs_birch.csv);
#  S8 decomposed at Q = 20 (area only, sigma only, night stability only); and combined "realistic" cases. Same seeds as step 50 (common random numbers by replicate). Env: OSSE_NREP, OSSE_CORES.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "osse"); NREP <- as.integer(envpath("OSSE_NREP", "30")); CORES <- as.integer(envpath("OSSE_CORES", "10"))
T0 <- Sys.time()

# ---- (4) wind-direction error: CM8 x 1/0.37 (trailing hour) vs Birch (trailing hour), Q4 2025 ----------------------
P <- load_panel(); b5 <- birch_five_min()
tq <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
Cw <- regional_wind(P, tq); j <- match(as.numeric(tq), as.numeric(b5$t)); bu <- roll_mean(b5$u[j], 12, 6); bv <- roll_mean(b5$v[j], 12, 6)
dd <- angdiff(wind_from(Cw$U, Cw$V), wind_from(bu, bv)); sc8 <- sqrt(Cw$U^2 + Cw$V^2); sbi <- sqrt(bu^2 + bv^2)
WE <- rbindlist(lapply(c(0.8, 1.5, 3), function(th) { ok <- is.finite(dd) & sc8 >= th & sbi >= th; x <- dd[ok]
  xm <- ifelse(is.finite(dd) & sc8 >= th & sbi >= th, dd - median(x), NA)
  data.table(min_ws = th, n = sum(ok), bias_deg = median(x), sd_deg = sd(x), robust_sd_deg = robust_sigma(x),
             acf_1h = cor(xm[-(1:12)], xm[1:(length(xm) - 12)], use = "complete.obs"),
             log_speed_ratio_sd = sd(log(sc8[ok]/sbi[ok])), log_speed_ratio_median = median(log(sc8[ok]/sbi[ok]))) }))
fwrite(WE[, lapply(.SD, function(x) round(x, 3))], file.path(OUT, "osse_wind_error_cm8_vs_birch.csv")); print(WE)

# ---- scenarios (all build on S5_bg_lognormal: noise, gain, flooring, hourly mean, lognormal hourly emissions, background)
base <- list(noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE)
mk <- function(name, Q, ...) modifyList(c(list(name = name), base, list(Q = Q)), list(...))
EXT <- list()
for (Q in c(5, 50)) EXT[[length(EXT) + 1]] <- mk(sprintf("S5_w30_Q%d", Q), Q, dsd = 30)
for (Q in c(5, 20, 50)) EXT[[length(EXT) + 1]] <- mk(sprintf("S7_zeros_Q%d", Q), Q, zeros = TRUE)
for (Q in c(5, 20, 50)) EXT[[length(EXT) + 1]] <- mk(sprintf("S8_kernel_Q%d", Q), Q, kernel = "alt")
for (Q in c(5, 20, 50)) EXT[[length(EXT) + 1]] <- mk(sprintf("S9_realistic_Q%d", Q), Q, zeros = TRUE, kernel = "alt", wind = "cm8birch", dsd = 16, bias = 5)
for (k in c("area", "sigma", "stab")) EXT[[length(EXT) + 1]] <- mk(sprintf("S8_%s_only_Q20", k), 20, kernel = k)
EXT[[length(EXT) + 1]] <- mk("S9_realistic_onoff_Q20", 20, zeros = TRUE, kernel = "alt", wind = "cm8birch", dsd = 16, bias = 5, var = "onoff")

fr <- osse_frames()
run1 <- function(r) tryCatch(osse_replicate(fr, r, scen = EXT), error = function(e) data.table(scenario = "ERROR", replicate = r, estimator = conditionMessage(e), Q_est = NA_real_, Q_true = NA_real_, sec = NA_real_))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE))
if (any(R$scenario == "ERROR")) print(R[scenario == "ERROR"]); R <- R[scenario != "ERROR"]
runtime <- as.numeric(Sys.time() - T0, units = "mins")
cnt <- R[estimator %in% c("n_hite_events", "n_events")]; R <- R[!estimator %in% c("n_hite_events", "n_events")][, ratio := Q_est/Q_true]
fwrite(R[, .(scenario, estimator, replicate, Q_est = round(Q_est, 3), Q_true, ratio = round(ratio, 4))], file.path(OUT, "osse_ext_recovery.csv"))
fwrite(dcast(cnt, scenario + replicate ~ estimator, value.var = "Q_est"), file.path(OUT, "osse_ext_event_counts.csv"))
est_order <- c("ratio_transport_2025", "ratio_allhours_2025", "nnls_transport_2025", "ratio_transport_q4_birch", "plume_conditioned_q4", "peak_based_q4")
S <- R[, .(n = sum(is.finite(ratio)), median_ratio = round(median(ratio, na.rm = TRUE), 3), p05 = round(quantile(ratio, 0.05, na.rm = TRUE, names = FALSE), 3),
           p95 = round(quantile(ratio, 0.95, na.rm = TRUE, names = FALSE), 3), median_Q = round(median(Q_est, na.rm = TRUE), 2)), by = .(scenario, estimator, Q_true)]
S <- merge(S, cnt[estimator == "n_hite_events", .(median_hite_events = median(Q_est)), by = scenario], by = "scenario")
S[, `:=`(scenario = factor(scenario, sapply(EXT, `[[`, "name")), estimator = factor(estimator, est_order))]; setorder(S, scenario, estimator)
fwrite(S, file.path(OUT, "osse_ext_summary.csv"))

# ---- calibration refit: Q_est = a + b Q_true per replicate and family, inverted for the real estimates -----------------
R0 <- fread(file.path(OUT, "osse_recovery.csv")); RA <- rbind(R0, R[, .(scenario, estimator, replicate, Q_est, Q_true, ratio)], fill = TRUE)
fam <- list("S5 (15 deg, Gaussian noise, same kernel)" = c("S6_Q5", "S5_bg_lognormal", "S6_Q50"),
            "S5 30 deg" = c("S5_w30_Q5", "S5_bg_lognorm_w30", "S5_w30_Q50"),
            "S7 zeros noise" = sprintf("S7_zeros_Q%d", c(5, 20, 50)),
            "S8 different kernel" = sprintf("S8_kernel_Q%d", c(5, 20, 50)),
            "S9 realistic (zeros + kernel + CM8-Birch wind error)" = sprintf("S9_realistic_Q%d", c(5, 20, 50)))
real <- fread(file.path(OUT, "osse_real_data_check.csv")); rv <- setNames(real$Q_real, real$estimator)
CAL <- rbindlist(lapply(names(fam), function(f) {
  d <- RA[scenario %in% fam[[f]] & estimator %in% names(rv)]
  o <- d[, { cf <- coef(lm(Q_est ~ Q_true)); .(a = cf[1], b = cf[2], Qi = (rv[estimator] - cf[1])/cf[2]) }, by = .(estimator, replicate)]
  o[, .(family = f, intercept = round(median(a), 2), slope = round(median(b), 3), real_estimate = rv[estimator[1]],
        Q_true_implied = round(median(Qi), 1), p05 = round(quantile(Qi, 0.05, names = FALSE), 1), p95 = round(quantile(Qi, 0.95, names = FALSE), 1)), by = estimator]
}))
fwrite(CAL, file.path(OUT, "osse_calibration_all.csv")); print(CAL[estimator %in% c("ratio_transport_2025", "ratio_allhours_2025", "nnls_transport_2025", "ratio_transport_q4_birch")])
print(dcast(S, scenario ~ estimator, value.var = "median_ratio"))

# ---- figure -------------------------------------------------------------------------------------------------------
cols <- c("#1b6ca8", "#7fb3d5", "#2e8b57", "#8e44ad", "#d35400", "#c0392b"); sn <- sapply(EXT, `[[`, "name"); ns <- length(sn); ne <- length(est_order)
png(file.path(OUT, "osse_ext_recovery.png"), width = 2200, height = 1100, res = 200); par(mar = c(10, 5, 3, 1))
plot(NA, xlim = c(0.5, ns + 0.5), ylim = c(0.1, 20), log = "y", xaxt = "n", xlab = "", ylab = "Q_est / Q_true", main = sprintf("OSSE extension: zeros noise, different kernel, measured wind error (%d replicates)", NREP))
abline(h = 1, lwd = 2, col = "grey30"); abline(h = c(0.5, 2), lty = 3, col = "grey60"); abline(v = seq(1.5, ns - 0.5), col = "grey90"); axis(1, at = seq_len(ns), labels = sn, las = 2, cex.axis = 0.75)
for (i in seq_len(ns)) for (k in seq_len(ne)) { x <- i + (k - (ne + 1)/2)*0.13; d <- R[scenario == sn[i] & estimator == est_order[k] & is.finite(ratio) & ratio > 0]; if (!nrow(d)) next
  points(rep(x, nrow(d)), pmin(pmax(d$ratio, 0.1), 20), pch = 16, cex = 0.35, col = adjustcolor(cols[k], 0.35)); s <- S[scenario == sn[i] & estimator == est_order[k]]
  segments(x, max(s$p05, 0.1), x, min(s$p95, 20), col = cols[k], lwd = 2); points(x, s$median_ratio, pch = 21, bg = cols[k], cex = 1.1) }
legend("topleft", legend = est_order, col = cols, pt.bg = cols, pch = 21, lwd = 2, cex = 0.7, bg = "white", ncol = 2); dev.off()
cat(sprintf("runtime %.1f min\n", runtime)); writeLines(sprintf("runtime_min=%.2f\nreplicates=%d\ncores=%d", runtime, NREP, CORES), file.path(OUT, "osse_ext_runtime.txt"))
