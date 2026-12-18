# Step 123: CDPHE van H2S near the Metro sewer structures north of CM9 (owner's review, 18 Dec 2026; companion to step 122).
# Data: the extended CDPHE mobile record (mobile_ext.RData, 288 days, Feb 2023 - Jun 2026; private, aggregates only), H2S
# (Hydrogen_Sulfide_ppb, CDPHE-voided values removed), inside ROAD_BBOX. Van enhancement = value minus the median of the same
# asset-day (removes sensor offsets that differ between vans and days).
# The van rarely lingers near the structures (568 s within 250 m over 104 days), so the unit is a zone-day: all van seconds in
# a zone on one day, averaged (H2S is one value per 5-s acquisition bin, so >= 1 value). Zones: within 250 m of the step-122 "Struct" locations (Metro devices within +-15 deg
# of CM9's bearing and 3 km); within 250 m of the step-122 Platte River interceptor line elements.
# Controls: 250 m discs around 50 m cells > 750 m from every Metro device (disc > 500 m away) visited on >= 20 days (up to
# 400 discs, seed 123; discs with >= 10 zone-days kept). Comparison: rank of the target zone's mean zone-day enhancement and
# share of zone-days above 2 ppb among control discs within +-500 m of the target's median distance to Hite.
# Wind: the regional wind (CM8 scaled, Birch St where available, R/wind.R) at the zone-day's first second: stagnant
# (< 0.8 m/s); Hite or Suncor upwind (+-30 deg of the bearing to either); structure upwind (+-45 deg of the bearing to the
# nearest structure, facility not upwind); other directions.
# Test: structure-upwind minus other-direction zone-days (permutation of labels, 10000; Wilcoxon); placebo with the structure
# bearing rotated by 90/180/270 deg.
# Outputs: results/van_near_sewer/{zones_summary.csv, permutation.csv, wind_contrast.csv, wind_placebo.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "van_near_sewer"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
r3 <- function(D) D[, lapply(setNames(names(.SD), names(.SD)), function(k) { x <- .SD[[k]]; if (k %in% c("lat", "lon")) round(x, 6) else if (is.double(x)) signif(x, 4) else x })]
MOB <- envpath("EMIS_MOBILE_EXT", file.path(dirname(RAW_MOBILE), "mobile_ext", "mobile_ext.RData"))
e <- new.env(); load(MOB, e); M <- as.data.table(e$df_out)[, .(date, Asset, Latitude, Longitude, h = Hydrogen_Sulfide_ppb)]; rm(e); gc()
M[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)]        # MST wall clock stored as UTC (as scripts/54, 121)
M <- M[is.finite(h) & is.finite(Latitude) & in_bbox(Latitude, Longitude)]; M[, day := as.Date(format(t, "%Y-%m-%d", tz = TZ_MST))]
M[, enh := h - median(h), by = .(Asset, day)]
p <- xy(M$Latitude, M$Longitude); M[, `:=`(cx = floor(p[, 1]/50), cy = floor(p[, 2]/50))]
V <- M[, .(n = .N, s = sum(enh), t = t[1L + .N %/% 2]), by = .(cx, cy, day)]          # cell-day sums (50 m cells)
V[, `:=`(x = cx*50 + 25, y = cy*50 + 25)]
SRC <- fread(file.path(RESULTS, "cm9_sewer_models", "sources.csv"))
dv <- jsonlite::fromJSON(file.path(REPO, "data", "reference", "metro_gis", "metro_sewer_devices.geojson"), simplifyVector = FALSE)$features
DV <- xy(sapply(dv, function(f) f$geometry$coordinates[[2]]), sapply(dv, function(f) f$geometry$coordinates[[1]]))
mind <- function(px, py, Q) sapply(seq_along(px), function(i) min(sqrt((Q[, 1] - px[i])^2 + (Q[, 2] - py[i])^2)))
SQ <- xy(SRC[group == "Struct"]$lat, SRC[group == "Struct"]$lon); LQ <- xy(SRC[group == "Line"]$lat, SRC[group == "Line"]$lon)
HQ <- xy(c(SOURCES$HiteMain[1], SOURCES$HiteNorth[1]), c(SOURCES$HiteMain[2], SOURCES$HiteNorth[2])); SU <- xy(SOURCES$Suncor[1], SOURCES$Suncor[2])
CL <- unique(V[, .(cx, cy, x, y)]); CL[, `:=`(d_struct = mind(x, y, SQ), d_line = mind(x, y, LQ), d_metro = mind(x, y, DV), d_hite = mind(x, y, HQ), d_suncor = mind(x, y, SU))]
V <- merge(V, CL[, .(cx, cy, d_struct, d_line, d_metro, d_hite, d_suncor)], by = c("cx", "cy"))
# zone-day statistic: mean van enhancement over all seconds in the zone that day (>= 5 s)
zone_days <- function(k) V[k, .(n = sum(n), enh = sum(s)/sum(n)), by = day][n >= 1]
zsum <- function(Z) data.table(days = nrow(Z), seconds = sum(Z$n), mean_day_enh = mean(Z$enh), median_day_enh = median(Z$enh), share_days_gt2 = mean(Z$enh > 2))
TZs <- zone_days(V$d_struct <= 250); TZl <- zone_days(V$d_line <= 250)
# control zones: 250 m discs around every 50 m cell > 750 m from any Metro device (so the disc is > 500 m away) with >= 20 visit-days
cand <- CL[d_metro > 750]; cand <- cand[sapply(seq_len(nrow(cand)), function(i) uniqueN(V$day[V$cx == cand$cx[i] & V$cy == cand$cy[i]])) >= 20]
set.seed(123); cand <- cand[sample(.N, min(.N, 400))]
CZ <- rbindlist(lapply(seq_len(nrow(cand)), function(i) { k <- (V$x - cand$x[i])^2 + (V$y - cand$y[i])^2 <= 250^2; z <- zone_days(k); if (nrow(z) < 10) return(NULL)
  cbind(cx = cand$cx[i], cy = cand$cy[i], d_hite = cand$d_hite[i], d_suncor = cand$d_suncor[i], zsum(z)) }))
