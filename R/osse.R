# Observing-system simulation experiment (OSSE) for the Hite H2S estimators.
# Synthetic H2S is generated with the repo's own Gaussian footprint (R/gaussian.R) on the real 2025 5-min grid, real site
# locations, real data-availability masks and the real regional wind, then passed UNCHANGED through the repo's estimators
# (ratio_by_site, binned_nnls, detect_events + chemistry, plume_conditioned). Only data preparation and the peak-based
# estimator (new; mimics the mobile-lab peak approach at fixed sites) are written here. Nothing in R/ or scripts/ is changed.
# Not sourced by src_files(); scripts/50_osse.R sources it explicitly.

# ---- noise model: per-site 5-min noise (ppb, observed units) and lag-1 autocorrelation, from the native 2025 5-min data
# (robust sigma of the 6-h q10 enhancement and lag-1 correlation of |enh| < 3 sigma). CM6, CM7, CM9 are >= 57% exact zeros
# (MAD = 0), so they take the median of their instrument type: T101 0.25 ppb, original sensor 0.70 ppb (CM3-5: 0.34-0.89).
OSSE_SIG <- c(CM1 = 0.27, CM2 = 0.24, CM3 = 0.34, CM4 = 0.89, CM5 = 0.89, CM6 = 0.25, CM7 = 0.25, CM8 = 0.30, CM9 = 0.70, CM10 = 0.18)
OSSE_PHI <- c(CM1 = 0.91, CM2 = 0.84, CM3 = 0.53, CM4 = 0.68, CM5 = 0.71, CM6 = 0.75, CM7 = 0.75, CM8 = 0.73, CM9 = 0.75, CM10 = 0.82)
OSSE_BIRCH_SIG1 <- 0.43; OSSE_BIRCH_PHI1 <- 0.8^(1/5)        # Birch 1-min (5-min: sigma 0.42, phi 0.80)
OSSE_OFFSET_SD <- 0.3                                       # constant site offsets (ppb)
OSSE_PHI_WIND  <- 0.8^(1/12)                                # hourly autocorrelation 0.8 -> per 5 min
OSSE_PHI_WIND2 <- 0.44^(1/12)                              # CM8 vs Birch Q4 2025: lag-12 autocorrelation of the direction difference
# share of exact zeros in the native 2025 5-min H2S per site (results/native_h2s_zero_share.csv / load_native())
OSSE_ZERO_SHARE <- c(CM1 = 0.11, CM2 = 0.41, CM3 = 0.43, CM4 = 0.35, CM5 = 0.34, CM6 = 0.60, CM7 = 0.57, CM8 = 0.41, CM9 = 0.61, CM10 = 0.47)
OSSE_SPEED_SD  <- 0.3                                       # lognormal speed error (median 1)

# AR(1) series with marginal sd `sd` and lag-1 coefficient `phi`, stationary start
ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }
# wind (vector towards) rotated so that the FROM direction changes by `dth` deg, speed scaled by `sf`
rotate_wind <- function(U, V, dth, sf) { th <- dth*pi/180; list(U = sf*(U*cos(th) + V*sin(th)), V = sf*(V*cos(th) - U*sin(th))) }
osse_gain <- function(sites, tt) sapply(sites, function(s) site_gain(s, tt, "instrument"))   # n x sites matrix (truth gain)

