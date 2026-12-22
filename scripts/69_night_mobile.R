# Step 69: CDPHE Commerce City night mobile surveys (8 Dec 2025, EMU, 1 s; 9 Mar 2026, CAT, 2 s; 8 Jun 2026; 24 Aug 2026).
# Extended 2026-12-17 to the June and August nights (workbook with four data sheets). Birch wind ends 2026-06-30 and the CCND
# workbooks end with Q1 2026, so: 8 Jun has Birch wind and the Birch receptor only (no CCND, no CM8 wind); 24 Aug has no
# independent wind at all, so it gives concentration evidence only. H2S values with CDPHE flag HI (above the typical
# calibration range, informational) are kept; every H2S estimate is also run without them, and without stationary near-calm
# rows (van parked for >= 60 s with Birch wind < 0.8 m/s, or the van's own wind < 0.8 m/s where Birch is missing), which
# are not usable for a plume inversion. Stationary episodes are located against Hite, the Delgany interceptor odor-control
# site (6450 York St, approximate), the step-41 residual-scan peak (39.810, -104.962) and Suncor (night_stationary_episodes.csv).
# Workbook (CDPHE, not committed): NIGHT_XLSX, default <project>/cdphe_evening_deployments/2025_2026_CommerceCityNight.xlsx.
# Contents: H2S, HCN, BTX, trimethylbenzene (ppb), CH4 (ppm), GPS, van met (wind, RH, P, T), CDPHE qualifier flags.
# No methanethiol, no ethane. The van's wind is apparent wind while it moves (corr. with van speed 0.68 / 0.94; CDPHE flags
# most of it QW) and is absent after 20:07 MST on 9 Mar, so every estimate uses Birch St 1-min wind (10-min centred vector mean);
# CM8-scaled regional wind is a sensitivity. The van's own wind is used only as a check while the van is parked.
#  1. Hite H2S: (a) zeros-retained sector estimator of step 60 (5-s bins, 20-min q10 baseline, Hite-only axis 0.3-3 km within
#     20 deg, off-axis control > 60 deg, repo kernel at the van, Hite area split); (b) step-55 mean plume (0.4-4 km, 20 deg,
#     +/-600-row q20 baseline, > 45 deg off-axis correction); (c) the Toxics peak chain of step 55 (R/mobile_osse.R) with a
#     night Turner class (clear sky: < 3 m/s F, 3-5 E, >= 5 D), as written (B-D gate) and with the gate opened to D-F;
#     (d) the step-55 simulation on this night's route and wind, 25 t/yr, 30 replicates; (e) fixed sites the same evening
#     (ratio_by_site, Part B sites + Birch, 15-min block bootstrap) and step 52's 18-21 / 21-24 MST rates.
#  2. Van vs fixed monitors: passes within 300 m of Birch or a CCND site vs the simultaneous monitor value.
#  3. CH4: step-60 sectors (Hite only / Suncor only / both / control), CH4-H2S co-location, CH4 peaks located against Hite, the
#     CDPHE NW hotspot (39.823, -104.974) and the ethane-free WNW stretch of the car drives (104.978 W, 39.805-39.835 N).
#  4. Methanethiol: not in the workbook.  5. Audit factors: H2S recovery 0.63-1.03, MDL 3/5/8 ppb censoring, CH4 recovery 1.08.
# Outputs: results/night_mobile/ (aggregates only). Env: NIGHT_NREP (30), NIGHT_CORES (8).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); source(file.path(REPO, "R", "basemap.R"))
source(file.path(REPO, "R", "mobile_osse.R"))
OUT <- file.path(RESULTS, "night_mobile"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); FIG <- file.path(RESULTS, "paper_figs")
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
if (!file.exists(NIGHT_XLSX)) { cat("SKIP step 69: night workbook not found at", NIGHT_XLSX, "(set NIGHT_XLSX)\n"); quit(save = "no") }
NREP <- as.integer(envpath("NIGHT_NREP", "30")); CORES <- as.integer(envpath("NIGHT_CORES", "8")); T0 <- Sys.time(); set.seed(69); NB <- 1000
HOT <- c(39.823, -104.974); WNW_LON <- -104.978
REC <- c(H2S_lo = 0.63, H2S_hi = 1.03, CH4 = 1.08)

# ---------------- read and inventory ----------------
NM <- c("Asset", "time", "hcn", "hcn_f", "h2s", "h2s_f", "benz", "benz_f", "tol", "tol_f", "tmb", "tmb_f", "xyl", "xyl_f", "ch4", "ch4_f",
        "lat", "lon", "gps_f", "ws_mph", "wd", "rh", "p_mb", "t_F", "met_f")
rd <- function(sh) { x <- suppressWarnings(as.data.table(readxl::read_excel(NIGHT_XLSX, sheet = sh, guess_max = 1e5))); stopifnot(ncol(x) == length(NM)); setnames(x, NM)
  x[, t := as.POSIXct(substr(time, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST)][, night := sh][]   # stamps carry -0700: true MST
}
SH <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE); V <- setNames(lapply(SH, rd), SH)
MDT_NIGHT <- function(nt) as.integer(substr(nt, 6, 7)) %in% 3:10   # stamps are MST; local clock time is MDT from March to October
for (nt in SH) V[[nt]][, h2s_hi := grepl("HI", h2s_f)][, h2s_noHI := fifelse(h2s_hi, NA_real_, h2s)]
spd_van <- function(x) { d <- c(NA, sqrt(diff(x$lon*111320*cos(39.81*pi/180))^2 + diff(x$lat*110540)^2)/diff(as.numeric(x$t))); d }
INV <- rbindlist(lapply(V, function(x) { vs <- spd_van(x); data.table(night = x$night[1], asset = x$Asset[1], start_mst = format(min(x$t)), end_mst = format(max(x$t)), rows = nrow(x),
  step_s_median = median(diff(as.numeric(x$t))), gps_share = mean(is.finite(x$lat)), h2s_share = mean(is.finite(x$h2s)), h2s_below_mdl_flag = mean(x$h2s_f %in% "MD"),
  h2s_nulled_BR = sum(x$h2s_f %in% "BR"), h2s_max = max(x$h2s, na.rm = TRUE), ch4_share = mean(is.finite(x$ch4)), ch4_max_ppm = max(x$ch4, na.rm = TRUE),
  benzene_share = mean(is.finite(x$benz)), hcn_max = max(x$hcn, na.rm = TRUE), van_wind_share = mean(is.finite(x$ws_mph)), van_wind_QW = mean(x$met_f %in% "QW"),
  corr_vanwind_vs_vanspeed = cor(vs, x$ws_mph*0.44704, use = "complete.obs"), methanethiol = FALSE, ethane = FALSE) }))
