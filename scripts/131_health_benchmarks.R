# Step 131: measured concentrations against health benchmarks (owner's request, 19 Dec 2026: "use these values to compare
# against concentration benchmarks for health effects to give readers an idea of the severity").
# Methods
#  - Benchmarks: data/reference/health_benchmarks.csv (each value read from its primary source on 19 Dec 2026, URL per row;
#    ug/m3 -> ppb at 25 C, 1 atm). Each benchmark is compared only with a measured statistic on its own averaging time:
#      1-h benchmarks (OEHHA acute REL, CARB 1-h standard) -> hourly means;
#      30-min WHO odour guideline and odour thresholds -> hourly means (a lower bound: a 30-min or instantaneous value can exceed
#        the threshold within an hour whose mean does not);
#      24-h (WHO guideline) and acute MRL (1-14 days) -> daily means (>= 18 valid hours);
#      intermediate MRL (15-364 days) -> highest calendar-month mean (>= 75% of hours);
#      chronic (IRIS RfC, OEHHA chronic REL, Colorado benchmark, chronic MRL) -> annual means (>= 75% of hours).
#    A 1-h maximum is never compared with a chronic benchmark.
#  - H2S, 2025 (primary): the step-106 hourly frame (CCND CM1-CM10 2025 with CM8-scaled regional wind, CM8 before Apr 2025
#    masked; Birch St Oct 2025 - Jun 2026 with Birch wind; CCND values divided by the instrument gain, 0.70 for RAMP, 1 for T101).
#    Strata: all hours; stagnation / transport / variable (step 106 regimes); day (08-18 MST) / night.
#  - H2S, all years: hourly means of the 5-min panel (>= 9 of 12), as reported and gain-corrected, by site x year.
#  - Reliability flags: RAMP units (gain uncertain, held values, many exact zeros), CM3 30 Dec 2024 - 31 Jan 2025 (excluded),
#    CM5 exactly-7.00 values from Jan 2025, CM6 and CM9 (not used in estimates).
#  - Benzene: Suncor Method 325 two-week samplers (combined EIP + WebFIRE record through Sep 2026; ug/m3): annual mean per
#    sampler against the chronic benchmarks, with the implied lifetime cancer risk (annual mean x IRIS unit risk
#    2.2e-6 - 7.8e-6 per ug/m3) - FENCELINE, not residential exposure; the 9 ug/m3 action level against the annual mean of the
#    per-period delta-c (highest minus lowest sampler; no site-specific corrections, so an approximation of the rule's value).
#    CCND benzene (community sites, hourly): hourly vs OEHHA acute REL, rolling 8-h means vs OEHHA 8-h REL, annual means vs
#    chronic. Open-path fenceline (Suncor FTIR, P66 UV-DOAS): hourly path averages vs the acute REL (path averages understate
#    point peaks) and period means vs chronic, labelled as fenceline.
#  - Methane: highest mobile value (CDPHE daytime labs, night surveys) against the lower explosive limit (5% by volume) only.
# Outputs: results/health_benchmarks/health_benchmark_comparison.csv (+ supporting CSVs), health_benchmarks_summary.png.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressPackageStartupMessages({ library(ggplot2); library(patchwork) })
OUT <- file.path(RESULTS, "health_benchmarks"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
SUNCOR_M325 <- envpath("SUNCOR_M325_CSV", file.path(REPO, "suncor", "results", "method325_benzene_samples_combined.csv"))
SUNCOR_FENCE <- envpath("SUNCOR_FENCE_RDS", file.path(REPO, "suncor", "processed", "fenceline_5min.rds"))
P66_FENCE <- envpath("P66_FENCE_CSV", file.path(REPO, "p66", "data", "p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz"))
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
BM <- fread(file.path(REPO, "data", "reference", "health_benchmarks.csv"))
bm <- function(pol, name, k = 1) BM[pollutant == pol & benchmark_name == name]$value_ppb[k]
sig <- function(d) d[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)]
flag_site <- function(site, instrument) paste(c(if (instrument %in% "RAMP") "RAMP sensor: gain 0.70 applied, uncertain; held values and many exact zeros",
  if (site == "CM5") "CM5 exactly-7.00 values from Jan 2025", if (site == "CM3") "CM3 30 Dec 2024 - 31 Jan 2025 excluded",
  if (site %in% c("CM6", "CM9")) "not used in estimates"), collapse = "; ")
