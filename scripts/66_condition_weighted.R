# Step 66: transport-weighted vs condition-stratified Hite estimates (review item B).
# The primary zeros-retained ratio (2025, CM8-scaled wind, Part B sites, transport hours) pools all transport steps, so each
# condition counts in proportion to how much modelled footprint it carries (night, low wind, stable air dominate). Here the same
# estimator is run within strata and recombined with weights = the 2025 frequency of each stratum:
#   season (DJF/MAM/JJA/SON), hour block (00-06/06-12/12-18/18-24 MST), wind-speed class (0.8-1.5/1.5-3/>=3 m/s),
#   stability class of the repo kernel (R/gaussian.R stab(): 1 A-B, 2 C, 3 D, 4 E-F), season x hour block.
# Weights: (a) share of all 2025 5-min steps with wind (the year as experienced; stagnation hours, which the estimator cannot
# see, are spread over the strata in proportion), (b) share of transport steps. Strata with no estimate are dropped and the
# weights renormalised (reported).
# Stability switch (step 52): the kernel switches class at 09:00 and 17:00 MST and with speed, which makes binned estimates of a
# steady source differ by bin. As in step 52, each stratum is divided by the ratio a steady 20 t/yr Hite gets in the realistic
# OSSE (S5: noise, instrument, 15 deg wind error, background; R/osse.R) through the same stratum estimator.
# B+: month x hour-block strata; OSSE cases with emissions correlated with stability, temperature (Denver Intl), wind speed or daytime
# (+/-50%), each normalised to the same true time mean, to compare the transport-weighted ratio with the true time-weighted mean.
# Outputs: results/weighting/. Env: WT_NREP (10), WT_CORES (10).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "weighting"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("WT_NREP", "10")); CORES <- as.integer(envpath("WT_CORES", "10")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A
sp <- sqrt(A$U^2 + A$V^2); has <- !is.na(sp); tr <- has & sp >= TRANSPORT_MIN_WS
mon <- as.integer(format(A$t - 1800, "%m", tz = TZ_MST))
STR <- list(
  season = factor(c("DJF", "DJF", "MAM", "MAM", "MAM", "JJA", "JJA", "JJA", "SON", "SON", "SON", "DJF")[mon], c("DJF", "MAM", "JJA", "SON")),
  hour_block = factor(c("00-06", "06-12", "12-18", "18-24")[A$hr %/% 6 + 1], c("00-06", "06-12", "12-18", "18-24")),
  wind_class = cut(sp, c(TRANSPORT_MIN_WS, 1.5, 3, Inf), right = FALSE, labels = c("0.8-1.5", "1.5-3", ">=3")),
  stability = factor(c("A-B", "C", "D", "E-F")[stab(pmax(sp, 0.5), A$hr)], c("A-B", "C", "D", "E-F")))
