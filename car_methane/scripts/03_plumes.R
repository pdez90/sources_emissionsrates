# 03  Background, plume detection, ratios and potential sources for each plume.
#     In:  work/merged.rds
#     Out: work/plumes.rds (m with plume ids, pl = one row per plume, sig, threshold)

source("config.R"); source("R/functions.R")
mg <- need("merged.rds", "scripts/02_align_merge.R")
m <- mg$m

# ---- background and enhancements (per drive) ----
m[, `:=`(bg_ch4  = block_bg(sec_true, ch4_licor, bg_block_s, bg_quantile),
         bg_ch4a = block_bg(sec_true, ch4_aeris, bg_block_s, bg_quantile),
         bg_c2   = block_bg(sec_true, c2h6,      bg_block_s, bg_quantile),
         bg_co2  = block_bg(sec_true, co2,       bg_block_s, bg_quantile)), by = drive]
# LI-COR CH4 detects plumes; the Aeris fills in where the LI-COR is missing
m[, d_ch4 := fcoalesce(ch4_licor - bg_ch4, ch4_aeris - bg_ch4a)]
m[, `:=`(d_ch4a = ch4_aeris - bg_ch4a, d_c2h6 = c2h6 - bg_c2, d_co2 = co2 - bg_co2)]

sig <- c(ch4_licor = noise_sd(m$ch4_licor), ch4_aeris = noise_sd(m$ch4_aeris),
         c2h6 = noise_sd(m$c2h6), co2 = noise_sd(m$co2))
ch4_threshold <- max(ch4_min_enh_ppb, ch4_n_sigma * sig[["ch4_licor"]])
say("1-Hz noise: LI-COR CH4 %.2f ppb, Aeris CH4 %.2f ppb, C2H6 %.2f ppb, CO2 %.2f ppm",
    sig[1], sig[2], sig[3], sig[4])
say("Plume threshold: %.0f ppb above background", ch4_threshold)

# ---- plumes ----
m[, c("plume_core", "plume_n") := find_plumes(d_ch4, ch4_threshold), by = drive]
m[, plume_id := fifelse(is.na(plume_n), NA_character_, sprintf("%s_%03d", drive, plume_n))]

# ---- ratios ----
delta_c2  <- (sig[["c2h6"]] / sig[["ch4_aeris"]])^2
delta_co2 <- (sig[["ch4_licor"]] / sig[["co2"]])^2
pl <- m[!is.na(plume_id), {
  c2 <- deming_fit(ch4_aeris, c2h6, delta_c2)   # same Aeris cell: no relative lag
  cc <- deming_fit(co2, ch4_licor, delta_co2)   # same LI-COR cell
  hw <- deming_fit(co2, h2o, 1)
  pk <- which.max(d_ch4)
  core <- plume_core
  .(drive = drive[1], peak_sec = sec_true[pk],
    peak_time_local = time_local[pk], start_local = time_local[1], end_local = time_local[.N],
    duration_s = .N, core_s = sum(core),
    lat = lat[pk], lon = lon[pk], gps_source = src[pk],
    speed_kmh = median(speed_kmh, na.rm = TRUE),
    peak_ch4_ppm = max(fcoalesce(ch4_licor, ch4_aeris), na.rm = TRUE) / 1000,
    peak_dch4_ppb = max(d_ch4, na.rm = TRUE),
    peak_dc2h6_ppb = suppressWarnings(max(d_c2h6, na.rm = TRUE)),
    peak_dco2_ppm = suppressWarnings(max(d_co2, na.rm = TRUE)),
    co2_range_ppm = unname(diff(quantile(co2, c(.05, .95), na.rm = TRUE))),
    c2h6_ch4 = c2$slope, c2h6_ch4_lo95 = c2$lo95, c2h6_ch4_hi95 = c2$hi95,
    c2h6_ch4_r = c2$r, c2h6_ch4_n = c2$n,
    c2h6_ch4_integrated = sum(d_c2h6[core], na.rm = TRUE) / sum(d_ch4a[core], na.rm = TRUE),
    ch4_co2 = cc$slope, ch4_co2_lo95 = cc$lo95, ch4_co2_hi95 = cc$hi95, ch4_co2_r = cc$r,
    h2o_co2 = hw$slope)
}, by = plume_id]
for (v in c("peak_dc2h6_ppb", "peak_dco2_ppm")) set(pl, which(!is.finite(pl[[v]])), v, NA_real_)

# ---- classes ----
pl <- cbind(pl, pl[, classify_sources(c2h6_ch4, c2h6_ch4_lo95, c2h6_ch4_hi95, c2h6_ch4_n,
                                      ch4_co2, ch4_co2_r, co2_range_ppm)])
pl[, stationary := !is.na(speed_kmh) & speed_kmh < 3]

# Where drives start and end (median of first GPS fixes): cold start / garage air
starts <- m[!is.na(lat), .(lat = lat[1], lon = lon[1]), by = drive]
base <- c(lat = median(starts$lat), lon = median(starts$lon))
pl[, dist_to_base_m := round(haversine_m(lat, lon, base[["lat"]], base[["lon"]]))]
pl[, near_base := !is.na(dist_to_base_m) & dist_to_base_m < base_radius_m]

say("%d plumes; %d with GPS; %d flagged near the drive base (%.5f, %.5f)",
    nrow(pl), sum(!is.na(pl$lat)), sum(pl$near_base), base[["lat"]], base[["lon"]])
print(pl[near_base == FALSE, .N, by = broad_class][order(-N)])

saveRDS(list(m = m, pl = pl, sig = sig, ch4_threshold = ch4_threshold, base = base,
             delta_c2 = delta_c2, delta_co2 = delta_co2), work_path("plumes.rds"))
say("Wrote %s", work_path("plumes.rds"))