fwrite(INV[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)], file.path(OUT, "night_inventory.csv")); print(INV)

# ---------------- wind: Birch 1-min (10-min centred vector mean); CM8-scaled regional (5-min) as sensitivity ----------------
b1 <- birch_load_1min(); b5 <- birch_five_min(b1); P <- load_panel()
cen <- function(x, k = 10) as.numeric(frollmean(x, k, align = "center", na.rm = TRUE))
nd <- as.POSIXct(gsub("\\.", "-", SH), tz = TZ_MST); B1 <- b1[Reduce(`|`, lapply(nd, function(d) t >= d - 86400 & t < d + 2*86400))]
setorder(B1, t); B1[, `:=`(us = cen(u), vs = cen(v))]
# Q1 2026 CCND frame for 9 Mar (as step 61)
q1 <- local({ f <- file.path(RAW_CCND, "CCND Q1 2026 Data.xlsx"); if (!file.exists(f)) return(NULL); tag <- extract_workbook(f); Q <- quarter_frames(tag)
  tt <- seq(as.POSIXct("2026-03-07 00:05:00", tz = TZ_MST), as.POSIXct("2026-03-12 00:00:00", tz = TZ_MST), by = 300); n <- length(tt)
  M <- matrix(NA_real_, n, 10, dimnames = list(NULL, SITE_LIST)); d <- Q$gases$h2s; i <- match(as.numeric(d$t_mst), as.numeric(tt)); ok <- !is.na(i)
  for (s in intersect(SITE_LIST, names(d))) M[i[ok], s] <- d[[s]][ok]; out <- list(t = tt, h2s = M)
  W <- Q$wind; for (k in c("u", "v")) { M <- matrix(NA_real_, n, 10, dimnames = list(NULL, SITE_LIST)); i <- match(as.numeric(W$t5), as.numeric(tt)); j <- match(as.character(W$site), SITE_LIST)
    ok <- !is.na(i) & !is.na(j); M[cbind(i[ok], j[ok])] <- W[[k]][ok]; out[[k]] <- M }; out })
panel_for <- function(nt) if (nt == "2025.12.08") P else if (nt == "2026.03.09") q1 else NULL
attach_wind <- function(x) {
  m <- match(floor(as.numeric(x$t)/60)*60, as.numeric(B1$t)); x[, `:=`(u = B1$us[m], v = B1$vs[m])]
  PP <- panel_for(x$night[1]); if (!is.null(PP)) { te <- bin_end(x$t, 300); W <- regional_wind(PP, te); x[, `:=`(u8 = W$U, v8 = W$V)] } else x[, `:=`(u8 = NA_real_, v8 = NA_real_)]
  x[, `:=`(wf = wind_from(u, v), ws = sqrt(u^2 + v^2), hr = as.integer(format(t, "%H")), vspd = spd_van(x))][] }
V <- lapply(V, attach_wind)
for (nt in SH) V[[nt]][, `:=`(parked = { m <- frollmean(fifelse(is.finite(vspd), vspd, 0), 31, align = "center") < 0.5; m[is.na(m)] <- FALSE
  r <- rleid(m); m & ave(seq_along(m), r, FUN = length)*median(diff(as.numeric(t)), na.rm = TRUE) >= 60 },
  wind_ms = fifelse(is.finite(ws), ws, ws_mph*0.44704))][, calm_parked := parked & ((!is.finite(ws) | ws < 0.8) | (is.finite(ws_mph) & ws_mph*0.44704 < 0.8))][, `:=`(h2s_moving = fifelse(calm_parked, NA_real_, h2s), h2s_noparked = fifelse(parked, NA_real_, h2s))]
# van wind check while parked (speed < 0.3 m/s for the surrounding 30 s), not flagged QW
WC <- rbindlist(lapply(V, function(x) { k <- which(frollmean(fifelse(is.finite(x$vspd), x$vspd, 0), 31, align = "center") < 0.3 & is.finite(x$ws_mph) & !(x$met_f %in% "QW") & is.finite(x$wf))
  if (length(k) < 30) return(data.table(night = x$night[1], n_parked_s = length(k)))
  data.table(night = x$night[1], n_parked_s = length(k), median_abs_dir_diff_deg = median(abs(angdiff(x$wd[k], x$wf[k]))), van_over_birch_speed = median(x$ws_mph[k]*0.44704)/median(x$ws[k])) }), fill = TRUE)
fwrite(WC, file.path(OUT, "night_wind_check.csv")); print(WC)

# ---------------- geometry ----------------
geo <- function(p, lat, lon) { dx <- (p[2] - lon)*111320*cos(p[1]*pi/180); dy <- (p[1] - lat)*111320; list(d = sqrt(dx^2 + dy^2), b = (atan2(dx, dy)*180/pi) %% 360) }
classify <- function(J, wf, a = 20, dlo = 300, dhi = 3000) { aH <- abs(angdiff(wf, J$bH)); aS <- abs(angdiff(wf, J$bS))
  fifelse(J$dH >= dlo & J$dH <= dhi & aH <= a & aS > 30, "Hite only", fifelse(J$dS >= dlo & J$dS <= dhi & aS <= a & aH > 30, "Suncor only",
  fifelse(J$dH <= dhi & aH <= a & aS <= a, "both", fifelse(pmin(J$dH, J$dS) >= dlo & pmin(J$dH, J$dS) <= dhi & aH > 60 & aS > 60, "control", NA_character_)))) }
rq <- function(x, k = 241) { if (all(!is.finite(x))) return(x); y <- nafill(nafill(x, "locf"), "nocb")
  if (length(y) >= k) as.numeric(caTools::runquantile(y, k, 0.1, endrule = "quantile")) else rep(quantile(y, .1, names = FALSE), length(y)) }
bins5 <- function(x, h2s_col = "h2s") {                                     # 5-s bins with GPS (step 60 resolution)
  J <- x[is.finite(lat), .(lat = mean(lat), lon = mean(lon), h2s = mean(get(h2s_col), na.rm = TRUE), ch4 = 1000*mean(ch4, na.rm = TRUE), benz = mean(benz, na.rm = TRUE),
    u = mean(u), v = mean(v), u8 = mean(u8), v8 = mean(v8), hr = hr[1]), by = .(t5 = as.POSIXct(floor(as.numeric(t)/5)*5, origin = "1970-01-01", tz = TZ_MST))]
  for (k in c("h2s", "ch4", "benz")) set(J, which(is.nan(J[[k]])), k, NA)
  for (k in c("h2s", "ch4", "benz")) J[, (paste0("d", k)) := get(k) - rq(get(k))]
  gH <- geo(SOURCES$HitePoint, J$lat, J$lon); gS <- geo(SOURCES$Suncor, J$lat, J$lon); J[, `:=`(dH = gH$d, bH = gH$b, dS = gS$d, bS = gS$b)]
  J[, `:=`(wf = wind_from(u, v), wf8 = wind_from(u8, v8), blk = floor(as.numeric(t5)/600))][] }
