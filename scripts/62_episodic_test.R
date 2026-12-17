# Step 62: is Hite's H2S emission episodic? Fixed-site intermittency test at CM8 (2025, native 5-min) and Birch
# (Q4 2025 - Q2 2026, 1-min), each also at hourly resolution, against OSSE nulls with a steady, lognormal (sigma 1),
# 20% on/off and 50% on/off Hite source (R/episodic.R). See results/episodic/README_episodic.md.
# Env: EP_NREP (main family, default 100), EP_NREP_SENS (sensitivity family, default 40), EP_CORES (default 12).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R")); source(file.path(REPO, "R", "episodic.R"))
OUT <- file.path(RESULTS, "episodic"); FIG <- file.path(RESULTS, "paper_figs"); for (d in c(OUT, FIG)) dir.create(d, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("EP_NREP", "100")); NSENS <- as.integer(envpath("EP_NREP_SENS", "40")); CORES <- as.integer(envpath("EP_CORES", "12"))
T0 <- Sys.time(); FR <- ep_frames()

# ---- real data: statistics, and the fixed thresholds reused for every synthetic record --------------------------------
REAL <- list()
for (s in names(FR)) { a <- ep_analyse(FR[[s]], FR[[s]]$obs); FR[[s]]$pthr_h <- a$pthr_h; FR[[s]]$thr_n <- a$thr_n; FR[[s]]$thr_h <- a$thr_h
  REAL[[s]] <- data.table(site = s, stat = c(names(a$stats), names(a$off)), real = unname(c(a$stats, a$off))) }
REAL <- rbindlist(REAL)

# ---- calibration: Hite Q for each site so that the steady null reproduces the real native-resolution zeros-retained ratio -------
QCAL <- rbindlist(lapply(names(FR), function(s) {
  pil <- rbindlist(parallel::mclapply(1:min(8, CORES), function(r) ep_replicate(FR[[s]], 900 + r, 20, "realistic", "steady"), mc.cores = CORES))
  sim <- median(pil[stat == "native_q_ratio"]$value); real <- REAL[site == s & stat == "native_q_ratio"]$real
  data.table(site = s, real_ratio = real, sim_ratio_at_Q20 = sim, Q_truth = 20*real/sim)
}))
print(QCAL); fwrite(QCAL[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "episodic_calibration.csv"))

# ---- null replicates ---------------------------------------------------------------------------------------------
jobs <- rbind(CJ(site = names(FR), family = "realistic", replicate = seq_len(NREP)), CJ(site = names(FR), family = "base", replicate = seq_len(NSENS)))
run1 <- function(i) { j <- jobs[i]; tryCatch(ep_replicate(FR[[j$site]], j$replicate, QCAL[site == j$site]$Q_truth, j$family),
                                          error = function(e) data.table(site = j$site, family = "ERROR", model = conditionMessage(e), replicate = j$replicate, stat = NA_character_, value = NA_real_)) }
R <- rbindlist(parallel::mclapply(seq_len(nrow(jobs)), run1, mc.cores = CORES, mc.preschedule = FALSE))
if (any(R$family == "ERROR")) print(unique(R[family == "ERROR", .(site, model)])); R <- R[family != "ERROR"]
fwrite(R[, .(site, family, model, replicate, stat, value = signif(value, 5))], file.path(OUT, "episodic_null_replicates.csv"))

# ---- comparison: real value against each null ----------------------------------------------------------------------
TEST <- c(outer(c("native_", "hourly_"), EP_STATS, paste0))
C <- merge(R[stat %in% TEST], REAL, by = c("site", "stat"))
CMP <- C[, .(real = real[1], null_median = median(value, na.rm = TRUE), null_p05 = quantile(value, 0.05, na.rm = TRUE, names = FALSE),
             null_p95 = quantile(value, 0.95, na.rm = TRUE, names = FALSE), pct = mean(value < real[1], na.rm = TRUE) + 0.5*mean(value == real[1], na.rm = TRUE),
             n = sum(is.finite(value))), by = .(site, family, model, stat)]
