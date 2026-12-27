# Step 129: descriptive statistics and openair plots of the data collected (owner's request, 19 Dec 2026: "time plots, time
# trends, polar plots for the data we collected, eg from openair package").
# Methods
#  - Hourly values throughout (hour-beginning label, MST): CCND H2S = mean of the 5-min panel values in the hour, kept when >= 9 of
#    12 are valid; Birch St = mean of 1-min values, kept when >= 45 of 60 are valid; Suncor and P66 open-path fenceline benzene =
#    mean of the 5-min path values, kept when >= 9 of 12 are valid. The concentration exclusions of R/config.R apply (CM3
#    30 Dec 2024 - 31 Jan 2025; CM8 20 Feb - 3 Mar 2025). Values are as reported (no instrument gain), so RAMP and T101 periods
#    are summarised separately: every CCND statistic is by site x segment, a segment being one row of
#    data/reference/ccnd_site_history.csv (one position and one instrument).
#  - (1) summary per site x segment x year: n hours, completeness (valid hours / hours in that year and segment), mean, median,
#    p95, p99, max, share of hours exactly 0, share <= 0.  Flags: RAMP (ENVEA sensors; held values and many exact zeros,
#    step 126), CM5 exactly-7.00 values from Jan 2025 (step 115), CM6 and CM9 not used in any estimate.
#  - (2) timePlot of hourly and monthly means, instrument changes and site moves marked (2023-10-01 CM5 move; 2025-01-01 T101
#    at CM1/CM2/CM6/CM7/CM10, CM2 and CM10 moves; 2025-03-13 CM9 move; 2025-04-02 T101 at CM8).
#  - (3) timeVariation (hour of day, day of week, month) for the RAMP era (2022-2024) and for Apr-Dec 2025 (every site in its
#    final configuration), and for Birch St.
#  - (4) TheilSen deseasonalised monthly trend (slope, 95% CI, p) for each site x segment with >= 24 months of valid monthly
#    means spanning >= 2 years; never across an instrument change or move (each segment is fitted on its own).
#  - (5) polarPlot (mean), polarFreq (weighted mean = contribution) and polarAnnulus (hour of day) of H2S with the CM8-scaled
#    regional wind (R/wind.R regional_wind, 1-h smoothing; hourly vector mean); site wind as a sensitivity (polarPlot only).
#    Birch St with Birch wind.
#  - (6) mobile surveys: per survey day x lab x window (day 06-19 MST / night): n points, median, p95, max of CH4 (CDPHE 5-s
#    file, as step 60; ppb) and H2S (1 Hz, as step 40) inside the study box; night workbook (step 69) the same way. Car
#    (LI-COR) transects: the per-transect table of step 71 (the 1-Hz car file is not on this machine). No polar plots for the
#    mobile data (no per-point independent wind).
# Inputs: data/processed (CCND, Birch), SUNCOR_FENCE_RDS (default suncor/processed/fenceline_5min.rds), P66_FENCE_CSV (default
# p66/data/p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz; local clock with DST, converted to MST), RAW_MOBILE and
# mobile_methane.csv beside it, NIGHT_XLSX (private). Outputs: results/descriptive_openair/ (CSV + PNG; aggregates only).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressPackageStartupMessages({ library(openair); library(ggplot2) })
OUT <- file.path(RESULTS, "descriptive_openair"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); T0 <- Sys.time()
SUNCOR_FENCE <- envpath("SUNCOR_FENCE_RDS", file.path(REPO, "suncor", "processed", "fenceline_5min.rds"))
P66_FENCE <- envpath("P66_FENCE_CSV", file.path(REPO, "p66", "data", "p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz"))
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
sig <- function(d) d[, lapply(.SD, function(x) if (is.double(x) && !inherits(x, c("Date", "POSIXct"))) signif(x, 4) else x)]
gmt_label <- function(tnum) .POSIXct(tnum - 7*3600, tz = "GMT")      # MST wall clock carried in a GMT POSIXct (openair works in GMT)
png_open <- function(f, w = 12, h = 8) png(file.path(OUT, f), width = w, height = h, units = "in", res = 200)
CHANGES <- as.POSIXct(c("2023-10-01", "2025-01-01", "2025-03-13", "2025-04-02"), tz = "GMT")