# step-60 zeros-retained estimate (off-axis control), 10-min block bootstrap
emis <- function(J, var = "dh2s", wind = "birch", conv = 1, scale = 1) {
  wf <- if (wind == "birch") J$wf else J$wf8; uu <- if (wind == "birch") J$u else J$u8; vv <- if (wind == "birch") J$v else J$v8
  sec <- classify(J, wf); fp <- fp_points(J$lat, J$lon, uu, vv, J$hr)
  x <- J[[var]]*scale; ax <- !is.na(sec) & sec == "Hite only" & is.finite(x) & is.finite(fp) & fp > 0; ct <- !is.na(sec) & sec == "control" & is.finite(x)
  f <- function(ia, ic) (sum(x[ia]) - length(ia)*mean(x[ic]))/sum(fp[ia]*conv)*TPY_PER_GS
  ia <- which(ax); ic <- which(ct); if (length(ia) < 10 || length(ic) < 10) return(c(Q = NA, lo = NA, hi = NA, n_axis = length(ia), n_ctl = length(ic), axis_mean = NA, ctl_mean = NA))
  ba <- split(ia, J$blk[ia]); bc <- split(ic, J$blk[ic])
  b <- replicate(NB, f(unlist(ba[sample(length(ba), replace = TRUE)]), unlist(bc[sample(length(bc), replace = TRUE)])))
  c(Q = f(ia, ic), lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE), n_axis = length(ia), n_ctl = length(ic), axis_mean = mean(x[ia]), ctl_mean = mean(x[ic])) }
# 1-s frame for the step-55 chain
night_stab <- function(ws) ifelse(ws < 3, "F", ifelse(ws < 5, "E", "D"))
frame55 <- function(x, col = "h2s") {
  D <- x[is.finite(lat) & is.finite(u), .(grp = night, Asset, date = t, t, Latitude = lat, Longitude = lon, obs = get(col), u10 = u, v10 = v, winddir = wf, windspd = ws, hr,
                                         Temperature_F = t_F, Pressure_mb = p_mb, hpbl = 150)]
  D[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), Stab = night_stab(windspd))]
  D[, fp_model := fp_points(Latitude, Longitude, u10, v10, hr)][] }
pp_txt <- paste(deparse(body(peak_pipeline), width.cutoff = 500L), collapse = "\n"); stopifnot(grepl('c("B", "C", "D")', pp_txt, fixed = TRUE))
pp_DF <- peak_pipeline; body(pp_DF) <- parse(text = gsub('c("B", "C", "D")', 'c("B", "C", "D", "E", "F")', pp_txt, fixed = TRUE))[[1]]
# P07 step 0 keeps only points with x >= 0 and baseline >= 0; the vans' H2S baseline sits at -1 to -2 ppb at night (instrument offset),
# so the chain as written keeps nothing. The night variant opens the stability gate to D-F and adds a constant to x and baseline
# (dH2S unchanged) so that the baseline is >= 0.
pp_open <- function(D, col = "obs") { sh <- max(0, -floor(min(D$base, na.rm = TRUE))); D2 <- copy(D); set(D2, j = col, value = D2[[col]] + sh); D2[, base := base + sh]; pp_DF(D2, col) }
mp_boot <- function(D, col = "obs") {                                        # step-55 mean plume with 10-min block bootstrap
  m <- D$dist_wwtp >= 0.4 & D$dist_wwtp <= 4 & is.finite(D[[col]]) & is.finite(D$base); a <- abs(((D$winddir - D$wfd + 180) %% 360) - 180)
  ax <- which(m & a <= 20 & is.finite(D$fp_model) & D$fp_model > 0); off <- which(m & a > 45); e <- D[[col]] - D$base; blk <- floor(as.numeric(D$date)/600)
  f <- function(ia, io) c((sum(e[ia]))/sum(D$fp_model[ia])*TPY_PER_GS, (sum(e[ia]) - length(ia)*mean(e[io]))/sum(D$fp_model[ia])*TPY_PER_GS)
  if (length(ax) < 10 || length(off) < 10) return(c(raw = NA, offaxis = NA, lo = NA, hi = NA, n_axis = length(ax)))
  ba <- split(ax, blk[ax]); bo <- split(off, blk[off]); b <- replicate(NB, f(unlist(ba[sample(length(ba), replace = TRUE)]), unlist(bo[sample(length(bo), replace = TRUE)]))[2])
  r <- f(ax, off); c(raw = r[1], offaxis = r[2], lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE), n_axis = length(ax)) }

# ---------------- 1. Hite H2S from the vans ----------------
E1 <- list(); PK <- list(); PKP <- list(); Dn <- list(); Jn <- list()
HV <- c("all values" = "h2s", "HI-flagged values excluded" = "h2s_noHI", "stationary near-calm rows excluded" = "h2s_moving", "all stationary rows excluded" = "h2s_noparked")
for (nt in SH) for (hv in names(HV)) { x <- V[[nt]]; col <- HV[[hv]]; J <- bins5(x, col); if (hv == "all values") Jn[[nt]] <- J
  for (w in c("birch", "cm8")) { e <- emis(J, "dh2s", w); E1[[length(E1) + 1]] <- data.table(night = nt, h2s_values = hv, estimator = "zeros-retained sectors (step 60), 5 s", wind = w, t(e)) }
  F55 <- frame55(x, col); if (nrow(F55) < 600) next
  D <- add_baseline(F55, "obs"); if (hv == "all values") Dn[[nt]] <- D; mp <- mp_boot(D)
  E1[[length(E1) + 1]] <- data.table(night = nt, h2s_values = hv, estimator = "mean plume, off-axis corrected (step 55), 1-2 s", wind = "birch", Q = mp[["offaxis"]], lo = mp[["lo"]], hi = mp[["hi"]], n_axis = mp[["n_axis"]], raw_mean_plume = mp[["raw"]])
  for (g in c("as written (B-D)", "night classes D-F, baseline offset removed")) { pk <- if (g == "as written (B-D)") peak_pipeline(D, "obs") else pp_open(D, "obs")
    PK[[length(PK) + 1]] <- data.table(night = nt, h2s_values = hv, stability_gate = g, n_candidate_plumes = pk$n_flagged, n_kept = pk$n_kept, Q_mean = if (length(pk$Q)) mean(pk$Q) else NA_real_,
      Q_median = if (length(pk$Q)) median(pk$Q) else NA_real_, Q_max = if (length(pk$Q)) max(pk$Q) else NA_real_)
    if (length(pk$Q)) PKP[[length(PKP) + 1]] <- cbind(night = nt, h2s_values = hv, gate = g, pk$peaks[, .(time_mst = format(date), dist_km = round(dist_wwtp, 2), dH2S, Stab, theta = round(theta, 1))], Q_tpy = round(pk$Q, 1)) } }
