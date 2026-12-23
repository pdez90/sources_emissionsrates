# Step 110: boundary-layer height and the night-time H2S maximum (owner's review, 18 Dec 2026: "Highest concentrations at night
# likely because of boundary layer"; "investigate whether nighttime peaks reflect increased emissions, reduced atmospheric
# mixing, or both").
# Data: the step-106 hourly frame (2025, CCND hourly means / instrument gain, CM8-scaled regional wind, regimes as step 68,
# CM3 Jan 2025 excluded by default) and HRRR analysis HPBL at each site's own HRRR grid cell (scripts/py/110_hrrr_hpbl_fetch.py,
# data/processed/hrrr_hpbl_2025_sites.csv.gz). The frame hour h covers [h, h+1) UTC; its HPBL is the mean of the analyses at
# h and h+1. Night = 19:00-06:59 MST.
# (1) HPBL by MST hour (median, quartiles, all sites pooled).
# (2) Enhancement by HPBL bin (<100, 100-200, 200-500, 500-1000, 1000-2000, >=2000 m): share of hours, mean and p95 enhancement,
#     share of each site's top-1% hours; also split night/day and stagnation/transport.
# (3) Does HPBL explain the night excess? y = log(max(enh, 0) + 0.5 ppb), site fixed effects, standard errors clustered by
#     calendar day (fixest): M0 night; M1 night + log(ws); M2 night + log(HPBL); M3 night + log(ws) + log(HPBL);
#     M4 log(ventilation = ws x HPBL) + night; M5 log(ws) + log(HPBL) with site and MST-hour fixed effects (HPBL effect within the
#     same hour of day, so not a diurnal emission cycle); M6 as M5 plus calendar-day fixed effects (within-day variation only). The night coefficient's shrinkage from M0 to M3 is the share of the night excess
#     that mixing (speed + depth) accounts for, in this log model.
# (4) Hite-modelled hours: within transport hours where the step-106 Hite footprint is > 0, the ratio of observed enhancement
#     to the steady-plume Hite footprint by HPBL bin (the plume model has no mixing-height term, so a ratio falling with HPBL
#     means the model misses the depth effect).
# Outputs: results/boundary_layer/ (hpbl_by_hour.csv, enh_by_hpbl.csv, enh_by_hpbl_regime.csv, night_models.csv,
# hite_ratio_by_hpbl.csv). Key numbers also hold the sentence-ready summary: night excess (M0, M2, M3, % = exp(b) - 1), share of the
# M0 night coefficient accounted for (1 - b/b0), median HPBL at night and at midday (11:00-14:59 MST), and the share of the top-1% hours
# with HPBL < 100 m and at night.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressMessages(library(fixest))
OUT <- file.path(RESULTS, "boundary_layer"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
r3 <- function(D) D[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)]
H <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025" & is.finite(enh)]
P <- fread(file.path(PROCESSED, "hrrr_hpbl_2025_sites.csv.gz"))[, hb := floor(as.numeric(as.POSIXct(hour_utc, tz = "UTC"))/3600)]
P <- P[is.finite(hpbl_m)]; key0 <- paste(P$site, P$hb)
H[, hp0 := P$hpbl_m[match(paste(site, h), key0)]][, hp1 := P$hpbl_m[match(paste(site, h + 1), key0)]]
H[, hpbl := rowMeans(cbind(hp0, hp1), na.rm = TRUE)][!is.finite(hpbl), hpbl := NA_real_]
H[, night := hr >= 19 | hr <= 6][, dayid := as.Date(t - 3600, tz = "Etc/GMT+7")]
cat(sprintf("hours %d, with HPBL %.1f%%, sites %s\n", nrow(H), 100*mean(is.finite(H$hpbl)), paste(sort(unique(H$site)), collapse = " ")))
H <- H[is.finite(hpbl)]
H[, top1s := enh >= quantile(enh, 0.99), by = site]
BR <- c(0, 100, 200, 500, 1000, 2000, Inf); H[, bin := cut(hpbl, BR, right = FALSE, labels = c("<100", "100-200", "200-500", "500-1000", "1000-2000", ">=2000"))]
# (1)
A <- H[, .(median_m = median(hpbl), q25 = quantile(hpbl, .25), q75 = quantile(hpbl, .75), mean_enh = mean(enh)), by = .(hour_mst = hr)][order(hour_mst)]
fwrite(r3(A), file.path(OUT, "hpbl_by_hour.csv"))
# (2)
B <- H[, .(hours = .N, share_hours = .N/nrow(H), mean_enh = mean(enh), p95_enh = quantile(enh, .95), share_top1 = sum(top1s)/sum(H$top1s),
           night_share = mean(night), stagnant_share = mean(regime == "stagnation")), by = bin][order(bin)]