ROWS <- list(); add <- function(...) ROWS[[length(ROWS) + 1]] <<- data.table(...)

# ---------------- H2S benchmarks (ppb) ----------------
HB1 <- c("OEHHA acute REL" = bm("H2S", "OEHHA acute REL"), "California ambient air quality standard" = bm("H2S", "California ambient air quality standard"))
HB30 <- c("WHO odour-annoyance guideline" = bm("H2S", "WHO odour-annoyance guideline"), "ATSDR odour threshold" = bm("H2S", "ATSDR odour threshold"),
          "CARB average odour detection threshold (low end)" = bm("H2S", "CARB average odour detection threshold (range)", 1))
HB24 <- c("WHO air quality guideline" = bm("H2S", "WHO air quality guideline"), "ATSDR acute inhalation MRL" = bm("H2S", "ATSDR acute inhalation MRL"))
HBI <- c("ATSDR intermediate inhalation MRL" = bm("H2S", "ATSDR intermediate inhalation MRL"))
HBC <- c("EPA IRIS RfC" = bm("H2S", "EPA IRIS RfC"), "Colorado chronic health-protective benchmark (non-cancer)" = bm("H2S", "Colorado chronic health-protective benchmark (non-cancer)"),
         "OEHHA chronic REL" = bm("H2S", "OEHHA chronic REL"))
stopifnot(all(is.finite(c(HB1, HB30, HB24, HBI, HBC))))

# ---- 2025 primary frame (step 106) ----
H <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period %in% c("2025", "Oct 2025 - Jun 2026")]
H[, instrument := fifelse(site == "BIRCH", "T101", vapply(seq_len(.N), function(i) NA_character_, ""))]
for (s in setdiff(unique(H$site), "BIRCH")) H[site == s, instrument := site_at(s, t - 1800)$instrument]
H[, day_d := as.Date(format(t - 1800, "%Y-%m-%d", tz = TZ_MST))][, mon := format(t - 1800, "%Y-%m", tz = TZ_MST)]
strata <- list(all = quote(TRUE), stagnation = quote(regime == "stagnation"), transport = quote(regime == "transport"), variable = quote(regime == "variable"),
               day = quote(day == TRUE), night = quote(day == FALSE))
for (s in unique(H$site)) { d <- H[site == s]; per <- d$period[1]; fl <- flag_site(s, if (any(d$instrument == "RAMP", na.rm = TRUE)) "RAMP" else "T101")
  for (st in names(strata)) { x <- d[eval(strata[[st]])]
    for (b in names(c(HB1, HB30))) { v <- c(HB1, HB30)[[b]]; ex <- x$obs > v
      add(pollutant = "H2S", data = "CCND/Birch hourly, gain-corrected", site = s, period = per, stratum = st, benchmark = b, benchmark_ppb = v,
          averaging = if (b %in% names(HB1)) "1 h" else "1 h (lower bound for 30-min/instantaneous)", metric = "hours above", n = nrow(x), count = sum(ex), share = mean(ex),
          value = if (nrow(x)) max(x$obs) else NA_real_, value_label = "max hourly mean (ppb)", flag = fl) } }
  dd <- d[, .(v = if (.N >= 18) mean(obs) else NA_real_), by = day_d][is.finite(v)]
  for (b in names(HB24)) add(pollutant = "H2S", data = "CCND/Birch daily means, gain-corrected", site = s, period = per, stratum = "all", benchmark = b, benchmark_ppb = HB24[[b]],
                             averaging = "24 h", metric = "days above", n = nrow(dd), count = sum(dd$v > HB24[[b]]), share = mean(dd$v > HB24[[b]]), value = max(dd$v), value_label = "max daily mean (ppb)", flag = fl)
  mm <- d[, .(v = if (.N >= 0.75*24*28) mean(obs) else NA_real_), by = mon][is.finite(v)]
  add(pollutant = "H2S", data = "CCND/Birch monthly means, gain-corrected", site = s, period = per, stratum = "all", benchmark = names(HBI), benchmark_ppb = HBI[[1]], averaging = "intermediate (month)",
      metric = "months above", n = nrow(mm), count = sum(mm$v > HBI[[1]]), share = mean(mm$v > HBI[[1]]), value = if (nrow(mm)) max(mm$v) else NA_real_, value_label = "max monthly mean (ppb)", flag = fl)
  am <- mean(d$obs); cov <- nrow(d)/(if (s == "BIRCH") 24*273 else 24*365)
  for (b in names(HBC)) add(pollutant = "H2S", data = "CCND/Birch period mean, gain-corrected", site = s, period = per, stratum = "all", benchmark = b, benchmark_ppb = HBC[[b]],
                            averaging = "chronic (period mean)", metric = "period mean / benchmark", n = nrow(d), count = NA_integer_, share = cov, value = am/HBC[[b]],
                            value_label = sprintf("period mean %.2f ppb; share = hour coverage", am), flag = paste0(fl, if (cov < 0.75) "; coverage < 75%" else "")) }

