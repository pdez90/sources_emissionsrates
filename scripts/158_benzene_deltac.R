# Step 158: the regulatory benzene quantity at the Suncor fence (owner's pre-submission review, 21 Dec 2026). EPA's refinery action level (9 ug/m3,
# 40 CFR 63.658) applies to the annual average of delta-c, the highest minus the lowest fenceline sample in each two-week period, not to any one sampler's
# annual mean. Computed here from the sampler record (suncor/ step 07/combined: EIP 2018-2022, WebFIRE CEDRI reports from June 2022) and compared
# with the delta-c the facility itself reported in its CEDRI period sheets (PeriodAvg, AnnualAvg; June 2022 - September 2026).
# FIXED BEFORE THE RESULT WAS SEEN
#   dc = max - min over regular monitors with a valid result; rolling annual average = mean of the 26 most recent periods (only windows with 26 periods).
#   Variant "dup_avg" (WebFIRE periods only): a regular monitor and its co-located duplicate are averaged before max - min.
#   Not applied (not in the public record): any site-specific monitoring plan correction for near-field sources; detection-limit substitution (the
#   WebFIRE record flags no regular-monitor result below detection, and the EIP record carries no flags).
# Env: M325_TAG (sensitivity tag for output folder and keys), SUNCOR_M325_CSV (combined samples), SUNCOR_M325_WEBFIRE (WebFIRE samples incl. duplicates), SUNCOR_M325_PERIODS (facility period sheet).
# Output: results/benzene_deltac/ (deltac_by_period.csv, deltac_summary.csv); keys benzene_deltac.*
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
library(data.table); M325_TAG <- envpath("M325_TAG", ""); OUT <- file.path(RESULTS, paste0("benzene_deltac", M325_TAG)); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
F1 <- envpath("SUNCOR_M325_CSV", file.path(REPO, "suncor", "results", "method325_benzene_samples_combined_webfire2026.csv")); D1 <- dirname(F1)
F2 <- envpath("SUNCOR_M325_WEBFIRE", file.path(D1, "method325_benzene_samples_webfire2026.csv")); F3 <- envpath("SUNCOR_M325_PERIODS", file.path(D1, "method325_periods_webfire2026.csv")); stopifnot(file.exists(F1), file.exists(F2), file.exists(F3))
S <- fread(F1)[SamplerType == "Regular Monitor" & skipped == "no" & is.finite(benz)]
DC <- S[, .(n = .N, dc = max(benz) - min(benz), hi = SamplerName[which.max(benz)], lo = SamplerName[which.min(benz)]), by = .(PeriodId, start = as.IDate(start))][order(start)]
DC[, dc_rolling26 := frollmean(dc, 26)]
W <- fread(F2)[SamplerType %in% c("Regular Monitor", "Duplicate") & skipped == "no" & is.finite(benz)]
DD <- W[, .(benz = mean(benz)), by = .(PeriodId, SamplerName)][, .(dc_dup_avg = max(benz) - min(benz)), by = PeriodId]
P <- fread(F3)[, .(PeriodId, facility_dc_period = dc_period, facility_dc_annual = dc_annual)]
DC <- merge(merge(DC, DD, by = "PeriodId", all.x = TRUE), P, by = "PeriodId", all.x = TRUE)[order(start)]
DC[, diff_vs_facility := dc - facility_dc_period]; fwrite(DC, file.path(OUT, "deltac_by_period.csv"))
R <- DC[is.finite(dc_rolling26)]; k <- which.max(R$dc_rolling26); m <- DC[is.finite(facility_dc_period)]
SM <- data.table(periods = nrow(DC), first = min(DC$start), last = max(DC$start), samplers_median = median(DC$n), dc_period_median = median(DC$dc), dc_period_max = max(DC$dc),
  rolling_windows = nrow(R), rolling_min = min(R$dc_rolling26), rolling_max = max(R$dc_rolling26), rolling_max_end = R$start[k], rolling_latest = R$dc_rolling26[nrow(R)], rolling_latest_end = R$start[nrow(R)],
  windows_above_9 = sum(R$dc_rolling26 > 9), action_level = 9, share_periods_hi_in_FL6_7_8_10 = mean(DC$hi %in% c("FL6", "FL7", "FL8", "FL10")),
  facility_periods = nrow(m), facility_match_within_0.01 = mean(abs(m$diff_vs_facility) < 0.011), facility_median_abs_diff = median(abs(m$diff_vs_facility)),
  facility_annual_reported_min = min(m$facility_dc_annual, na.rm = TRUE), facility_annual_reported_max = max(m$facility_dc_annual, na.rm = TRUE),
  dup_avg_median_change = median(m$dc_dup_avg - m$dc, na.rm = TRUE), dup_avg_match_facility = mean(abs(m$dc_dup_avg - m$facility_dc_period) < 0.011, na.rm = TRUE))
fwrite(SM, file.path(OUT, "deltac_summary.csv")); print(t(SM))
print(DC[, .(year = year(start), dc, dc_rolling26)][, .(periods = .N, mean_dc = mean(dc), max_rolling = suppressWarnings(max(dc_rolling26, na.rm = TRUE))), by = year])
print(m[abs(diff_vs_facility) >= 0.011, .(PeriodId, n, dc, dc_dup_avg, facility_dc_period)])
do.call(record, c(list(paste0("benzene_deltac", M325_TAG)), as.list(SM[, .(periods, rolling_windows, rolling_min, rolling_max, rolling_max_end = as.character(rolling_max_end), rolling_latest, rolling_latest_end = as.character(rolling_latest_end),
  windows_above_9, dc_period_median, dc_period_max, share_periods_hi_in_FL6_7_8_10, facility_periods, facility_match_within_0.01, facility_annual_reported_min, facility_annual_reported_max)])))
