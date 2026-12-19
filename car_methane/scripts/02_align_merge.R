# 02  Put both instruments and the GPS on one clock and merge them.
#     1. LI-COR bump-test delay (mean of the bump tests).
#     2. Extra LI-COR shift per drive from cross-correlating high-passed CH4 with the Aeris.
#        This turns out to be a 3.5-5 minute clock difference that drifts ~4 s/day.
#     3. GPS check: which clock matches GPS? (Aeris, within a few seconds.)
#     4. True sampling time = Aeris time - Aeris inlet delay; merge with GPS.
#     In:  work/raw.rds
#     Out: work/merged.rds, lags_by_drive.csv, figures/lags_by_drive.png, figures/gps_clock_check.png

source("config.R"); source("R/functions.R")
suppressPackageStartupMessages(suppressWarnings(library(ggplot2)))
raw <- need("raw.rds", "scripts/01_read_raw.R")
lic <- raw$lic; ae <- raw$ae; drives <- raw$drives; gps <- raw$gps

licor_bump_s <- round(mean(bump_licor_s))
say("Bump test: mean %.1f s (SD %.2f, n = %d); applied %d s",
    mean(bump_licor_s), sd(bump_licor_s), length(bump_licor_s), licor_bump_s)

# ---- 2. per-drive lag ----
lag_tab <- rbindlist(lapply(seq_len(nrow(drives)), function(i) {
  d <- drives[i]
  g <- data.table(sec = seq(d$start, d$end))
  g <- ae[g, on = "sec", .(sec, ch4_aeris)]
  l <- lic[, .(sec = sec - licor_bump_s, ch4_licor)]
  g <- l[g, on = "sec", .(sec, ch4_aeris = i.ch4_aeris, ch4_licor)]
  x <- xcorr_lag(highpass(g$ch4_licor, hp_window_s), highpass(g$ch4_aeris, hp_window_s), max_lag_s)
  data.table(drive = d$drive, start = d$start, lag_s = x$best,
             r = round(x$r_max, 3), r_second_peak = round(x$r_second, 3))
}))
lag_tab[, start_local := format(as.POSIXct(start, origin = "1970-01-01", tz = "UTC"), tz = local_tz)]
print(lag_tab[, .(drive, lag_s, r, r_second_peak)], nrows = 100)
weak <- lag_tab[r < 0.8 | r - r_second_peak < 0.15]
if (nrow(weak)) say("CHECK: weak lag peak for %s", paste(weak$drive, collapse = ", "))
fwrite(lag_tab, file.path(out_dir, "lags_by_drive.csv"))

p <- ggplot(lag_tab, aes(as.POSIXct(start, origin = "1970-01-01", tz = local_tz), lag_s)) +
  geom_point() + geom_smooth(method = "lm", formula = y ~ x, se = FALSE, linewidth = 0.4) +
  labs(x = NULL, y = "Aeris lag after bump correction (s)",
       title = "LI-COR vs Aeris lag by drive (a clock difference, not a tube delay)") +
  theme_minimal()
ggsave(file.path(fig_dir, "lags_by_drive.png"), p, width = 8, height = 4, dpi = 150)

# ---- 3. GPS check ----
if (run_gps_check) {
  say("GPS clock check (repeat-plume test) ...")
  A <- copy(ae)[order(sec)]
  A[, bg := block_bg(sec, ch4_aeris, bg_block_s, bg_quantile), by = drive]
  A[, d := ch4_aeris - bg][, ev := run_ids(d > 150), by = drive]
  pk <- A[!is.na(ev), .SD[which.max(d)], by = .(drive, ev)][, .(drive, sec)]
  gsub <- gps[, .(sec, lat, lon, speed_kmh)]
  score <- function(delta) {
    p <- gsub[pk[, .(drive, sec2 = sec + delta)], on = .(sec = sec2), nomatch = 0][speed_kmh > 8]
    nn <- vapply(seq_len(nrow(p)), function(i) {
      o <- p[drive != p$drive[i]]; min(haversine_m(p$lat[i], p$lon[i], o$lat, o$lon))
    }, numeric(1))
    data.table(offset_s = delta, frac_within_50m = mean(nn < 50))
  }
  chk <- rbindlist(lapply(c(seq(-300, -30, 30), -20:10, seq(30, 300, 30)), score))
  best <- chk[which.max(frac_within_50m)]
  say("  best GPS - Aeris offset %d s (%.0f%% of peaks repeat within 50 m); using inlet delay %d s",
      best$offset_s, 100 * best$frac_within_50m, aeris_inlet_delay_s)
  p <- ggplot(chk, aes(offset_s, frac_within_50m)) + geom_line() + geom_point(size = 0.8) +
    geom_vline(xintercept = -aeris_inlet_delay_s, linetype = 2, colour = "firebrick") +
    labs(x = "GPS time minus Aeris time (s)", y = "Peaks within 50 m of another drive's peak",
         title = "Which offset puts repeat plumes in the same place?") + theme_minimal()
  ggsave(file.path(fig_dir, "gps_clock_check.png"), p, width = 8, height = 4, dpi = 150)
}

# ---- 4. merge ----
ae[, sec_true := sec - aeris_inlet_delay_s]
lic_sh <- rbindlist(lapply(seq_len(nrow(drives)), function(i) {
  d <- drives[i]; k <- lag_tab$lag_s[i]
  lic[sec >= d$start + licor_bump_s - k - 60 & sec <= d$end + licor_bump_s - k + 60,
      .(sec_aeris = sec - licor_bump_s + k, ch4_licor, co2, h2o, drive = d$drive)]
}))
lic_sh[, sec_true := sec_aeris - aeris_inlet_delay_s]

m <- merge(ae[, .(drive, sec_true, ch4_aeris, c2h6)],
           lic_sh[, .(drive, sec_true, ch4_licor, co2, h2o)],
           by = c("drive", "sec_true"), all = TRUE)
m <- gps[m, on = .(sec = sec_true)]
setnames(m, "sec", "sec_true")
m[, time_utc := as.POSIXct(sec_true, origin = "1970-01-01", tz = "UTC")]
m[, time_local := format(time_utc, tz = local_tz, "%Y-%m-%d %H:%M:%S")]
setorder(m, drive, sec_true)

chk <- m[!is.na(ch4_licor) & !is.na(ch4_aeris)]
say("Aeris vs LI-COR CH4 after alignment: r = %.4f, slope = %.3f, n = %d",
    cor(chk$ch4_licor, chk$ch4_aeris), coef(lm(ch4_aeris ~ ch4_licor, chk))[2], nrow(chk))
cov_gps <- m[, .(pct_with_gps = round(100 * mean(!is.na(lat)))), by = drive]
say("Seconds with GPS: %.1f%%. Drives under 50%%: %s", 100 * mean(!is.na(m$lat)),
    paste(cov_gps[pct_with_gps < 50, drive], collapse = ", "))

saveRDS(list(m = m, lag_tab = lag_tab, drives = drives), work_path("merged.rds"))
say("Wrote %s", work_path("merged.rds"))
