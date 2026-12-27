# Step 163: sensitivity of the headline H2S results to the time resolution of the measurements (owner, 22 Dec 2026). Onterris: the T101
# alternates H2S/SO2 in about 10-min cycles and holds its last H2S value while measuring SO2, and the mode is not recorded, so consecutive
# 5-min values are not independent. FIXED BEFORE THE RESULTS WERE SEEN: the H2S panel and the native 5-min series are replaced by
# clock-aligned 10-, 20- and 60-min block means (R/config.R H2S_AGG_MIN; a block needs half its values), and steps 30 (emission estimates), 68 (frame checked by 106),
# 106 (stagnation shares) and 131 (health benchmarks) are rerun on a copy of results/ (R/variant_run.R). Reported: Hite 2025 transport
# estimate and 95% day-block interval, apparent refinery rate, CM8 episodes above 10 ppb (step 68), the pooled Apr-Dec 2025 stagnation shares (hours, enhancement, top 5%, top 1%),
# hours above the OEHHA acute REL (30 ppb) at each T101 site in 2025 under the nine-of-twelve rule (step 131) and under an any-valid-value rule
# (computed here), and 30-min periods above the WHO odour guideline (step 131's rolling 30-min means of the native series, which become
# means of 10-min blocks at 10 min). Also the share of non-zero native 5-min values equal to the previous value at each T101 site in 2025.
# Note: the published 5-min CCND series is already the trailing 1-h mean of the native values (R/ccnd_native.R), so the panel-based results
# are expected to change little; the native-based ones (WHO 30-min counts, step 30 part C) are the ones exposed to held values.
# Output: results/t101_aggregation/{headline_by_resolution.csv, t101_hours_above_rel.csv, t101_repeats.csv}; keys t101_aggregation.*
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "variant_run.R")); library(data.table); OUT <- file.path(RESULTS, "t101_aggregation"); dir.create(OUT, showWarnings = FALSE)
RES <- c("5" = RESULTS); for (a in c(10, 20, 60)) RES[as.character(a)] <- run_variant(paste0("agg", a), c("30_invert", "68_community_burden", "106_stagnation_by_site", "131_health_benchmarks"), sprintf("H2S_AGG_MIN=%d", a))
T101_2025 <- c("CM1", "CM2", "CM7", "CM8", "CM10")
HL <- rbindlist(lapply(names(RES), function(a) { r <- RES[[a]]; E <- fread(file.path(r, "estimates.csv")); S <- fread(file.path(r, "community_burden", "stagnation_network.csv"))
  B <- fread(file.path(r, "health_benchmarks", "h2s_2025_t101_sites_vs_benchmarks.csv")); EP <- fread(file.path(r, "community_burden", "burden_episodes.csv"))
  e <- function(tg) E[part == "B_cm8wind" & target == tg & regime == "transport" & period == "2025"]
  st <- S[grepl("^pooled", summary) & period == "Apr-Dec 2025" & window == "all hours" & regime == "stagnation"]
  nat <- E[part == "C_native5min" & target == "Hite" & period == "2025"]
  data.table(resolution_min = as.integer(a), hite = e("Hite")$site_median, hite_lo = e("Hite")$ci_lo, hite_hi = e("Hite")$ci_hi, refinery = e("Refinery")$site_median,
    refinery_lo = e("Refinery")$ci_lo, refinery_hi = e("Refinery")$ci_hi, hite_native = if (nrow(nat)) nat$site_median else NA_real_,
    stag_hours = st$share_of_hours, stag_enh = st$share_of_enh, stag_top5 = st$share_of_top5, stag_top1 = st$share_of_top1,
    cm8_hours_gt_rel_9of12 = B[site == "CM8" & stratum == "all" & benchmark == "OEHHA acute REL" & metric == "hours above"]$count,
    cm8_30min_gt_who = B[site == "CM8" & stratum == "all" & benchmark == "WHO odour-annoyance guideline"]$count,
    cm8_30min_gt_who_share = B[site == "CM8" & stratum == "all" & benchmark == "WHO odour-annoyance guideline"]$share,
    cm8_episodes_gt10_9of12 = EP[site == "CM8" & hourly_rule == "at least 9 of 12" & threshold == 10]$n_episodes,
    cm8_episodes_gt10_anyvalid = EP[site == "CM8" & hourly_rule == "any valid 5-min value" & threshold == 10]$n_episodes,
    cm8_episodes_gt10_9of12_night_start = EP[site == "CM8" & hourly_rule == "at least 9 of 12" & threshold == 10]$share_night_start,
    cm8_episodes_gt10_9of12_hours_stagnation = EP[site == "CM8" & hourly_rule == "at least 9 of 12" & threshold == 10]$share_hours_stagnation) }))