# ---- all years: as reported and gain-corrected ----
P <- apply_conc_exclusions(load_panel()); hb <- floor((as.numeric(P$t) - 1)/3600)*3600
A <- rbindlist(lapply(SITE_LIST, function(s) { d <- data.table(hb, x = P$h2s[, s])[, .(n = sum(is.finite(x)), x = mean(x, na.rm = TRUE)), by = hb][n >= 9]
  d[, `:=`(site = s, instrument = site_at(s, .POSIXct(hb + 1, tz = TZ_MST))$instrument, year = as.integer(format(.POSIXct(hb, tz = TZ_MST), "%Y")))]
  d[, g := fifelse(instrument == "RAMP", CCND_GAIN, 1)][] }))
AY <- A[, .(hours = .N, coverage = .N/(24*365), mean_reported = mean(x), mean_gain_corrected = mean(x/g), hours_gt_acute_rel_reported = sum(x > HB1[[1]]),
            hours_gt_acute_rel_gain = sum(x/g > HB1[[1]]), hours_gt_who_odour_gain = sum(x/g > HB30[[1]]), max_hourly_gain = max(x/g)), by = .(site, year, instrument)]
AY[, `:=`(ratio_to_IRIS_RfC_gain = mean_gain_corrected/HBC[["EPA IRIS RfC"]], ratio_to_OEHHA_chronic_gain = mean_gain_corrected/HBC[["OEHHA chronic REL"]],
          flag = mapply(flag_site, site, instrument))]
fwrite(sig(AY[order(site, year, instrument)]), file.path(OUT, "h2s_site_year_vs_benchmarks.csv")); print(sig(AY[order(site, year)]), nrows = 100)

# ---------------- benzene ----------------
UG <- 78.11/24.45                                                     # ug/m3 per ppb
BC_ug <- c("Colorado cancer benchmark (1e-6)" = 0.13, "IRIS 1e-5 risk, low end" = 1.3, "IRIS 1e-5 risk, high end" = 4.5, "OEHHA chronic REL / Colorado non-cancer" = 3,
           "ATSDR chronic MRL (draft)" = bm("benzene", "ATSDR chronic inhalation MRL")*UG, "EPA IRIS RfC" = 30)
stopifnot(BM[pollutant == "benzene" & benchmark_name == "Colorado chronic health-protective benchmark (cancer)"]$value == 0.13,
          BM[pollutant == "benzene" & benchmark_name == "OEHHA chronic REL"]$value == 3, BM[pollutant == "benzene" & benchmark_name == "EPA IRIS RfC"]$value == 30)
