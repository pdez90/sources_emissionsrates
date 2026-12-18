# Step 126 (part 2): effect of held values in the native 5-min H2S (Onterris, relayed 18 Dec 2026). The T101 alternates
# between H2S and SO2 about every 10 minutes and holds its last H2S value while measuring SO2; the 5-min values are block means
# of 1-min data that include held values, and the mode cannot be identified from the data. RAMP/ENVEA sensors measure H2S
# continuously. Instrument eras: data/reference/ccnd_site_history.csv (R/config.R site_instrument).
# (1) Signature: share of non-zero 5-min values exactly equal to the previous one (a fully held block repeats the last value),
#     and lag-1 autocorrelation of 5-min first differences, by site and instrument era (2024-2025).
# (2) Aggregation: the same statistics at 5 min, 10 min (two-block means) and 1 h (12-block means, the published resolution),
#     by instrument era: share of exact zeros, p95, p99, maximum; share of the site's top-1% values falling in stagnant periods.
# (3) The native 5-min Hite ratio estimate (step 30 Part C) with the concentrations replaced by trailing 10-min and 1-h means
#     (footprints and eligible steps unchanged).
# (4) CM8 conditional probability (T101 era, 2 Apr - Dec 2025): share of records above CM8's own p90, by 10-degree
#     wind-from sector, at 5 min, 10 min and 1 h; the Hite sector (CM8 -> Hite bearing +-15 deg) reported separately.
# Outputs: results/held_values/{signature.csv, aggregation.csv, hite_ratio.csv, cm8_cpf.csv}. Native data stay out of git.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "held_values"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
P <- load_panel(); N <- apply_conc_exclusions(load_native())
t2 <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
H <- N$h2s[match(as.numeric(t2), as.numeric(N$t)), ]; yr <- format(t2 - 1, "%Y", tz = TZ_MST)
ERA <- sapply(SITE_LIST, function(s) site_instrument(s, t2 - 1))
# (1) signature
SIG <- rbindlist(lapply(SITE_LIST, function(s) rbindlist(lapply(unique(ERA[, s]), function(e) {
  x <- H[, s]; k <- which(ERA[, s] == e); x <- x[k]; prev <- c(NA, head(x, -1)); nz <- is.finite(x) & is.finite(prev) & x > 0
  d <- diff(x); d <- d[is.finite(d)]
  data.table(site = s, instrument = e, from = format(min(t2[k])), to = format(max(t2[k])), n_valid = sum(is.finite(x)),
             share_zero = mean(x[is.finite(x)] == 0), share_nonzero_repeat = mean(x[nz] == prev[nz]),
             acf1_diff = if (length(d) > 100) acf(d, lag.max = 2, plot = FALSE)$acf[2] else NA_real_,
             acf2_diff = if (length(d) > 100) acf(d, lag.max = 2, plot = FALSE)$acf[3] else NA_real_) }))))