fwrite(HL, file.path(OUT, "headline_by_resolution.csv")); options(width = 250); print(HL)
# hours above the OEHHA acute REL at each T101 site, 2025: nine-of-twelve (step 131's rule) and any valid value, from clock-hour means of the native
# 5-min series (R/hourly.R; the published panel values are already trailing 1-h means, code audit 27 Dec 2026)
REL <- fread(file.path(REPO, "data", "reference", "health_benchmarks.csv"))[pollutant == "H2S" & benchmark_name == "OEHHA acute REL"]$value_ppb[1]
P0 <- apply_conc_exclusions(load_native()); y25 <- P0$t > as.POSIXct("2025-01-01", tz = TZ_MST) & P0$t <= as.POSIXct("2026-01-01", tz = TZ_MST)
HR <- rbindlist(lapply(c(5L, 10L, 20L, 60L), function(a) { H <- h2s_sensitivity(P0$h2s, P0$t, agg = a, excl = FALSE); hb <- floor((as.numeric(P0$t) - 1)/3600)
  rbindlist(lapply(T101_2025, function(s) { k <- y25 & site_instrument(s, P0$t - 1) == "T101"; d <- data.table(hb = hb[k], x = H[k, s])[, .(n = sum(is.finite(x)), m = mean(x, na.rm = TRUE)), by = hb]
    data.table(resolution_min = a, site = s, rel_ppb = REL, hours_9of12 = d[n >= 9, sum(m > REL)], hours_anyvalid = d[n >= 1, sum(m > REL)], valid_hours_9of12 = d[n >= 9, .N], valid_hours_anyvalid = d[n >= 1, .N]) })) }))
fwrite(HR, file.path(OUT, "t101_hours_above_rel.csv")); print(dcast(HR, site ~ resolution_min, value.var = c("hours_9of12", "hours_anyvalid")))
# repeated values in the native series (rough indicator of held values), T101 sites, 2025
N <- load_native(); k25 <- N$t > as.POSIXct("2025-01-01", tz = TZ_MST) & N$t <= as.POSIXct("2026-01-01", tz = TZ_MST)
RP <- rbindlist(lapply(T101_2025, function(s) { k <- which(k25 & site_instrument(s, N$t - 1) == "T101"); x <- N$h2s[k, s]; p <- c(NA, head(x, -1)); nz <- is.finite(x) & is.finite(p) & x > 0
  data.table(site = s, n_valid = sum(is.finite(x)), share_zero = mean(x[is.finite(x)] == 0), share_nonzero_repeat = mean(x[nz] == p[nz])) }))
fwrite(RP, file.path(OUT, "t101_repeats.csv")); print(RP)
L <- list(); for (i in seq_len(nrow(HL))) { a <- HL$resolution_min[i]; for (v in setdiff(names(HL), "resolution_min")) L[[sprintf("%s_%dmin", v, a)]] <- HL[[v]][i] }
for (i in seq_len(nrow(HR))) { L[[sprintf("%s_rel_9of12_%dmin", HR$site[i], HR$resolution_min[i])]] <- HR$hours_9of12[i]; L[[sprintf("%s_rel_anyvalid_%dmin", HR$site[i], HR$resolution_min[i])]] <- HR$hours_anyvalid[i] }
for (i in seq_len(nrow(RP))) L[[paste0(RP$site[i], "_share_repeat")]] <- RP$share_nonzero_repeat[i]
do.call(record, c(list("t101_aggregation"), L))