IUR <- BM[pollutant == "benzene" & benchmark_name == "EPA IRIS inhalation unit risk (range)"]$value
if (file.exists(SUNCOR_M325)) {
  S <- fread(SUNCOR_M325)[skipped == "no" & is.finite(benz)][, year := as.integer(substr(start, 1, 4))]
  SY <- S[, .(periods = .N, mean_ug = mean(benz), max_period_ug = max(benz)), by = .(sampler = SamplerName, year)]
  SY[, `:=`(risk_low = mean_ug*min(IUR), risk_high = mean_ug*max(IUR))]
  for (b in names(BC_ug)) SY[, (paste0("ratio_", gsub("[^A-Za-z0-9]+", "_", b))) := mean_ug/BC_ug[[b]]]
  SY[, note := "fenceline sampler (refinery boundary): not residential exposure; risk = annual mean x IRIS unit risk, as if breathed for a lifetime"]
  fwrite(sig(SY[order(year, sampler)]), file.path(OUT, "benzene_m325_sampler_year.csv"))
  DC <- S[, .(dc = max(benz) - min(benz), n = .N), by = .(PeriodId, start)][order(start)][, year := as.integer(substr(start, 1, 4))]
  DC[, dc_rolling26 := frollmean(dc, 26)]
  DY <- DC[, .(periods = .N, mean_dc = mean(dc), max_rolling26 = max(dc_rolling26, na.rm = TRUE)), by = year][, action_level_ug := 9]
  fwrite(sig(DY), file.path(OUT, "benzene_m325_deltac_vs_action_level.csv")); print(sig(DY))
  for (b in names(BC_ug)) { x <- SY[, .(above = sum(mean_ug > BC_ug[[b]]), n = .N)]
    add(pollutant = "benzene", data = "Suncor Method 325 fenceline samplers (2-week), annual means", site = "all samplers", period = sprintf("%d-%d", min(SY$year), max(SY$year)), stratum = "all",
        benchmark = b, benchmark_ppb = BC_ug[[b]]/UG, averaging = "chronic (annual mean)", metric = "sampler-years above", n = x$n, count = x$above, share = x$above/x$n,
        value = max(SY$mean_ug), value_label = "highest sampler annual mean (ug/m3)", flag = "fenceline, not residential") }
  add(pollutant = "benzene", data = "Suncor Method 325 delta-c (max - min sampler per period)", site = "facility", period = sprintf("%d-%d", min(DC$year), max(DC$year)), stratum = "all",
      benchmark = "EPA refinery fenceline action level (not health-based)", benchmark_ppb = 9/UG, averaging = "rolling 26 periods", metric = "rolling annual delta-c above 9 ug/m3 (periods)",
      n = sum(is.finite(DC$dc_rolling26)), count = sum(DC$dc_rolling26 > 9, na.rm = TRUE), share = mean(DC$dc_rolling26 > 9, na.rm = TRUE), value = max(DC$dc_rolling26, na.rm = TRUE),
      value_label = "highest rolling delta-c (ug/m3)", flag = "approximation: no site-specific monitoring corrections")
} else message("Suncor Method 325 file not found (SUNCOR_M325_CSV); skipped")
# CCND benzene (community sites)
PG <- apply_conc_exclusions(load_panel(gases = TRUE))
if (!is.null(PG$benz)) {
  BZ <- rbindlist(lapply(SITE_LIST, function(s) data.table(hb, x = PG$benz[, s])[, .(n = sum(is.finite(x)), x = mean(x, na.rm = TRUE)), by = hb][n >= 9][, site := s]))
  setorder(BZ, site, hb); BZ[, x8 := frollmean(x, 8), by = site][, ok8 := c(rep(FALSE, 7), diff(hb, lag = 7) == 7*3600), by = site][!(ok8), x8 := NA]
  BZ[, year := as.integer(format(.POSIXct(hb, tz = TZ_MST), "%Y"))]
  BY <- BZ[, .(hours = .N, coverage = .N/(24*365), mean_ppb = mean(x), mean_ug = mean(x)*UG, max_hourly_ppb = max(x), hours_gt_acute_rel = sum(x > 27/UG),
               max_8h_ppb = max(x8, na.rm = TRUE), periods8_gt_8h_rel = sum(x8 > 3/UG, na.rm = TRUE), share8_gt_8h_rel = mean(x8 > 3/UG, na.rm = TRUE)), by = .(site, year)]
  BY[, `:=`(risk_low = mean_ug*min(IUR), risk_high = mean_ug*max(IUR), ratio_colorado_cancer = mean_ug/0.13, ratio_oehha_chronic = mean_ug/3)]
  fwrite(sig(BY[order(site, year)]), file.path(OUT, "benzene_ccnd_site_year.csv")); print(sig(BY[year == 2025]))
  b25 <- BY[year == 2025 & coverage >= 0.75]
  add(pollutant = "benzene", data = "CCND community sites, annual means 2025", site = "all sites", period = "2025", stratum = "all", benchmark = "Colorado cancer benchmark (1e-6)",
      benchmark_ppb = 0.13/UG, averaging = "chronic (annual mean)", metric = "sites above", n = nrow(b25), count = sum(b25$mean_ug > 0.13), share = mean(b25$mean_ug > 0.13),
      value = max(b25$mean_ug), value_label = "highest site annual mean (ug/m3)", flag = "")
  add(pollutant = "benzene", data = "CCND community sites, annual means 2025", site = "all sites", period = "2025", stratum = "all", benchmark = "OEHHA chronic REL / Colorado non-cancer",
      benchmark_ppb = 3/UG, averaging = "chronic (annual mean)", metric = "sites above", n = nrow(b25), count = sum(b25$mean_ug > 3), share = mean(b25$mean_ug > 3),
      value = max(b25$mean_ug), value_label = "highest site annual mean (ug/m3)", flag = "")
  add(pollutant = "benzene", data = "CCND community sites, hourly 2025", site = "all sites", period = "2025", stratum = "all", benchmark = "OEHHA acute REL", benchmark_ppb = 27/UG,
      averaging = "1 h", metric = "site-hours above", n = nrow(BZ[year == 2025]), count = sum(BZ[year == 2025]$x > 27/UG), share = mean(BZ[year == 2025]$x > 27/UG),
      value = max(BZ[year == 2025]$x), value_label = "max hourly (ppb)", flag = "")
}
# open-path fenceline benzene
FB <- list()
if (file.exists(SUNCOR_FENCE)) { F <- as.data.table(readRDS(SUNCOR_FENCE)); F[, hb := floor((as.numeric(t_mst) - 1)/3600)*3600]
  FB$s <- F[, .(n = sum(is.finite(benz)), x = mean(benz, na.rm = TRUE)), by = .(hb, path)][n >= 9][, facility := "Suncor open path (FTIR)"]; rm(F) }