SIG <- SIG[n_valid > 1000]; fwrite(SIG[, lapply(.SD, function(v) if (is.double(v)) signif(v, 3) else v)], file.path(OUT, "signature.csv")); print(SIG)
# block means (all valid members required: 10 min = 2 blocks, 1 h = 12 blocks with >= 9 valid, as the published means)
blk <- function(x, n, minv) { g <- (seq_along(x) - 1) %/% n; m <- tapply(x, g, function(v) if (sum(is.finite(v)) >= minv) mean(v, na.rm = TRUE) else NA_real_); as.numeric(m) }
W <- regional_wind(P, t2); sp <- sqrt(W$U^2 + W$V^2); wf <- wind_from(W$U, W$V)
vec_blk <- function(n, minv) list(u = blk(W$U, n, minv), v = blk(W$V, n, minv))
AGG <- list(); CPF <- list()
for (res in c(5, 10, 60)) {
  n <- res/5; minv <- c(`5` = 1, `10` = 2, `60` = 9)[as.character(res)]
  wb <- vec_blk(n, 1); spb <- sqrt(wb$u^2 + wb$v^2); wfb <- wind_from(wb$u, wb$v); tb <- t2[seq(n, length(t2), by = n)]
  for (s in setdiff(SITE_LIST, "CM6")) {
    xb <- blk(H[, s], n, minv); eb <- site_instrument(s, tb - 1)
    for (e in unique(eb)) { k <- eb == e & is.finite(xb); if (sum(k) < 500) next
      q99 <- quantile(xb[k], .99)
      AGG[[length(AGG) + 1]] <- data.table(resolution_min = res, site = s, instrument = e, n = sum(k), share_zero = mean(xb[k] == 0),
        p95 = quantile(xb[k], .95), p99 = q99, max = max(xb[k]), top1_share_stagnant = mean(spb[k & xb >= q99] < TRANSPORT_MIN_WS, na.rm = TRUE)) }
    if (s == "CM8") { k <- eb == "T101" & is.finite(xb) & is.finite(wfb) & spb >= TRANSPORT_MIN_WS; p90 <- quantile(xb[eb == "T101" & is.finite(xb)], .9)
      bh <- bearing(ALL_SITES$CM8, SOURCES$HitePoint[1:2])[["bearing"]]
      d <- data.table(sector = (floor(wfb[k]/10)*10) %% 360, hit = xb[k] > p90, hite = abs(angdiff(wfb[k], bh)) <= 15)
      CPF[[length(CPF) + 1]] <- rbindlist(use.names = TRUE, list(d[, .(resolution_min = res, records = .N, cpf = mean(hit)), by = .(sector = as.character(sector))],
                                      d[hite == TRUE, .(resolution_min = res, sector = sprintf("Hite +-15 (%.0f deg)", bh), records = .N, cpf = mean(hit))],
                                      d[, .(resolution_min = res, sector = "all transport", records = .N, cpf = mean(hit))])) }
  }
}
AGG <- rbindlist(AGG); fwrite(AGG[, lapply(.SD, function(v) if (is.double(v)) signif(v, 3) else v)], file.path(OUT, "aggregation.csv"))
print(dcast(AGG, site + instrument ~ resolution_min, value.var = c("share_zero", "p99")))
# CPF with trailing concentration means at 5-min steps and the 5-min wind (only the concentration smoothing differs)
bh <- bearing(ALL_SITES$CM8, SOURCES$HitePoint[1:2])[["bearing"]]; e8 <- site_instrument("CM8", t2 - 1) == "T101"
for (n in c(1, 2, 12)) { x <- if (n == 1) H[, "CM8"] else roll_mean(H[, "CM8"], n, c(`2` = 2, `12` = 9)[as.character(n)])
  k <- e8 & is.finite(x) & is.finite(wf) & sp >= TRANSPORT_MIN_WS; p90 <- quantile(x[e8 & is.finite(x)], .9)
  d <- data.table(sector = (floor(wf[k]/10)*10) %% 360, hit = x[k] > p90, hite = abs(angdiff(wf[k], bh)) <= 15)
  CPF[[length(CPF) + 1]] <- rbindlist(use.names = TRUE, list(d[hite == TRUE, .(resolution_min = 5*n, sector = sprintf("Hite +-15 (%.0f deg), trailing mean, 5-min wind", bh), records = .N, cpf = mean(hit))],
                                  d[, .(resolution_min = 5*n, sector = "all transport, trailing mean, 5-min wind", records = .N, cpf = mean(hit))])) }
CPF <- rbindlist(lapply(CPF, function(d) setcolorder(d, c("resolution_min", "sector", "records", "cpf"))), use.names = TRUE); fwrite(CPF[, lapply(.SD, function(v) if (is.double(v)) signif(v, 3) else v)], file.path(OUT, "cm8_cpf.csv"))
print(dcast(CPF[grepl("Hite|all", sector)], sector ~ resolution_min, value.var = "cpf"))
# (3) Hite ratio estimate (step 30 Part C definition) at 5 min, 10 min, 1 h; CM8-scaled wind smoothed 15 min as Part C
W3 <- regional_wind(P, t2, smooth = 3); hr <- mst_hour(t2); day <- day_of(t2); sites2 <- setdiff(SITE_LIST, c("CM6", "CM9"))
FP <- footprints(sites2, W3$U, W3$V, hr, t = t2); sp3 <- sqrt(W3$U^2 + W3$V^2)
cm8q1 <- list(CM8 = !(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST)))
base <- t2 > as.POSIXct("2025-01-01", tz = TZ_MST) & is.finite(sp3) & sp3 >= TRANSPORT_MIN_WS
HR <- list()
# concentrations smoothed by trailing means at each 5-min step (10 min = 2 values, 1 h = 12 values with >= 9 valid, as the
# published hourly means); wind, footprints and the eligible steps stay the 5-min ones, so only the held-value smoothing differs.
for (res in c(5, 10, 60)) { n <- res/5
  Hs <- if (n == 1) H else apply(H, 2, function(x) roll_mean(x, n, c(`2` = 2, `12` = 9)[as.character(n)])); colnames(Hs) <- colnames(H)
  r <- ratio_by_site(enhancement(Hs), FP, "Hite", base, day, t2, site_mask = cm8q1)
  HR[[length(HR) + 1]] <- data.table(resolution_min = res, site = names(r$q), Q_tpy = r$q) }
HR <- rbindlist(HR); HR <- rbind(HR, HR[, .(site = "median of sites", Q_tpy = median(Q_tpy)), by = resolution_min])
fwrite(HR[, Q_tpy := signif(Q_tpy, 4)], file.path(OUT, "hite_ratio.csv")); print(dcast(HR, site ~ resolution_min, value.var = "Q_tpy"))
record("held_values", hite_native_5min = HR[site == "median of sites" & resolution_min == 5, Q_tpy], hite_native_10min = HR[site == "median of sites" & resolution_min == 10, Q_tpy],
       hite_native_60min = HR[site == "median of sites" & resolution_min == 60, Q_tpy],
       t101_nonzero_repeat_median = SIG[instrument == "T101", median(share_nonzero_repeat)], ramp_nonzero_repeat_median = SIG[instrument == "RAMP", median(share_nonzero_repeat)])