CS <- rbind(cbind(set = "within 250 m of the CM9-bearing structures", zsum(TZs), d_hite = median(V[d_struct <= 250]$d_hite)),
            cbind(set = "within 250 m of the Platte interceptor elements", zsum(TZl), d_hite = median(V[d_line <= 250]$d_hite)),
            CZ[, .(set = "control discs (> 500 m from any Metro device): median over discs", days = median(days), seconds = median(seconds), mean_day_enh = median(mean_day_enh),
              median_day_enh = median(median_day_enh), share_days_gt2 = median(share_days_gt2), d_hite = median(d_hite))])
fwrite(r3(CS), file.path(OUT, "zones_summary.csv")); print(CS)
# matched comparison: control discs in the same 500 m band of distance to Hite as the target zone's median; rank of the target
pm <- function(Z, dh) { cc <- CZ[abs(d_hite - dh) <= 500]; data.table(control_discs = nrow(cc), target_mean_day_enh = mean(Z$enh), share_controls_ge_target = mean(cc$mean_day_enh >= mean(Z$enh)),
  target_share_days_gt2 = mean(Z$enh > 2), share_controls_ge_target_gt2 = mean(cc$share_days_gt2 >= mean(Z$enh > 2)), control_mean_day_enh_median = median(cc$mean_day_enh)) }
PM <- rbind(cbind(target = "CM9-bearing structures (250 m)", pm(TZs, median(V[d_struct <= 250]$d_hite))), cbind(target = "Platte interceptor elements (250 m)", pm(TZl, median(V[d_line <= 250]$d_hite))))
fwrite(r3(PM), file.path(OUT, "permutation.csv")); print(PM)
# wind contrast: target zone-days by regional wind at the visit
P <- load_panel(); W <- regional_wind(P, P$t); RW <- data.table(tt = as.numeric(P$t), U = W$U, V = W$V)
TV <- V[d_struct <= 250, .(n = sum(n), enh = sum(s)/sum(n), t = t[1], x = weighted.mean(x, n), y = weighted.mean(y, n)), by = day][n >= 1]
j <- findInterval(as.numeric(TV$t), RW$tt); j[j < 1] <- NA; TV[, `:=`(U = RW$U[j], V = RW$V[j])]; TV <- TV[is.finite(U)]
TV[, `:=`(wf = wind_from(U, V), ws = sqrt(U^2 + V^2))]
nb <- function(px, py, Q) { i <- sapply(seq_along(px), function(k) which.min((Q[, 1] - px[k])^2 + (Q[, 2] - py[k])^2)); (atan2(Q[i, 1] - px, Q[i, 2] - py)*180/pi) %% 360 }
TV[, `:=`(b_struct = nb(x, y, SQ), b_hite = nb(x, y, HQ), b_sun = (atan2(SU[1] - x, SU[2] - y)*180/pi) %% 360)]
TV[, wind := fifelse(ws < TRANSPORT_MIN_WS, "stagnant", fifelse(abs(angdiff(wf, b_hite)) <= 30 | abs(angdiff(wf, b_sun)) <= 30, "Hite or Suncor upwind",
  fifelse(abs(angdiff(wf, b_struct)) <= 45, "structure upwind (facility not)", "other directions")))]
WC <- TV[, .(days = .N, mean_enh = mean(enh), median_enh = median(enh), share_gt2 = mean(enh > 2)), by = wind][order(wind)]
# test: structure-upwind vs other-direction days (facility not upwind, transport): difference in means, label permutation (10000),
# Wilcoxon; placebo: the same contrast with the structure bearing rotated by 90, 180 and 270 deg
T3 <- TV[wind %in% c("structure upwind (facility not)", "other directions")]; up <- T3$wind == "structure upwind (facility not)"
dobs <- mean(T3$enh[up]) - mean(T3$enh[!up]); set.seed(125); dperm <- replicate(10000, { u <- sample(up); mean(T3$enh[u]) - mean(T3$enh[!u]) })
PL <- rbindlist(lapply(c(0, 90, 180, 270), function(r) { T4 <- TV[ws >= TRANSPORT_MIN_WS & !(abs(angdiff(wf, b_hite)) <= 30 | abs(angdiff(wf, b_sun)) <= 30)]
  u <- abs(angdiff(T4$wf, (T4$b_struct + r) %% 360)) <= 45; data.table(bearing_rotation_deg = r, days_in_sector = sum(u), mean_in_sector = mean(T4$enh[u]), mean_other = mean(T4$enh[!u]), diff = mean(T4$enh[u]) - mean(T4$enh[!u])) }))
WT <- data.table(days_structure_upwind = sum(up), days_other = sum(!up), diff_ppb = dobs, perm_p_one_sided = mean(dperm >= dobs), wilcoxon_p = wilcox.test(T3$enh[up], T3$enh[!up])$p.value)
WC <- rbind(WC, data.table(wind = sprintf("TEST structure-upwind minus other: diff %.2f ppb, permutation p %.3g, Wilcoxon p %.3g", dobs, mean(dperm >= dobs), WT$wilcoxon_p)), fill = TRUE)
fwrite(r3(WC), file.path(OUT, "wind_contrast.csv")); fwrite(r3(PL), file.path(OUT, "wind_placebo.csv")); print(WC); print(PL); print(WT)
