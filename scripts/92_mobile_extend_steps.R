# Step 92: steps 54, 60 and the Toxics peak chain on the extended CDPHE mobile record (step 91), wind option B:
# no HRRR (the HRRR join exists only for 2023-02..2025-06), so every period is run with the same surface winds the repo
# already uses: the CM8-scaled CCND regional wind (panel to 2025-12-31, plus the step-61 Q1 2026 panel) and Birch
# (2025 Q4 .. 2026 Q2), both as trailing-hour vector means exactly as in steps 54 and 60. Published HRRR values are not touched.
# Validation first: the step-54 and step-60 code paths below must reproduce the published CM8/CCND rows when fed the stored
# Toxics record (mobile_hrrr.RData + mobile_methane.csv); the script stops otherwise.
# Record differences from the published inputs (stated in the outputs): the H2S baseline is recomputed with the repo's port of
# the Toxics script-10 rolling baseline (R/mobile_osse.R add_baseline), and for the peak chain the stability class comes from
# the repo kernel's speed/hour rule (A-B, C, D, E-F mapped to B, C, D, E) with an assumed 1000-m mixing height, since HRRR cloud
# cover and boundary-layer height are not available for the new days.
# HRRR (option A, added after the owner approved the download): HRRR at the van positions from the stored Toxics join
# (mobile_hrrr.RData) for 2023-02..2025-06 and from step 93 (same Herbie call, verified identical on 10 check days) for the new
# months, looked up by (UTC hour, position); with HRRR the chain uses the Toxics stability ladder (P00, cloud cover) and HRRR PBL,
# and step 60 uses its own HRRR rules (no transport-speed threshold), as published. Runs when the step-93 files exist.
# Env: MX92_VARIANTS (default "ext,ext_readme,orig_readme,ext_xgonly"; "emu20260116" = the separate EMU file, run with
# MX92_NO_HRRR=1 since no HRRR was fetched for that day), MX92_NB (bootstrap draws, default 2000), MX92_NO_HRRR.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R")); source(TOX_P00)                         # Toxics P00 (read only): stability ladder
OUT <- file.path(RESULTS, "mobile_extend"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
SUN <- dirname(RAW_MOBILE); MXD <- file.path(SUN, "mobile_ext"); NB <- as.integer(Sys.getenv("MX92_NB", "2000")); T0 <- Sys.time()
VARIANTS <- strsplit(Sys.getenv("MX92_VARIANTS", "ext,ext_readme,orig_readme,ext_xgonly"), ",")[[1]]; TAG <- paste(VARIANTS, collapse = "+")
# primary delays 21/17 s (H2S, CAT/EMU): supplied by CDPHE for the whole period (pers. comm. to P. deSouza); quarterly read-mes list
# other values, tested as sensitivity (variants *_readme, built by step 91).
MW_CH4 <- 16.04; MWH <- 34.08
NEW0 <- as.POSIXct("2025-07-01", tz = TZ_MST); OVL0 <- as.POSIXct("2025-10-01", tz = TZ_MST)
per_lab <- function(t) fifelse(t < NEW0, "orig 2023-02..2025-06", "new 2025-07..2026-06")

# ---------------- winds: CM8-scaled CCND (panel + Q1 2026 panel), Birch ----------------
P <- load_panel()
f61 <- file.path(RAW_CCND, "CCND Q1 2026 Data.xlsx"); Q61 <- quarter_frames(extract_workbook(f61))
tt61 <- seq(as.POSIXct("2026-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-04-01 00:00:00", tz = TZ_MST), by = 300)
P2 <- list(t = tt61); W61 <- Q61$wind
for (k in c("u", "v", "ws")) { M <- matrix(NA_real_, length(tt61), 10, dimnames = list(NULL, SITE_LIST)); i <- match(as.numeric(W61$t5), as.numeric(tt61)); j <- match(as.character(W61$site), SITE_LIST)
  ok <- !is.na(i) & !is.na(j); M[cbind(i[ok], j[ok])] <- W61[[k]][ok]; P2[[k]] <- M }
b5 <- birch_five_min(birch_load_1min())
# CM8 wind on an arbitrary vector of 5-min bin ends, as regional_wind(P, tg) in steps 54/60 (trailing 12 values of the vector)
cm8_on <- function(tg) { U <- rep(NA_real_, length(tg)); V <- U; a <- tg <= max(P$t); b <- tg >= min(P2$t) & tg <= max(P2$t)
  if (any(a)) { w <- regional_wind(P, tg[a]); U[a] <- w$U; V[a] <- w$V }
  if (any(b)) { w <- regional_wind(P2, tg[b]); U[b] <- w$U; V[b] <- w$V }
  list(U = U, V = V) }
birch_on <- function(tg) { j <- match(as.numeric(tg), as.numeric(b5$t)); list(U = roll_mean(b5$u[j], 12, 6), V = roll_mean(b5$v[j], 12, 6)) }
WINDS <- list(CM8 = cm8_on, Birch = birch_on)

# ---------------- step 54 (copied kernel, H_over option) ----------------
fp54 <- function(lat, lon, U, V, hr, parts, zr = 3, umin = 0.5, H_over = NULL) {
  n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); out <- numeric(length(U)); r <- xy(lat, lon)
  for (src in names(parts)) { s <- SOURCES[[src]]; sx <- xy(s[1], s[2]); H <- if (is.null(H_over)) s[3] else H_over
    dx <- sx[1] - r[, 1]; dy <- sx[2] - r[, 2]; brg <- (atan2(dx, dy)*180/pi) %% 360; dist <- sqrt(dx^2 + dy^2)
    dth <- angdiff(wf, brg)*pi/180; xd <- dist*cos(dth); yd <- dist*sin(dth); xd[xd <= 10] <- NA; g <- sig(xd, cls)
    cc <- parts[[src]]/(2*pi*sp*g$sy*g$sz)*exp(-yd^2/(2*g$sy^2))*(exp(-(zr - H)^2/(2*g$sz^2)) + exp(-(zr + H)^2/(2*g$sz^2)))
    cc[!is.finite(cc)] <- 0; out <- out + cc*1e6*PPB_PER_UGM3 }
  out[!is.finite(U) | !is.finite(V)] <- NA; out }