# ---- frames (real data, built once) -------------------------------------------------------------------------------
osse_frames <- function() {
  P <- load_panel(gases = TRUE); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
  # 2025 frame: CM8-scaled regional wind, sites as Part B of 30_invert.R (CM6, CM9 excluded), CM8 Q1 2025 masked
  t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
  i2 <- match(as.numeric(t2), as.numeric(P$t)); W2 <- regional_wind(P, t2)
  s2 <- setdiff(SITE_LIST, c("CM6", "CM9"))
  A <- list(t = t2, U = W2$U, V = W2$V, hr = mst_hour(t2), day = day_of(t2), sites = s2,
            avail = is.finite(P$h2s[i2, s2, drop = FALSE]), real = P$h2s[i2, s2, drop = FALSE],
            site_mask = list(CM8 = !(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST))))
  A$FP <- footprints(s2, A$U, A$V, A$hr)                                       # estimator footprints (model wind)
  # Q4 2025 frame: Birch wind where available, CCND (all 10) + Birch receptor, real co-pollutants for the chemistry step
  pq <- panel_q4(P, b5); tq <- pq$t; Wq <- regional_wind(P, tq, birch5 = b5)
  iq <- match(as.numeric(tq), as.numeric(P$t))
  bq <- b1[t > min(tq) - 6*3600 & t <= max(tq) + 6*3600, .(t, h2s)]           # Birch 1-min rows around Q4
  B <- list(t = tq, U = Wq$U, V = Wq$V, hr = mst_hour(tq), day = day_of(tq), sites = c(SITE_LIST, "BIRCH"),
            avail = is.finite(P$h2s[iq, SITE_LIST, drop = FALSE]), gases = pq$X[setdiff(names(pq$X), "h2s")],
            b1t = bq$t, b1avail = is.finite(bq$h2s), b1bin = match(as.numeric(bin_end(bq$t, 300)), as.numeric(tq)), real_pq = pq, real_b1 = b1, real_b5 = b5)
  B$FP <- footprints(B$sites, B$U, B$V, B$hr)
  B$iA <- match(as.numeric(tq), as.numeric(t2))                               # Q4 rows inside the 2025 grid (NA after 2025)
  # native 5-min H2S (real), for the real-data run of the peak estimator
  if (file.exists(file.path(PROCESSED, "ccnd_native_5min.csv.gz"))) { N <- load_native(); B$real_native <- N$h2s[match(as.numeric(tq), as.numeric(N$t)), , drop = FALSE] }
  list(A = A, B = B)
}

# ---- random components for one replicate (common random numbers across the scenario ladder) ------------------------
osse_draw <- function(fr, rep, seed_base = 20261216) {
  set.seed(seed_base + rep); A <- fr$A; B <- fr$B; nA <- length(A$t); nB <- length(B$t)
  hrsA <- as.integer(floor((as.numeric(A$t) - as.numeric(A$t[1]))/3600)) + 1L; nh <- max(hrsA)
  # hourly emission variability for Hite (normalised to an annual mean of exactly 1 over the 2025 grid)
  z <- rnorm(nh); ln <- exp(z - 0.5); ln <- ln/mean(ln[hrsA])
  on <- logical(nh); on[1] <- runif(1) < 0.2; u <- runif(nh)                  # Markov on/off: duty 0.2, mean on-spell 2 h
  for (h in 2:nh) on[h] <- if (on[h - 1]) u[h] > 0.5 else u[h] < 0.125
  oo <- as.numeric(on)/0.2; if (mean(oo[hrsA]) > 0) oo <- oo/mean(oo[hrsA])
  # slow regional background (AR(1), e-folding 1 day, sd 0.3 ppb) on the 2025 grid + 6 h either side for Q4 Birch
  slowA <- ar1(nA, exp(-5/1440), 0.3)
  list(rep = rep,
       ln = ln[hrsA], onoff = oo[hrsA],
       dirA = ar1(nA, OSSE_PHI_WIND, 1), spdA = ar1(nA, OSSE_PHI_WIND, 1),     # unit-sd wind errors on the 2025 grid
       dirB = ar1(nB, OSSE_PHI_WIND, 1), spdB = ar1(nB, OSSE_PHI_WIND, 1),     # Q4 frame (Birch wind) wind errors
       slowA = slowA,
       noiseA = sapply(A$sites, function(s) ar1(nA, OSSE_PHI[s], OSSE_SIG[s])),
       noiseB = sapply(SITE_LIST, function(s) ar1(nB, OSSE_PHI[s], OSSE_SIG[s])),
       noiseB1 = ar1(length(B$b1t), OSSE_BIRCH_PHI1, OSSE_BIRCH_SIG1),
       off = setNames(rnorm(11, 0, OSSE_OFFSET_SD), c(SITE_LIST, "BIRCH")),
       # extension (scripts/51): wind-direction error with the CM8-vs-Birch hourly autocorrelation (0.44 at 1 h)
       dirA2 = ar1(nA, OSSE_PHI_WIND2, 1), dirB2 = ar1(nB, OSSE_PHI_WIND2, 1))
}
background <- function(t, slow) {                              # diurnal (peak 04 MST) + slow regional, >= 0
  h <- as.numeric(format(t, "%H", tz = TZ_MST)) + as.numeric(format(t, "%M", tz = TZ_MST))/60
  pmax(0.6 + 0.4*cos(2*pi*(h - 4)/24) + slow, 0)
}