E1 <- rbindlist(E1, fill = TRUE); PK <- rbindlist(PK); PKP <- rbindlist(PKP, fill = TRUE)
print(E1); print(PK); print(PKP)

# ---------------- 1d. step-55 simulation on the night routes, 25 t/yr ----------------
SC <- list(list(name = "M0_perfect", carrier = FALSE, wind = FALSE, fil = FALSE, var = "none"), list(name = "M1_noise_quantised", carrier = TRUE, wind = FALSE, fil = FALSE, var = "none"),
           list(name = "M2_wind_meander", carrier = TRUE, wind = TRUE, fil = FALSE, var = "none"), list(name = "M3_filaments", carrier = TRUE, wind = TRUE, fil = TRUE, var = "none"),
           list(name = "M4_lognormal", carrier = TRUE, wind = TRUE, fil = TRUE, var = "lognorm"))
QT <- 25
ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }
one_rep <- function(r, D) { set.seed(6900 + r); n <- nrow(D); hrs <- floor(as.numeric(D$date)/3600); hu <- unique(hrs); ln <- exp(rnorm(length(hu)) - 0.5); ln <- (ln/mean(ln))[match(hrs, hu)]
  dirE <- ar1(n, 0.8^(1/3600), 15) + ar1(n, exp(-1/300), 10); spdE <- ar1(n, 0.8^(1/3600), 0.3); fI <- ar1(n, exp(-1/10), 1); fA <- ar1(n, exp(-1/5), 1)
  xo <- D$obs; lag <- if (n > 7200) sample(1800:(n - 1800), 1) else max(1, n %/% 2); car <- xo[((seq_len(n) - 1 + lag) %% n) + 1]; car[!is.finite(car)] <- round(median(xo, na.rm = TRUE))
  F <- as.numeric(fI > qnorm(1 - 0.6))/0.6*exp(0.6*fA - 0.18); W <- rotate_wind(D$u10, D$v10, dirE, exp(spdE)); fpt <- fp_points(D$Latitude, D$Longitude, W$U, W$V, D$hr)
  avail <- is.finite(D$obs); rows <- list()
  for (sc in SC) { if (sc$name == "M0_perfect" && r > 1) next
    fp <- if (sc$wind) fpt else D$fp_model; conc <- QT*(if (sc$var == "lognorm") ln else 1)/TPY_PER_GS*fp*(if (sc$fil) F else 1); conc[!is.finite(conc)] <- 0
    ob <- if (sc$carrier) round(car + conc) else conc; ob[!avail] <- NA
    S <- D[, .(grp, Asset, date, dist_wwtp, wfd, winddir, windspd, hpbl, Stab, Temperature_F, Pressure_mb, fp_model)][, obs := ob]; S <- add_baseline(S, "obs")
    pa <- peak_pipeline(S, "obs"); po <- pp_open(S, "obs"); mp <- mean_plume(S, "obs")
    rows[[length(rows) + 1]] <- data.table(scenario = sc$name, replicate = r, kept_BD = pa$n_kept, kept_DF = po$n_kept, peak_mean_DF = if (length(po$Q)) mean(po$Q) else NA_real_,
      peak_max_DF = if (length(po$Q)) max(po$Q) else NA_real_, meanplume = mp[["ratio"]], meanplume_offaxis = mp[["ratio_offaxis_corrected"]]) }
  rbindlist(rows, fill = TRUE) }
SIM <- rbindlist(lapply(names(Dn), function(nt) { r <- rbindlist(parallel::mclapply(seq_len(NREP), function(i) tryCatch(one_rep(i, Dn[[nt]]), error = function(e) data.table(scenario = paste("ERROR", conditionMessage(e)))),
  mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE); r[, night := nt] }), fill = TRUE)
if (any(grepl("ERROR", SIM$scenario))) print(unique(SIM[grepl("ERROR", scenario)]$scenario)); SIM <- SIM[!grepl("ERROR", scenario)]
SIMS <- SIM[, .(n = .N, kept_BD_median = median(as.numeric(kept_BD)), kept_DF_median = median(as.numeric(kept_DF)), share_reps_no_plume_DF = mean(kept_DF == 0),
  peak_ratio_median = median(peak_mean_DF/QT, na.rm = TRUE), peak_ratio_p05 = quantile(peak_mean_DF/QT, .05, na.rm = TRUE, names = FALSE), peak_ratio_p95 = quantile(peak_mean_DF/QT, .95, na.rm = TRUE, names = FALSE),
  meanplume_offaxis_ratio_median = median(meanplume_offaxis/QT, na.rm = TRUE), meanplume_offaxis_p05 = quantile(meanplume_offaxis/QT, .05, na.rm = TRUE, names = FALSE),
  meanplume_offaxis_p95 = quantile(meanplume_offaxis/QT, .95, na.rm = TRUE, names = FALSE)), by = .(night, scenario)]
fwrite(SIM, file.path(OUT, "night_mobile_osse_reps.csv")); fwrite(SIMS[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)], file.path(OUT, "night_mobile_osse_summary.csv")); print(SIMS)

# ---------------- 1e. fixed sites, same evening ----------------
fixed_evening <- function(nt, t0, t1) { PP <- panel_for(nt); birch_only <- is.null(PP); if (birch_only) PP <- P
  tt <- seq(as.POSIXct(format(t0 - 86400, "%Y-%m-%d 00:05:00"), tz = TZ_MST), as.POSIXct(format(t1 + 86400, "%Y-%m-%d 00:00:00"), tz = TZ_MST), by = 300)
  i <- match(as.numeric(tt), as.numeric(PP$t)); sites <- if (birch_only) character() else setdiff(SITE_LIST, c("CM6", "CM9"))
  H <- cbind(PP$h2s[i, sites, drop = FALSE], BIRCH = roll_mean(series_at(b5$t, b5$h2s, tt), 12, 9)); enh <- enhancement(H); hr <- mst_hour(tt)
  win <- tt > t0 & tt <= t1; blk <- floor(as.numeric(tt)/900); rows <- list()
  for (wn in if (birch_only) "birch" else c("birch", "cm8")) { W <- if (wn == "birch") regional_wind(PP, tt, birch5 = b5) else regional_wind(PP, tt); sp <- sqrt(W$U^2 + W$V^2)
    FP <- footprints(colnames(H), W$U, W$V, hr)
    for (rg in c("transport", "all")) { base <- win & !is.na(sp) & (if (rg == "transport") sp >= TRANSPORT_MIN_WS else TRUE)
      r <- ratio_by_site(enh, FP, "Hite", base, blk, tt); if (!length(r$q)) { pt <- FP[[1]]$Hite; rows[[length(rows) + 1]] <- data.table(night = nt, window = sprintf("%s-%s", format(t0, "%H:%M"), format(t1, "%H:%M")), wind = wn, regime = rg,
        n_sites = 0L, sites = sprintf("no site with >= 20 Hite-downwind 5-min steps (%s: %d)", colnames(H)[1], sum(base & is.finite(pt) & pt > 0.05)), mean_speed = mean(sp[win], na.rm = TRUE)); next }; ci <- boot_site_median(r$daily, nb = 1000, seed = 69)
      rows[[length(rows) + 1]] <- data.table(night = nt, window = sprintf("%s-%s", format(t0, "%H:%M"), format(t1, "%H:%M")), wind = wn, regime = rg, network_Q = median(r$q), lo = ci[1], hi = ci[3],
        n_sites = length(r$q), CM8_Q = unname(r$q["CM8"]), BIRCH_Q = unname(r$q["BIRCH"]), sites = paste(names(r$q), collapse = ","), mean_speed = mean(sp[win], na.rm = TRUE)) } }
  rbindlist(rows, fill = TRUE) }