set.seed(129)   # timeVariation bootstraps its confidence intervals
# ---------------- hourly CCND H2S, segment labels, winds ----------------
P <- apply_conc_exclusions(load_panel()); W <- regional_wind(P, P$t)
hb <- floor((as.numeric(P$t) - 1)/3600)*3600                       # hour beginning (5-min stamps are interval ends)
H <- rbindlist(lapply(SITE_LIST, function(s) {
  d <- data.table(hb, x = P$h2s[, s], u = P$u[, s], v = P$v[, s], U = W$U, V = W$V)
  # H2S and regional wind: the hour-end value (clock-hour mean; R/hourly.R, code audit 27 Dec 2026); site wind: mean of its 5-min values
  d <- d[, .(n = if (is.finite(x[.N])) 12L else 0L, h2s = x[.N], su = mean(u, na.rm = TRUE), sv = mean(v, na.rm = TRUE), nw = sum(is.finite(u)),
             U = U[.N], V = V[.N]), by = hb]
  d[n < 9, h2s := NA][nw < 9, `:=`(su = NA, sv = NA)]
  for (k in c("h2s", "su", "sv", "U", "V")) set(d, which(is.nan(d[[k]])), k, NA)
  h <- site_hist(s); j <- findInterval(d$hb + 1, as.numeric(h$from_t)); j[j == 0] <- NA
  d[, `:=`(site = s, instrument = h$instrument[j], segment = sprintf("%s %s-%s", h$instrument[j], fifelse(is.na(h$from[j]), "start", h$from[j]), fifelse(is.na(h$to[j]), "end", h$to[j])))][] }))
H[, `:=`(date = gmt_label(hb), year = as.integer(format(gmt_label(hb), "%Y")))]
H[, `:=`(ws = sqrt(U^2 + V^2), wd = wind_from(U, V), ws_site = sqrt(su^2 + sv^2), wd_site = wind_from(su, sv))]
first_valid <- H[is.finite(h2s), .(t0 = min(hb)), by = site]; H <- merge(H, first_valid, by = "site")[hb >= t0][, t0 := NULL]

# ---------------- (1) summary table ----------------
flag <- function(site, instrument, year) paste(c(if (instrument == "RAMP") "RAMP/ENVEA sensor: held values and many exact zeros (step 126); reads ~0.70 of T101",
  if (site == "CM5" & year >= 2025) "CM5 reports exactly 7.00 ppb unusually often from Jan 2025 (step 115)",
  if (site == "CM3" & year %in% 2024:2025) "CM3 exactly 0 for most of Jun-Nov 2024; 30 Dec 2024 - 31 Jan 2025 excluded",
  if (site == "CM8" & year == 2025) "CM8 20 Feb - 3 Mar 2025 excluded", if (site %in% c("CM6", "CM9")) "not used in any estimate"), collapse = "; ")
S1 <- H[, .(hours_in_period = .N, n_hours = sum(is.finite(h2s)), mean = mean(h2s, na.rm = TRUE), median = median(h2s, na.rm = TRUE),
            p95 = quantile(h2s, .95, na.rm = TRUE, names = FALSE), p99 = quantile(h2s, .99, na.rm = TRUE, names = FALSE), max = max(h2s, na.rm = TRUE),
            share_exact_zero = mean(h2s[is.finite(h2s)] == 0), share_le0 = mean(h2s[is.finite(h2s)] <= 0)), by = .(site, instrument, segment, year)]
S1[, completeness := n_hours/hours_in_period][, flags := mapply(flag, site, instrument, year)]
b1 <- birch_load_1min(); b1[, hb := floor(as.numeric(t)/3600)*3600]   # 1-min stamps: minute beginning
BH <- b1[, .(n = sum(is.finite(h2s)), h2s = mean(h2s, na.rm = TRUE), u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE), nw = sum(is.finite(u))), by = hb]
BH[n < 45, h2s := NA][nw < 45, `:=`(u = NA, v = NA)]; for (k in c("h2s", "u", "v")) set(BH, which(is.nan(BH[[k]])), k, NA)
BH[, `:=`(date = gmt_label(hb), year = as.integer(format(gmt_label(hb), "%Y")), ws = sqrt(u^2 + v^2), wd = wind_from(u, v), site = "BIRCH", instrument = "T101", segment = "T101 (CDPHE Birch St)")]
S1 <- rbind(S1, BH[, .(hours_in_period = .N, n_hours = sum(is.finite(h2s)), mean = mean(h2s, na.rm = TRUE), median = median(h2s, na.rm = TRUE),
  p95 = quantile(h2s, .95, na.rm = TRUE, names = FALSE), p99 = quantile(h2s, .99, na.rm = TRUE, names = FALSE), max = max(h2s, na.rm = TRUE),
  share_exact_zero = mean(h2s[is.finite(h2s)] == 0), share_le0 = mean(h2s[is.finite(h2s)] <= 0), completeness = sum(is.finite(h2s))/.N, flags = ""), by = .(site, instrument, segment, year)], use.names = TRUE)
