# Step 68: observed H2S burden vs the burden attributable to Hite, Suncor and the asphalt plants (review items D and 3).
# Receptors: CCND sites CM1-CM10 (2025, CM8-scaled regional wind; CM8 Q1 2025 masked as in the primary) and Birch St
# (Oct 2025 - Jun 2026, Birch wind). Hourly means; CCND published values divided by the instrument gain (T101 sites 1,
# original sensors 0.70) so observed and modelled are on the same scale.
# Regimes (hourly regional wind, the same definition as the CM8 top-5% sector table in scripts/90_manuscript_numbers.R and
# the estimator's TRANSPORT_MIN_WS): stagnation = hourly vector-mean speed < 0.8 m/s; variable = speed >= 0.8 but the
# 5-min wind directions within the hour have circular SD > 45 deg; missing = no wind; transport = the rest. Attribution is
# only possible in transport hours; stagnation, variable and missing-wind burden is reported but assigned to no source.
# Modelled contributions (transport hours only): Q x footprint (Gaussian kernel), with the primary 2025 rates (Hite 20.7
# t/yr area split, Suncor 7.32, asphalt 19.1) and, for Hite, the S5-calibrated 24.9 as a sensitivity.
# Burden metrics per receptor: mean concentration (ppb, all hours), ppb-hours by regime, enhancement above the q10_6h
# baseline by regime, modelled source shares; episodes (consecutive hours with hourly mean > 5 and > 10 ppb): number per
# year, median and longest duration, mean and peak concentration, regime of the episode hours; share of the modelled Hite
# burden outside 08-18 MST; CM8 top-5% hours by regime. Population inside the modelled Hite > 1 ppb annual-mean contour
# (transport hours, stagnation counted as zero; a lower bound) from ACS 2023 5-year block groups via tidycensus, if a key is set.
# Outputs: results/community_burden/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "community_burden"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); T0 <- Sys.time()
K <- jsonlite::fromJSON(file.path(RESULTS, "key_numbers.json"))$invert_2024_2025
QH <- K$hite_2025_transport; QS <- K$suncor_2025_transport; QA <- K$asphalt_2025_transport; QH_CAL <- 24.9
P <- apply_conc_exclusions(load_panel()); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
circsd <- function(wf) { ok <- is.finite(wf); if (sum(ok) < 3) return(NA_real_); r <- sqrt(mean(sin(wf[ok]*pi/180))^2 + mean(cos(wf[ok]*pi/180))^2); sqrt(-2*log(max(r, 1e-9)))*180/pi }
frame <- function(tt, sites, birch) {
  W <- regional_wind(P, tt, birch5 = if (birch) b5 else NULL); hr <- mst_hour(tt); FP <- footprints(sites, W$U, W$V, hr, t = tt)
  M <- if (birch) matrix(series_at(b5$t, b5$h2s, tt), ncol = 1, dimnames = list(NULL, "BIRCH")) else P$h2s[match(as.numeric(tt), as.numeric(P$t)), sites, drop = FALSE]
  E <- enhancement(M)
  rbindlist(lapply(sites, function(s) { g <- site_gain(s, tt); h <- floor((as.numeric(tt) - 1)/3600)
    d <- data.table(h, obs = M[, s]/g, enh = E[, s]/g, u = W$U, v = W$V, wf = wind_from(W$U, W$V), hite = QH*FP[[s]]$Hite/TPY_PER_GS, suncor = QS*FP[[s]]$Suncor/TPY_PER_GS, asphalt = QA*FP[[s]]$Asphalt/TPY_PER_GS)
    if (s == "CM8" && !birch) d[tt < as.POSIXct("2025-04-01", tz = TZ_MST), obs := NA]
    d <- d[, .(n_valid = sum(is.finite(obs)), obs = mean(obs, na.rm = TRUE), enh = mean(enh, na.rm = TRUE), u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE), wsd = circsd(wf),
              hite = mean(hite, na.rm = TRUE), suncor = mean(suncor, na.rm = TRUE), asphalt = mean(asphalt, na.rm = TRUE)), by = h][is.finite(obs)]
    d[, `:=`(site = s, t = as.POSIXct(h*3600 + 3600, origin = "1970-01-01", tz = TZ_MST), ws = sqrt(u^2 + v^2))]
    d[, regime := fifelse(!is.finite(ws), "missing wind", fifelse(ws < TRANSPORT_MIN_WS, "stagnation", fifelse(is.finite(wsd) & wsd > 45, "variable", "transport")))]
    d[regime != "transport", c("hite", "suncor", "asphalt") := 0]; d })) }