hp <- SOURCES$HitePoint; hxy <- xy(hp[1], hp[2])
s54_prep <- function(M) { pxy <- xy(M$Latitude, M$Longitude); M[, d_hite := sqrt((pxy[, 1] - hxy[1])^2 + (pxy[, 2] - hxy[2])^2)]
  M <- M[d_hite >= 200 & d_hite <= 2000 & is.finite(obs)]; pxy <- xy(M$Latitude, M$Longitude)
  M[, brg_to_hite := (atan2(hxy[1] - pxy[, 1], hxy[2] - pxy[, 2])*180/pi) %% 360][, hr := mst_hour(t, 0)]; M }
s54_rows <- function(M, U, V, sel, label) { rows <- list()
  for (bas in c("current (area split, H 3 m, z 3 m)", "Toxics-paper-like (point, H 12.2 m, z 1.5 m)")) {
    ax <- sel & is.finite(U) & abs(angdiff(wind_from(U, V), M$brg_to_hite)) <= 20 & sqrt(U^2 + V^2) >= 0.5
    off <- sel & is.finite(U) & abs(angdiff(wind_from(U, V), M$brg_to_hite)) > 45 & sqrt(U^2 + V^2) >= 0.5
    fp <- if (startsWith(bas, "current")) fp54(M$Latitude[ax], M$Longitude[ax], U[ax], V[ax], M$hr[ax], HITE_SPLIT) else fp54(M$Latitude[ax], M$Longitude[ax], U[ax], V[ax], M$hr[ax], list(HitePoint = 1), zr = 1.5, H_over = 12.2)
    o <- M$obs[ax]; ok <- is.finite(fp); mo <- mean(M$obs[off])
    rows[[length(rows) + 1]] <- data.table(label, model = bas, n_points = sum(ok), n_days = uniqueN(as.Date(M$t[ax][ok])), n_vehicle_days = uniqueN(M$AssetSiteDay[ax][ok]),
      obs_mean_ppb = mean(o[ok]), obs_mean_offaxis_ppb = mo, n_offaxis = sum(off), obs_excess_ppb = mean(o[ok]) - mo,
      model_ppb_per_tpy = mean(fp[ok])/TPY_PER_GS, Q_implied_by_ratio = mean(o[ok])/(mean(fp[ok])/TPY_PER_GS), Q_implied_by_excess = (mean(o[ok]) - mo)/(mean(fp[ok])/TPY_PER_GS)) }
  rbindlist(rows) }