CMP[, p_two := pmin(1, 2*pmin(pct, 1 - pct) + 1/(n + 1))]
fwrite(CMP[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "episodic_stats_vs_null.csv"))

# combined distance: sum over statistics of squared robust z (null median, null MAD), real vs each replicate of that null
VER <- rbindlist(lapply(split(C, by = c("site", "family", "model")), function(d) {
  W <- dcast(d, replicate ~ stat, value.var = "value"); st <- intersect(TEST, names(W)); rv <- setNames(d[, .(real = real[1]), by = stat]$real, d[, .(real = real[1]), by = stat]$stat)[st]
  st <- st[is.finite(rv) & sapply(st, function(k) sum(is.finite(W[[k]])) >= 0.8*nrow(W))]
  M <- as.matrix(W[, st, with = FALSE]); med <- apply(M, 2, median, na.rm = TRUE); sc <- apply(M, 2, sd, na.rm = TRUE)
  keep <- is.finite(sc) & sc > 1e-6; st <- st[keep]; M <- M[, keep, drop = FALSE]; med <- med[keep]; sc <- sc[keep]
  z <- function(v) sum(((v - med)/sc)^2, na.rm = TRUE); d_real <- z(rv[st]); d_rep <- apply(M, 1, z)
  data.table(site = d$site[1], family = d$family[1], model = d$model[1], n_stats = length(st), D2_real = d_real, D2_null_median = median(d_rep),
             p_value = (sum(d_rep >= d_real) + 1)/(length(d_rep) + 1), n_stats_outside_5_95 = sum(rv[st] < apply(M, 2, quantile, 0.05, na.rm = TRUE) | rv[st] > apply(M, 2, quantile, 0.95, na.rm = TRUE)))
}))
setorder(VER, family, site, D2_real); fwrite(VER[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "episodic_verdict.csv")); print(VER)

# ---- 'off' periods by time of day and weekday: real vs steady null ---------------------------------------------------
OFFK <- c(sprintf("off_h%02d", 3*(0:7)), "off_dir_m", "off_dir_m10_0", "off_dir_0_10", "off_dir_p", "off_weekday", "off_weekend")
O <- merge(R[stat %in% OFFK & model == "steady"], REAL, by = c("site", "stat"))
OFF <- O[, .(real = real[1], null_median = median(value, na.rm = TRUE), null_p05 = quantile(value, 0.05, na.rm = TRUE, names = FALSE),
             null_p95 = quantile(value, 0.95, na.rm = TRUE, names = FALSE)), by = .(site, family, stat)]
# clustering statistic: spread of the off share across the eight 3-h bins (sd) and weekend - weekday difference, vs steady null
clus <- function(v, k) { names(v) <- k; c(sd_hour_bins = sd(v[grep("^off_h", k)], na.rm = TRUE), sd_dir_bins = sd(v[grep("^off_dir", k)], na.rm = TRUE),
  wkend_minus_wkday = unname(v["off_weekend"] - v["off_weekday"])) }
OCL <- rbindlist(lapply(split(O, by = c("site", "family")), function(d) {
  rr <- clus(d[replicate == d$replicate[1]]$real, d[replicate == d$replicate[1]]$stat)
  nn <- t(sapply(split(d, d$replicate), function(x) clus(x$value, x$stat)))
  data.table(site = d$site[1], family = d$family[1], measure = names(rr), real = rr, null_median = apply(nn, 2, median, na.rm = TRUE),
             p_value = sapply(seq_along(rr), function(i) if (!is.finite(rr[i])) NA_real_ else (sum(abs(nn[, i] - median(nn[, i], na.rm = TRUE)) >= abs(rr[i] - median(nn[, i], na.rm = TRUE)), na.rm = TRUE) + 1)/(nrow(nn) + 1)))
}))
fwrite(OFF[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "episodic_off_by_time.csv"))
fwrite(OCL[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "episodic_off_clustering.csv")); print(OCL)

# ---- figure: six statistics x four series (site x resolution), nulls by model (realistic family), real value -------------
FS <- c(frac_off = "Share of downwind periods 'off'", acf1_on = "Lag-1 autocorrelation of 'on'", day_cv = "Day-to-day CV of daily estimate",
        cv = "CV of per-period implied rate", p99_mean = "p99 / mean of implied rate", hill = "Hill tail index (top 5%)")
