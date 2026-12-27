# Episodic-emission test for Hite (step 62). Is the real fixed-site H2S record at CM8 (2025, native 5-min) and Birch
# (Q4 2025 - Q2 2026, 1-min) consistent with a steady Hite source, or does it need hourly emission variability?
# The real record is reduced to statistics of the per-period implied emission rate q = enhancement / modelled footprint.
# The same statistics are computed on synthetic records from the OSSE machinery (R/osse.R: noise model, background,
# zeros shift, flooring, measured CM8-vs-Birch wind error, alternative dispersion kernel), with a steady, a lognormal
# (sigma 1, hourly), a 20% on/off (Markov, mean on-spell 2 h) and a 50% on/off (mean on- and off-spell 2 h) Hite source. Same sites, periods, wind and availability.
# Not sourced by src_files(); scripts/62_episodic_test.R sources it (after R/osse.R).

EP_MODELS <- c("steady", "lognorm", "onoff", "onoff50")
EP_STATS  <- c("cv", "p95_mean", "p99_mean", "hill", "frac_off", "acf1_on", "run_on", "day_cv")
EP_Q_OTHER <- c(Suncor = 7, Asphalt = 9.3)              # t/yr, constant (as R/osse.R)

# ---- frames: real wind, availability, estimator footprints, selection masks ----------------------------------------
# Each frame has a 5-min grid (t5: wind, footprints) and a native grid (t: observations), linked by `bin`.
ep_frame <- function(site, t5, U, V, t, obs, nbase, sig, phi, floor, zero_share) {
  hr5 <- mst_hour(t5); FP <- footprints(site, U, V, hr5)[[site]]
  bin <- match(as.numeric(bin_end(t, 300)), as.numeric(t5))
  F <- list(site = site, t5 = t5, U = U, V = V, hr5 = hr5, FP = FP, t = t, obs = obs, bin = bin, avail = is.finite(obs),
            nbase = nbase, sig = sig, phi = phi, floor = floor, zero_share = zero_share,
            step = as.numeric(t[2]) - as.numeric(t[1]))
  sp <- sqrt(U^2 + V^2)[bin]; pt <- FP$Hite[bin]; oth <- (FP$Suncor + FP$Asphalt)[bin]
  F$pt <- pt; F$oth <- oth; F$sp <- sp; F$u <- U[bin]; F$v <- V[bin]
  F$brg <- bearing(ALL_SITES[[site]], SOURCES$HitePoint[1:2])[["bearing"]]   # site -> Hite centre (deg from N)
  # native selection (the zeros-retained estimator's downwind set; independent of the H2S values except availability)
  F$D <- F$avail & is.finite(sp) & sp >= TRANSPORT_MIN_WS & is.finite(pt) & pt > 0.05 & oth < 0.3*pt
  F$pthr <- median(pt[F$D]); F$S <- F$D & pt >= F$pthr                       # "substantial footprint": upper half
  # well-ventilated periods upwind of every modelled source (detection threshold; stagnation excluded)
  F$up <- F$avail & is.finite(pt) & pt < 0.005 & is.finite(oth) & oth < 0.005 & is.finite(sp) & sp >= 1.5
  # hourly grouping (clock hours, interval end)
  F$hid <- as.numeric(bin_end(t, 3600)); F$per_hour <- 3600/F$step
  F$day <- day_of(t); F$hr <- mst_hour(t)
  F
}
ep_frames <- function() {
  P <- load_panel(); N <- load_native(); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
  # CM8: native 5-min, 2025-04 .. 2025-12 (CM8 Q1 2025 is excluded in the repo), CM8-scaled regional wind (trailing hour)
  t8 <- seq(as.POSIXct("2025-04-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
  W8 <- regional_wind(P, t8); o8 <- N$h2s[match(as.numeric(t8), as.numeric(N$t)), "CM8"]
  F8 <- ep_frame("CM8", t8, W8$U, W8$V, t8, o8, 72, OSSE_SIG[["CM8"]], OSSE_PHI[["CM8"]], TRUE, OSSE_ZERO_SHARE[["CM8"]])
  # Birch: 1-min, 2025-10 .. 2026-06, Birch wind (trailing hour), CM8 fallback in 2025
  tb <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-07-01 00:00:00", tz = TZ_MST), by = 300)
  Wb <- regional_wind(P, tb, birch5 = b5)
  t1 <- seq(min(tb) - 240, max(tb), by = 60); o1 <- b1$h2s[match(as.numeric(t1), as.numeric(b1$t))]
  FB <- ep_frame("BIRCH", tb, Wb$U, Wb$V, t1, o1, 360, OSSE_BIRCH_SIG1, OSSE_BIRCH_PHI1, FALSE, NA)
  list(CM8 = F8, BIRCH = FB)
}

# ---- statistics of one record ---------------------------------------------------------------------------------------
hill_alpha <- function(x, frac = 0.05, kmin = 10) {         # Hill estimator of the upper-tail index (larger = thinner tail)
  x <- sort(x[is.finite(x) & x > 0], decreasing = TRUE); k <- max(kmin, ceiling(frac*length(x)))
  if (length(x) <= k + 1) return(NA_real_); 1/mean(log(x[1:k]/x[k + 1]))
}
# on/off runs along consecutive selected periods: lag-1 phi coefficient of "on" and mean on-run length (in periods)
run_stats <- function(idx, on) {
  if (length(idx) < 10) return(c(acf1_on = NA, run_on = NA))
  nxt <- c(diff(idx) == 1, FALSE); a <- on[nxt]; b <- on[which(nxt) + 1]
  acf <- if (length(a) > 5 && sd(a) > 0 && sd(b) > 0) cor(a, b) else NA
  seg <- cumsum(c(TRUE, diff(idx) != 1)); r <- unlist(lapply(split(on, seg), function(z) { y <- rle(z); y$lengths[y$values] }))
  c(acf1_on = acf, run_on = if (length(r)) mean(r) else NA)
}
stats_of <- function(e, pt, S, D, thr, day, idx_time, min_day, min_n = 40) {
  q <- e[S]/pt[S]*TPY_PER_GS; m <- mean(q)
  nm <- c("n", "q_mean", "q_ratio", "cv", "p95_mean", "p99_mean", "hill", "frac_off", "acf1_on", "run_on", "day_cv", "n_days", "thr")
  if (sum(S) < min_n) return(setNames(c(sum(S), rep(NA, 11), thr), nm))     # too few periods for any statistic
  on <- e >= thr
  # day-level zeros-retained ratio over the downwind set D
  dd <- data.table(o = e[D], p = pt[D], d = day[D])[, .(o = sum(o), p = sum(p), n = .N), by = d][n >= min_day]
  qd <- dd$o/dd$p*TPY_PER_GS
  rs <- run_stats(idx_time[S], on[S])
  c(n = sum(S), q_mean = m, q_ratio = sum(e[D])/sum(pt[D])*TPY_PER_GS,
    cv = sd(q)/m, p95_mean = quantile(q, 0.95, names = FALSE)/m, p99_mean = quantile(q, 0.99, names = FALSE)/m,
    hill = hill_alpha(q), frac_off = mean(!on[S]), rs, day_cv = if (length(qd) >= 10) sd(qd)/mean(qd) else NA, n_days = length(qd), thr = thr)
}
# x: native H2S record (real or synthetic). Returns list(stats = named vector for native and hourly, off = off share by
# 3-h bin and weekday/weekend from the hourly selection)
ep_analyse <- function(F, x) {
  e <- enhancement(matrix(x, ncol = 1), F$nbase)[, 1]
  # 'on' threshold: 95th percentile of the REAL upwind enhancement (floor 0.5 ppb), fixed from the real record and reused
  # unchanged for every synthetic record, so 'on' means the same ppb level in both
  ok <- is.finite(e); thr_n <- if (is.null(F$thr_n)) max(0.5, quantile(e[F$up & ok], 0.95, names = FALSE)) else F$thr_n
  Dn <- F$D & ok; Sn <- F$S & ok
  sn <- stats_of(e, F$pt, Sn, Dn, thr_n, F$day, seq_along(e), 2*F$per_hour)    # day-level: days with >= 2 h downwind
  # hourly: means of native enhancement over clock hours with >= 75% valid values; footprints and wind at the hour-end stamp, where the
  # trailing-hour wind is the clock-hour mean (R/hourly.R; averaging them again was a two-hour smoothing; code audit 27 Dec 2026)
  h <- data.table(hid = F$hid, e = e, pt = F$pt, oth = F$oth, sp = F$sp, up = F$up, day = F$day, hr = F$hr, u = F$u, v = F$v)
  H <- h[, .(nv = sum(is.finite(e)), e = mean(e, na.rm = TRUE), pt = pt[.N], oth = oth[.N], sp = sp[.N], u = u[.N], v = v[.N],
             up = mean(up) >= 0.75, day = day[.N], hr = hr[.N]), by = hid]
  H <- H[nv >= 0.75*F$per_hour]
  Dh <- is.finite(H$sp) & H$sp >= TRANSPORT_MIN_WS & is.finite(H$pt) & H$pt > 0.05 & is.finite(H$oth) & H$oth < 0.3*H$pt
  ptr <- if (is.null(F$pthr_h)) median(H$pt[Dh]) else F$pthr_h; Sh <- Dh & H$pt >= ptr
  thr_h <- if (is.null(F$thr_h)) max(0.5, quantile(H$e[H$up & is.finite(H$e)], 0.95, names = FALSE)) else F$thr_h
  sh <- stats_of(H$e, H$pt, Sh, Dh, thr_h, H$day, round((H$hid - min(H$hid))/3600) + 1, 2)
  # off share by time of day and weekday (hourly selection)
  wk <- as.integer(format(as.POSIXct(H$hid - 1800, origin = "1970-01-01", tz = TZ_MST), "%u")) >= 6
  off <- !(H$e >= thr_h)
  ob <- sapply(0:7, function(b) { k <- Sh & H$hr %/% 3 == b; if (sum(k) >= 5) mean(off[k]) else NA })
  names(ob) <- sprintf("off_h%02d", 3*(0:7))
  # off share by wind direction relative to the site -> Hite axis (geometry / dispersion-model error shows up here)
  rel <- angdiff(wind_from(H$u, H$v), F$brg); rb <- cut(rel, c(-180, -10, 0, 10, 180))
  od <- sapply(levels(rb), function(b) { k <- Sh & !is.na(rb) & rb == b; if (sum(k) >= 5) mean(off[k]) else NA })
  names(od) <- c("off_dir_m", "off_dir_m10_0", "off_dir_0_10", "off_dir_p")
  list(stats = c(setNames(sn, paste0("native_", names(sn))), setNames(sh, paste0("hourly_", names(sh)))),
       off = c(ob, od, off_weekday = mean(off[Sh & !wk]), off_weekend = mean(off[Sh & wk]), n_weekend = sum(Sh & wk)),
       pthr_h = ptr, thr_n = thr_n, thr_h = thr_h)
}

# ---- synthetic records ------------------------------------------------------------------------------------------------
# random components of one replicate for one frame (common random numbers across the three emission models)
ep_draw <- function(F, rep, seed_base = 20261217) {
  set.seed(seed_base + 1000*match(F$site, c("CM8", "BIRCH")) + rep)
  n5 <- length(F$t5); n <- length(F$t)
  hid <- as.integer(floor((as.numeric(F$t5) - as.numeric(F$t5[1]))/3600)) + 1L; nh <- max(hid)
  z <- rnorm(nh); ln <- exp(z - 0.5); ln <- ln/mean(ln[hid])
  on <- logical(nh); on[1] <- runif(1) < 0.2; u <- runif(nh)
  for (h in 2:nh) on[h] <- if (on[h - 1]) u[h] > 0.5 else u[h] < 0.125
  oo <- as.numeric(on); oo <- oo/mean(oo[hid])
  on2 <- logical(nh); on2[1] <- runif(1) < 0.5; u2 <- runif(nh)                 # 50% on/off, mean on- and off-spell 2 h
  for (h in 2:nh) on2[h] <- if (on2[h - 1]) u2[h] > 0.5 else u2[h] < 0.5
  o2 <- as.numeric(on2); o2 <- o2/mean(o2[hid])
  list(hv = list(steady = rep(1, n5), lognorm = ln[hid], onoff = oo[hid], onoff50 = o2[hid]),
       dir = ar1(n5, OSSE_PHI_WIND2, 1), dir15 = ar1(n5, OSSE_PHI_WIND, 1), spd = ar1(n5, OSSE_PHI_WIND, 1),
       slow = ar1(n, exp(-F$step/86400), 0.3), noise = ar1(n, F$phi, F$sig), off = rnorm(1, 0, OSSE_OFFSET_SD))
}
# truth footprints: "realistic" = alternative kernel + CM8-vs-Birch wind error (16 deg, 5 deg bias, 1-h autocorr 0.44)
# (as S9 in scripts/51); "base" = repo kernel + 15 deg wind error (as S3-S5 in scripts/50)
ep_truth <- function(F, rnd, family) {
  if (family == "realistic") { W <- rotate_wind(F$U, F$V, 5 + 16*rnd$dir, exp(OSSE_SPEED_SD*rnd$spd)); footprints_alt(F$site, W$U, W$V, F$hr5, "alt")[[F$site]] }
  else { W <- rotate_wind(F$U, F$V, 15*rnd$dir15, exp(OSSE_SPEED_SD*rnd$spd)); footprints(F$site, W$U, W$V, F$hr5)[[F$site]] }
}
ep_synth <- function(F, rnd, TF, model, Q) {
  c5 <- (Q*rnd$hv[[model]]*TF$Hite + EP_Q_OTHER[["Suncor"]]*TF$Suncor + EP_Q_OTHER[["Asphalt"]]*TF$Asphalt)/TPY_PER_GS
  c5[!is.finite(c5)] <- 0
  x <- c5[F$bin] + background(F$t, rnd$slow) + rnd$noise + rnd$off
  if (is.finite(F$zero_share)) x <- x - quantile(x[F$avail], F$zero_share, na.rm = TRUE, names = FALSE)
  if (F$floor) x <- pmax(x, 0)
  x[!F$avail] <- NA; x
}
ep_replicate <- function(F, rep, Q, family, models = EP_MODELS) {
  rnd <- ep_draw(F, rep); TF <- ep_truth(F, rnd, family); out <- list()
  for (m in models) { a <- ep_analyse(F, ep_synth(F, rnd, TF, m, Q))
    out[[m]] <- data.table(site = F$site, family = family, model = m, replicate = rep, stat = c(names(a$stats), names(a$off)), value = unname(c(a$stats, a$off))) }
  rbindlist(out)
}