if (file.exists(P66_FENCE)) { G <- fread(P66_FENCE)[compound == "Benzene"][, t := as.POSIXct(datetime_local, tz = "America/Denver")][, hb := floor((as.numeric(t) - 1)/3600)*3600]
  FB$p <- G[, .(n = .N, x = mean(fifelse(is.na(conc_ppb_or_NA_if_below_MDL), 0, conc_ppb_or_NA_if_below_MDL))), by = .(hb, path)][n >= 9][, `:=`(path = as.character(path), facility = "P66 open path (UV-DOAS)")] }
FB <- rbindlist(FB, use.names = TRUE)
if (nrow(FB)) {
  FP <- FB[, .(hours = .N, first = format(.POSIXct(min(hb), tz = TZ_MST), "%Y-%m-%d"), last = format(.POSIXct(max(hb), tz = TZ_MST), "%Y-%m-%d"), mean_ppb = mean(x), mean_ug = mean(x)*UG,
               max_hourly_ppb = max(x), hours_gt_acute_rel = sum(x > 27/UG), hours_lt_minus_acute_rel = sum(x < -27/UG)), by = .(facility, path)][, `:=`(risk_low = mean_ug*min(IUR), risk_high = mean_ug*max(IUR))]
  FP[, note := "path-averaged fenceline (not residential); P66 below-MDL as 0; Suncor negative values retained"]
  fwrite(sig(FP), file.path(OUT, "benzene_open_path_by_path.csv")); print(sig(FP))
  for (f in unique(FP$facility)) add(pollutant = "benzene", data = paste(f, "hourly path averages"), site = "all paths", period = paste(range(FP[facility == f]$first)[1], "to", max(FP[facility == f]$last)),
      stratum = "all", benchmark = "OEHHA acute REL", benchmark_ppb = 27/UG, averaging = "1 h", metric = "path-hours above", n = sum(FP[facility == f]$hours),
      count = sum(FP[facility == f]$hours_gt_acute_rel), share = sum(FP[facility == f]$hours_gt_acute_rel)/sum(FP[facility == f]$hours), value = max(FP[facility == f]$max_hourly_ppb),
      value_label = "max hourly path average (ppb)", flag = sprintf("fenceline; path averages understate point peaks; noise check: %d path-hours below -%.2f ppb (the mirror of the benchmark)%s", sum(FP[facility == f]$hours_lt_minus_acute_rel), 27/UG, if (grepl("Suncor", f)) "; Suncor FTIR 5-min benzene is symmetric noise of +/-20-40 ppb around 0, so hourly exceedances are mostly instrument noise: NOT a reliable comparison" else ""))
}