FX <- rbind(fixed_evening(SH[1], as.POSIXct("2025-12-08 17:40", tz = TZ_MST), as.POSIXct("2025-12-08 22:00", tz = TZ_MST)),
            fixed_evening(SH[1], as.POSIXct("2025-12-08 17:00", tz = TZ_MST), as.POSIXct("2025-12-09 00:00", tz = TZ_MST)),
            fixed_evening(SH[2], as.POSIXct("2026-03-09 18:50", tz = TZ_MST), as.POSIXct("2026-03-09 22:20", tz = TZ_MST)),
            rbindlist(lapply(setdiff(SH, SH[1:2]), function(nt) { x <- V[[nt]]; t0 <- as.POSIXct(floor(as.numeric(min(x$t))/300)*300, origin = "1970-01-01", tz = TZ_MST)
              t1 <- as.POSIXct(ceiling(as.numeric(max(x$t))/300)*300, origin = "1970-01-01", tz = TZ_MST); if (!any(b5$t > t0 & b5$t <= t1 & is.finite(b5$u))) return(NULL); fixed_evening(nt, t0, t1) }), fill = TRUE), fill = TRUE)
S52 <- fread(file.path(RESULTS, "diurnal", "diurnal_ratio_by_bin.csv"))[bin %in% c("18-21", "21-24")][, .(night = "step 52 (all 2025 / Q4 2025-Q2 2026)", window = bin, wind = frame, regime = "", network_Q = Q, lo, hi, n_sites)]
S52c <- fread(file.path(RESULTS, "diurnal", "diurnal_artefact_corrected.csv"))[bin %in% c("18-21", "21-24")][, .(night = "step 52, steady-source artefact corrected", window = bin, wind = "2025 CM8 wind, transport", regime = "S5 factor", network_Q = Q_corrected_S5, lo = lo_corrected_S5, hi = hi_corrected_S5)]
FX <- rbind(FX, S52, S52c, fill = TRUE); fwrite(FX[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "night_fixed_sites.csv")); print(FX)

# ---------------- 2. van passes within 300 m of a fixed monitor ----------------
MON <- ALL_SITES
VP <- rbindlist(lapply(SH, function(nt) { x <- V[[nt]][is.finite(lat) & is.finite(h2s)]; PP <- panel_for(nt)
  rbindlist(lapply(names(MON), function(s) { d <- geo(MON[[s]], x$lat, x$lon)$d; k <- which(d <= 300); if (!length(k)) return(NULL)
    g <- cumsum(c(1, diff(as.numeric(x$t[k])) > 60)); rbindlist(lapply(split(k, g), function(kk) { t0 <- min(x$t[kk]); t1 <- max(x$t[kk])
      mon_raw <- if (s == "BIRCH") { w <- b1$t >= floor(as.numeric(t0)/60)*60 & b1$t <= t1 + 60; mean(b1$h2s[w], na.rm = TRUE) } else if (is.null(PP)) NA_real_ else {
        w <- PP$t >= t0 & PP$t <= t1 + 300; mean(PP$h2s[w, s], na.rm = TRUE) }
      data.table(night = nt, monitor = s, monitor_type = if (s == "BIRCH") "Birch 1-min (instantaneous)" else "CCND 5-min (published trailing-hour mean)", start_mst = format(t0),
        duration_s = as.numeric(t1) - as.numeric(t0) + 1, n = length(kk), min_dist_m = round(min(d[kk])), van_mean = mean(x$h2s[kk]), van_max = max(x$h2s[kk]),
        van_share_ge3 = mean(x$h2s[kk] >= 3), monitor_value = mon_raw, ch4_mean_ppm = mean(x$ch4[kk], na.rm = TRUE)) })) })) }), fill = TRUE)
VP[, `:=`(monitor_value_over_gain = fifelse(monitor %in% "BIRCH" | monitor %in% T101_SITES, monitor_value, monitor_value/CCND_GAIN), van_minus_monitor = van_mean - monitor_value)]
VP <- VP[duration_s >= 10]
fwrite(VP[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "night_van_vs_monitors.csv"))
VPS <- VP[is.finite(monitor_value), .(passes = .N, van_mean = mean(van_mean), monitor_mean = mean(monitor_value), median_diff = median(van_minus_monitor),
  cor = if (.N >= 4) cor(van_mean, monitor_value) else NA_real_), by = .(night, monitor_type)]
fwrite(VPS[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "night_van_vs_monitors_summary.csv")); print(VPS)