fwrite(r3(B), file.path(OUT, "enh_by_hpbl.csv"))
BR2 <- H[regime %in% c("stagnation", "transport"), .(hours = .N, mean_enh = mean(enh), p95_enh = quantile(enh, .95)), by = .(bin, night, regime)][order(regime, night, bin)]
fwrite(r3(BR2), file.path(OUT, "enh_by_hpbl_regime.csv"))
# (3)
M <- H[is.finite(ws) & ws > 0][, `:=`(y = log(pmax(enh, 0) + 0.5), lws = log(pmax(ws, 0.1)), lh = log(hpbl), lvc = log(pmax(ws, 0.1)*hpbl))]
fm <- list(M0 = y ~ night | site, M1 = y ~ night + lws | site, M2 = y ~ night + lh | site, M3 = y ~ night + lws + lh | site, M4 = y ~ night + lvc | site, M5 = y ~ lws + lh | site + hr, M6 = y ~ lws + lh | site + hr + dayid)
NM <- rbindlist(lapply(names(fm), function(k) { f <- feols(fm[[k]], M, cluster = ~dayid); ct <- coeftable(f)
  data.table(model = k, term = rownames(ct), estimate = ct[, 1], se_day_cluster = ct[, 2], n = nobs(f), r2_within = fitstat(f, "wr2")[[1]]) }))
n0 <- NM[model == "M0" & term == "nightTRUE", estimate]
NM[term == "nightTRUE", night_excess_pct := 100*(exp(estimate) - 1)][term == "nightTRUE", share_of_M0_night_coef := estimate/n0]
fwrite(r3(NM), file.path(OUT, "night_models.csv"))
# (4)
R <- H[regime == "transport" & hite > 0 & is.finite(hite)][, .(hours = .N, ratio_of_means = sum(pmax(enh, 0))/sum(hite), mean_enh = mean(enh), mean_hite_fp = mean(hite)), by = bin][order(bin)]
fwrite(r3(R), file.path(OUT, "hite_ratio_by_hpbl.csv"))
options(width = 200); print(A); print(B); print(BR2); print(NM); print(R)
nc <- function(m) NM[model == m & term == "nightTRUE", estimate]
record("boundary_layer", hours = nrow(H), night_coef_M0 = round(n0, 3), night_coef_M3 = round(nc("M3"), 3), night_coef_M1 = round(nc("M1"), 3), night_coef_M2 = round(nc("M2"), 3),
  night_excess_pct_M0 = round(100*(exp(n0) - 1), 1), night_excess_pct_M2 = round(100*(exp(nc("M2")) - 1), 1), night_excess_pct_M3 = round(100*(exp(nc("M3")) - 1), 1),
  share_accounted_M2 = round(1 - nc("M2")/n0, 3), share_accounted_M3 = round(1 - nc("M3")/n0, 3), model_hours = nobs(feols(fm$M0, M)),
  hpbl_median_night_m = round(median(H[night == TRUE]$hpbl)), hpbl_median_midday_11_14_m = round(median(H[hr >= 11 & hr <= 14]$hpbl)),
  top1_share_hpbl_lt100 = round(sum(H$top1s & H$hpbl < 100)/sum(H$top1s), 4), top1_share_night = round(sum(H$top1s & H$night)/sum(H$top1s), 4))