run54 <- function(M, wind, sels) { if (wind == "HRRR") return(rbindlist(lapply(names(sels), function(s) s54_rows(M, M$u10, M$v10, sels[[s]], data.table(wind = wind, subset = s)))))
  t5 <- bin_end(M$t, 300); tg <- sort(unique(t5)); W <- WINDS[[wind]](tg); k <- match(as.numeric(t5), as.numeric(tg))
  U <- W$U[k]; V <- W$V[k]; rbindlist(lapply(names(sels), function(s) s54_rows(M, U, V, sels[[s]], data.table(wind = wind, subset = s)))) }

# ---------------- step 60 (sections 1 and 3, H2S and CH4) ----------------
geo <- function(src, lat, lon) { s <- SOURCES[[src]]; dx <- (s[2] - lon)*111320*cos(s[1]*pi/180); dy <- (s[1] - lat)*111320; list(d = sqrt(dx^2 + dy^2), b = (atan2(dx, dy)*180/pi) %% 360) }
rq <- function(x, k = 241) { if (all(!is.finite(x))) return(x); y <- nafill(nafill(x, "locf"), "nocb")
  if (length(y) >= k) as.numeric(caTools::runquantile(y, k, 0.1, endrule = "quantile")) else rep(quantile(y, .1, names = FALSE), length(y)) }
HS <- data.table(lat = c(39.823, 39.84175, 39.78202), lon = c(-104.974, -104.91224, -104.98355))
prep60 <- function(J) { setorder(J, grp, t5)
  J[, tm := as.POSIXct(format(t5, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := as.POSIXlt(t5, tz = "UTC")$hour]
  for (k in intersect(c("ch4", "H2S"), names(J))) J[, (paste0("d", k)) := get(k) - rq(get(k)), by = grp]
  gH <- geo("HitePoint", J$lat, J$lon); gS <- geo("Suncor", J$lat, J$lon); J[, `:=`(dH = gH$d, bH = gH$b, dS = gS$d, bS = gS$b)]
  dist_to <- function(la, lo) sqrt(((J$lat - la)*111320)^2 + ((J$lon - lo)*111320*cos(la*pi/180))^2)
  J[, mask_hot := Reduce(`|`, lapply(seq_len(nrow(HS)), function(i) dist_to(HS$lat[i], HS$lon[i]) <= 500))]
  J[, mask_wnw := abs(lon + 104.978) <= 0.0035 & lat > 39.805 & lat < 39.835][, m2 := !mask_hot & !mask_wnw][, day := as.Date(tm)]
  J[, te := bin_end(tm, 300)]; J }
classify <- function(J, wf, a = 20, dlo = 300, dhi = 3000) { aH <- abs(angdiff(wf, J$bH)); aS <- abs(angdiff(wf, J$bS))
  fifelse(J$dH >= dlo & J$dH <= dhi & aH <= a & aS > 30, "Hite only", fifelse(J$dS >= dlo & J$dS <= dhi & aS <= a & aH > 30, "Suncor only",
  fifelse(J$dH <= dhi & aH <= a & aS <= a, "both", fifelse(pmin(J$dH, J$dS) >= dlo & pmin(J$dH, J$dS) <= dhi & aH > 60 & aS > 60, "control", NA_character_)))) }
boot_mean <- function(x, d) { k <- is.finite(x); x <- x[k]; d <- d[k]; if (length(x) < 20) return(c(mean = NA, lo = NA, hi = NA, days = length(unique(d))))
  s <- rowsum(cbind(x, 1), d); b <- replicate(NB, { i <- sample(nrow(s), replace = TRUE); sum(s[i, 1])/sum(s[i, 2]) })
  c(mean = mean(x), lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE), days = nrow(s)) }
# wind on J rows exactly as step 60: regional wind over the row vector te (ordered by grp, t5)
wind60 <- function(J, wind) { if (wind == "HRRR") return(list(U = J$u, V = J$v)); te <- J$te; ok <- if (wind == "CM8") (te >= min(P$t) & te <= max(P$t)) | (te >= min(P2$t) & te <= max(P2$t)) else te >= min(b5$t) & te <= max(b5$t)
  U <- rep(NA_real_, nrow(J)); V <- U
  if (wind == "CM8") { a <- ok & te <= max(P$t); b <- ok & te >= min(P2$t)
    if (any(a)) { w <- regional_wind(P, te[a]); U[a] <- w$U; V[a] <- w$V }; if (any(b)) { w <- regional_wind(P2, te[b]); U[b] <- w$U; V[b] <- w$V } }
  else if (any(ok)) { w <- birch_on(te[ok]); U[ok] <- w$U; V[ok] <- w$V }
  list(U = U, V = V) }
run60 <- function(J, wind, sels, tracers) { W <- wind60(J, wind); wf <- wind_from(W$U, W$V); ws <- sqrt(W$U^2 + W$V^2)
  sec <- classify(J, wf); kC <- J$m2 & is.finite(wf) & (wind == "HRRR" | ws >= TRANSPORT_MIN_WS)   # step 60 applies the speed floor to the CCND frame only
  fp <- rep(NA_real_, nrow(J)); okw <- is.finite(W$U); fp[okw] <- fp_points(J$lat[okw], J$lon[okw], W$U[okw], W$V[okw], J$hr[okw])
  ST <- list(); EM <- list()
  for (s in names(sels)) { keep <- kC & sels[[s]]
    for (v in paste0("d", tracers)) { if (!v %in% names(J)) next
      for (z in c("Hite only", "Suncor only", "both", "control")) { k <- keep & !is.na(sec) & sec == z; b <- boot_mean(J[[v]][k], J$day[k])
        ST[[length(ST) + 1]] <- data.table(wind = wind, subset = s, sector = z, tracer = sub("^d", "", v), n_5s = sum(k & is.finite(J[[v]])), days = b[["days"]], excess = b[["mean"]], lo = b[["lo"]], hi = b[["hi"]]) }
      mw <- if (v == "dch4") MW_CH4 else MWH; conv <- MWH/mw
      ax <- keep & !is.na(sec) & sec == "Hite only" & is.finite(J[[v]]) & is.finite(fp) & fp > 0; ct <- keep & !is.na(sec) & sec == "control" & is.finite(J[[v]])
      if (sum(ax) < 5 || sum(ct) < 5) { EM[[length(EM) + 1]] <- data.table(wind = wind, subset = s, tracer = sub("^d", "", v), n_axis = sum(ax), days = uniqueN(J$day[ax])); next }
      f <- function(ia, ic) (sum(J[[v]][ia]) - length(ia)*mean(J[[v]][ic]))/sum(fp[ia]*conv)*TPY_PER_GS
      da <- split(which(ax), J$day[ax]); dc <- split(which(ct), J$day[ct]); q <- f(which(ax), which(ct))
      b <- replicate(NB, f(unlist(da[sample(length(da), replace = TRUE)]), unlist(dc[sample(length(dc), replace = TRUE)])))
      EM[[length(EM) + 1]] <- data.table(wind = wind, subset = s, tracer = sub("^d", "", v), Q_tpy = q, lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE),
        n_axis = sum(ax), days = length(da), n_control = sum(ct), control_mean = mean(J[[v]][ct])) } }
  list(sector = rbindlist(ST, fill = TRUE), emission = rbindlist(EM, fill = TRUE)) }