SER <- list(c("CM8", "native_", "CM8\n5-min"), c("CM8", "hourly_", "CM8\nhourly"), c("BIRCH", "native_", "Birch\n1-min"))   # Birch hourly: too few Hite-dominated downwind hours (see README)
MC <- c(steady = "#1b6ca8", lognorm = "#d35400", onoff50 = "#8e44ad", onoff = "#c0392b"); ML <- c(steady = "steady", lognorm = "lognormal hourly (sigma 1)", onoff50 = "50% on/off", onoff = "20% on/off")
FIGD <- list()
png(file.path(FIG, "episodic_test.png"), width = 3000, height = 1900, res = 220); par(mfrow = c(2, 3), mar = c(4.5, 4.5, 3, 1), oma = c(0, 0, 2.5, 0))
for (k in names(FS)) {
  vals <- unlist(lapply(SER, function(s) c(C[site == s[1] & stat == paste0(s[2], k) & family == "realistic"]$value, REAL[site == s[1] & stat == paste0(s[2], k)]$real)))
  yl <- range(quantile(vals, c(0.01, 0.99), na.rm = TRUE)); yl <- yl + c(-0.08, 0.08)*diff(yl)
  plot(NA, xlim = c(0.5, length(SER) + 0.5), ylim = yl, xaxt = "n", xlab = "", ylab = "", main = FS[[k]], cex.main = 1.05)
  axis(1, at = seq_along(SER), labels = sapply(SER, `[`, 3), padj = 0.6, cex.axis = 0.9); abline(v = seq(1.5, length(SER) - 0.5), col = "grey90")
  for (i in seq_along(SER)) { s <- SER[[i]]
    for (j in seq_along(MC)) { m <- names(MC)[j]; x <- i + (j - 2.5)*0.17; v <- C[site == s[1] & stat == paste0(s[2], k) & family == "realistic" & model == m]$value; v <- v[is.finite(v)]; if (!length(v)) next
      points(x + runif(length(v), -0.05, 0.05), pmin(pmax(v, yl[1]), yl[2]), pch = 16, cex = 0.3, col = adjustcolor(MC[j], 0.3))
      q <- quantile(v, c(0.05, 0.5, 0.95)); segments(x, q[1], x, q[3], col = MC[j], lwd = 2.5); points(x, q[2], pch = 21, bg = MC[j], cex = 1.2)
      FIGD[[length(FIGD) + 1]] <- data.table(panel = k, series = gsub("\n", " ", s[3]), model = m, null_p05 = q[1], null_median = q[2], null_p95 = q[3]) }
    rv <- REAL[site == s[1] & stat == paste0(s[2], k)]$real
    if (is.finite(rv)) { segments(i - 0.4, rv, i + 0.4, rv, lwd = 3); points(i, rv, pch = 23, bg = "black", cex = 1.4) }
    FIGD[[length(FIGD) + 1]] <- data.table(panel = k, series = gsub("\n", " ", s[3]), model = "real", null_p05 = NA, null_median = rv, null_p95 = NA) }
  if (k == "frac_off") legend("bottomleft", legend = c(ML, "real data"), col = c(MC, "black"), pt.bg = c(MC, "black"), pch = c(21, 21, 21, 21, 23), lwd = c(2.5, 2.5, 2.5, 2.5, 3), cex = 0.8, bg = "white")
}
mtext(sprintf("Hite H2S: real statistics (black) vs simulated sources, %d replicates each (alt. kernel + measured wind error)", NREP), outer = TRUE, cex = 1.0, font = 2)
dev.off()
fwrite(rbindlist(FIGD)[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(FIG, "episodic_test.csv"))
runtime <- as.numeric(Sys.time() - T0, units = "mins"); cat(sprintf("runtime %.1f min\n", runtime))
writeLines(sprintf("runtime_min=%.2f\nreplicates_realistic=%d\nreplicates_base=%d\ncores=%d", runtime, NREP, NSENS, CORES), file.path(OUT, "episodic_runtime.txt"))