# truth footprints (perturbed wind), cached per replicate and direction-error SD
truth_fp <- function(F, rnd, dsd, frame, kernel = "base", wind = "base", bias = 0) {
  if (dsd == 0 && bias == 0 && kernel == "base") return(F$FP)
  d <- if (wind == "cm8birch") { if (frame == "A") rnd$dirA2 else rnd$dirB2 } else { if (frame == "A") rnd$dirA else rnd$dirB }
  s <- if (frame == "A") rnd$spdA else rnd$spdB
  W <- if (dsd == 0 && bias == 0) list(U = F$U, V = F$V) else rotate_wind(F$U, F$V, bias + dsd*d, exp(OSSE_SPEED_SD*s))
  if (kernel == "base") footprints(F$sites, W$U, W$V, F$hr) else footprints_alt(F$sites, W$U, W$V, F$hr, kernel)
}

# ---- alternative dispersion for the truth (extension; the estimators keep R/gaussian.R) ---------------------------
# Hite as an enlarged area: main 5 x 5 points over 1000 m x 800 m (80 ha vs 52 ha), north 3 x 3 over 500 m x 400 m;
# sigma_y x 1.5, sigma_z x 1.25 (urban roughness, meander); night stable class E-F (4) -> D (3) (urban heat island).
ALT_SY <- 1.5; ALT_SZ <- 1.25
alt_points <- function(src, nx, ny, wx, wy) {
  s <- SOURCES[[src]]; dx <- if (nx > 1) seq(-wx/2, wx/2, length.out = nx) else 0; dy <- if (ny > 1) seq(-wy/2, wy/2, length.out = ny) else 0
  g <- expand.grid(dx = dx, dy = dy)
  cbind(lat = s[1] + g$dy/110540, lon = s[2] + g$dx/(111320*cos(39.81*pi/180)), H = s[3], w = 1/nrow(g))
}
ALT_GROUPS <- list(Hite = rbind(transform(as.data.frame(alt_points("HiteMain", 5, 5, 1000, 800)), w = w*HITE_SPLIT$HiteMain),
                                transform(as.data.frame(alt_points("HiteNorth", 3, 3, 500, 400)), w = w*HITE_SPLIT$HiteNorth)),
                   Suncor = as.data.frame(alt_points("Suncor", 1, 1, 0, 0)),
                   Asphalt = rbind(transform(as.data.frame(alt_points("Trumbull", 1, 1, 0, 0)), w = ASPHALT_SPLIT$Trumbull),
                                   transform(as.data.frame(alt_points("DenverRoofing", 1, 1, 0, 0)), w = ASPHALT_SPLIT$DenverRoofing)))
BASE_GROUPS <- list(Hite = rbind(transform(as.data.frame(alt_points("HiteMain", 1, 1, 0, 0)), w = HITE_SPLIT$HiteMain),
                                 transform(as.data.frame(alt_points("HiteNorth", 1, 1, 0, 0)), w = HITE_SPLIT$HiteNorth)),
                    Suncor = ALT_GROUPS$Suncor, Asphalt = ALT_GROUPS$Asphalt)
# kernel variants: "alt" = all three changes; "area", "sigma" (x1.5 / x1.25), "stab" (night E-F -> D) = one change each
KERNELS <- list(alt = list(area = TRUE, sy = ALT_SY, sz = ALT_SZ, nostable = TRUE), area = list(area = TRUE, sy = 1, sz = 1, nostable = FALSE),
                sigma = list(area = FALSE, sy = ALT_SY, sz = ALT_SZ, nostable = FALSE), stab = list(area = FALSE, sy = 1, sz = 1, nostable = TRUE))