# ---------------- peak chain (R/mobile_osse.R peak_pipeline) on surface wind ----------------
run_chain <- function(D, wind, sels) { if (wind == "HRRR") { sp <- sqrt(D$u10^2 + D$v10^2); U <- D$u10
    S <- D[, .(grp, Asset, date, H2S_raw, base, sdv, plume, dist_wwtp, wfd, Temperature_F, Pressure_mb, hpbl)][, `:=`(winddir = (270 - atan2(D$v10, D$u10)*180/pi) %% 360, windspd = sp,
      Stab = determine_stability_class_daytime(sp, pmin(pmax(D$tcdc, 0), 100)))]
  } else { t5 <- bin_end(D$t, 300); tg <- sort(unique(t5)); W <- WINDS[[wind]](tg); k <- match(as.numeric(t5), as.numeric(tg))
  U <- W$U[k]; V <- W$V[k]; sp <- sqrt(U^2 + V^2); cls <- stab(pmax(sp, 0.5), D$hr)
  S <- D[, .(grp, Asset, date, H2S_raw, base, sdv, plume, dist_wwtp, wfd, Temperature_F, Pressure_mb)][, `:=`(winddir = wind_from(U, V), windspd = sp, hpbl = 1000,
    Stab = c("B", "C", "D", "E")[cls])] }
  rbindlist(lapply(names(sels), function(s) { r <- peak_pipeline(S[sels[[s]] & is.finite(U)], "H2S_raw")
    data.table(wind = wind, subset = s, candidates_flagged = r$n_flagged, after_min3pts = if (is.null(r$funnel)) 0L else nrow(r$funnel), retained = r$n_kept,
      Q_mean = if (length(r$Q)) mean(r$Q) else NA_real_, Q_median = if (length(r$Q)) median(r$Q) else NA_real_,
      fail_stab = if (is.null(r$funnel)) NA_integer_ else sum(!r$funnel$pass_stab), fail_dur = if (is.null(r$funnel)) NA_integer_ else sum(!r$funnel$pass_dur)) })) }