S1[, species := "h2s"][, unit := "ppb"]
# fenceline benzene (open path, 5-min -> hourly)
FB <- list()
if (file.exists(SUNCOR_FENCE)) {
  F <- as.data.table(readRDS(SUNCOR_FENCE))[, .(hb = floor((t_unix - 1)/300)*300, path, benz)]   # t_unix: 5-min stamp (MST)
  F[, hb := floor((as.numeric(readRDS(SUNCOR_FENCE)$t_mst) - 1)/3600)*3600]
  F <- F[, .(n = sum(is.finite(benz)), benz = mean(benz, na.rm = TRUE)), by = .(hb, path)][n >= 9]
  FB$suncor <- F[, .(facility = "Suncor (HB21-1189 open path)", path, hb, benz_lo = benz, benz_hi = benz, share_below_mdl = NA_real_)]
} else message("Suncor fenceline panel not found (SUNCOR_FENCE_RDS); skipped")
if (file.exists(P66_FENCE)) {
  G <- fread(P66_FENCE)[compound == "Benzene"]
  G[, t := as.POSIXct(datetime_local, tz = "America/Denver")]                      # local clock (DST) -> instant
  G[, hb := floor((as.numeric(t) - 1)/3600)*3600][, bd := is.na(conc_ppb_or_NA_if_below_MDL)]
  G <- G[, .(n = .N, benz_lo = mean(fifelse(bd, 0, conc_ppb_or_NA_if_below_MDL)), benz_hi = mean(fifelse(bd, mdl_ppb, conc_ppb_or_NA_if_below_MDL), na.rm = TRUE), share_below_mdl = mean(bd)), by = .(hb, path)][n >= 9]
  FB$p66 <- G[, .(facility = "Phillips 66 (UV-DOAS open path)", path = as.character(path), hb, benz_lo, benz_hi, share_below_mdl)]
} else message("P66 fenceline file not found (P66_FENCE_CSV); skipped")
FB <- rbindlist(FB)
if (nrow(FB)) {
  FB[, `:=`(year = as.integer(format(gmt_label(hb), "%Y")), date = gmt_label(hb))]
  S1f <- FB[, .(n_hours = .N, mean = mean(benz_lo), mean_below_mdl_at_mdl = mean(benz_hi), median = median(benz_lo), p95 = quantile(benz_lo, .95, names = FALSE),
                p99 = quantile(benz_lo, .99, names = FALSE), max = max(benz_lo), share_le0 = mean(benz_lo <= 0), share_5min_below_mdl = mean(share_below_mdl)), by = .(facility, path, year)]
  S1f[, `:=`(species = "benzene", unit = "ppb", flags = fifelse(grepl("Suncor", facility), "path-averaged open-path FTIR; negative values retained (instrument noise)",
                                                                "path-averaged UV-DOAS; below-MDL 5-min values as 0 (mean) or at the MDL (mean_below_mdl_at_mdl)"))]
  fwrite(sig(S1f), file.path(OUT, "fenceline_benzene_hourly_by_path_year.csv")); print(sig(S1f))
}
fwrite(sig(S1[, .(species, site, instrument, segment, year, hours_in_period, n_hours, completeness, mean, median, p95, p99, max, share_exact_zero, share_le0, unit, flags)]),
       file.path(OUT, "h2s_hourly_by_site_segment_year.csv"))
print(sig(S1[, .(site, segment, year, n_hours, completeness, mean, median, p95, p99, max, share_exact_zero)]), nrows = 200)

# ---------------- (2) time plots ----------------
wide <- dcast(H, date ~ site, value.var = "h2s")
png_open("timeplot_h2s_hourly.png", 12, 14)
timePlot(wide, pollutant = intersect(SITE_LIST, names(wide)), y.relation = "free", ylab = "H2S (ppb, hourly, as reported)", key = FALSE,
         ref.x = list(v = CHANGES, lty = 2, col = "red"), main = "CCND H2S, hourly (red: instrument changes and site moves)"); dev.off()