footprint_alt <- function(site, U, V, hr, pts, zr = 3, umin = 0.5, ky = KERNELS$alt) {
  n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); if (ky$nostable) cls[cls == 4] <- 3; out <- numeric(length(U))
  for (k in seq_len(nrow(pts))) {
    bd <- bearing(ALL_SITES[[site]], c(pts$lat[k], pts$lon[k])); H <- pts$H[k]
    dth <- angdiff(wf, bd["bearing"])*pi/180; xd <- bd["dist"]*cos(dth); yd <- bd["dist"]*sin(dth); xd[xd <= 10] <- NA
    g <- sig(xd, cls); sy <- g$sy*ky$sy; sz <- g$sz*ky$sz
    cc <- pts$w[k]/(2*pi*sp*sy*sz)*exp(-yd^2/(2*sy^2))*(exp(-(zr - H)^2/(2*sz^2)) + exp(-(zr + H)^2/(2*sz^2)))
    cc[!is.finite(cc)] <- 0; out <- out + cc*1e6*PPB_PER_UGM3
  }
  out[!is.finite(U) | !is.finite(V)] <- NA; out
}
footprints_alt <- function(sites, U, V, hr, kernel = "alt") { ky <- KERNELS[[kernel]]; G <- if (ky$area) ALT_GROUPS else BASE_GROUPS
  setNames(lapply(sites, function(s) lapply(G, function(p) footprint_alt(s, U, V, hr, p, ky = ky))), sites) }

# ---- synthetic observations for one scenario --------------------------------------------------------------------
# sc: list(name, noise, instr, dsd, var = "none"|"lognorm"|"onoff", bg, Q); instr = TRUE sets gain, floor and avg (each can be
# switched separately with sc$gain, sc$floor, sc$avg for the S2 decomposition)
osse_synth <- function(fr, rnd, sc, FPA, FPB, Q_suncor = 7, Q_asphalt = 9.3) {
  A <- fr$A; B <- fr$B
  for (k in c("gain", "floor", "avg")) if (is.null(sc[[k]])) sc[[k]] <- sc$instr
  hv <- switch(sc$var, none = 1, lognorm = rnd$ln, onoff = rnd$onoff)
  conc <- function(FP, sites, hvar) sapply(sites, function(s) (sc$Q*hvar*FP[[s]]$Hite + Q_suncor*FP[[s]]$Suncor + Q_asphalt*FP[[s]]$Asphalt)/TPY_PER_GS)
  obs5 <- function(C, tt, sites, noise, off, bg) {
    G <- if (sc$gain) osse_gain(sites, tt) else matrix(1, length(tt), length(sites))
    X <- C + if (sc$bg) bg else 0
    X <- G*X; if (sc$noise) X <- X + noise + matrix(off[sites], nrow(X), length(sites), byrow = TRUE)
    if (isTRUE(sc$zeros)) for (j in seq_along(sites)) {            # shift so the native zero share matches the real 2025 share
      X[, j] <- X[, j] - quantile(X[, j], OSSE_ZERO_SHARE[sites[j]], na.rm = TRUE, names = FALSE) }
    if (sc$floor) X <- pmax(X, 0)                                  # published 5-min values are floored at 0
    X
  }
  publish <- function(N, avail) { M <- N; if (sc$avg) for (j in seq_len(ncol(M))) M[, j] <- roll_mean(N[, j], 12, 9); M[!avail] <- NA; M }
  # 2025 frame
  bgA <- background(A$t, rnd$slowA)
  NA5 <- obs5(conc(FPA, A$sites, hv), A$t, A$sites, rnd$noiseA, rnd$off, bgA); colnames(NA5) <- A$sites
  pubA <- publish(NA5, A$avail)
  # Q4 frame (CCND 10 sites + Birch)
  hvB <- if (length(hv) > 1) { x <- hv[B$iA]; x[is.na(x)] <- 1; x } else 1
  bgB <- { x <- bgA[B$iA]; x[is.na(x)] <- background(B$t[is.na(x)], 0); x }
  CB <- conc(FPB, B$sites, hvB)
  NB5 <- obs5(CB[, SITE_LIST], B$t, SITE_LIST, rnd$noiseB, rnd$off, bgB); colnames(NB5) <- SITE_LIST
  pubB <- publish(NB5, B$avail)
  # Birch 1-min: truth of its 5-min bin + background + 1-min AR(1) noise + offset; gain 1, not floored (as the real record)
  cb <- CB[B$b1bin, "BIRCH"] + (if (sc$bg) bgB[B$b1bin] else 0)
  if (sc$noise) cb <- cb + rnd$noiseB1 + rnd$off["BIRCH"]
  cb[!B$b1avail] <- NA
  b1 <- data.table(t = B$b1t, h2s = cb, u = NA_real_, v = NA_real_); b5 <- birch_five_min(copy(b1))
  bh5 <- series_at(b5$t, b5$h2s, B$t)
  bh <- if (sc$avg) roll_mean(bh5, 12, 9) else bh5                  # Birch column as panel_q4 builds it (trailing hour)
  X <- c(list(h2s = cbind(pubB, BIRCH = bh)), B$gases)
  list(pubA = pubA, X = X, natB = { M <- NB5; M[!B$avail] <- NA; cbind(M, BIRCH = bh5) }, b1 = b1)
}

