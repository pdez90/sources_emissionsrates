# Step 60: methane fingerprint of Hite vs Suncor from the CDPHE mobile labs (Picarro CH4 + H2S, aromatics, HCN), triangulated
# with CCND wind and CCND event attribution, plus a Hite CH4 emission estimate (zeros-retained mean excess, off-axis background).
# Inputs (private, local only): ~/Downloads/Suncor/mobile_methane.csv (CDPHE CH4, 5-s, built by the Toxics methane module;
# read only) and mobile_hrrr.RData (1 Hz toxics + HRRR). Outputs are aggregates only: results/methane/, results/paper_figs/.
# CDPHE CH4 is not formally calibrated (one check recovered ~97% of a 5 ppm standard): report enhancements and ratios.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R"))                    # fp_points (repo kernel at arbitrary points)
OUT <- file.path(RESULTS, "methane"); dir.create(OUT, showWarnings = FALSE); FIG <- file.path(RESULTS, "paper_figs")
SUN <- dirname(RAW_MOBILE); set.seed(60); NB <- 2000; T0 <- Sys.time()
MW_CH4 <- 16.04; MWH <- 34.08

# ---------------- join CH4 to the 1-Hz toxics record in 5-s bins ----------------
M <- fread(file.path(SUN, "mobile_methane.csv"), select = c("Asset", "date", "ch4_ppm"))[is.finite(ch4_ppm)]
M[, t5 := as.POSIXct(floor(as.numeric(as.POSIXct(date, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))/5)*5, origin = "1970-01-01", tz = "UTC")]
M <- M[, .(ch4 = 1000*mean(ch4_ppm)), by = .(Asset, t5)]                                              # ppb
e <- new.env(); load(file.path(SUN, "mobile_hrrr.RData"), e); R <- as.data.table(e$res); rm(e); gc()
tox <- intersect(c("H2S_raw", "Benzene", "Toluene", "HCN"), names(R))
R <- R[, c("Asset", "AssetSiteDay", "date", "Latitude", "Longitude", "u10", "v10", tox), with = FALSE]
for (k in c("u10", "v10", tox)) set(R, j = k, value = as.numeric(R[[k]]))
R[, t5 := as.POSIXct(floor(as.numeric(date)/5)*5, origin = "1970-01-01", tz = "UTC")]
A <- R[, c(list(lat = mean(Latitude), lon = mean(Longitude), u = mean(u10), v = mean(v10), grp = AssetSiteDay[1]), lapply(.SD, function(x) mean(x, na.rm = TRUE))), by = .(Asset, t5), .SDcols = tox]
rm(R); gc(); setnames(A, "H2S_raw", "H2S")
J <- merge(A, M, by = c("Asset", "t5")); setorder(J, grp, t5)
# CDPHE's note accompanying the methane data (relayed by the owner, 19 Dec 2026): CH4 within ~100 m of the ATOPs garage (39.785359, -105.104331) is
# indoor air at the start of a deployment, not ambient. Dropped explicitly (none remain in mobile_methane.csv; the garage is 12.8 km
# from Hite, outside every sector used here).
J <- J[sqrt(((lon + 105.104331)*111320*cos(39.785359*pi/180))^2 + ((lat - 39.785359)*110540)^2) > 100]
J[, tm := as.POSIXct(format(t5, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := as.POSIXlt(t5, tz = "UTC")$hour]   # MST wall clock
TR <- c("ch4", "H2S", intersect(c("Benzene", "Toluene", "HCN"), names(J)))
# local baseline: rolling 20-min 10th percentile within each lab-day (same for every tracer); excess d<tracer>
rq <- function(x, k = 241) { if (all(!is.finite(x))) return(x); y <- nafill(nafill(x, "locf"), "nocb")
  if (length(y) >= k) as.numeric(caTools::runquantile(y, k, 0.1, endrule = "quantile")) else rep(quantile(y, .1, names = FALSE), length(y)) }
for (k in TR) J[, (paste0("d", k)) := get(k) - rq(get(k)), by = grp]
DTR <- paste0("d", TR)

# ---------------- geometry, masks, wind frames ----------------
geo <- function(src, lat, lon) { s <- SOURCES[[src]]; dx <- (s[2] - lon)*111320*cos(s[1]*pi/180); dy <- (s[1] - lat)*111320; list(d = sqrt(dx^2 + dy^2), b = (atan2(dx, dy)*180/pi) %% 360) }
gH <- geo("HitePoint", J$lat, J$lon); gS <- geo("Suncor", J$lat, J$lon); J[, `:=`(dH = gH$d, bH = gH$b, dS = gS$d, bS = gS$b)]
dist_to <- function(la, lo) sqrt(((J$lat - la)*111320)^2 + ((J$lon - lo)*111320*cos(la*pi/180))^2)
# other CH4 sources: the CDPHE hotspot 39.823 N 104.974 W (~2 km NW of Hite), the ethane-free WNW stretch near 104.978 W, and the
# two persistent clusters of the Toxics methane module (cent_out_methane_persistent.csv), each masked within 500 m
HS <- data.table(name = c("CDPHE hotspot NW of Hite", "Toxics persistent CH4 cluster 1 (NE)", "Toxics persistent CH4 cluster 2 (SW)"),
                 lat = c(39.823, 39.84175, 39.78202), lon = c(-104.974, -104.91224, -104.98355))
J[, mask_hot := Reduce(`|`, lapply(seq_len(nrow(HS)), function(i) dist_to(HS$lat[i], HS$lon[i]) <= 500))]
J[, mask_wnw := abs(lon + 104.978) <= 0.0035 & lat > 39.805 & lat < 39.835]        # ~300 m either side of 104.978 W, Hite latitude band
# rail yard (BNSF/UP corridor west of Hite) and South Platte corridor: masked as lon west of 104.965 W within the Hite band
J[, mask_corr := lon < -104.965 & lat > 39.79 & lat < 39.83]
wfH <- wind_from(J$u, J$v)                                                                       # HRRR frame
# a mask around a source does not remove its plume where it passes over Hite: also drop bins downwind (+/-20 deg, <= 5 km) of the
# NW hotspot or of the WNW stretch (taken at 39.815 N, 104.978 W), both of which lie upwind of Hite in westerly flow
dw_of <- function(wf, la, lo) { dx <- (lo - J$lon)*111320*cos(la*pi/180); dy <- (la - J$lat)*111320; d <- sqrt(dx^2 + dy^2); b <- (atan2(dx, dy)*180/pi) %% 360
  !is.na(wf) & d <= 5000 & d >= 100 & abs(angdiff(wf, b)) <= 20 }
J[, dw_other_H := dw_of(wfH, 39.823, -104.974) | dw_of(wfH, 39.815, -104.978)]
P <- load_panel(); te <- bin_end(J$tm, 300); ok <- te >= min(P$t) & te <= max(P$t); W <- regional_wind(P, te[ok])
J[, wfC := NA_real_][ok, wfC := wind_from(W$U, W$V)][, wsC := NA_real_][ok, wsC := sqrt(W$U^2 + W$V^2)]   # CCND regional (CM8-scaled) frame
classify <- function(wf, rot = 0, a = 20, dlo = 300, dhi = 3000) { w <- (wf + rot) %% 360; aH <- abs(angdiff(w, J$bH)); aS <- abs(angdiff(w, J$bS))
  fifelse(J$dH >= dlo & J$dH <= dhi & aH <= a & aS > 30, "Hite only",
  fifelse(J$dS >= dlo & J$dS <= dhi & aS <= a & aH > 30, "Suncor only",
  fifelse(J$dH <= dhi & aH <= a & aS <= a, "both",
  fifelse(pmin(J$dH, J$dS) >= dlo & pmin(J$dH, J$dS) <= dhi & aH > 60 & aS > 60, "control", NA_character_)))) }
J[, day := as.Date(tm)]

# day-block bootstrap of the bin-weighted mean excess for a subset
boot_mean <- function(x, d) { k <- is.finite(x); x <- x[k]; d <- d[k]; if (length(x) < 20) return(c(mean = NA, lo = NA, hi = NA, days = length(unique(d))))
  s <- rowsum(cbind(x, 1), d); b <- replicate(NB, { i <- sample(nrow(s), replace = TRUE); sum(s[i, 1])/sum(s[i, 2]) })
  c(mean = mean(x), lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE), days = nrow(s)) }
sector_table <- function(sec, keep, label) rbindlist(lapply(c("Hite only", "Suncor only", "both", "control"), function(s) { k <- keep & !is.na(sec) & sec == s
  rbindlist(lapply(DTR, function(v) { b <- boot_mean(J[[v]][k], J$day[k]); data.table(variant = label, sector = s, tracer = sub("^d", "", v), n_5s = sum(k & is.finite(J[[v]])),
    days = b[["days"]], excess = b[["mean"]], lo = b[["lo"]], hi = b[["hi"]]) })) }))
unit <- c(ch4 = "ppb", H2S = "ppb", Benzene = "ppb", Toluene = "ppb", HCN = "ppb")

# ---------------- 1. sectors, masks, distance bands, wind rotation ----------------
sH <- classify(wfH); all_ok <- rep(TRUE, nrow(J)); m1 <- !J$mask_hot; m2 <- m1 & !J$mask_wnw; m3 <- m2 & !J$mask_corr
T1 <- rbind(sector_table(sH, all_ok, "HRRR wind, no mask"), sector_table(sH, m1, "HRRR wind, CH4 hotspots masked"),
            sector_table(sH, m2, "HRRR wind, hotspots + WNW stretch masked"), sector_table(sH, m3, "HRRR wind, hotspots + WNW + rail/river corridor masked"))
T1 <- rbind(T1, sector_table(sH, m2 & !J$dw_other_H, "HRRR wind, hotspots + WNW masked, bins downwind of them dropped"))
for (rot in c(-15, 15)) T1 <- rbind(T1, sector_table(classify(wfH, rot), m2, sprintf("HRRR wind rotated %+d deg, hotspots + WNW masked", rot)))
for (b in list(c(300, 1000), c(1000, 2000), c(2000, 3000))) T1 <- rbind(T1, sector_table(classify(wfH, 0, 20, b[1], b[2]), m2, sprintf("HRRR wind, %g-%g km, hotspots + WNW masked", b[1]/1000, b[2]/1000)))
T1[, unit := unit[tracer]]
fwrite(T1[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_sector_excess.csv"))
# per-sector CH4 contrast with the control (day-block bootstrap of the difference)
contrast <- function(sec, keep, label) { dd <- function(s) { k <- keep & !is.na(sec) & sec == s & is.finite(J$dch4); rowsum(cbind(J$dch4[k], 1), J$day[k]) }
  ctl <- dd("control"); rbindlist(lapply(c("Hite only", "Suncor only", "both"), function(s) { a <- dd(s); if (nrow(a) < 5) return(NULL)
    b <- replicate(NB, { i <- sample(nrow(a), replace = TRUE); j <- sample(nrow(ctl), replace = TRUE); sum(a[i, 1])/sum(a[i, 2]) - sum(ctl[j, 1])/sum(ctl[j, 2]) })
    data.table(variant = label, sector = s, ch4_excess_minus_control_ppb = sum(a[, 1])/sum(a[, 2]) - sum(ctl[, 1])/sum(ctl[, 2]), lo = quantile(b, .025), hi = quantile(b, .975),
               p_le_0 = mean(b <= 0), days = nrow(a), top3_day_share = { w <- sort(a[, 1] - a[, 2]*sum(ctl[, 1])/sum(ctl[, 2]), decreasing = TRUE); sum(head(w, 3))/sum(w) }) })) }
T1c <- rbind(contrast(sH, all_ok, "no mask"), contrast(sH, m1, "CH4 hotspots masked"), contrast(sH, m2, "hotspots + WNW masked"), contrast(sH, m3, "hotspots + WNW + corridor masked"),
             contrast(sH, m2 & !J$dw_other_H, "hotspots + WNW masked, bins downwind of them dropped"),
             contrast(classify(wfH, -15), m2, "rotated -15, hotspots + WNW masked"), contrast(classify(wfH, 15), m2, "rotated +15, hotspots + WNW masked"))
fwrite(T1c[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_contrast_vs_control.csv")); print(T1c)

# ---------------- 2. CCND triangulation: CCND wind frame and CCND event labels ----------------
sC <- classify(J$wfC); kC <- m2 & is.finite(J$wfC) & J$wsC >= TRANSPORT_MIN_WS
T2 <- rbind(sector_table(sC, kC, "CCND regional wind (CM8-scaled), hotspots + WNW masked"), sector_table(sH, kC, "HRRR wind, same bins"))
ev <- fread(file.path(RESULTS, "events_2025.csv"), colClasses = list(character = c("t0", "t1")))[final %in% c("Hite", "Refinery")]
lab <- rep(NA_character_, nrow(J))
for (r in seq_len(nrow(ev))) { w <- J$tm >= as.POSIXct(ev$t0[r], tz = TZ_MST) & J$tm <= as.POSIXct(ev$t1[r], tz = TZ_MST)
  lab[w & ev$final[r] == "Hite" & J$dH <= 3000] <- "CCND Hite event"; lab[w & ev$final[r] == "Refinery" & J$dS <= 3000] <- "CCND Refinery event" }
cat("van 5-s bins in 2025:", sum(year(J$tm) == 2025), " van days 2025:", uniqueN(J$day[year(J$tm) == 2025]), " bins inside any CCND Hite/Refinery event window:",
    sum(Reduce(`|`, lapply(seq_len(nrow(ev)), function(r) J$tm >= as.POSIXct(ev$t0[r], tz = TZ_MST) & J$tm <= as.POSIXct(ev$t1[r], tz = TZ_MST)))), "\n")
J[, ev_lab := lab][year(tm) == 2025 & is.na(ev_lab) & pmin(dH, dS) <= 3000, ev_lab := "2025, no CCND event"]
T2e <- rbindlist(lapply(c("CCND Hite event", "CCND Refinery event", "2025, no CCND event"), function(s) { k <- m2 & !is.na(J$ev_lab) & J$ev_lab == s
  rbindlist(lapply(DTR, function(v) { b <- boot_mean(J[[v]][k], J$day[k]); data.table(variant = "CCND event label (2025), hotspots + WNW masked", sector = s, tracer = sub("^d", "", v),
    n_5s = sum(k & is.finite(J[[v]])), days = b[["days"]], excess = b[["mean"]], lo = b[["lo"]], hi = b[["hi"]]) })) }))
T2 <- rbind(T2, T2e)[, unit := unit[tracer]]
# CH4/H2S and CH4/benzene excess ratios by label (ratio of sums over bins with both tracers)
rat <- function(sec, keep, label) rbindlist(lapply(na.omit(unique(sec[keep])), function(s) { k <- keep & !is.na(sec) & sec == s & is.finite(J$dch4) & is.finite(J$dH2S)
  data.table(variant = label, sector = s, n_5s = sum(k), dCH4_over_dH2S = sum(J$dch4[k])/sum(J$dH2S[k]), dCH4_over_dBenzene = if ("dBenzene" %in% names(J)) sum(J$dch4[k & is.finite(J$dBenzene)])/sum(J$dBenzene[k & is.finite(J$dBenzene)]) else NA_real_) }))
T2r <- rbind(rat(sH, m2, "HRRR sectors"), rat(sC, kC, "CCND-wind sectors"), rat(J$ev_lab, m2, "CCND event labels"))
fwrite(T2[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_ccnd_triangulation.csv"))
fwrite(T2r[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_ratios_by_label.csv"))

# ---------------- 3. Hite CH4 emission: zeros-retained mean excess on the Hite axis, off-axis background ----------------
J[, fpH := fp_points(lat, lon, u, v, hr)]                                    # ppb(H2S units) per g/s, HRRR wind, Hite area split
fC <- rep(NA_real_, nrow(J)); fC[ok] <- fp_points(J$lat[ok], J$lon[ok], W$U, W$V, J$hr[ok]); J[, fpC := fC]
emis <- function(fp, sec, keep, label, var = "dch4", mw = MW_CH4) {
  ax <- keep & !is.na(sec) & sec == "Hite only" & is.finite(J[[var]]) & is.finite(fp) & fp > 0; ct <- keep & !is.na(sec) & sec == "control" & is.finite(J[[var]])
  conv <- MWH/mw                                                                 # fp_points is in H2S ppb per g/s; ppb per g/s scales with 1/MW
  # ia, ic: row indices; a day drawn k times in the bootstrap enters k times (fixed 2026-12-17: earlier draws were collapsed with %in%)
  f <- function(ia, ic) { (sum(J[[var]][ia]) - length(ia)*mean(J[[var]][ic]))/sum(fp[ia]*conv)*TPY_PER_GS }
  da <- split(which(ax), J$day[ax]); dc <- split(which(ct), J$day[ct]); q <- f(which(ax), which(ct))
  b <- replicate(NB, { ia <- unlist(da[sample(length(da), replace = TRUE)]); ic <- unlist(dc[sample(length(dc), replace = TRUE)]); f(ia, ic) })
  data.table(variant = label, tracer = sub("^d", "", var), Q_tpy = q, lo = quantile(b, .025), hi = quantile(b, .975), n_axis = sum(ax), days = length(da)) }
T3 <- rbind(emis(J$fpH, sH, m2, "HRRR wind, hotspots + WNW masked"), emis(J$fpH, sH, m1, "HRRR wind, CH4 hotspots masked"), emis(J$fpH, sH, all_ok, "HRRR wind, no mask"),
            emis(J$fpH, sH, m3, "HRRR wind, + corridor masked"), emis(J$fpH, sH, m2 & !J$dw_other_H, "HRRR wind, masked, bins downwind of other CH4 sources dropped"), emis(J$fpC, sC, kC, "CCND wind, hotspots + WNW masked"),
            emis(J$fpH, sH, m2, "HRRR wind, hotspots + WNW masked", "dH2S", MWH), emis(J$fpC, sC, kC, "CCND wind, hotspots + WNW masked", "dH2S", MWH))
# mobile simulation (step 55): this estimator recovers 0.62-0.82 of the truth -> recovery-corrected range
T3[, `:=`(Q_recovery_corrected_lo = Q_tpy/0.82, Q_recovery_corrected_hi = Q_tpy/0.62)]
H2S_FIXED <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & target == "Hite" & regime == "transport" & period == "2025"]$site_median[1]
q_ch4 <- T3[variant == "HRRR wind, hotspots + WNW masked" & tracer == "ch4"]
RAT <- data.table(basis = c("CH4 (mobile, HRRR, masked) / H2S fixed-site 2025 primary", "CH4 / H2S, both mobile (same bins, HRRR, masked)"),
  CH4_tpy = q_ch4$Q_tpy, H2S_tpy = c(H2S_FIXED, T3[variant == "HRRR wind, hotspots + WNW masked" & tracer == "H2S", Q_tpy]))
RAT[, `:=`(mass_ratio_CH4_H2S = CH4_tpy/H2S_tpy, molar_ratio_CH4_H2S = (CH4_tpy/MW_CH4)/(H2S_tpy/MWH))]
REF <- data.table(reference = c("Anaerobic digester biogas (typical composition: 55-70% CH4, H2S 100-10,000 ppmv)", "Car-based CH4 survey estimate for the plant (cited, not reanalysed)"),
                  molar_ratio_CH4_H2S = c("~55-7,000", NA), CH4_tpy = c(NA, "~500 kg/h = ~4,380 t/yr"))
fwrite(T3[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_hite_emission.csv"))
# seasonal breakdown of the primary CH4 estimate (HRRR wind, hotspots + WNW masked): pooled within season (control from the same
# season), day-block bootstrap; per-day estimates (each day's axis bins against the season's control mean) and the share <= 0
seasonal <- function(fp, sec, keep, var = "dch4", mw = MW_CH4) { conv <- MWH/mw; mo <- as.integer(format(J$day, "%m")); se <- c("winter", "winter", "spring", "spring", "spring", "summer", "summer", "summer", "autumn", "autumn", "autumn", "winter")[mo]
  ax <- keep & !is.na(sec) & sec == "Hite only" & is.finite(J[[var]]) & is.finite(fp) & fp > 0; ct <- keep & !is.na(sec) & sec == "control" & is.finite(J[[var]])
  f <- function(ia, ic) (sum(J[[var]][ia]) - length(ia)*mean(J[[var]][ic]))/sum(fp[ia]*conv)*TPY_PER_GS
  rbindlist(lapply(c("winter", "spring", "summer", "autumn", "all"), function(z) { a <- ax & (z == "all" | se == z); c0 <- ct & (z == "all" | se == z)
    if (sum(a) < 5 || sum(c0) < 5) return(data.table(season = z, n_axis = sum(a), days = uniqueN(J$day[a])))
    da <- split(which(a), J$day[a]); dc <- split(which(c0), J$day[c0]); q <- f(which(a), which(c0)); cm <- mean(J[[var]][c0])
    b <- replicate(NB, f(unlist(da[sample(length(da), replace = TRUE)]), unlist(dc[sample(length(dc), replace = TRUE)])))
    pd <- sapply(da, function(i) (sum(J[[var]][i]) - length(i)*cm)/sum(fp[i]*conv)*TPY_PER_GS)
    data.table(season = z, n_axis = sum(a), days = length(da), Q_tpy = q, lo = quantile(b, .025, names = FALSE), hi = quantile(b, .975, names = FALSE), kg_h = q*1000/8766,
               kg_h_lo = quantile(b, .025, names = FALSE)*1000/8766, kg_h_hi = quantile(b, .975, names = FALSE)*1000/8766, share_days_le0 = mean(pd <= 0), median_day_kg_h = median(pd)*1000/8766) })) }
SEAS <- seasonal(J$fpH, sH, m2)
fwrite(SEAS[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_hite_emission_by_season.csv")); print(SEAS)
fwrite(RAT[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "methane_ch4_h2s_ratio.csv")); fwrite(REF, file.path(OUT, "methane_reference_values.csv"))
fwrite(HS, file.path(OUT, "methane_masked_sources.csv"))
print(T3); print(RAT)

# ---------------- 4. figure: tracer excess by sector, HRRR frame and CCND-wind frame (CCND event labels had no van overlap) ----------------
F <- rbind(T1[variant == "HRRR wind, hotspots + WNW stretch masked"][, panel := "a  HRRR wind, CH4 hotspots masked"],
           T2[variant == "CCND regional wind (CM8-scaled), hotspots + WNW masked"][, panel := "b  CCND regional wind, same masks"], fill = TRUE)
fwrite(F[, .(panel, sector, tracer, unit, n_5s, days, excess = signif(excess, 4), lo = signif(lo, 4), hi = signif(hi, 4))], file.path(FIG, "fig5_methane_signature.csv"))
trs <- intersect(c("ch4", "H2S", "Benzene", "Toluene", "HCN"), unique(F$tracer)); lab_tr <- c(ch4 = "CH4", H2S = "H2S", Benzene = "Benzene", Toluene = "Toluene", HCN = "HCN")
png(file.path(FIG, "fig5_methane_signature.png"), width = 600*length(trs), height = 1900, res = 300, family = "sans")
par(mfrow = c(2, length(trs)), mar = c(5.5, 3.6, 2, 0.6), mgp = c(2.2, 0.5, 0), cex.axis = 0.7)
cols <- c("Hite only" = "#c0392b", "Suncor only" = "#555555", both = "#8e44ad", control = "#7fb3d5", "CCND Hite event" = "#c0392b", "CCND Refinery event" = "#555555", "2025, no CCND event" = "#7fb3d5")
for (pn in unique(F$panel)) for (tr in trs) { d <- F[panel == pn & tracer == tr]; if (!nrow(d)) { plot.new(); next }
  yl <- range(c(0, d$lo, d$hi), na.rm = TRUE); x <- barplot(d$excess, col = cols[d$sector], border = NA, ylim = yl + c(0, 0.08*diff(yl)), names.arg = "", ylab = sprintf("%s excess (ppb)", lab_tr[tr]),
    main = if (tr == trs[1]) paste0(pn, "\n", lab_tr[tr]) else lab_tr[tr], cex.main = 0.75, font.main = 1)
  arrows(x, d$lo, x, d$hi, angle = 90, code = 3, length = 0.03); abline(h = 0, col = "grey40"); text(x, par("usr")[3], d$sector, srt = 40, adj = c(1.05, 1.2), xpd = TRUE, cex = 0.6) }
dev.off()
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
