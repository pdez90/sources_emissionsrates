# Multi-pollutant descriptive statistics, mobile-lab comparison and multi-source emission estimates.
# Species measured by CCND (published 1-h means at 5-min steps): h2s, so2, no2 (ppb); co, tvoc (ppm); benzene,
# toluene, ethylbenzene, xylenes (ppb; 2025, six sites). Only H2S has a reference check (Birch); the other species are
# used as published (gain 1).
SPECIES_INFO <- data.table(
  sp    = c("h2s", "so2", "no2", "co", "tvoc", "benz", "tol", "ebz", "xyl"),
  label = c("H2S", "SO2", "NO2", "CO", "tVOC", "Benzene", "Toluene", "Ethylbenzene", "Xylenes"),
  unit  = c("ppb", "ppb", "ppb", "ppm", "ppm", "ppb", "ppb", "ppb", "ppb"),
  to_ppb = c(1, 1, 1, 1000, 1000, 1, 1, 1, 1),
  mw    = c(34.08, 64.07, 46.01, 28.01, 56.11, 78.11, 92.14, 106.17, 106.17))   # tVOC: PID, isobutylene-equivalent (56.11)
# ---------------- roads as line sources ----------------
ROAD_BBOX <- c(xmin = -105.00, ymin = 39.76, xmax = -104.86, ymax = 39.87)
road_points_build <- function(step_m = 150) {
  e <- new.env(); load(RAW_ROADS, envir = e); r <- get(ls(e)[1], e)
  r <- sf::st_transform(r, 4326); bb <- sf::st_as_sfc(sf::st_bbox(ROAD_BBOX, crs = 4326))
  r <- suppressWarnings(sf::st_intersection(r[r$MTFCC %in% c("S1100", "S1200"), ], bb))
  r <- sf::st_transform(r, 26913)
  lines_of <- function(code) { g <- sf::st_line_merge(sf::st_union(sf::st_geometry(r[r$MTFCC == code, ])))
    suppressWarnings(sf::st_cast(sf::st_cast(g, "MULTILINESTRING"), "LINESTRING")) }
  pts <- sf::st_line_sample(lines_of("S1100"), density = 1/step_m)
  pa <- sf::st_line_sample(lines_of("S1200"), density = 1/step_m)
  tod <- function(p, grp) { p <- sf::st_transform(sf::st_cast(p[!sf::st_is_empty(p)], "POINT"), 4326); xy <- sf::st_coordinates(p); data.table(group = grp, lat = xy[, 2], lon = xy[, 1]) }
  len <- function(code) as.numeric(sum(sf::st_length(r[r$MTFCC == code, ])))/1000
  d <- rbind(tod(pts, "Highways"), tod(pa, "Arterials"))
  d[, km_total := ifelse(group == "Highways", len("S1100"), len("S1200"))][, w := 1/.N, by = group]
  fwrite(d, file.path(PROCESSED, "road_points.csv")); d
}
road_points <- function() fread(file.path(PROCESSED, "road_points.csv"))
# footprint (ppb per g/s of the whole group) of a set of equally weighted ground-level points
footprint_points <- function(site, U, V, hr, pts, H = 1, zr = 3, umin = 0.5) {
  n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); out <- numeric(length(U))
  for (k in seq_len(nrow(pts))) {
    bd <- bearing(ALL_SITES[[site]], c(pts$lat[k], pts$lon[k])); if (bd["dist"] < 50) next
    dth <- angdiff(wf, bd["bearing"])*pi/180; xd <- bd["dist"]*cos(dth); yd <- bd["dist"]*sin(dth); xd[xd <= 10] <- NA
    g <- sig(xd, cls); cc <- pts$w[k]/(2*pi*sp*g$sy*g$sz)*exp(-yd^2/(2*g$sy^2))*(exp(-(zr - H)^2/(2*g$sz^2)) + exp(-(zr + H)^2/(2*g$sz^2)))
    cc[!is.finite(cc)] <- 0; out <- out + cc*1e6*PPB_PER_UGM3
  }
  out[!is.finite(U) | !is.finite(V)] <- NA; out
}
# NB: PPB_PER_UGM3 is H2S-specific; footprints are therefore "ppb of an H2S-weight gas per g/s". A species with molar mass
# MW has rate (g/s) = fitted value x MW / 34.08 (see mass_rate()).
mass_rate <- function(q_h2s_equiv_tpy, mw) q_h2s_equiv_tpy*mw/34.08
# ---------------- descriptive statistics ----------------
describe_panel <- function(P, keys = SPECIES_INFO$sp, years = 2022:2025) {
  yr <- as.integer(format(P$t, "%Y", tz = TZ_MST)); rows <- list()
  for (k in keys) { if (is.null(P[[k]])) next; M <- P[[k]]
    for (s in SITE_LIST) for (y in years) { x <- M[yr == y, s]; v <- x[is.finite(x)]
      if (length(v) < 100) next
      rows[[length(rows) + 1]] <- data.table(species = k, site = s, year = y, coverage = mean(is.finite(x)), mean = mean(v), median = median(v),
        p95 = unname(quantile(v, .95)), p99 = unname(quantile(v, .99)), max = max(v), frac_zero = mean(v == 0)) } }
  out <- rbindlist(rows); merge(out, SPECIES_INFO[, .(species = sp, label, unit)], by = "species")
}
diurnal <- function(P, keys, year = 2025) {
  yr <- as.integer(format(P$t, "%Y", tz = TZ_MST)); h <- as.integer(format(P$t - 30*60, "%H", tz = TZ_MST)); m <- yr == year
  rbindlist(lapply(keys, function(k) if (is.null(P[[k]])) NULL else
    data.table(species = k, hour = 0:23, mean = sapply(0:23, function(hh) mean(P[[k]][m & h == hh, ], na.rm = TRUE)))))
}
species_correlation <- function(P, keys, year = 2025) {
  yr <- as.integer(format(P$t, "%Y", tz = TZ_MST)); hourly <- as.integer(format(P$t, "%M", tz = TZ_MST)) == 0; m <- yr == year & hourly
  keys <- keys[sapply(keys, function(k) !is.null(P[[k]]))]
  X <- sapply(keys, function(k) as.vector(P[[k]][m, ]))
  C <- matrix(NA, length(keys), length(keys), dimnames = list(keys, keys))
  for (a in seq_along(keys)) for (b in seq_along(keys)) { ok <- is.finite(X[, a]) & is.finite(X[, b]); if (sum(ok) > 500) C[a, b] <- cor(X[ok, a], X[ok, b], method = "spearman") }
  C
}
# ---------------- mobile labs ----------------
MOBILE_SPECIES <- c(h2s = "Hydrogen_Sulfide_ppb", benz = "Benzene_ppb", tol = "Toluene_ppb", xyl = "Xylene_ppb", tmb = "Trimethylbenzene_ppb", hcn = "Hydrogen_Cyanide_ppb")
mobile_load <- function() {
  e <- new.env(); load(RAW_MOBILE, envir = e); d <- as.data.table(get(ls(e)[1], e))
  d[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S"), tz = TZ_MST)]      # `date` is a fixed-MST wall clock
  d[, c("t", "Asset", "Site", "Latitude", "Longitude", unname(MOBILE_SPECIES)), with = FALSE]
}
in_bbox <- function(lat, lon, bb = ROAD_BBOX) lat >= bb["ymin"] & lat <= bb["ymax"] & lon >= bb["xmin"] & lon <= bb["xmax"]
describe_mobile <- function(M) {
  M <- M[in_bbox(Latitude, Longitude)]; M[, year := as.integer(format(t, "%Y", tz = TZ_MST))]
  rbindlist(lapply(names(MOBILE_SPECIES), function(k) { col <- MOBILE_SPECIES[[k]]
    M[is.finite(get(col)), .(species = k, n_seconds = .N, days = uniqueN(as.Date(t)), mean = mean(get(col)), median = median(get(col)), p95 = quantile(get(col), .95),
                             p99 = quantile(get(col), .99), max = max(get(col)), frac_le0 = mean(get(col) <= 0)), by = year] }))
}
# mobile passes within `radius` m of each fixed site (contiguous seconds, gaps <= 60 s, >= 30 s long)
mobile_passes <- function(M, radius = 300, min_s = 30) {
  rows <- list()
  for (s in names(ALL_SITES)) {
    ll <- ALL_SITES[[s]]; dx <- (M$Longitude - ll[2])*111320*cos(ll[1]*pi/180); dy <- (M$Latitude - ll[1])*110540
    m <- which(sqrt(dx^2 + dy^2) <= radius); if (!length(m)) next
    x <- M[m][order(t)]; g <- cumsum(c(1, diff(as.numeric(x$t)) > 60)); x[, pass := g]
    p <- x[, c(list(t0 = min(t), t1 = max(t), n = .N), lapply(MOBILE_SPECIES, function(cn) mean(get(cn), na.rm = TRUE))), by = pass][n >= min_s]
    p[, site := s]; rows[[s]] <- p
  }
  rbindlist(rows, fill = TRUE)
}
# attach fixed-site values to passes: published trailing 1-h value at the pass end (CCND), native 5-min mean over the pass +/- 5 min
attach_fixed <- function(PS, P, N = NULL, b1 = NULL) {
  for (k in intersect(c("h2s", "benz", "tol", "xyl"), names(MOBILE_SPECIES))) {
    PS[[paste0("ccnd1h_", k)]] <- NA_real_; PS[[paste0("native5_", k)]] <- NA_real_
    if (is.null(P[[k]])) next
    for (i in seq_len(nrow(PS))) { s <- PS$site[i]; if (!s %in% SITE_LIST) next
      j <- findInterval(as.numeric(PS$t1[i]) + 3600*0.5, as.numeric(P$t)); if (j < 1) next
      PS[[paste0("ccnd1h_", k)]][i] <- P[[k]][j, s]
      if (!is.null(N) && !is.null(N[[k]])) { w <- N$t >= PS$t0[i] - 300 & N$t <= PS$t1[i] + 300; if (any(w)) PS[[paste0("native5_", k)]][i] <- mean(N[[k]][w, s], na.rm = TRUE) } }
  }
  if (!is.null(b1)) { PS$birch_h2s <- NA_real_
    for (i in which(PS$site == "BIRCH")) { w <- b1$t >= PS$t0[i] & b1$t <= PS$t1[i] + 60; if (any(w)) PS$birch_h2s[i] <- mean(b1$h2s[w], na.rm = TRUE) } }
  PS
}
compare_passes <- function(PS) {
  out <- list()
  add <- function(k, fixed, lab) { ok <- is.finite(PS[[k]]) & is.finite(PS[[fixed]]); if (sum(ok) < 5) return(NULL)
    data.table(species = k, fixed = lab, n_passes = sum(ok), n_sites = uniqueN(PS$site[ok]), mobile_median = median(PS[[k]][ok]), fixed_median = median(PS[[fixed]][ok]),
               mobile_mean = mean(PS[[k]][ok]), fixed_mean = mean(PS[[fixed]][ok]), spearman = suppressWarnings(cor(PS[[k]][ok], PS[[fixed]][ok], method = "spearman")),
               frac_mobile_gt_fixed = mean(PS[[k]][ok] > PS[[fixed]][ok])) }
  for (k in c("h2s", "benz", "tol", "xyl")) { out[[length(out) + 1]] <- add(k, paste0("ccnd1h_", k), "CCND published 1-h"); out[[length(out) + 1]] <- add(k, paste0("native5_", k), "CCND native 5-min") }
  out[[length(out) + 1]] <- add("h2s", "birch_h2s", "Birch Street (T101)")
  rbindlist(out)
}
# ---------------- multi-source, multi-species inversion ----------------
# joint NNLS on binned sums (as binned_nnls) for any set of sources in FP; gain = function(site, t)
nnls_multi <- function(enh, FP, base, wf, sp, hr, tt, gain, site_mask = NULL, min_count = 12) {
  db <- wf %/% 10; sb <- findInterval(sp, c(1.5, 3)); nb <- as.integer(hr < 7 | hr >= 19); src <- names(FP[[1]]); G <- list()
  for (s in names(FP)) {
    F <- FP[[s]]; m <- base & is.finite(enh[, s]) & Reduce(`&`, lapply(F, is.finite)); if (!is.null(site_mask[[s]])) m <- m & site_mask[[s]]
    d <- data.table(o = enh[m, s]/gain(s, tt[m]), b = db[m], s_ = sb[m], n = nb[m]); for (k in src) d[[k]] <- F[[k]][m]
    G[[s]] <- d[, c(list(c = .N), lapply(.SD, sum)), by = .(b, s_, n), .SDcols = c("o", src)][, site := s]
  }
  G <- rbindlist(G)[c >= min_count]; w <- 1/sqrt(G$c)
  fit <- nnls::nnls(as.matrix(G[, src, with = FALSE])*w, G$o*w)
  setNames(fit$x*TPY_PER_GS, src)
}
# plume chemistry: emission ratio dX/dH2S (ppb/ppb) over the event-sites of events attributed to `cls`, transport only.
# dX and dH2S are means over the same 35-min window around the site peak (mh2s; older outputs fall back to the peak
# dh2s); H2S is divided by the instrument gain.  ratio = sum(dX)/sum(dH2S) (enhancement-weighted); CI = event bootstrap.
# attr = "final" (geometry + chemistry) or "geom_attrib" (geometry only: no circularity for CO, benzene, NO2).
plume_ratios <- function(EV, SR, cls, attr = "final", nb = 500, seed = 1, by = NULL) {
  evc <- EV[get(attr) == cls & regime == "transport"]$ev; h0 <- if ("mh2s" %in% names(SR)) "mh2s" else "dh2s"
  d <- SR[ev %in% evc & is.finite(get(h0)) & get(h0) > 0]
  d[, g := mapply(function(s, t) site_gain(s, t), site, tpeak)]; d[, h := get(h0)/g]
  if (!is.null(by)) d <- merge(d, EV[, c("ev", by), with = FALSE], by = "ev")
  cols <- c(so2 = "dso2", no2 = "dno2", co = "dco", tvoc = "dtvoc", benz = "dbenz", tol = "dtol", ebz = "debz", xyl = "dxyl"); set.seed(seed)
  one <- function(x, k) { f <- SPECIES_INFO[sp == k]$to_ppb; cn <- cols[[k]]; r <- sum(x[[cn]])*f/sum(x$h); evs <- unique(x$ev)
    b <- replicate(nb, { e <- sample(evs, length(evs), TRUE); y <- x[data.table(ev = e), on = "ev", allow.cartesian = TRUE]; sum(y[[cn]])*f/sum(y$h) })
    data.table(source = cls, attribution = attr, species = k, n_event_sites = nrow(x), n_events = length(evs), ratio_ppb_per_ppb = r,
               lo = unname(quantile(b, .025)), hi = unname(quantile(b, .975)), median_site_ratio = median(x[[cn]]*f/x$h)) }
  grp <- if (is.null(by)) list(all = d) else split(d, by = by)
  rbindlist(lapply(names(grp), function(gn) rbindlist(lapply(intersect(names(cols), sub("^d", "", names(d))), function(k) {
    x <- grp[[gn]][is.finite(get(cols[[k]]))]; if (length(unique(x$ev)) < 5) return(NULL); o <- one(x, k); if (!is.null(by)) o[, group := gn]; o }))))
}
# per-site masks from co-pollutant enhancement (traffic screen): TRUE = keep.  A 5-min step is dropped when the NO2
# enhancement exceeds the site's `q` quantile while H2S is not enhanced (> 1 ppb), i.e. a combustion/traffic plume
# without H2S, or when CO is enhanced > co_ppm.
traffic_mask <- function(EN, EH, q = 0.9, co_ppm = 0.1) {
  setNames(lapply(colnames(EH), function(s) {
    keep <- rep(TRUE, nrow(EH))
    if (!is.null(EN$no2) && s %in% colnames(EN$no2)) { x <- EN$no2[, s]; thr <- quantile(x, q, na.rm = TRUE); keep <- keep & !(is.finite(x) & x > thr & !(is.finite(EH[, s]) & EH[, s] > 1)) }
    if (!is.null(EN$co) && s %in% colnames(EN$co)) { x <- EN$co[, s]; keep <- keep & !(is.finite(x) & x > co_ppm) }
    keep }), colnames(EH))
}