png_open("timeplot_h2s_monthly.png", 12, 14)
timePlot(wide, pollutant = intersect(SITE_LIST, names(wide)), avg.time = "month", data.thresh = 50, y.relation = "free", ylab = "H2S (ppb, monthly mean)", key = FALSE,
         ref.x = list(v = CHANGES, lty = 2, col = "red"), main = "CCND H2S, monthly means (>= 50% of hours)"); dev.off()
png_open("timeplot_birch_h2s.png", 12, 5)
timePlot(as.data.frame(BH[, .(date, BIRCH = h2s)]), pollutant = "BIRCH", avg.time = "day", data.thresh = 75, ylab = "H2S (ppb, daily mean)", main = "Birch St (CDPHE T101)"); dev.off()
if (nrow(FB)) {
  fw <- dcast(FB[, .(date, key = paste(sub(" .*", "", facility), "path", path), benz_lo)], date ~ key, value.var = "benz_lo")
  png_open("timeplot_fenceline_benzene_daily.png", 12, 12)
  timePlot(fw, pollutant = setdiff(names(fw), "date"), avg.time = "day", data.thresh = 75, y.relation = "free", key = FALSE, ylab = "benzene (ppb, daily mean, path-averaged)",
           main = "Fenceline open-path benzene, daily means"); dev.off()
}

# ---------------- (3) timeVariation ----------------
tv_save <- function(tv, tag) { for (k in c("hour", "day", "month")) { x <- as.data.table(tv$data[[k]]); fwrite(sig(x), file.path(OUT, sprintf("timevariation_%s_%s.csv", tag, k))) } }
PER <- list(ramp_2022_2024 = c("2022-01-01", "2025-01-01"), final_apr_dec_2025 = c("2025-04-02", "2026-01-01"))
PER_LAB <- c(ramp_2022_2024 = "2022-2024 (RAMP sensors, original positions)", final_apr_dec_2025 = "2 Apr - 31 Dec 2025 (final instruments and positions)")
for (nm in names(PER)) {
  w <- wide[date >= as.POSIXct(PER[[nm]][1], tz = "GMT") & date < as.POSIXct(PER[[nm]][2], tz = "GMT")]
  ss <- names(which(colSums(is.finite(as.matrix(w[, -1]))) > 1000))
  png_open(sprintf("timevariation_h2s_%s.png", nm), 14, 9)
  tv <- timeVariation(as.data.frame(w), pollutant = ss, ylab = "H2S (ppb)", main = sprintf("CCND H2S, %s", PER_LAB[[nm]])); dev.off(); tv_save(tv, nm)
}
png_open("timevariation_h2s_birch.png", 12, 8)
tv <- timeVariation(as.data.frame(BH[is.finite(h2s), .(date, BIRCH = h2s)]), pollutant = "BIRCH", ylab = "H2S (ppb)", main = "Birch St H2S, Oct 2025 - Jun 2026"); dev.off(); tv_save(tv, "birch")
if (nrow(FB)) for (f in unique(FB$facility)) {
  w <- dcast(FB[facility == f, .(date, path = paste("path", path), benz_lo)], date ~ path, value.var = "benz_lo"); tag <- tolower(sub(" .*", "", f))
  png_open(sprintf("timevariation_benzene_%s.png", tag), 14, 9)
  tv <- timeVariation(as.data.frame(w), pollutant = setdiff(names(w), "date"), ylab = "benzene (ppb)", main = paste(f, "benzene")); dev.off(); tv_save(tv, paste0("benzene_", tag))
}

# ---------------- (4) TheilSen trends within segments ----------------
# RAMP segments running into 2025 (CM3, CM4, CM5, CM9 before its move, CM8 to Apr): the RAMP baseline steps up in 2025 (step 115),
# so each is also fitted on 2021-2024 only ("to 2024-12-31"), where the step is absent.
U <- split(H, by = c("site", "segment"))
U <- c(U, lapply(Filter(function(d) d$instrument[1] == "RAMP" && max(d$date) >= as.POSIXct("2025-02-01", tz = "GMT") && min(d$date) < as.POSIXct("2023-01-01", tz = "GMT"), U),
                 function(d) d[date < as.POSIXct("2025-01-01", tz = "GMT")][, segment := paste(segment, "(to 2024-12-31)")]))
