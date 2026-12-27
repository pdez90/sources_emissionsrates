# Hourly H2S frames: one definition for every step that works with hourly values (code audit, 27 Dec 2026; step 180).
# The published CCND 5-min H2S value is already the trailing 12-point (1-h) mean of the native 5-min values, stamped at the end of
# the hour (R/ccnd_native.R), and regional_wind(smooth = 12) is likewise a trailing 1-h vector mean. Averaging either again over the
# twelve 5-min stamps of a clock hour gives a two-hour triangular smoothing, not a 1-h mean (step 180: the published value at the
# hour-end stamp equals the native clock-hour mean in 99.98% of hours, the doubly averaged value in 34-58%).
# Definitions (each hour is the clock hour [h, h+1), labelled t = its end, as before):
#   obs (CCND)   mean of the native 5-min values in the clock hour (load_native(), same exclusions as the panel) / instrument gain;
#                n_valid = number of valid native values (the 9-of-12 rule is applied by the steps that use it, as before)
#   obs (Birch)  mean of the Birch 5-min means (true 5-min means of 1-min data) in the clock hour, n_valid as above
#   enh          obs minus the clock-hour mean of the 5-min background (centred 6-h 10th percentile of the 5-min series, the
#                published panel for CCND, as enhancement()); for Birch the mean of its 5-min enhancement (unchanged)
#   u, v, ws     regional wind (Birch where given, else CM8 x CM8_SPEED_SCALE) as the vector mean of the twelve 5-min values of the
#                clock hour = regional_wind(smooth = 12) at the hour-end stamp (needs >= 6 of 12, as regional_wind)
#   wsd          circular SD of the twelve unsmoothed 5-min regional-wind directions in the clock hour (the documented definition)
#   hite, suncor, asphalt  modelled contributions from the footprints of the hourly wind at the hour-end stamp (MST hour of the
#                interval), transport hours only, as before
#   regime       stagnation (ws < min_ws), variable (wsd > 45 deg), missing wind, transport, as before
hourly_frame <- function(P, N, b5, tt, sites, birch, QH, QS, QA, min_ws = 0.8) {
  circsd <- function(wf) { ok <- is.finite(wf); if (sum(ok) < 3) return(NA_real_); r <- sqrt(mean(sin(wf[ok]*pi/180))^2 + mean(cos(wf[ok]*pi/180))^2); sqrt(-2*log(max(r, 1e-9)))*180/pi }
  W12 <- regional_wind(P, tt, birch5 = if (birch) b5 else NULL, smooth = 12); W1 <- regional_wind(P, tt, birch5 = if (birch) b5 else NULL, smooth = 1)
  h <- floor((as.numeric(tt) - 1)/3600); k <- which(as.numeric(tt) %% 3600 == 0); hk <- h[k]
  WH <- data.table(h = hk, u = W12$U[k], v = W12$V[k])
  WS <- data.table(h, wf = wind_from(W1$U, W1$V))[, .(wsd = circsd(wf)), by = h]
  FP <- footprints(sites, W12$U[k], W12$V[k], mst_hour(tt[k]), t = tt[k])
  if (birch) { M <- matrix(series_at(b5$t, b5$h2s, tt), ncol = 1, dimnames = list(NULL, "BIRCH")); E <- enhancement(M); B <- M - E; X <- M
  } else { M <- P$h2s[match(as.numeric(tt), as.numeric(P$t)), sites, drop = FALSE]; B <- M - enhancement(M); X <- N$h2s[match(as.numeric(tt), as.numeric(N$t)), sites, drop = FALSE] }
  rbindlist(lapply(sites, function(s) {
    d <- data.table(h, x = X[, s], b = B[, s])
    if (s == "CM8" && !birch) d[tt < as.POSIXct("2025-04-01", tz = TZ_MST), x := NA]
    d <- d[, .(n_valid = sum(is.finite(x)), x = mean(x, na.rm = TRUE), b = mean(b, na.rm = TRUE)), by = h][is.finite(x)]
    g <- site_gain(s, as.POSIXct(d$h*3600 + 1, origin = "1970-01-01", tz = TZ_MST)); d[, `:=`(obs = x/g, enh = (x - b)/g)][, c("x", "b") := NULL]
    m <- data.table(h = hk, hite = QH*FP[[s]]$Hite/TPY_PER_GS, suncor = QS*FP[[s]]$Suncor/TPY_PER_GS, asphalt = QA*FP[[s]]$Asphalt/TPY_PER_GS)
    d <- merge(merge(merge(d, WH, by = "h", all.x = TRUE), WS, by = "h", all.x = TRUE), m, by = "h", all.x = TRUE)
    d[, `:=`(site = s, t = as.POSIXct(h*3600 + 3600, origin = "1970-01-01", tz = TZ_MST), ws = sqrt(u^2 + v^2))]
    d[, regime := fifelse(!is.finite(ws), "missing wind", fifelse(ws < min_ws, "stagnation", fifelse(is.finite(wsd) & wsd > 45, "variable", "transport")))]
    d[regime != "transport", c("hite", "suncor", "asphalt") := 0]
    setcolorder(d, c("h", "n_valid", "obs", "enh", "u", "v", "wsd", "hite", "suncor", "asphalt", "site", "t", "ws", "regime"))[] })) }
# clock-hour means of the native CCND H2S (true 1-h means), hour-beginning label hb (seconds), n = valid native values; for step 131
hourly_native <- function(N, sites, t0, t1) { k <- N$t > t0 & N$t <= t1; hb <- floor((as.numeric(N$t[k]) - 1)/3600)*3600
  rbindlist(lapply(sites, function(s) data.table(hb, x = N$h2s[k, s])[, .(n = sum(is.finite(x)), x = mean(x, na.rm = TRUE)), by = hb][, site := s])) }
# published CCND species (H2S or a gas) as hourly values: the value stamped at the end of each clock hour, which is the mean of the native
# values in that hour (R/ccnd_native.R; for benzene and the other VOCs, which have no native file, the published series is as smooth as the
# native-checked gases, so it is taken to be the same trailing 1-h mean). hb = hour beginning (seconds); kept if the stamp has a value.
hourly_published <- function(t, M, sites = colnames(M)) { k <- which(as.numeric(t) %% 3600 == 0); hb <- as.numeric(t[k]) - 3600
  rbindlist(lapply(sites, function(s) data.table(hb, x = M[k, s], site = s)[is.finite(x)])) }
# H2S hourly values for any period: native clock-hour means where the native file has the hour (n = valid native values), else the
# published hour-end value (n = NA: completeness not known); the steps apply their own n rule to native hours only
hourly_h2s <- function(P, N, sites, t0, t1) {
  a <- hourly_native(N, sites, t0, t1)[, src := "native"]
  k <- P$t > t0 & P$t <= t1; b <- hourly_published(P$t[k], P$h2s[k, , drop = FALSE], sites)[, `:=`(n = NA_integer_, src = "published hour-end")]
  rbind(a, b[!paste(site, hb) %in% paste(a$site, a$hb)], fill = TRUE)[, .(hb, site, n, x, src)] }
# TRUE at the stamps that end a clock hour: there a published CCND value (and regional_wind(smooth = 12), and footprints computed from it) is
# the mean over that clock hour. Hourly model fits pair the hour-end observation with the hour-end footprint instead of averaging 12 stamps.
hour_end <- function(t) as.numeric(t) %% 3600 == 0