# rows whose (hour, position) is not in the HRRR table (a delay variant keeps other 1-s met rows): take the HRRR value of the
# nearest row in time within the same vehicle-day and UTC hour that has one (HRRR cells are 3 km; the van moves < 30 m/s)
hrrr_fill <- function(D) { D[, .ri := .I]; K <- D[is.finite(u10), .(AssetSiteDay, hour_utc, tk = as.numeric(date), fu = u10, fv = v10, fh = hpbl, ft = tcdc, fl = if ("lcc" %in% names(D)) lcc else NA_real_)]
  Q <- D[!is.finite(u10), .(.ri, AssetSiteDay, hour_utc, tk = as.numeric(date))]
  if (nrow(Q)) { m <- K[Q, on = .(AssetSiteDay, hour_utc, tk), roll = "nearest"]
    D[m$.ri, `:=`(u10 = m$fu, v10 = m$fv, hpbl = m$fh, tcdc = m$ft, hrrr_filled = TRUE)]; if ("lcc" %in% names(D)) D[m$.ri, lcc := m$fl] }
  D[, .ri := NULL]; D }
# ================= validation on the stored Toxics record =================
e <- new.env(); load(file.path(SUN, "mobile_hrrr.RData"), e); R0 <- as.data.table(e$res); rm(e); gc()
M0 <- R0[, .(AssetSiteDay, date, Latitude, Longitude, obs = as.numeric(H2S_raw) - as.numeric(baseline_H2S_raw))][, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)]
M0 <- s54_prep(M0); v54 <- run54(M0, "CM8", list(all = rep(TRUE, nrow(M0))))
pub54 <- fread(file.path(RESULTS, "mobile_check", "mobile_43ppb_check.csv"))[wind == "CM8"]
chk54 <- all(v54$n_points == pub54$n_points) && all(abs(signif(v54$Q_implied_by_excess, 4) - pub54$Q_implied_by_excess) < 1e-9) && all(abs(signif(v54$obs_excess_ppb, 4) - pub54$obs_excess_ppb) < 1e-9)
cat("step 54 CM8 reproduction:", chk54, "\n"); print(v54[, .(model, n_points, obs_excess_ppb, Q_implied_by_excess)])
if (!chk54) stop("step-54 port does not reproduce the published CM8 rows")
CH0 <- fread(file.path(SUN, "mobile_methane.csv"), select = c("Asset", "date", "ch4_ppm"))[is.finite(ch4_ppm)]
CH0[, t5 := as.POSIXct(floor(as.numeric(as.POSIXct(date, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))/5)*5, origin = "1970-01-01", tz = "UTC")]
CH0 <- CH0[, .(ch4 = 1000*mean(ch4_ppm)), by = .(Asset, t5)]
A0 <- R0[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S_raw = as.numeric(H2S_raw))][, t5 := as.POSIXct(floor(as.numeric(date)/5)*5, origin = "1970-01-01", tz = "UTC")]
hour_of <- function(date) as.POSIXct(trunc(as.numeric(date) + 1800) %/% 3600 * 3600 + 7*3600, origin = "1970-01-01", tz = "UTC")   # P04 hour
HL <- unique(R0[, .(hour_utc = hour_of(date), Latitude, Longitude, u10 = as.numeric(u10), v10 = as.numeric(v10), hpbl = as.numeric(hpbl), tcdc = as.numeric(tcdc))], by = c("hour_utc", "Latitude", "Longitude"))
fnew <- Sys.glob(file.path(MXD, "hrrr_new_*.rds")); HAVE_HRRR <- length(fnew) > 0
if (HAVE_HRRR) HL <- unique(rbind(HL, rbindlist(lapply(fnew, readRDS))[, .(hour_utc, Latitude, Longitude, u10, v10, hpbl, tcdc)]), by = c("hour_utc", "Latitude", "Longitude"))
if (HAVE_HRRR && Sys.getenv("MX92_NO_HRRR") != "1") WINDS$HRRR <- "HRRR"   # MX92_NO_HRRR=1: days with no HRRR fetched (EMU_20260116)
A0[, `:=`(u10 = as.numeric(R0$u10), v10 = as.numeric(R0$v10))]
A0 <- A0[, .(lat = mean(Latitude), lon = mean(Longitude), grp = AssetSiteDay[1], H2S = mean(H2S_raw, na.rm = TRUE), u = mean(u10), v = mean(v10)), by = .(Asset, t5)]
rm(R0); gc()
J0 <- prep60(merge(A0, CH0, by = c("Asset", "t5"))); set.seed(60)
v60 <- run60(J0, "CM8", list(all = rep(TRUE, nrow(J0))), c("ch4", "H2S"))$emission
v60h <- run60(J0, "HRRR", list(all = rep(TRUE, nrow(J0))), c("ch4", "H2S"))$emission
pub60h <- fread(file.path(RESULTS, "methane", "methane_hite_emission.csv"))[variant == "HRRR wind, hotspots + WNW masked"]
chk60h <- all(abs(signif(v60h[match(pub60h$tracer, tracer)]$Q_tpy, 4) - pub60h$Q_tpy) < 1e-9) && all(v60h[match(pub60h$tracer, tracer)]$n_axis == pub60h$n_axis)
cat("step 60 HRRR reproduction:", chk60h, "\n"); print(v60h); if (!chk60h) stop("step-60 port does not reproduce the published HRRR rows")
pub60 <- fread(file.path(RESULTS, "methane", "methane_hite_emission.csv"))[variant == "CCND wind, hotspots + WNW masked"]
chk60 <- all(abs(signif(v60[match(pub60$tracer, tracer)]$Q_tpy, 4) - pub60$Q_tpy) < 1e-9) && all(v60[match(pub60$tracer, tracer)]$n_axis == pub60$n_axis)
cat("step 60 CCND-wind reproduction:", chk60, "\n"); print(v60); if (!chk60) stop("step-60 port does not reproduce the published CCND-wind rows")
VAL <- rbind(data.table(check = "step 54, CM8 wind, stored record", item = v54$model, port = signif(v54$Q_implied_by_excess, 4), published = pub54$Q_implied_by_excess),
             data.table(check = "step 60, CCND wind, masked, stored record", item = v60$tracer, port = signif(v60$Q_tpy, 4), published = pub60$Q_tpy[match(v60$tracer, pub60$tracer)]),
             data.table(check = "step 60, HRRR wind, masked, stored record", item = v60h$tracer, port = signif(v60h$Q_tpy, 4), published = pub60h$Q_tpy[match(v60h$tracer, pub60h$tracer)]))
