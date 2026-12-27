# Step 115: background vs enhancement at every monitor (owner's review, 18 Dec 2026: are CM3-CM5 the most polluted
# neighbourhoods, or do the original sensors carry an additive offset?).
# Data: CCND 5-min H2S (load_panel), 2025 and Apr-Dec 2025; Birch St 5-min (Oct-Dec 2025, the only 2025 months it has).
# Three versions of each series:
#   raw       = reported values;
#   gain      = raw / instrument gain (0.70 at the original sensors CM3, CM4, CM5, CM9; 1 at the T101 sites), as the paper;
#   deming    = CM4 only: (raw - intercept) / slope (other original sensors as gain); deming_illustrative = the same applied to
#               every original sensor (CM3, CM4, CM5, CM9), shown for illustration only. The Deming fit is with the CM4-vs-Birch Deming fit (results/key_numbers.json:
#               validation.cm4_deming_int, cm4_deming_slope; 2.57 ppb, 0.72); T101 sites and Birch unchanged.
#               The intercept is measured only at CM4; applying it to CM3, CM5, CM9 is an assumption, which the monthly
#               5th-percentile comparison below tests.
# Enhancement = 5-min value minus the centred 6-h 10th percentile (R/utils_ts.R enhancement(), as every estimate),
#   floored at 0, then hourly means; an additive offset cancels in it, so gain and deming differ only by 1/0.70 vs 1/0.72.
# Metrics per site (hourly means, hours with >= 9 of 12 5-min values): mean, median, median of the monthly 5th percentiles,
#   mean enhancement, share of hours with enhancement > 2, 5, 10 ppb, maximum hourly enhancement; rank of each site per metric
#   (1 = highest) among the 8 primary sites + CM6 and CM9 (Birch not ranked: Oct-Dec only).
# Offset check: per month, each original-sensor site's 5th percentile minus the median 5th percentile of the T101 sites.
# Periods: 2025, Feb-Dec 2025 (sensitivity without January, for CM3 and CM5) and Apr-Dec 2025. CM3 from 30 Dec 2024 to 31 Jan 2025 is
#   excluded only if EMIS_CONC_EXCLUDE=1 (R/config.R; off by default, so Feb-Dec 2025 is the without-January sensitivity); CM8 Q1 2025 masked as in steps 30 and 68.
# Outputs: results/background_vs_enhancement/{site_metrics.csv, cm5_7ppb_check.csv, site_ranks.csv, monthly_p05.csv, offset_check.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "background_vs_enhancement"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
KN <- jsonlite::fromJSON(file.path(RESULTS, "key_numbers.json")); DI <- KN$validation$cm4_deming_int; DS <- KN$validation$cm4_deming_slope
ORIG <- c("CM3", "CM4", "CM5", "CM9")
P0 <- load_panel(); P <- apply_conc_exclusions(P0); k <- P$t > as.POSIXct("2025-01-01 00:00:00", tz = TZ_MST) & P$t <= as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST)
tt <- P$t[k]; M <- P$h2s[k, SITE_LIST, drop = FALSE]; M <- cbind(M, CM3_with_Jan = P0$h2s[k, "CM3"])   # sensitivity: CM3 January included
M[tt < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA   # CM8 Q1 2025 masked, as in every estimate and step 68
b5 <- birch_five_min(birch_load_1min()); M <- cbind(M, BIRCH = series_at(b5$t, b5$h2s, tt))
# hourly values (code audit, 27 Dec 2026; R/hourly.R): CCND = mean of the native 5-min values in the clock hour (the published 5-min values
# are already trailing 1-h means), enhancement = that minus the clock-hour mean of the 5-min background, floored at 0; Birch St = its 5-min means
N0 <- load_native(); N <- apply_conc_exclusions(N0); iN <- match(as.numeric(tt), as.numeric(N$t))
X <- cbind(N$h2s[iN, SITE_LIST, drop = FALSE], CM3_with_Jan = N0$h2s[iN, "CM3"]); X[tt < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA; X <- cbind(X, BIRCH = M[, "BIRCH"])
B <- M - enhancement(M)
hb <- bin_end(tt, 3600); rows <- list()
for (s in colnames(M)) {
  g <- if (s %in% c(ORIG, "CM3_with_Jan")) CCND_GAIN else 1
  d <- data.table(h = hb, x = X[, s], b = B[, s])[, .(n = sum(is.finite(x)), x = mean(x, na.rm = TRUE), b = mean(b, na.rm = TRUE)), by = h][n >= 9][, e := pmax(x - b, 0)]
  for (v in c("raw", "gain", "deming", "deming_illustrative")) {
    dm <- (v == "deming" && s == "CM4") || (v == "deming_illustrative" && s %in% c(ORIG, "CM3_with_Jan"))
    lev <- switch(v, raw = d$x, gain = d$x/g, if (dm) (d$x - DI)/DS else d$x/g)
    en  <- switch(v, raw = d$e, gain = d$e/g, if (dm) d$e/DS else d$e/g)
    rows[[length(rows) + 1]] <- data.table(site = s, version = v, h = d$h, level = lev, enh = en) } }
R <- rbindlist(rows); R[, month := format(h - 1, "%Y-%m", tz = TZ_MST)]
PER <- list("2025" = c("2025-01", "2025-12"), "Feb-Dec 2025" = c("2025-02", "2025-12"), "Apr-Dec 2025" = c("2025-04", "2025-12"))
met <- rbindlist(lapply(names(PER), function(pn) { p <- PER[[pn]]
  R[month >= p[1] & month <= p[2], { mp <- .SD[, .(p05 = quantile(level, 0.05, names = FALSE)), by = month]
    fe <- is.finite(enh)
    .(period = pn, hours = .N, mean = mean(level), median = median(level), monthly_p05_median = median(mp$p05), hours_enh = sum(fe), mean_enh = mean(enh[fe]),
      frac_enh_gt2 = mean(enh[fe] > 2), frac_enh_gt5 = mean(enh[fe] > 5), frac_enh_gt10 = mean(enh[fe] > 10), max_enh = max(enh[fe])) }, by = .(site, version)] }))
fwrite(met[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "site_metrics.csv"))
MET <- c("mean", "median", "monthly_p05_median", "mean_enh", "frac_enh_gt2", "frac_enh_gt5", "frac_enh_gt10", "max_enh")
rk <- met[!site %in% c("BIRCH", "CM3_with_Jan")][, c(list(site = site), lapply(.SD, function(x) frank(-x, ties.method = "min"))), by = .(period, version), .SDcols = MET]
fwrite(rk, file.path(OUT, "site_ranks.csv"))
mp <- R[version == "raw", .(p05 = quantile(level, 0.05, names = FALSE), p25 = quantile(level, 0.25, names = FALSE), p50 = median(level), hours = .N), by = .(site, month)]
fwrite(mp[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "monthly_p05.csv"))
# the analyzers report 0 for a large share of hours, so the 5th percentile is 0 at most sites in most months; the 25th
# percentile and median are compared as well (each is background + any offset + whatever local signal reaches that quantile)
ref <- mp[site %in% setdiff(T101_SITES, "CM6"), .(t101_p05 = median(p05), t101_p25 = median(p25), t101_p50 = median(p50)), by = month]
oc <- merge(mp[site %in% c(ORIG, "CM6", "BIRCH")], ref, by = "month")[, `:=`(offset_vs_t101 = p05 - t101_p05, p25_vs_t101 = p25 - t101_p25, p50_vs_t101 = p50 - t101_p50)]
fwrite(oc[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "offset_check.csv"))
# CM5 reports exactly 7.00 ppb unusually often from mid-January 2025: share of valid 5-min values equal to 7.00 per month
CAP <- data.table(month = format(tt - 1, "%Y-%m", tz = TZ_MST), x = M[, "CM5"])[is.finite(x), .(valid_5min = .N, share_exactly_7 = mean(abs(x - 7) < 1e-9), share_ge_7 = mean(x >= 7 - 1e-9), max = max(x)), by = month]
fwrite(CAP[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "cm5_7ppb_check.csv")); print(CAP)
options(width = 220)
print(met[period == "Apr-Dec 2025", lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)][order(version, -mean)])
print(rk[period == "Apr-Dec 2025"][order(version, mean)])
print(dcast(oc, month ~ site, value.var = "offset_vs_t101", fun.aggregate = function(x) signif(x[1], 2)))
print(oc[, .(p05_diff_median = median(offset_vs_t101), p25_diff_median = median(p25_vs_t101), p25_min = min(p25_vs_t101), p25_max = max(p25_vs_t101), p50_diff_median = median(p50_vs_t101), months = .N), by = site])
print(mp[, .(share_zero_hours = NA)][0]); print(R[version == "raw" & month >= "2025-04", .(share_hours_le_0.05 = round(mean(level <= 0.05), 2)), by = site])