TS <- rbindlist(lapply(U, function(d) {
  mo <- d[, .(v = if (mean(is.finite(h2s)) >= 0.5) mean(h2s, na.rm = TRUE) else NA_real_), by = .(m = format(date, "%Y-%m"))][is.finite(v)]
  span <- if (nrow(mo)) (as.numeric(substr(max(mo$m), 1, 4)) - as.numeric(substr(min(mo$m), 1, 4)))*12 + as.numeric(substr(max(mo$m), 6, 7)) - as.numeric(substr(min(mo$m), 6, 7)) + 1 else 0
  base <- data.table(site = d$site[1], segment = d$segment[1], months_valid = nrow(mo), span_months = span, first_month = min(mo$m), last_month = max(mo$m))
  if (nrow(mo) < 24 || span < 24) return(base[, `:=`(fitted = FALSE, note = "fewer than 24 valid months or span < 2 years")])
  r <- tryCatch({ x <- TheilSen(as.data.frame(d[, .(date, h2s)]), pollutant = "h2s", deseason = TRUE, avg.time = "month", data.thresh = 50, plot = FALSE, silent = TRUE)
                  as.data.table(x$data$res2)[1] }, error = function(e) { message(d$site[1], " ", d$segment[1], ": ", conditionMessage(e)); NULL })
  if (is.null(r)) return(base[, `:=`(fitted = FALSE, note = "TheilSen failed")])
  cbind(base, data.table(fitted = TRUE, note = "", slope_ppb_per_yr = r$slope, lower = r$lower, upper = r$upper, p = r$p)) }), fill = TRUE)   # % slopes omitted: baselines near 0
TS[, flags := mapply(function(s, g) paste(c(flag(s, sub(" .*", "", g), if (grepl("end$", g)) 2025L else 2024L),
  if (grepl("^RAMP", g) && !grepl("to 2024-12-31", g) && !grepl("-(2025-01-01|2023-10-01)$", g)) "includes 2025, when the RAMP baseline steps up (step 115): the slope reflects that step, not a gradual trend; see the to-2024 fit"), collapse = "; "), site, segment)]
fwrite(sig(TS), file.path(OUT, "h2s_theilsen_by_segment.csv")); print(sig(TS))
fitd <- TS[fitted == TRUE & !grepl("to 2024-12-31", segment), paste(site, segment)]
if (length(fitd)) {
  Ht <- H[paste(site, segment) %in% fitd, .(date, h2s, seg = paste(site, segment))]
  png_open("theilsen_h2s_by_segment.png", 14, 10)
  tryCatch(TheilSen(as.data.frame(Ht), pollutant = "h2s", type = "seg", deseason = TRUE, avg.time = "month", data.thresh = 50, ylab = "H2S (ppb, deseasonalised monthly)",
                    main = "Theil-Sen trends within each site x instrument/position segment", date.breaks = 4, date.format = "%Y", silent = TRUE), error = function(e) message("TheilSen figure: ", conditionMessage(e)))
  dev.off()
}