tA <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
tB <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-07-01 00:00:00", tz = TZ_MST), by = 300)
H <- rbind(frame(tA, SITE_LIST, FALSE)[, period := "2025"], frame(tB, "BIRCH", TRUE)[, period := "Oct 2025 - Jun 2026"])
H[, hr := as.integer(format(t - 1800, "%H", tz = TZ_MST))]

# ---- burden by regime and modelled shares ---------------------------------------------------------------------------
BR <- H[, .(hours = .N, mean_ppb = mean(obs), ppb_hours = sum(obs), enh_ppb_hours = sum(pmax(enh, 0), na.rm = TRUE)), by = .(site, period, regime)]
BR[, `:=`(share_of_ppb_hours = ppb_hours/sum(ppb_hours), share_of_hours = hours/sum(hours), share_of_enh = enh_ppb_hours/sum(enh_ppb_hours)), by = site]
fwrite(BR[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "burden_by_regime.csv"))
SH <- H[, .(period = period[1], hours = .N, observed_mean_ppb = mean(obs), observed_enh_mean_ppb = mean(pmax(enh, 0), na.rm = TRUE),
            share_not_attributable = sum(obs[regime != "transport"])/sum(obs), share_enh_not_attributable = sum(pmax(enh, 0)[regime != "transport"], na.rm = TRUE)/sum(pmax(enh, 0), na.rm = TRUE),
            hite_mod_mean_ppb = mean(hite), suncor_mod_mean_ppb = mean(suncor), asphalt_mod_mean_ppb = mean(asphalt),
            hite_share_of_observed = mean(hite)/mean(obs), suncor_share_of_observed = mean(suncor)/mean(obs), asphalt_share_of_observed = mean(asphalt)/mean(obs),
            hite_share_of_transport_obs = sum(hite)/sum(obs[regime == "transport"]), hite_share_of_enh = sum(hite)/sum(pmax(enh, 0), na.rm = TRUE),
            hite_mod_mean_ppb_calibrated = mean(hite)*QH_CAL/QH, hite_outside_08_18 = sum(hite[hr < 8 | hr >= 18])/sum(hite)), by = site]
fwrite(SH[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "burden_attribution_by_site.csv")); print(SH)

# ---- episodes ----------------------------------------------------------------------------------------------------------
# Two hourly completeness rules: any valid 5-min value, and at least 9 of 12 (the count quoted for CM8). Every row names the instrument;
# CM8 is T101 only, its sensor quarter (January-March 2025) being excluded above. Starts are classed by the hour in which the episode begins.
episodes <- function(H, rule) {
EP <- rbindlist(lapply(c(5, 10), function(thr) H[order(site, t)][, { a <- obs > thr; gap <- c(TRUE, diff(as.numeric(t)) != 3600); r <- cumsum(a != shift(a, fill = FALSE) | gap)
  d <- data.table(t, obs, regime, a, r)[a == TRUE, .(dur_h = .N, mean_ppb = mean(obs), peak_ppb = max(obs), start = min(t), stagn = mean(regime == "stagnation"),
       transport = mean(regime == "transport"), variable = mean(regime == "variable")), by = r]; d }, by = .(site, period)][, threshold := thr]))
ES <- EP[, .(n_episodes = .N, episode_hours = as.numeric(sum(dur_h)), median_dur_h = as.numeric(median(dur_h)), max_dur_h = as.numeric(max(dur_h)), mean_ppb = weighted.mean(mean_ppb, dur_h), peak_ppb = max(peak_ppb),
             share_hours_stagnation = sum(stagn*dur_h)/sum(dur_h), share_hours_transport = sum(transport*dur_h)/sum(dur_h), share_hours_variable = sum(variable*dur_h)/sum(dur_h),
             share_night_start = mean(as.integer(format(start - 3600, "%H", tz = TZ_MST)) %in% c(18:23, 0:7))), by = .(site, period, threshold)]
hrs <- H[, .(hours = .N), by = site]; merge(ES, hrs, by = "site")[, `:=`(episodes_per_1000h = 1000*n_episodes/hours, hourly_rule = rule)] }
ES <- rbind(episodes(H, "any valid 5-min value"), episodes(H[n_valid >= 9], "at least 9 of 12"))
inst <- H[, .(instrument = paste(unique(if (site == "BIRCH") "MT GOAT" else site_instrument(site, t)), collapse = " then "), first_hour = format(min(t) - 3600, "%Y-%m-%d"), last_hour = format(max(t) - 3600, "%Y-%m-%d")), by = site]
ES <- merge(inst, ES, by = "site"); setcolorder(ES, c("site", "instrument", "period", "first_hour", "last_hour", "hourly_rule")); setorder(ES, hourly_rule, site, threshold)
fwrite(ES[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "burden_episodes.csv")); print(ES)
# Hite burden by hour of day
HD <- H[, .(hite_mod = sum(hite), obs = sum(obs)), by = .(site, hr)][, `:=`(hite_share_of_day = hite_mod/sum(hite_mod), obs_share_of_day = obs/sum(obs)), by = site]
fwrite(HD[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "burden_hite_by_hour.csv"))
# CM8 top-5% hours by regime (Apr-Dec 2025, as the numbers sheet)
c8 <- H[site == "CM8" & period == "2025"]; top <- c8$obs >= quantile(c8$obs, .95)
TOP <- c8[, .(hours = .N, share_of_hours = .N/nrow(c8), share_of_top5 = sum(top[.I])/sum(top)), by = regime]
fwrite(TOP[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "cm8_top5_by_regime.csv")); print(TOP)