# ---------------- methane: peak vs LEL ----------------
LEL <- bm("methane", "lower explosive limit"); CHM <- list()
mfile <- file.path(dirname(RAW_MOBILE), "mobile_methane.csv")
if (file.exists(mfile)) { m <- fread(mfile, select = c("date", "ch4_ppm", "Latitude", "Longitude"), colClasses = list(character = "date"))[is.finite(ch4_ppm)][in_bbox(Latitude, Longitude)]
  CHM$day <- data.table(data = "CDPHE daytime mobile labs (study box)", n = nrow(m), max_ppb = 1000*max(m$ch4_ppm), when = m$date[which.max(m$ch4_ppm)]) }
if (file.exists(NIGHT_XLSX)) { sh <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE)
  v <- unlist(lapply(sh, function(s) suppressWarnings(as.numeric(as.data.frame(readxl::read_excel(NIGHT_XLSX, sheet = s, guess_max = 1e5))[[15]]))))
  CHM$night <- data.table(data = "CDPHE night surveys", n = sum(is.finite(v)), max_ppb = 1000*max(v, na.rm = TRUE), when = "") }
for (x in CHM) add(pollutant = "methane", data = x$data, site = "mobile", period = "", stratum = "all", benchmark = "lower explosive limit (not health-based)", benchmark_ppb = LEL,
                   averaging = "instantaneous", metric = "max / LEL", n = x$n, count = NA_integer_, share = NA_real_, value = x$max_ppb/LEL,
                   value_label = sprintf("max %.0f ppb", x$max_ppb), flag = "no health-based ambient benchmark for methane")

R <- rbindlist(ROWS, fill = TRUE); fwrite(sig(R), file.path(OUT, "health_benchmark_comparison.csv"))
print(sig(R[pollutant == "H2S" & stratum == "all" & averaging %in% c("1 h", "24 h"), .(site, benchmark, count, share, value)]), nrows = 200)

# ---------------- summary figure ----------------
SITE_ORD <- c(SITE_LIST, "BIRCH"); RAMP25 <- c("CM3", "CM4", "CM5", "CM9")          # RAMP sensors all of 2025 (gain 0.70 applied; least reliable)
R[, sensor := fifelse(site %in% RAMP25, "RAMP sensor (gain-corrected, less reliable)", "T101 (CM8 from 2 Apr 2025)")]
a <- R[pollutant == "H2S" & stratum %in% c("stagnation", "transport", "day", "night") & benchmark == "WHO odour-annoyance guideline"]
p1 <- ggplot(a, aes(factor(site, SITE_ORD), 100*share, fill = stratum)) + geom_col(position = "dodge") + theme_bw() +
  labs(x = NULL, y = "% of hours above (hourly mean)", fill = NULL, title = sprintf("a. H2S hours above the WHO 30-min odour guideline (%.1f ppb), 2025", HB30[[1]]))