# ---------------- 3. CH4 at night ----------------
SEC <- list(); CO <- list(); CP <- list()
for (nt in SH) { J <- Jn[[nt]]; okw <- if (nt == SH[2]) rep(TRUE, nrow(J)) else rep(TRUE, nrow(J)); sec <- classify(J, J$wf)
  for (s in c("Hite only", "Suncor only", "both", "control")) for (v in c("dch4", "dh2s", "dbenz")) { k <- which(!is.na(sec) & sec == s & is.finite(J[[v]]))
    if (length(k) < 5) { SEC[[length(SEC) + 1]] <- data.table(night = nt, sector = s, tracer = v, n_5s = length(k)); next }
    bb <- split(k, J$blk[k]); b <- replicate(NB, mean(J[[v]][unlist(bb[sample(length(bb), replace = TRUE)])]))
    SEC[[length(SEC) + 1]] <- data.table(night = nt, sector = s, tracer = v, n_5s = length(k), blocks = length(bb), excess = mean(J[[v]][k]), lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE)) }
  # co-location
  k <- is.finite(J$dch4) & is.finite(J$dh2s); top <- k & J$dch4 >= quantile(J$dch4[k], 0.99); toph <- k & J$dh2s >= 3
  cen <- function(m) c(lat = mean(J$lat[m]), lon = mean(J$lon[m]))
  cc <- cen(top); ch <- cen(toph)
  CO[[length(CO) + 1]] <- data.table(night = nt, spearman_dCH4_dH2S = cor(J$dch4[k], J$dh2s[k], method = "spearman"), share_top1pct_CH4_bins_with_dH2S_ge3 = mean(J$dh2s[top] >= 3),
    share_dH2S_ge3_bins_with_dCH4_gt_top5pct = mean(J$dch4[toph] >= quantile(J$dch4[k], 0.95)), n_dH2S_ge3 = sum(toph),
    CH4_top_centroid_lat = cc[["lat"]], CH4_top_centroid_lon = cc[["lon"]], H2S_ge3_centroid_lat = ch[["lat"]], H2S_ge3_centroid_lon = ch[["lon"]],
    centroid_separation_m = geo(cc, ch[["lat"]], ch[["lon"]])$d, CH4_top_dist_to_hotspot_m = geo(HOT, cc[["lat"]], cc[["lon"]])$d, CH4_top_dist_to_Hite_m = geo(SOURCES$HitePoint, cc[["lat"]], cc[["lon"]])$d,
    H2S_ge3_dist_to_Hite_m = geo(SOURCES$HitePoint, ch[["lat"]], ch[["lon"]])$d,
    route_min_dist_hotspot_m = min(geo(HOT, J$lat, J$lon)$d), bins_within_500m_hotspot = sum(geo(HOT, J$lat, J$lon)$d <= 500),
    max_dCH4_within_500m_hotspot = suppressWarnings(max(J$dch4[geo(HOT, J$lat, J$lon)$d <= 500], na.rm = TRUE)),
    bins_on_WNW_stretch = sum(abs(J$lon - WNW_LON)*111320*cos(39.81*pi/180) <= 300 & J$lat > 39.805 & J$lat < 39.835),
    max_dCH4_on_WNW_stretch = suppressWarnings(max(J$dch4[abs(J$lon - WNW_LON)*111320*cos(39.81*pi/180) <= 300 & J$lat > 39.805 & J$lat < 39.835], na.rm = TRUE)))
  # CH4 peaks: runs of dCH4 >= 500 ppb (gaps <= 15 s), apex located
  x <- V[[nt]][is.finite(lat) & is.finite(ch4)]; x[, dch4 := 1000*ch4 - rq(1000*ch4, if (median(diff(as.numeric(t)), na.rm = TRUE) <= 1.5) 1201 else 601)]
  kk <- which(x$dch4 >= 500); if (length(kk)) { g <- cumsum(c(1, diff(as.numeric(x$t[kk])) > 15))
    CP[[length(CP) + 1]] <- rbindlist(lapply(split(kk, g), function(r) { a <- r[which.max(x$dch4[r])]; w <- abs(as.numeric(x$t - x$t[a])) <= 30
      gh <- geo(SOURCES$HitePoint, x$lat[a], x$lon[a]); gs <- geo(SOURCES$Suncor, x$lat[a], x$lon[a]); go <- geo(HOT, x$lat[a], x$lon[a])
      data.table(night = nt, apex_mst = format(x$t[a]), apex_mdt = format(x$t[a] + 3600*MDT_NIGHT(nt)), duration_s = as.numeric(x$t[max(r)]) - as.numeric(x$t[min(r)]) + 1,
        apex_ch4_ppm = x$ch4[a], apex_dch4_ppb = x$dch4[a], h2s_max_pm30s = suppressWarnings(max(x$h2s[w], na.rm = TRUE)), benz_max_pm30s = suppressWarnings(max(x$benz[w], na.rm = TRUE)),
        lat = round(x$lat[a], 5), lon = round(x$lon[a], 5), dist_Hite_m = round(gh$d), dist_HiteMain_m = round(geo(SOURCES$HiteMain, x$lat[a], x$lon[a])$d), dist_HiteNorth_m = round(geo(SOURCES$HiteNorth, x$lat[a], x$lon[a])$d), dist_Suncor_m = round(gs$d), dist_NW_hotspot_m = round(go$d),
        dist_WNW_stretch_m = round(abs(x$lon[a] - WNW_LON)*111320*cos(39.81*pi/180)), birch_wind_from = round(x$wf[a]), birch_ws = round(x$ws[a], 1),
        downwind_of_Hite = abs(angdiff(x$wf[a], gh$b)) <= 20, downwind_of_hotspot = abs(angdiff(x$wf[a], go$b)) <= 20, downwind_of_Suncor = abs(angdiff(x$wf[a], gs$b)) <= 20,
        van_wind_from = if (is.finite(x$ws_mph[a])) x$wd[a] else NA_real_, wind_note = if (nt == SH[2] && x$t[a] >= as.POSIXct("2026-03-09 20:07", tz = TZ_MST)) "van wind = kriged ASOS in CDPHE report (approximate); Birch measured" else if (is.finite(x$ws[a])) "Birch measured" else "no Birch wind", ch4_flag = x$ch4_f[a]) })) } }
SEC <- rbindlist(SEC, fill = TRUE); CO <- rbindlist(CO); CP <- rbindlist(CP)
# label each CH4 peak by what it sits beside (footprint radii as step 72: Hite main 0.41 km, north 0.21 km, Suncor 0.8 km; +200 m road offset)
CP[, beside := fcase(dist_HiteMain_m <= 610 | dist_HiteNorth_m <= 410, "Hite", dist_Suncor_m <= 1000, "Suncor", dist_NW_hotspot_m <= 500, "NW hotspot",
                     dist_WNW_stretch_m <= 300 & lat > 39.805 & lat < 39.835, "WNW ethane-free stretch", default = "other")]
CPS <- CP[, .(n_peaks = .N, max_ppm = max(apex_ch4_ppm), median_apex_dch4_ppb = median(apex_dch4_ppb), share_with_h2s_ge5 = mean(h2s_max_pm30s >= 5)), by = .(night, beside)][order(night, -n_peaks)]
fwrite(CPS[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)], file.path(OUT, "night_ch4_peaks_by_location.csv")); print(CPS)
CON <- SEC[sector != "control" & tracer == "dch4", .(night, sector, ch4_excess_ppb = excess)][SEC[sector == "control" & tracer == "dch4", .(night, ctl = excess)], on = "night"][, minus_control_ppb := ch4_excess_ppb - ctl]
fwrite(SEC[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)], file.path(OUT, "night_sector_excess.csv")); fwrite(CO[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 6) else z)], file.path(OUT, "night_ch4_h2s_colocation.csv"))
fwrite(CP[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 6) else z)], file.path(OUT, "night_ch4_peaks.csv")); print(SEC); print(CON); print(CO); print(CP[order(-apex_ch4_ppm)][1:min(.N, 15)])