fwrite(VAL, file.path(OUT, "s92_validation.csv"))
# CH4 joined bins (stored record) by Asset for the 2026 comparison
CH0[, period := "Toxics-built CH4 (Picarro raw files), 2023-02..2025-06"]

# ================= 2026 CDPHE methane =================
read_ch4 <- function(readme_delay, emu = FALSE) { f <- if (emu) file.path(SUN, "Updated/csv_emu/EMU_20260116.csv") else file.path(SUN, "Updated/csv_ext", sprintf("%s_%s_2026.csv", rep(c("Suncor", "Terminal"), each = 6), rep(c("Jan", "Feb", "March", "April", "May", "June"), 2)))
  d <- rbindlist(lapply(f, function(p) fread(p, select = c("Asset (CAT/EMU)", "Local_Time_MST", "Methane_ppm", "Methane_flag", "GPS_flag", "Latitude", "Longitude"), colClasses = "character")))
  setnames(d, 1, "Asset"); if (emu) { stopifnot(all(grepl("T\\d{2}:\\d{2}:\\d{2}\\.000000-0700$", d$Local_Time_MST)))
    d[, Local_Time_MST := paste0(substr(Local_Time_MST, 1, 10), " ", substr(Local_Time_MST, 12, 19), "-0700")] }
  stopifnot(all(substr(d$Local_Time_MST, 20, 24) == "-0700"))
  n0 <- nrow(d); d <- d[GPS_flag == "" & Latitude != "" & Longitude != ""]
  tk <- strsplit(toupper(d$Methane_flag), "[,.;[:space:]]+"); unk <- setdiff(unique(unlist(tk)), c("", "HI", "SX", "MD", "QX", "EH", "LJ", "NS", "IH", "IL", "IR", "IT", "QG", "QP", "QT", "QW", "CD", "CG", "AL", "AN", "AO", "AQ", "AT", "AX", "AY", "AZ", "BA", "BD", "BH", "BK", "BL", "BM", "BR", "EC", "MB", "XX", "XG"))
  if (length(unk)) stop("unknown methane flag codes: ", paste(unk, collapse = ","))
  void <- vapply(tk, function(z) any(z %in% c("AL", "AN", "AO", "AQ", "AT", "AX", "AY", "AZ", "BA", "BD", "BH", "BK", "BL", "BM", "BR", "EC", "MB", "XX", "XG")), logical(1))
  d[, ch4_ppm := fifelse(void, NA_real_, as.numeric(Methane_ppm))]
  t <- as.POSIXct(substr(d$Local_Time_MST, 1, 19), format = "%Y-%m-%d %H:%M:%S", tz = "UTC"); if (anyNA(t)) t[is.na(t)] <- as.POSIXct(substr(d$Local_Time_MST[is.na(t)], 1, 19), tz = "UTC")
  dl <- if (readme_delay) fifelse(d$Asset == "CAT", 24, 25) else fifelse(d$Asset == "CAT", 21, 17)
  d[, t5 := as.POSIXct(floor(as.numeric(lubridate::floor_date(t - dl, "second"))/5)*5, origin = "1970-01-01", tz = "UTC")]
  list(bins = d[is.finite(ch4_ppm), .(ch4 = 1000*mean(ch4_ppm)), by = .(Asset, t5)], n_rows = n0, n_kept = sum(is.finite(d$ch4_ppm))) }