# ---------------- (5) polar plots ----------------
for (nm in names(PER)) {
  d <- as.data.frame(H[date >= as.POSIXct(PER[[nm]][1], tz = "GMT") & date < as.POSIXct(PER[[nm]][2], tz = "GMT") & is.finite(h2s) & is.finite(ws), .(date, site = factor(site, SITE_LIST), h2s, ws, wd)])
  png_open(sprintf("polarplot_h2s_regional_wind_%s.png", nm), 14, 10); polarPlot(d, pollutant = "h2s", type = "site", main = sprintf("H2S mean, CM8-scaled regional wind, %s", PER_LAB[[nm]])); dev.off()
  png_open(sprintf("polarfreq_h2s_regional_wind_%s.png", nm), 14, 10); polarFreq(d, pollutant = "h2s", statistic = "weighted.mean", type = "site", main = sprintf("H2S contribution (weighted mean), %s", PER_LAB[[nm]])); dev.off()
  png_open(sprintf("polarannulus_h2s_hour_%s.png", nm), 14, 10); polarAnnulus(d, pollutant = "h2s", period = "hour", type = "site", main = sprintf("H2S by hour of day and wind direction, %s", PER_LAB[[nm]])); dev.off()
  ds <- as.data.frame(H[date >= as.POSIXct(PER[[nm]][1], tz = "GMT") & date < as.POSIXct(PER[[nm]][2], tz = "GMT") & is.finite(h2s) & is.finite(ws_site), .(date, site = factor(site, SITE_LIST), h2s, ws = ws_site, wd = wd_site)])
  png_open(sprintf("polarplot_h2s_site_wind_%s.png", nm), 14, 10); polarPlot(ds, pollutant = "h2s", type = "site", main = sprintf("H2S mean, each site's own wind, vanes NOT corrected (CM2 70-90 deg off from Apr 2025)\n%s", PER_LAB[[nm]])); dev.off()
}
db <- as.data.frame(BH[is.finite(h2s) & is.finite(ws), .(date, h2s, ws, wd)])
png_open("polar_birch_h2s.png", 15, 5); par(mfrow = c(1, 3))
p1 <- polarPlot(db, pollutant = "h2s", main = "Birch St H2S mean", plot = FALSE); p2 <- polarFreq(db, pollutant = "h2s", statistic = "weighted.mean", main = "contribution", plot = FALSE)
p3 <- polarAnnulus(db, pollutant = "h2s", period = "hour", main = "by hour", plot = FALSE)
print(p1$plot, split = c(1, 1, 3, 1), more = TRUE); print(p2$plot, split = c(2, 1, 3, 1), more = TRUE); print(p3$plot, split = c(3, 1, 3, 1)); dev.off()
# wind-sector table behind the polar plots: mean H2S and share of the site's cumulative H2S by 30-deg sector (regional wind)
SEC <- rbind(H[is.finite(h2s) & is.finite(ws), .(site, period = fifelse(date < as.POSIXct("2025-01-01", tz = "GMT"), "2022-2024 RAMP era", fifelse(date >= as.POSIXct("2025-04-02", tz = "GMT"), "Apr-Dec 2025", "Jan-Apr 2025")), h2s, ws, wd)],
             BH[is.finite(h2s) & is.finite(ws), .(site, period = "Oct 2025 - Jun 2026", h2s, ws, wd)])[!(period == "2022-2024 RAMP era" & site != "BIRCH" & FALSE)]
SEC[, sector := (round(wd/30) %% 12)*30][ws < TRANSPORT_MIN_WS, sector := NA]
SEC <- SEC[, .(hours = .N, mean_h2s = mean(h2s), sum_h2s = sum(h2s)), by = .(site, period, sector)][, `:=`(share_hours = hours/sum(hours), share_cum_h2s = sum_h2s/sum(sum_h2s)), by = .(site, period)]
fwrite(sig(SEC[order(site, period, sector)][, sum_h2s := NULL]), file.path(OUT, "h2s_by_wind_sector.csv"))