# ---------------- 5. audit factors ----------------
AU <- list()
for (nt in SH) for (mdl in c(3, 5, 8)) { x <- copy(V[[nt]]); x[, h2c := fifelse(is.finite(h2s) & h2s < mdl, 0, h2s)]
  J <- bins5(x, "h2c"); e <- emis(J, "dh2s"); F55 <- frame55(x, "h2c"); if (nrow(F55) < 600) next; D <- add_baseline(F55, "obs"); mp <- mp_boot(D); po <- pp_open(D, "obs")
  AU[[length(AU) + 1]] <- data.table(night = nt, censor_below_ppb = mdl, zr_sectors_Q = e[["Q"]], zr_lo = e[["lo"]], zr_hi = e[["hi"]], meanplume_offaxis_Q = mp[["offaxis"]],
    peak_DF_n = po$n_kept, peak_DF_mean = if (length(po$Q)) mean(po$Q) else NA_real_) }
AU <- rbindlist(AU)
AU[, `:=`(zr_Q_recovery_063 = zr_sectors_Q/REC[["H2S_lo"]], zr_Q_recovery_103 = zr_sectors_Q/REC[["H2S_hi"]], meanplume_recovery_063 = meanplume_offaxis_Q/REC[["H2S_lo"]], meanplume_recovery_103 = meanplume_offaxis_Q/REC[["H2S_hi"]])]
CH4R <- SEC[tracer == "dch4"][, .(night, sector, excess_ppb = excess, excess_recovery_corrected_ppb = excess/REC[["CH4"]])]
CH4R <- merge(CH4R, CP[, .(max_peak_ppm = max(apex_ch4_ppm), max_peak_recovery_corrected_ppm = max(apex_ch4_ppm)/REC[["CH4"]]), by = night], by = "night", all.x = TRUE)
fwrite(AU[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "night_audit_sensitivity.csv")); fwrite(CH4R[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)], file.path(OUT, "night_ch4_recovery.csv"))
print(AU); print(CH4R)
fwrite(E1[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "night_hite_estimates.csv")); fwrite(PK[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 1) else z)], file.path(OUT, "night_peak_chain.csv"))
if (nrow(PKP)) fwrite(PKP, file.path(OUT, "night_peak_chain_plumes.csv"))

# ---------------- 6. stationary near-calm episodes and what each night can support ----------------
DELGANY <- c(39.8132, -104.9596)    # Metro odor-control facility for the Delgany / South Thornton interceptors, 6450 York St (approximate, street grid)
SCAN <- c(39.810, -104.962)         # step-41 residual grid-scan peak, ~550 m west of the modelled Hite centre
PLACES <- list(Hite_point = SOURCES$HitePoint, Hite_main = SOURCES$HiteMain, Hite_north = SOURCES$HiteNorth, Delgany_odor_control = DELGANY, residual_scan_peak = SCAN, Suncor = SOURCES$Suncor, Birch = ALL_SITES$BIRCH)
EP <- rbindlist(lapply(SH, function(nt) { x <- V[[nt]]; r <- rleid(x$parked); idx <- split(seq_len(nrow(x)), r)
  rbindlist(lapply(idx, function(k) { if (!x$parked[k[1]] || !any(is.finite(x$h2s[k]))) return(NULL); lat <- median(x$lat[k], na.rm = TRUE); lon <- median(x$lon[k], na.rm = TRUE)
    t0 <- min(x$t[k]); t1 <- max(x$t[k]); bw <- b1[t >= floor(as.numeric(t0)/60)*60 & t <= t1 + 60]
    d <- sapply(PLACES, function(p) round(geo(p, lat, lon)$d)); names(d) <- paste0("dist_", names(d), "_m")
    bH <- geo(SOURCES$HitePoint, lat, lon)$b; bD <- geo(DELGANY, lat, lon)$b; wfm <- suppressWarnings(median(x$wf[k], na.rm = TRUE)); vw <- x$wd[k][is.finite(x$ws_mph[k])]
    cbind(data.table(night = nt, start_mst = format(t0), end_mst = format(t1), duration_min = round((as.numeric(t1) - as.numeric(t0))/60, 1), lat = round(lat, 4), lon = round(lon, 4),
      h2s_max = max(x$h2s[k], na.rm = TRUE), h2s_mean = mean(x$h2s[k], na.rm = TRUE), rows_ge100 = sum(x$h2s[k] >= 100, na.rm = TRUE), share_HI = mean(x$h2s_hi[k]),
      ch4_max_ppm = suppressWarnings(max(x$ch4[k], na.rm = TRUE)), birch_ws = round(median(x$ws[k], na.rm = TRUE), 2), birch_wind_from = round(wfm),
      van_ws_mph = round(median(x$ws_mph[k], na.rm = TRUE), 2), van_wind_from = if (length(vw)) round(median(vw)) else NA_real_, share_QW = mean(x$met_f[k] %in% "QW"),
      calm = all(x$calm_parked[k]), birch_h2s_max_same_time = if (nrow(bw)) suppressWarnings(max(bw$h2s, na.rm = TRUE)) else NA_real_,
      birch_h2s_mean_same_time = if (nrow(bw)) mean(bw$h2s, na.rm = TRUE) else NA_real_,
      bearing_from_Hite_deg = round((bH + 180) %% 360), bearing_from_Delgany_deg = round((bD + 180) %% 360)), t(d),
      t(setNames(sapply(PLACES[c("Hite_point", "Delgany_odor_control", "residual_scan_peak", "Suncor")], function(p) round(abs(angdiff(wfm, geo(p, lat, lon)$b)))), paste0("birch_wind_off_", c("Hite", "Delgany", "scan", "Suncor"), "_deg"))),
      t(setNames(sapply(PLACES[c("Hite_point", "Delgany_odor_control", "residual_scan_peak", "Suncor")], function(p) if (length(vw)) round(abs(angdiff(median(vw), geo(p, lat, lon)$b))) else NA_real_), paste0("van_wind_off_", c("Hite", "Delgany", "scan", "Suncor"), "_deg")))) })) }), fill = TRUE)