# ================= variants =================
ALL54 <- list(); ALL60S <- list(); ALL60E <- list(); ALLCH <- list(); SEAS <- list(); CH4CMP <- list()
season <- function(d) c("winter", "winter", "spring", "spring", "spring", "summer", "summer", "summer", "autumn", "autumn", "autumn", "winter")[month(d)]
for (VAR in VARIANTS) { cat("== variant", VAR, "\n")
  e <- new.env(); load(file.path(MXD, sprintf("mobile_%s.RData", VAR)), e); X <- as.data.table(e$df_out); rm(e); gc()
  D <- X[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S_raw = Hydrogen_Sulfide_ppb_raw, Temperature_F, Pressure_mb)]; rm(X); gc()
  setorder(D, AssetSiteDay, date); D[, grp := AssetSiteDay]; D <- add_baseline(D, "H2S_raw")
  D[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := mst_hour(t, 0)][, period := per_lab(t)]
  D[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]))]
  D[, hour_utc := hour_of(date)][HL, on = .(hour_utc, Latitude, Longitude), `:=`(u10 = i.u10, v10 = i.v10, hpbl = i.hpbl, tcdc = i.tcdc)]
  if (!"u10" %in% names(D)) D[, `:=`(u10 = NA_real_, v10 = NA_real_, hpbl = NA_real_, tcdc = NA_real_)]
  D[, hrrr_filled := FALSE]; D <- hrrr_fill(D)
  COV <- rbind(if (exists("COV")) COV, D[, .(variant = VAR, rows = .N, h2s_rows = sum(is.finite(H2S_raw)), hrrr_rows = sum(is.finite(u10)), h2s_rows_with_hrrr = sum(is.finite(u10) & is.finite(H2S_raw)), hrrr_from_neighbour = sum(hrrr_filled)), by = period])
  # step 54
  M <- s54_prep(D[, .(AssetSiteDay, date, Latitude, Longitude, t, obs = H2S_raw - base, u10, v10)])
  sels <- list(`orig 2023-02..2025-06` = M$t < NEW0, `new 2025-07..2026-06` = M$t >= NEW0, `Q4 2025..Q2 2026` = M$t >= OVL0, `all` = rep(TRUE, nrow(M)))
  for (sn in c("winter", "spring", "summer", "autumn")) { sels[[paste("orig", sn)]] <- M$t < NEW0 & season(M$t) == sn; sels[[paste("new", sn)]] <- M$t >= NEW0 & season(M$t) == sn }
  for (w in names(WINDS)) ALL54[[length(ALL54) + 1]] <- run54(M, w, sels)[, variant := VAR]
  SEAS[[VAR]] <- D[, .(sampling_days = uniqueN(as.Date(t)), vehicle_days = uniqueN(AssetSiteDay), days_with_h2s = uniqueN(as.Date(t)[is.finite(H2S_raw)]),
                       h2s_values = sum(is.finite(H2S_raw))), by = .(period, season = season(t))][order(period, season)][, variant := VAR]
  # peak chain
  csel <- list(`orig 2023-02..2025-06` = D$t < NEW0, `new 2025-07..2026-06` = D$t >= NEW0, `Q4 2025..Q2 2026` = D$t >= OVL0, `all` = rep(TRUE, nrow(D)))
  for (w in names(WINDS)) ALLCH[[length(ALLCH) + 1]] <- run_chain(D, w, csel)[, variant := VAR]
  # step 60: all 5-s bins (H2S), and CH4-joined bins (stored Toxics CH4 for the original months, CDPHE CH4 for 2026)
  A <- D[, t5 := as.POSIXct(floor(as.numeric(date)/5)*5, origin = "1970-01-01", tz = "UTC")][, .(lat = mean(Latitude), lon = mean(Longitude), grp = AssetSiteDay[1], H2S = mean(H2S_raw, na.rm = TRUE), u = mean(u10), v = mean(v10)), by = .(Asset, t5)]
  rm(D, M); gc()
  ch26 <- read_ch4(grepl("readme", VAR), emu = VAR == "emu20260116"); CH <- rbind(CH0[, .(Asset, t5, ch4)], ch26$bins)
  J <- prep60(copy(A)); Jc <- prep60(merge(A, CH, by = c("Asset", "t5")))                     # all bins (H2S); bins with CH4 (as step 60)
  mk <- function(J) list(`orig 2023-02..2025-06` = J$tm < NEW0, `new 2025-07..2026-06` = J$tm >= NEW0, `Q4 2025..Q2 2026` = J$tm >= OVL0,
                         `Q1-Q2 2026` = J$tm >= as.POSIXct("2026-01-01", tz = TZ_MST), `all` = rep(TRUE, nrow(J)))
  set.seed(92)
  for (w in names(WINDS)) { r1 <- run60(J, w, mk(J), "H2S"); r2 <- run60(Jc, w, mk(Jc), c("ch4", "H2S"))
    ALL60S[[length(ALL60S) + 1]] <- rbind(r1$sector[, bins := "all 5-s bins"], r2$sector[, bins := "5-s bins with CH4"])[, variant := VAR]
    ALL60E[[length(ALL60E) + 1]] <- rbind(r1$emission[, bins := "all 5-s bins"], r2$emission[, bins := "5-s bins with CH4"], fill = TRUE)[, variant := VAR] }
  if (VAR == VARIANTS[1]) CH4CMP <- rbind(CH0[, .(source = "Toxics-built (Picarro raw, 21/17 s), 2023-02..2025-06", ch4)], ch26$bins[, .(source = if (VAR == "emu20260116") "CDPHE Methane_ppm, EMU_20260116 file" else "CDPHE published Methane_ppm, 2026-01..2026-06", ch4)])[,
    .(n_5s = .N, p01 = quantile(ch4, .01), p05 = quantile(ch4, .05), p10 = quantile(ch4, .10), median = median(ch4), p95 = quantile(ch4, .95), p99 = quantile(ch4, .99), max = max(ch4)), by = source]
  rm(J, Jc, A); gc() }

sg <- function(x) x[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)]
fwrite(sg(rbindlist(ALL54)), file.path(OUT, sprintf("s92_step54_excess_%s.csv", TAG))); fwrite(sg(rbindlist(ALLCH)), file.path(OUT, sprintf("s92_peak_chain_%s.csv", TAG)))
fwrite(sg(rbindlist(ALL60S)), file.path(OUT, sprintf("s92_step60_sectors_%s.csv", TAG))); fwrite(sg(rbindlist(ALL60E, fill = TRUE)), file.path(OUT, sprintf("s92_step60_emission_%s.csv", TAG)))
fwrite(COV, file.path(OUT, sprintf("s92_hrrr_coverage_%s.csv", TAG))); fwrite(rbindlist(SEAS), file.path(OUT, sprintf("s92_day_season_%s.csv", TAG))); fwrite(sg(CH4CMP), file.path(OUT, sprintf("s92_ch4_distribution_%s.csv", TAG)))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