# ---------------- (6) mobile surveys: per survey day ----------------
day_stats <- function(d, var, lab) d[is.finite(get(var)), .(species = lab, n_points = .N, median = median(get(var)), p95 = quantile(get(var), .95, names = FALSE), max = max(get(var))), by = .(date, lab_id, window)]
MB <- list()
mfile <- file.path(dirname(RAW_MOBILE), "mobile_methane.csv")
if (file.exists(mfile)) {
  C <- fread(mfile, select = c("Asset", "date", "ch4_ppm", "Latitude", "Longitude"), colClasses = list(character = "date"))[is.finite(ch4_ppm)]
  C[, t := as.POSIXct(substr(date, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST)]                    # "Z" stamps are the MST wall clock (step 60)
  C <- C[in_bbox(Latitude, Longitude)][, `:=`(ch4 = 1000*ch4_ppm, date = as.Date(format(t, "%Y-%m-%d", tz = TZ_MST)), lab_id = Asset,
                                              window = fifelse(as.integer(format(t, "%H", tz = TZ_MST)) %between% c(6, 18), "day", "night"))]
  MB$ch4 <- day_stats(C, "ch4", "CH4 (ppb, CDPHE Picarro, daytime labs)")[, source := "CDPHE mobile labs"]
} else message("mobile_methane.csv not found; CH4 per-day table skipped")
if (file.exists(RAW_MOBILE)) {
  M <- mobile_load()[in_bbox(Latitude, Longitude)]
  M[, `:=`(h2s = Hydrogen_Sulfide_ppb, date = as.Date(format(t, "%Y-%m-%d", tz = TZ_MST)), lab_id = Asset, window = fifelse(as.integer(format(t, "%H", tz = TZ_MST)) %between% c(6, 18), "day", "night"))]
  MB$h2s <- day_stats(M, "h2s", "H2S (ppb, CDPHE, 1 Hz)")[, source := "CDPHE mobile labs"]; rm(M); gc()
} else message("RAW_MOBILE not found; mobile H2S per-day table skipped")
if (file.exists(NIGHT_XLSX)) {
  NM <- c("Asset", "time", "hcn", "hcn_f", "h2s", "h2s_f", "benz", "benz_f", "tol", "tol_f", "tmb", "tmb_f", "xyl", "xyl_f", "ch4", "ch4_f", "lat", "lon", "gps_f", "ws_mph", "wd", "rh", "p_mb", "t_F", "met_f")
  SH <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE)
  N <- rbindlist(lapply(SH, function(sh) { x <- suppressWarnings(as.data.table(readxl::read_excel(NIGHT_XLSX, sheet = sh, guess_max = 1e5))); stopifnot(ncol(x) == length(NM)); setnames(x, NM)
    x[, .(t = as.POSIXct(substr(time, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST), Asset, h2s = as.numeric(h2s), ch4 = 1000*as.numeric(ch4), survey = sh)] }))
  N[, `:=`(date = as.Date(gsub("\\.", "-", survey)), lab_id = Asset, window = "night survey")]
  MB$night_ch4 <- day_stats(N, "ch4", "CH4 (ppb, CDPHE night survey)")[, source := "CDPHE night surveys"]
  MB$night_h2s <- day_stats(N, "h2s", "H2S (ppb, CDPHE night survey)")[, source := "CDPHE night surveys"]
} else message("night workbook not found (NIGHT_XLSX); night surveys skipped")
MB <- rbindlist(MB)
if (nrow(MB)) {
  fwrite(sig(MB[order(species, date, lab_id, window)]), file.path(OUT, "mobile_by_survey_day.csv"))
  MS <- MB[, .(survey_days = uniqueN(date), lab_days = .N, points = sum(n_points), median_of_daily_medians = median(median), median_daily_p95 = median(p95),
               max = max(max), date_of_max = as.character(date[which.max(max)])), by = .(source, species, window)]
  fwrite(sig(MS), file.path(OUT, "mobile_survey_summary.csv")); print(sig(MS))
  g <- ggplot(MB, aes(date, p95, colour = window)) + geom_linerange(aes(ymin = median, ymax = max), alpha = .5) + geom_point(size = 1) +
    facet_wrap(~ species, ncol = 1, scales = "free_y") + scale_y_log10() + theme_bw() +
    labs(x = NULL, y = "per survey day: point = p95, line = median to max (log scale)", colour = NULL, title = "CDPHE mobile surveys inside the study box, per survey day and lab")
  ggsave(file.path(OUT, "mobile_by_survey_day.png"), g, width = 12, height = 10, dpi = 200)
}
car <- file.path(RESULTS, "methane", "methane_car_flux_transects.csv")
if (file.exists(car)) { K <- fread(car)[variant == variant[1], .(drive, time_mst, seconds, station, U, background_ppb, peak_dch4_ppb, crosses_axis, ethane_free, Q_kg_hr)]
  fwrite(K, file.path(OUT, "car_transects_by_drive.csv")); print(K) }

# ---------------- key numbers ----------------
g <- function(s, yr, col) { x <- S1[site == s & year == yr][[col]]; if (length(x)) x[1] else NA_real_ }
record("descriptive_openair",
  birch_h2s_hours = sum(S1[site == "BIRCH"]$n_hours), birch_h2s_p99_2025 = g("BIRCH", 2025, "p99"), birch_h2s_max = max(S1[site == "BIRCH"]$max),
  ccnd_share_exact_zero_ramp_2024_median = median(S1[instrument == "RAMP" & year == 2024]$share_exact_zero),
  ccnd_share_exact_zero_t101_2025_median = median(S1[instrument == "T101" & year == 2025 & site != "BIRCH"]$share_exact_zero),
  theilsen_segments_fitted = sum(TS$fitted), theilsen_segments_p_lt_0.05 = sum(TS$fitted & TS$p < 0.05, na.rm = TRUE))
cat(sprintf("step 129 done in %.1f min\n", as.numeric(difftime(Sys.time(), T0, units = "mins"))))