# ---- population inside the modelled Hite > 1 ppb contour -----------------------------------------------------------
POP <- tryCatch({ if (!nzchar(Sys.getenv("CENSUS_API_KEY"))) stop("no CENSUS_API_KEY")
  th <- seq(as.POSIXct("2025-01-01 01:00:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 3600)
  t5 <- tA; W <- regional_wind(P, t5); hh <- floor((as.numeric(t5) - 1)/3600)
  Wh <- data.table(h = hh, u = W$U, v = W$V)[, .(u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE)), by = h][is.finite(u)]
  Wh[, t := as.POSIXct(h*3600 + 3600, origin = "1970-01-01", tz = TZ_MST)]; ws <- sqrt(Wh$u^2 + Wh$v^2); tr <- ws >= TRANSPORT_MIN_WS
  cen <- SOURCES$HiteMain; g <- CJ(dy = seq(-6000, 6000, by = 250), dx = seq(-6000, 6000, by = 250))
  g[, `:=`(lat = cen[1] + dy/110540, lon = cen[2] + dx/(111320*cos(cen[1]*pi/180)))]
  hrW <- mst_hour(Wh$t)
  g[, ppb := parallel::mcmapply(function(la, lo) { ALL_SITES$GRID <<- c(la, lo); f <- footprint("GRID", Wh$u, Wh$v, hrW, HITE_SPLIT); f[!tr | !is.finite(f)] <- 0
    QH*sum(f)/nrow(Wh)/TPY_PER_GS }, lat, lon, mc.cores = 8)]
  fwrite(g[, .(lat = round(lat, 5), lon = round(lon, 5), hite_annual_mean_ppb = signif(ppb, 4))], file.path(OUT, "hite_annual_mean_grid.csv"))
  suppressMessages({ library(sf); options(tigris_use_cache = TRUE) })
  bg <- tidycensus::get_acs(geography = "block group", variables = "B01003_001", state = "CO", county = c("Adams", "Denver"), year = 2023, geometry = TRUE, progress_bar = FALSE)
  bg <- st_transform(bg, 26913); bg$area0 <- as.numeric(st_area(bg))
  out <- rbindlist(lapply(c(0.5, 1, 2), function(lv) { pts <- st_transform(st_as_sf(g[ppb > lv], coords = c("lon", "lat"), crs = 4326), 26913)
    poly <- st_union(st_buffer(pts, 125, endCapStyle = "SQUARE")); ix <- suppressWarnings(st_intersection(bg, poly))
    data.table(level_ppb = lv, area_km2 = as.numeric(st_area(poly))/1e6, population = sum(ix$estimate*as.numeric(st_area(ix))/ix$area0)) }))
  out }, error = function(e) data.table(level_ppb = NA, note = paste("population skipped:", conditionMessage(e))))
fwrite(POP, file.path(OUT, "population_in_hite_contour.csv")); print(POP)

k <- function(s, c) SH[site == s][[c]]
record("community_burden", cm8_hite_share = k("CM8", "hite_share_of_observed"), cm8_not_attributable = k("CM8", "share_not_attributable"), birch_hite_share = k("BIRCH", "hite_share_of_observed"),
       birch_not_attributable = k("BIRCH", "share_not_attributable"), median_hite_outside_08_18 = median(SH$hite_outside_08_18, na.rm = TRUE),
       cm8_top5_stagnation = TOP[regime == "stagnation"]$share_of_top5, cm8_hours_stagnation = TOP[regime == "stagnation"]$share_of_hours,
       pop_gt1ppb = if ("population" %in% names(POP)) POP[level_ppb == 1]$population else NA)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
