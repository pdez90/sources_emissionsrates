# Step 53: zeros-retained ratio with Birch wind for every period the Birch record covers (Q4 2025 - Q2 2026). New script.
# CCND H2S in data/processed ends 2025-12-31 (CM3, CM4, CM5, CM9 were decommissioned 2026-01-01; no 2026 CCND workbook is
# on this machine), so 2026 uses Birch as the only receptor. Same estimator as 30_invert.R (ratio_by_site, area split,
# instrument-specific gain, dominance 0.3, day-block bootstrap), WITHOUT the Q4 event mask so all periods are treated alike.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "birch_wind"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
P <- load_panel(); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
cat("Birch 1-min record:", format(min(b1$t[is.finite(b1$h2s)])), "to", format(max(b1$t[is.finite(b1$h2s)])), "; CCND H2S last valid:",
    format(max(P$t[rowSums(is.finite(P$h2s)) > 0])), "\n")
tt <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-07-01 00:00:00", tz = TZ_MST), by = 300)
i <- match(as.numeric(tt), as.numeric(P$t)); H <- matrix(NA_real_, length(tt), 10, dimnames = list(NULL, SITE_LIST)); H[!is.na(i), ] <- P$h2s[i[!is.na(i)], ]
H <- cbind(H, BIRCH = roll_mean(series_at(b5$t, b5$h2s, tt), 12, 9)); enh <- enhancement(H)
hr <- mst_hour(tt); day <- day_of(tt)
winds <- list(birch = regional_wind(P, tt, birch5 = b5), cm8 = regional_wind(P, tt))
per <- list(Q4_2025 = tt <= as.POSIXct("2026-01-01", tz = TZ_MST),
            Q1_2026 = tt > as.POSIXct("2026-01-01", tz = TZ_MST) & tt <= as.POSIXct("2026-04-01", tz = TZ_MST),
            Q2_2026 = tt > as.POSIXct("2026-04-01", tz = TZ_MST), H1_2026 = tt > as.POSIXct("2026-01-01", tz = TZ_MST), pooled_Q4_2025_Q2_2026 = rep(TRUE, length(tt)))
sets <- list(ccnd_birch = c(setdiff(SITE_LIST, "CM6"), "BIRCH"), birch_only = "BIRCH")
rows <- list()
for (wn in names(winds)) { U <- winds[[wn]]$U; V <- winds[[wn]]$V; sp <- sqrt(U^2 + V^2)
  for (st in names(sets)) { FP <- footprints(sets[[st]], U, V, hr)
    for (pn in names(per)) for (rg in c("transport", "all")) {
      base <- per[[pn]] & !is.na(sp) & (if (rg == "transport") sp >= TRANSPORT_MIN_WS else TRUE)
      if (sum(base) < 500) next
      for (tg in c("Hite", "Suncor")) { r <- ratio_by_site(enh, FP, tg, base, day, tt); keep <- setdiff(names(r$q), "CM9"); if (!length(keep)) next
        ci <- boot_site_median(r$daily[keep], nb = 300)
        rows[[length(rows) + 1]] <- data.table(wind = wn, receptors = st, period = pn, regime = rg, target = tg, Q_tpy = median(r$q[keep]), ci_lo = ci[1], ci_hi = ci[3],
                                               n_sites = length(keep), sites = paste(keep, collapse = ","), birch_Q = unname(r$q["BIRCH"]), wind_coverage = mean(!is.na(sp[per[[pn]]]))) } } } }
R <- rbindlist(rows); fwrite(R[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "birch_wind_rerun.csv"))
print(R[, .(wind, receptors, period, regime, target, Q = round(Q_tpy, 1), lo = round(ci_lo, 1), hi = round(ci_hi, 1), n_sites, birch_Q = round(birch_Q, 1), cov = round(wind_coverage, 2))], nrows = 200)