EP <- EP[h2s_max >= 10][order(night, start_mst)]
fwrite(EP[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 7) else z)], file.path(OUT, "night_stationary_episodes.csv")); print(EP)
US <- rbindlist(lapply(SH, function(nt) { x <- V[[nt]]; ok <- is.finite(x$h2s); mv <- ok & !x$parked
  inv <- mv & is.finite(x$ws) & x$ws >= TRANSPORT_MIN_WS
  data.table(night = nt, h2s_rows = sum(ok), share_parked = mean(x$parked[ok]), share_parked_near_calm = mean(x$calm_parked[ok]),
    share_moving_with_birch_wind_ge08 = mean(inv[ok]), birch_wind_available = mean(is.finite(x$ws[ok])), ccnd_available = !is.null(panel_for(nt)),
    rows_ge100 = sum(x$h2s >= 100, na.rm = TRUE), rows_ge100_while_parked = sum(x$h2s >= 100 & x$parked, na.rm = TRUE), h2s_max = max(x$h2s, na.rm = TRUE),
    rows_HI = sum(x$h2s_hi), h2s_max_moving = suppressWarnings(max(x$h2s[mv], na.rm = TRUE)), h2s_p99_moving = quantile(x$h2s[mv], 0.99, na.rm = TRUE, names = FALSE),
    usable_for_emission = if (!any(is.finite(x$ws[ok]))) "no: no independent wind (Birch ends 2026-06-30; no CCND); concentration evidence only" else
      sprintf("moving rows with Birch wind >= 0.8 m/s (%.0f%% of rows); parked near-calm rows are concentration evidence only", 100*mean(inv[ok]))) }))
fwrite(US[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)], file.path(OUT, "night_usability.csv")); print(US)

# ---------------- figure: routes coloured by H2S and CH4 excess, Birch wind ----------------
png(file.path(FIG, "night_mobile_map.png"), width = 2600, height = 1200*length(SH), res = 220); par(mfrow = c(length(SH), 2), mar = c(3.5, 3.5, 2.5, 1), mgp = c(2.1, 0.6, 0))
for (nt in SH) { J <- Jn[[nt]]
  for (v in c("dh2s", "dch4")) { z <- J[[v]]; br <- if (v == "dh2s") c(-Inf, 1, 3, 5, 10, Inf) else c(-Inf, 50, 200, 500, 2000, Inf)
    cl <- c("grey80", "#fdd49e", "#fc8d59", "#d7301f", "#7f0000")[findInterval(z, br[-c(1, length(br))]) + 1]; o <- order(z)
    plot(J$lon[o], J$lat[o], type = "n", asp = 1/cos(39.81*pi/180), xlab = "Longitude", ylab = "Latitude", xlim = c(-105.0, -104.925), ylim = c(39.775, 39.835),
         main = sprintf("%s  %s excess (%s)", nt, if (v == "dh2s") "H2S" else "CH4", if (v == "dh2s") "ppb" else "ppb"), cex.main = 0.9)
    basemap("night_mobile_map", zoom = 15); points(J$lon[o], J$lat[o], col = cl[o], pch = 16, cex = 0.45)
    for (s in c("HiteMain", "HiteNorth", "Suncor")) points(SOURCES[[s]][2], SOURCES[[s]][1], pch = 22, bg = "#1b6ca8", cex = 1.6)
    text(SOURCES$HitePoint[2], SOURCES$HitePoint[1], "Hite", pos = 2, cex = 0.8); text(SOURCES$Suncor[2], SOURCES$Suncor[1], "Suncor", pos = 4, cex = 0.8)
    points(HOT[2], HOT[1], pch = 4, lwd = 2, cex = 1.4); text(HOT[2], HOT[1], "NW hotspot", pos = 3, cex = 0.7); abline(v = WNW_LON, lty = 3, col = "grey40")
    for (s in names(MON)) points(MON[[s]][2], MON[[s]][1], pch = 24, bg = "white", cex = 0.9)
    if (v == "dch4" && nrow(CP[night == nt])) { a <- CP[night == nt][which.max(apex_ch4_ppm)]; points(a$lon, a$lat, pch = 1, cex = 2.5, lwd = 2); text(a$lon, a$lat, sprintf("%.1f ppm", a$apex_ch4_ppm), pos = 1, cex = 0.75) }
    wm <- c(mean(J$u, na.rm = TRUE), mean(J$v, na.rm = TRUE)); u0 <- par("usr"); x0 <- u0[1] + 0.12*diff(u0[1:2]); y0 <- u0[4] - 0.12*diff(u0[3:4]); sc <- 0.012/max(0.5, sqrt(sum(wm^2)))
    arrows(x0, y0, x0 + wm[1]*sc, y0 + wm[2]*sc, lwd = 2, length = 0.08); text(x0, y0, if (all(is.finite(wm))) sprintf("Birch mean wind %.1f m/s", sqrt(sum(wm^2))) else "no Birch wind (record ends 2026-06-30)", pos = 1, cex = 0.65)
    legend("bottomright", legend = c(paste0("< ", br[2]), paste(br[2:4], br[3:5], sep = "-"), paste0(">= ", br[5])), pch = 16, col = c("grey80", "#fdd49e", "#fc8d59", "#d7301f", "#7f0000"), cex = 0.65, bg = "white", title = "ppb") } }
dev.off()

k1 <- function(nt, est, w = "birch", hv = "all values") E1[night == nt & estimator == est & wind == w & h2s_values == hv]
z1 <- k1(SH[1], "zeros-retained sectors (step 60), 5 s"); m1 <- k1(SH[1], "mean plume, off-axis corrected (step 55), 1-2 s")
record("night_mobile", dec8_zr_Q = round(z1$Q, 2), dec8_zr_lo = round(z1$lo, 2), dec8_zr_hi = round(z1$hi, 2), dec8_meanplume_Q = round(m1$Q, 2),
  dec8_peak_written_n = PK[night == SH[1] & h2s_values == "all values" & stability_gate == "as written (B-D)"]$n_kept, dec8_peak_open_n = PK[night == SH[1] & h2s_values == "all values" & stability_gate != "as written (B-D)"]$n_kept,
  dec8_peak_open_mean = round(PK[night == SH[1] & h2s_values == "all values" & stability_gate != "as written (B-D)"]$Q_mean, 1),
  dec8_sim_peak_ratio_M4 = round(SIMS[night == SH[1] & scenario == "M4_lognormal"]$peak_ratio_median, 2), dec8_sim_meanplume_ratio_M4 = round(SIMS[night == SH[1] & scenario == "M4_lognormal"]$meanplume_offaxis_ratio_median, 2),
  mar9_ch4_max_ppm = max(CP[night == SH[2]]$apex_ch4_ppm), methanethiol_in_workbook = FALSE, nights = paste(SH, collapse = ","),
  jun8_zr_Q = round(k1("2026.06.08", "zeros-retained sectors (step 60), 5 s")$Q, 2), jun8_zr_Q_moving = round(k1("2026.06.08", "zeros-retained sectors (step 60), 5 s", hv = "stationary near-calm rows excluded")$Q, 2),
  jun8_h2s_max = US[night == "2026.06.08"]$h2s_max, aug24_h2s_max = US[night == "2026.08.24"]$h2s_max)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