b <- R[pollutant == "H2S" & stratum == "all" & benchmark %in% names(HB1)[1]]
p2 <- ggplot(b, aes(factor(site, SITE_ORD), value, fill = sensor)) + geom_col() + scale_fill_manual(values = c("grey75", "grey35"), name = NULL) + geom_hline(yintercept = HB1[[1]], colour = "red", linetype = 2) + theme_bw() +
  theme(legend.position = "bottom") + labs(x = NULL, y = "highest hourly mean (ppb)", title = sprintf("b. H2S maximum hourly mean vs OEHHA 1-h REL (%.0f ppb, red)", HB1[[1]]))
c <- R[pollutant == "H2S" & benchmark == "EPA IRIS RfC"][, mean_ppb := value*HBC[["EPA IRIS RfC"]]]
p3 <- ggplot(c, aes(factor(site, SITE_ORD), mean_ppb, fill = sensor)) + geom_col() + scale_fill_manual(values = c("grey75", "grey35"), name = NULL) + geom_hline(yintercept = HBC[["EPA IRIS RfC"]], colour = "red", linetype = 2) +
  geom_hline(yintercept = HBC[["OEHHA chronic REL"]], colour = "darkred", linetype = 3) + theme_bw() +
  theme(legend.position = "bottom") + labs(x = NULL, y = "period mean (ppb)", title = sprintf("c. H2S period mean vs IRIS RfC / Colorado (%.2f ppb) and OEHHA chronic REL (%.1f ppb)", HBC[[1]], HBC[[3]]))
p4 <- if (exists("SY")) ggplot(SY, aes(factor(year), mean_ug)) + geom_boxplot(outlier.size = .6) + annotate("rect", xmin = -Inf, xmax = Inf, ymin = 1.3, ymax = 4.5, alpha = .12, fill = "red") +
  geom_hline(yintercept = 0.13, colour = "red", linetype = 2) + geom_hline(yintercept = 3, colour = "darkred", linetype = 3) + scale_y_log10() + theme_bw() +
  labs(x = NULL, y = "sampler annual mean (ug/m3, log)", title = "d. Suncor fenceline benzene (Method 325): 1e-6 (dashed), 1e-5 band, chronic REL (dotted)") else plot_spacer()
ggsave(file.path(OUT, "health_benchmarks_summary.png"), (p1 + p2)/(p3 + p4), width = 16, height = 10, dpi = 300)

# ---------------- key numbers ----------------
g <- function(s, b, col = "count", st = "all") { x <- R[pollutant == "H2S" & site == s & benchmark == b & stratum == st][[col]]; if (length(x)) x[1] else NA_real_ }
record("health_benchmarks",
  cm8_2025_hours_gt_oehha_acute = g("CM8", "OEHHA acute REL"), birch_hours_gt_oehha_acute = g("BIRCH", "OEHHA acute REL"),
  sites_2025_mean_gt_iris_rfc = sum(R[pollutant == "H2S" & benchmark == "EPA IRIS RfC" & site != "BIRCH"]$value > 1),
  cm8_2025_share_hours_gt_who_odour = g("CM8", "WHO odour-annoyance guideline", "share"), birch_share_hours_gt_who_odour = g("BIRCH", "WHO odour-annoyance guideline", "share"),
  m325_sampler_years = if (exists("SY")) nrow(SY) else NA, m325_sampler_years_gt_colorado_cancer = if (exists("SY")) sum(SY$mean_ug > 0.13) else NA,
  m325_max_sampler_year_ug = if (exists("SY")) max(SY$mean_ug) else NA, m325_max_risk_high = if (exists("SY")) max(SY$risk_high) else NA,
  m325_rolling_deltac_max_ug = if (exists("DC")) max(DC$dc_rolling26, na.rm = TRUE) else NA,
  methane_max_over_lel = if (length(CHM)) max(sapply(CHM, function(x) x$max_ppb))/LEL else NA)