# ---- peak-based estimator (new): largest 5-min enhancement in each detected Hite plume, centreline-inverted ---------
peak_based <- function(EV, SR, tt, native, max_ang = 30, min_ws = 0.8) {
  E5 <- enhancement(native); cands <- c("HiteMain", "HiteNorth"); out <- list()
  for (e in EV[final == "Hite"]$ev) {
    ev <- EV[ev == e]; best <- NULL
    for (r in which(SR$ev == e)) {
      a <- unlist(SR[r, paste0("dang_", cands), with = FALSE]); names(a) <- cands; c <- names(which.min(a))
      if (a[c] > max_ang || !(isTRUE(SR$wspd[r] >= min_ws))) next
      s <- SR$site[r]; k <- which(tt >= ev$t0 - 3600 & tt <= ev$t1)   # published values are trailing hours: look back 1 h
      x <- E5[k, s]; if (!any(is.finite(x))) next
      j <- k[which.max(x)]; g <- site_gain(s, tt[j]); dc <- E5[j, s]/g
      if (is.null(best) || dc > best$dc) best <- list(dc = dc, site = s, c = c, t = tt[j], ws = SR$wspd[r])
    }
    if (is.null(best)) next
    dist <- bearing(ALL_SITES[[best$site]], SOURCES[[best$c]][1:2])["dist"]
    fac <- centerline_factor(dist, best$ws, mst_hour(best$t), H = SOURCES[[best$c]][3])
    out[[length(out) + 1]] <- data.table(ev = e, site = best$site, t = best$t, dc_ppb = best$dc, Q_tpy = best$dc*fac*TPY_PER_GS)
  }
  rbindlist(out)
}