STR$season_x_hour <- interaction(STR$season, STR$hour_block, sep = " ")
STR$month_x_hour <- interaction(factor(month.abb[mon], month.abb), STR$hour_block, sep = " ")
# Denver International hourly temperature (GHCNh; step 138) for the temperature-correlated emission case. Until 20 Dec 2026 this used the ISD
# file, which ends in August 2025, and carried the last value through December.
gh <- file.path(path.expand(envpath("NOAA_DIR", "~/Downloads/Suncor/noaa_met")), "GHCNh_USW00003017_2025.psv"); if (!file.exists(gh)) stop("missing ", gh, " (step 138 downloads it)")
d <- fread(gh, sep = "|", select = c("DATE", "temperature")); d <- d[is.finite(temperature), .(tc = mean(temperature)), by = .(h = floor(as.numeric(as.POSIXct(DATE, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC"))/3600))]
TEMP <- d$tc[match(floor((as.numeric(A$t) - 1)/3600), d$h)]; cat(sprintf("temperature: %.1f%% of 5-min steps from the file, the rest filled from the nearest hour\n", 100*mean(is.finite(TEMP)))); TEMP <- nafill(nafill(TEMP, "locf"), "nocb")
q_of <- function(enh, m) { r <- ratio_by_site(enh, A$FP, "Hite", m, A$day, A$t, site_mask = A$site_mask); list(Q = if (length(r$q)) median(r$q) else NA_real_, r = r, n = length(r$q)) }
strat <- function(enh, boot = 0) rbindlist(lapply(names(STR), function(k) { f <- STR[[k]]
  rbindlist(lapply(levels(f), function(l) { m <- tr & !is.na(f) & f == l; z <- q_of(enh, m)
    ci <- if (boot > 0 && z$n) boot_site_median(z$r$daily, nb = boot, seed = 66) else c(NA, NA, NA)
    data.table(dimension = k, stratum = l, Q = z$Q, lo = ci[1], hi = ci[3], n_sites = z$n, w_all = mean(has & !is.na(f) & f == l)/mean(has), w_transport = sum(m)/sum(tr)) })) }))

# ---- real data ---------------------------------------------------------------------------------------------------
enh_real <- enhancement(A$real); Q_pool <- q_of(enh_real, tr)$Q
R <- strat(enh_real, boot = 500); cat("pooled transport:", round(Q_pool, 2), "\n")

# ---- OSSE (S5, mean Q = 20): steady source -> stability-switch factors; plus emissions correlated with conditions -----------
# Multipliers m(t) normalised to a 2025 time mean of exactly 1, so the true time-weighted mean is 20 t/yr in every case.
cls <- stab(pmax(sp, 0.5), A$hr); zt <- pmax(-1, pmin(1, (TEMP - mean(TEMP, na.rm = TRUE))/sd(TEMP, na.rm = TRUE))); zt[!is.finite(zt)] <- 0
zw <- pmax(-1, pmin(1, (sp - mean(sp, na.rm = TRUE))/sd(sp, na.rm = TRUE))); zw[!is.finite(zw)] <- 0
nm1 <- function(m) { m[!is.finite(m)] <- 1; m/mean(m) }   # hours without a stability class (wind missing) keep 1
MULT <- list(steady = rep(1, length(A$t)),
  stable_plus50 = nm1(ifelse(cls == 4, 1.5, ifelse(cls <= 2, 0.5, 1))), stable_minus50 = nm1(ifelse(cls == 4, 0.5, ifelse(cls <= 2, 1.5, 1))),
  warm_plus50 = nm1(1 + 0.5*zt), windy_plus50 = nm1(1 + 0.5*zw), calm_plus50 = nm1(1 - 0.5*zw),
  day_plus50 = nm1(ifelse(A$hr >= 8 & A$hr < 18, 1.5, 0.5)))
sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE, Q = 20)
one <- function(r) tryCatch({ rnd <- osse_draw(fr, r); TF <- truth_fp(A, rnd, sc$dsd, "A")
  old <- CCND_GAIN; assign("CCND_GAIN", 0.70, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  rbindlist(lapply(names(MULT), function(cs) { rnd$ln <- MULT[[cs]]; S <- osse_synth(fr, rnd, sc, TF, fr$B$FP); e <- enhancement(S$pubA)
    x <- strat(e)[, .(dimension, stratum, Q)]; rbind(x, data.table(dimension = "pooled", stratum = "transport", Q = q_of(e, tr)$Q))[, `:=`(case = cs, replicate = r)] })) },
  error = function(e) data.table(dimension = "ERROR", stratum = conditionMessage(e), Q = NA_real_, case = NA_character_, replicate = r))
ALL <- rbindlist(parallel::mclapply(seq_len(NREP), one, mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
if (any(ALL$dimension == "ERROR")) print(unique(ALL[dimension == "ERROR"]$stratum)); ALL <- ALL[dimension != "ERROR"]
fwrite(ALL, file.path(OUT, "osse_by_stratum_reps.csv")); ST <- ALL[case == "steady"]
F <- ST[, .(steady_Q = median(Q, na.rm = TRUE), factor = median(Q, na.rm = TRUE)/20), by = .(dimension, stratum)]
R <- merge(R, F, by = c("dimension", "stratum"), all.x = TRUE)[, `:=`(Q_corr = Q/factor, lo_corr = lo/factor, hi_corr = hi/factor)]
pool_fac <- F[dimension == "pooled"]$factor
num <- names(R)[sapply(R, is.numeric)]; fwrite(R[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)], file.path(OUT, "stratified_estimates.csv"))

# ---- recombine --------------------------------------------------------------------------------------------------------
wavg <- function(q, w) { k <- is.finite(q) & w > 0; c(Q = sum(q[k]*w[k])/sum(w[k]), coverage = sum(w[k])) }
# bootstrap of the weighted estimate: resample days once, recompute every stratum (real data; 200 draws)
days <- sort(unique(A$day)); set.seed(66)
bootw <- function(enh, nb = 200) { per <- lapply(names(STR), function(k) { f <- STR[[k]]; lapply(levels(f), function(l) q_of(enh, tr & !is.na(f) & f == l)$r$daily) })
  replicate(nb, { s <- sample(days, length(days), TRUE); tab <- table(s)
    sapply(seq_along(STR), function(i) { qs <- sapply(per[[i]], function(d) { if (!length(d)) return(NA_real_)
      v <- sapply(d, function(x) { w <- as.numeric(tab[as.character(x$d)]); w[is.na(w)] <- 0; p <- sum(x$p*w); if (p > 0) sum(x$o*w)/p*TPY_PER_GS else NA_real_ }); median(v, na.rm = TRUE) })
      sum(qs*R[dimension == names(STR)[i]][match(levels(STR[[i]]), stratum)]$w_all, na.rm = TRUE)/sum(R[dimension == names(STR)[i]][match(levels(STR[[i]]), stratum)]$w_all[is.finite(qs)]) }) }) }
B <- bootw(enh_real); rownames(B) <- names(STR)
W <- rbindlist(lapply(names(STR), function(k) { d <- R[dimension == k]; a <- wavg(d$Q, d$w_all); b <- wavg(d$Q, d$w_transport); ca <- wavg(d$Q_corr, d$w_all); cb <- wavg(d$Q_corr, d$w_transport)
  data.table(dimension = k, n_strata = nrow(d), strata_with_estimate = sum(is.finite(d$Q)), weighted_all_hours = a[["Q"]], weighted_all_lo = quantile(B[k, ], .025, na.rm = TRUE, names = FALSE),
    weighted_all_hi = quantile(B[k, ], .975, na.rm = TRUE, names = FALSE), weight_coverage_all = a[["coverage"]], weighted_transport = b[["Q"]],
    weighted_all_hours_corrected = ca[["Q"]], weighted_transport_corrected = cb[["Q"]], spread_min = min(d$Q, na.rm = TRUE), spread_max = max(d$Q, na.rm = TRUE)) }))
W <- rbind(data.table(dimension = "pooled (primary)", weighted_all_hours = Q_pool, weighted_transport = Q_pool, weighted_all_hours_corrected = Q_pool/pool_fac, weighted_transport_corrected = Q_pool/pool_fac), W, fill = TRUE)
fwrite(W[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "weighted_summary.csv")); print(R); print(W)
# correlated-emission OSSE: pooled transport ratio and frequency-weighted strata (raw and steady-factor corrected) vs the true time mean 20
WT <- unique(R[, .(dimension, stratum, w_all)]); FF <- F[, .(dimension, stratum, factor)]
CR <- ALL[, { p <- Q[dimension == "pooled"]; d <- merge(data.table(dimension, stratum, Q)[dimension != "pooled"], WT, by = c("dimension", "stratum"))
  d <- merge(d, FF, by = c("dimension", "stratum")); c(list(pooled_transport = p, pooled_corrected = p/pool_fac),
  setNames(lapply(names(STR), function(k) { z <- d[dimension == k & is.finite(Q)]; sum(z$Q*z$w_all)/sum(z$w_all) }), paste0("w_", names(STR))),
  setNames(lapply(names(STR), function(k) { z <- d[dimension == k & is.finite(Q) & is.finite(factor) & factor > 0]; sum(z$Q/z$factor*z$w_all)/sum(z$w_all) }), paste0("wc_", names(STR)))) }, by = .(case, replicate)]
CRS <- CR[, lapply(.SD, function(z) median(z/20, na.rm = TRUE)), by = case, .SDcols = -"replicate"]
fwrite(CRS[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)], file.path(OUT, "correlated_emission_ratio_to_truth.csv")); print(CRS)

png(file.path(OUT, "condition_weighted.png"), width = 2400, height = 1400, res = 200); par(mfrow = c(1, 4), mar = c(6, 4.2, 2.5, 0.8))
for (k in c("season", "hour_block", "wind_class", "stability")) { d <- R[dimension == k]
  yl <- c(0, max(c(d$hi, d$Q_corr, Q_pool), na.rm = TRUE)*1.1); b <- barplot(d$Q, names.arg = d$stratum, las = 2, col = "#7fb3d5", ylim = yl, ylab = if (k == "season") "Hite, t/yr" else "", main = k)
  arrows(b, d$lo, b, d$hi, angle = 90, code = 3, length = 0.03); points(b, d$Q_corr, pch = 18, col = "#c0392b", cex = 1.6)
  text(b, 0, sprintf("%.0f%%", 100*d$w_all), pos = 3, cex = 0.7); abline(h = Q_pool, lty = 2)
  abline(h = W[dimension == k]$weighted_all_hours, col = "#1b6ca8", lwd = 2); abline(h = W[dimension == k]$weighted_all_hours_corrected, col = "#c0392b", lwd = 2) }
legend("topright", c("stratum estimate (95%)", "steady-source corrected", "pooled primary", "weighted (all-hours freq.)", "weighted, corrected"), fill = c("#7fb3d5", NA, NA, NA, NA),
       border = c("black", NA, NA, NA, NA), pch = c(NA, 18, NA, NA, NA), col = c(NA, "#c0392b", "black", "#1b6ca8", "#c0392b"), lty = c(NA, NA, 2, 1, 1), cex = 0.65, bg = "white"); dev.off()
g <- function(k, c) round(W[dimension == k][[c]], 2)
record("condition_weighted", pooled = round(Q_pool, 2), pooled_corrected = round(Q_pool/pool_fac, 2), month_hour_w = g("month_x_hour", "weighted_all_hours"), month_hour_w_corr = g("month_x_hour", "weighted_all_hours_corrected"),
  osse_pooled_over_truth_stable_plus50 = CRS[case == "stable_plus50"]$pooled_transport, osse_pooled_over_truth_stable_minus50 = CRS[case == "stable_minus50"]$pooled_transport,
  season_w = g("season", "weighted_all_hours"), hour_w = g("hour_block", "weighted_all_hours"), wind_w = g("wind_class", "weighted_all_hours"), stab_w = g("stability", "weighted_all_hours"),
  season_hour_w = g("season_x_hour", "weighted_all_hours"), hour_w_corr = g("hour_block", "weighted_all_hours_corrected"), stab_w_corr = g("stability", "weighted_all_hours_corrected"),
  season_hour_w_corr = g("season_x_hour", "weighted_all_hours_corrected"))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