# ---- run every estimator on one dataset ---------------------------------------------------------------------------
# pubA: 2025 published-style H2S (sites A$sites); X: Q4 list for detection (h2s incl. BIRCH + real co-pollutants);
# natB: Q4 5-min (pre-averaging) H2S incl. BIRCH; b1: Birch 1-min.  gain = the CCND_GAIN the estimator assumes.
osse_estimate <- function(fr, pubA, X, natB, b1, gain = 0.70) {
  A <- fr$A; B <- fr$B; old <- CCND_GAIN; assign("CCND_GAIN", gain, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  spA <- sqrt(A$U^2 + A$V^2); enhA <- enhancement(pubA)
  trans <- !is.na(spA) & spA >= TRANSPORT_MIN_WS; allh <- !is.na(spA)
  q_tr <- ratio_by_site(enhA, A$FP, "Hite", trans, A$day, A$t, site_mask = A$site_mask)$q
  q_al <- ratio_by_site(enhA, A$FP, "Hite", allh, A$day, A$t, site_mask = A$site_mask)$q
  nn <- tryCatch(binned_nnls(enhA, A$FP, trans, wind_from(A$U, A$V), spA, A$hr, A$t, site_mask = A$site_mask), error = function(e) c(Hite = NA))
  # Q4 2025, Birch wind: detection + chemistry, event-masked ratio (Part A), plume-conditioned, peak-based
  D <- detect_events(B$t, X, B$U, B$V); C <- chemistry(D$EV, D$SR); EV <- C$EV; SR <- C$SR
  spB <- sqrt(B$U^2 + B$V^2); mH <- rep(TRUE, length(B$t))
  for (r in which(EV$final %in% c("Refinery", "other/local"))) mH[B$t >= EV$t0[r] & B$t <= EV$t1[r]] <- FALSE
  enhB <- enhancement(X$h2s); sB <- setdiff(colnames(enhB), "CM6")
  rq <- ratio_by_site(enhB, B$FP[sB], "Hite", !is.na(spB) & spB >= TRANSPORT_MIN_WS & mH, B$day, B$t)$q
  pc <- tryCatch(plume_conditioned(EV, SR, b1, target = "Hite"), error = function(e) list(s = list()))
  pk <- peak_based(EV, SR, B$t, natB)
  c(ratio_transport_2025 = median(q_tr), ratio_allhours_2025 = median(q_al), nnls_transport_2025 = unname(nn["Hite"]),
    ratio_transport_q4_birch = median(rq[setdiff(names(rq), "CM9")]),
    plume_conditioned_q4 = if (length(pc$s)) pc$s$median else NA_real_,
    peak_based_q4 = if (nrow(pk)) median(pk$Q_tpy) else NA_real_,
    n_hite_events = sum(EV$final == "Hite"), n_events = nrow(EV))
}

OSSE_SCENARIOS <- list(
  list(name = "S0_perfect",        noise = FALSE, instr = FALSE, dsd = 0,  var = "none",    bg = FALSE, Q = 20),
  list(name = "S1_noise",          noise = TRUE,  instr = FALSE, dsd = 0,  var = "none",    bg = FALSE, Q = 20),
  list(name = "S2a_gain_only",     noise = TRUE,  instr = FALSE, gain = TRUE, dsd = 0, var = "none", bg = FALSE, Q = 20),
  list(name = "S2b_gain_floor",    noise = TRUE,  instr = FALSE, gain = TRUE, floor = TRUE, dsd = 0, var = "none", bg = FALSE, Q = 20),
  list(name = "S2c_avg_only",      noise = TRUE,  instr = FALSE, avg = TRUE, dsd = 0, var = "none", bg = FALSE, Q = 20),
  list(name = "S2_instrument",     noise = TRUE,  instr = TRUE,  dsd = 0,  var = "none",    bg = FALSE, Q = 20),
  list(name = "S3_wind15",         noise = TRUE,  instr = TRUE,  dsd = 15, var = "none",    bg = FALSE, Q = 20),
  list(name = "S3_wind30",         noise = TRUE,  instr = TRUE,  dsd = 30, var = "none",    bg = FALSE, Q = 20),
  list(name = "S4_lognormal",      noise = TRUE,  instr = TRUE,  dsd = 15, var = "lognorm", bg = FALSE, Q = 20),
  list(name = "S4_onoff20",        noise = TRUE,  instr = TRUE,  dsd = 15, var = "onoff",   bg = FALSE, Q = 20),
  list(name = "S5_bg_lognormal",   noise = TRUE,  instr = TRUE,  dsd = 15, var = "lognorm", bg = TRUE,  Q = 20),
  list(name = "S5_bg_onoff20",     noise = TRUE,  instr = TRUE,  dsd = 15, var = "onoff",   bg = TRUE,  Q = 20),
  list(name = "S5_bg_lognorm_w30", noise = TRUE,  instr = TRUE,  dsd = 30, var = "lognorm", bg = TRUE,  Q = 20),
  list(name = "S6_Q5",             noise = TRUE,  instr = TRUE,  dsd = 15, var = "lognorm", bg = TRUE,  Q = 5),
  list(name = "S6_Q50",            noise = TRUE,  instr = TRUE,  dsd = 15, var = "lognorm", bg = TRUE,  Q = 50))

# one replicate, all scenarios (truth footprints cached by wind-error SD)
osse_replicate <- function(fr, rep, scen = OSSE_SCENARIOS) {
  rnd <- osse_draw(fr, rep); cache <- list(); rows <- list()
  for (sc in scen) {
    if (sc$name == "S0_perfect" && rep > 1) next                   # deterministic: one replicate only
    kn <- if (is.null(sc$kernel)) "base" else sc$kernel; wn <- if (is.null(sc$wind)) "base" else sc$wind; bs <- if (is.null(sc$bias)) 0 else sc$bias
    key <- paste(sc$dsd, kn, wn, bs)
    if (is.null(cache[[key]])) cache[[key]] <- list(A = truth_fp(fr$A, rnd, sc$dsd, "A", kn, wn, bs), B = truth_fp(fr$B, rnd, sc$dsd, "B", kn, wn, bs))
    t0 <- Sys.time(); S <- osse_synth(fr, rnd, sc, cache[[key]]$A, cache[[key]]$B)
    est <- osse_estimate(fr, S$pubA, S$X, S$natB, S$b1, gain = if (isTRUE(sc$gain) || (is.null(sc$gain) && sc$instr)) 0.70 else 1)
    rows[[length(rows) + 1]] <- data.table(scenario = sc$name, replicate = rep, estimator = names(est), Q_est = unname(est), Q_true = sc$Q,
                                           sec = as.numeric(Sys.time() - t0, units = "secs"))
  }
  rbindlist(rows)
}
