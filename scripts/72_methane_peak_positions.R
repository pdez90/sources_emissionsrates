# Step 72: where the car's CH4 peaks sit around Hite, Oct 2025 (ported from satellite step 08). No wind anywhere: a source beside
# the road shows up at the same place drive after drive whatever the wind does; a plume blown in from further away moves.
#  1. Every 1 Hz point within AREA_KM of Hite. d_ch4 (LI-COR CH4 above the car pipeline's rolling baseline) is often 100-300 ppb
#     for kilometres on calm evenings (a valley-wide blanket), so a local baseline (BASE_Q quantile of d_ch4 within +/- BASE_S s,
#     ~1-2 km of road) is removed first; "excess" is what stands above it. The blanket is reported per drive.
#  2. Peaks: runs with excess >= PEAK_PPB, gaps up to GAP_S bridged, >= MIN_S long. C2H6:CH4 slope (Aeris C2H6 on LI-COR CH4 over
#     the peak +/- PAD_S): <= 0.02 ethane-free (wastewater, sewer, landfill), above it fossil (refinery, pipeline gas).
#  3. Each apex is labelled with every facility whose footprint edge is within NEAR_KM, else "neither". Footprints are circles:
#     Hite split = main (52 ha, r 0.41 km) and north (14 ha, r 0.21 km) at the repo's area-split centres; Hite point = the satellite
#     scripts' single point, r 0.45 km; Suncor 0.8 km; Cherokee 0.4 km (burns pipeline gas, so an ethane-free
#     peak beside it is not its fuel).
#  4. Road cells of CELL_M: drives that crossed each cell, and how many of those held an ethane-free / fossil peak there;
#     "repeating" = crossed on >= MIN_DRIVES drives and enhanced on at least half of them.
#  5. How close the car came to each facility, per drive.
# Input: CAR_1HZ_FILE (not in git); skips if absent. Outputs (aggregates): results/methane/methane_peak_summary.csv (both
# geometries), methane_peaks_by_drive.csv, methane_car_approach.csv (split). Peak-by-peak and road-cell positions and the map stay
# local in data/interim/methane/ (not committed).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "methane_common.R"))
OUT <- file.path(RESULTS, "methane"); LOC <- file.path(INTERIM, "methane"); for (d in c(OUT, LOC)) dir.create(d, showWarnings = FALSE, recursive = TRUE)
if (!car_available()) { cat("SKIP step 72: car 1-Hz file not found at", CAR_1HZ_FILE, "(set CAR_1HZ_FILE)\n"); quit(save = "no") }
AREA_KM <- 3; PEAK_PPB <- 50; BASE_S <- 120; BASE_Q <- 0.10; GAP_S <- 5; MIN_S <- 3; PAD_S <- 10; ETHANE_MAX <- 0.02
NEAR_KM <- 0.5; CELL_M <- 150; MIN_DRIVES <- 2

car <- car_load(c("drive", "time_utc", "time_local", "lat", "lon", "ch4_licor", "c2h6", "d_ch4"))[is.finite(d_ch4)]
peak_positions <- function(gname) {
  G <- hite_geometry(gname); m <- copy(car)[, dist_target_km := dist_to_geom(G, lat, lon)][dist_target_km <= AREA_KM][order(drive, sec)]
  m[, edge_Hite := dist_to_geom(G, lat, lon, edge = TRUE)]
  for (i in seq_len(nrow(METHANE_OTHERS))) set(m, j = paste0("edge_", METHANE_OTHERS$facility[i]),
    value = pmax(0, km_between(METHANE_OTHERS$lat[i], METHANE_OTHERS$lon[i], m$lat, m$lon) - METHANE_OTHERS$radius_km[i]))
  EC <- c("edge_Hite", paste0("edge_", METHANE_OTHERS$facility)); SH <- sub("edge_", "", EC)
  beside_of <- function(E) apply(as.matrix(E), 1, function(r) if (any(r <= NEAR_KM)) paste(sort(SH[r <= NEAR_KM]), collapse = "+") else "neither")
  m[, `:=`(x_m = (lon - G$lon[1])*111320*cos(G$lat[1]*pi/180), y_m = (lat - G$lat[1])*110540)]
  m[, cell := paste(floor(x_m/CELL_M), floor(y_m/CELL_M))]
  m[, step_m := { s <- c(0, sqrt(diff(x_m)^2 + diff(y_m)^2)); s[c(0, diff(sec)) > GAP_S] <- 0; s }, by = drive]
  # 1. local baseline
  m[, blanket := vapply(seq_len(.N), function(i) quantile(d_ch4[abs(sec - sec[i]) <= BASE_S], BASE_Q, names = FALSE), 0), by = drive]
  m[, excess := d_ch4 - blanket]
  # 5. approach
  ap <- m[, c(list(date_local = substr(time_local[1], 1, 10), seconds_in_area = .N, blanket_median_ppb = median(blanket), blanket_max_ppb = max(blanket)),
              setNames(lapply(.SD, min), paste0("min_", EC, "_km")),
              list(seconds_within_near_Hite = sum(edge_Hite <= NEAR_KM), seconds_within_near_Suncor = sum(edge_Suncor <= NEAR_KM))),
          by = drive, .SDcols = EC][order(date_local)]
  # 2. peaks
  m[, peak := NA_character_]
  m[excess >= PEAK_PPB, peak := paste0(drive, "_k", cumsum(c(TRUE, diff(sec) > GAP_S))), by = drive]
  pk <- m[!is.na(peak), c(list(start_utc = time_utc[1], start_sec = min(sec), end_sec = max(sec), seconds = .N, length_m = sum(step_m),
                               apex_ppb = max(excess), mean_ppb = mean(excess), blanket_ppb = blanket[which.max(excess)],
                               apex_lat = lat[which.max(excess)], apex_lon = lon[which.max(excess)]),
                          setNames(lapply(.SD, function(z) z[which.max(excess)]), paste0("apex_", EC, "_km"))),
          by = .(drive, peak), .SDcols = EC][end_sec - start_sec + 1 >= MIN_S]
  sl <- t(mapply(function(drv, s0, s1) { w <- m[drive == drv & sec >= s0 - PAD_S & sec <= s1 + PAD_S & is.finite(c2h6)]
    if (nrow(w) < 8 || sd(w$ch4_licor) == 0) c(NA_real_, NA_real_) else c(unname(coef(lm(c2h6 ~ ch4_licor, w))[2]), suppressWarnings(cor(w$c2h6, w$ch4_licor))) },
    pk$drive, pk$start_sec, pk$end_sec))
  pk[, `:=`(c2h6_ch4_slope = sl[, 1], c2h6_ch4_r = sl[, 2])]
  pk[, gas := fifelse(is.na(c2h6_ch4_slope), "undetermined", fifelse(c2h6_ch4_slope <= ETHANE_MAX, "ethane-free", "fossil"))]
  pk[, beside := beside_of(.SD), .SDcols = paste0("apex_", EC, "_km")][, c("start_sec", "end_sec") := NULL]; setorder(pk, start_utc)
  bd <- dcast(pk[, .N, by = .(drive, gas, beside)], drive ~ gas + beside, value.var = "N", fill = 0, sep = " | ")
  bd <- merge(ap[, .(drive, date_local)], bd, by = "drive", all.x = TRUE); for (k in setdiff(names(bd), c("drive", "date_local"))) set(bd, which(is.na(bd[[k]])), k, 0L)
  setorder(bd, date_local)
  # 4. road cells
  m <- merge(m, pk[, .(peak, gas)], by = "peak", all.x = TRUE)
  ce <- m[, .(free = any(gas == "ethane-free", na.rm = TRUE), fossil = any(gas == "fossil", na.rm = TRUE), med = median(excess)), by = .(cell, drive)][
    , .(drives_crossed = .N, drives_ethane_free = sum(free), drives_fossil = sum(fossil), median_excess_ppb = median(med)), by = cell]
  ce <- merge(ce, m[, c(list(lat = mean(lat), lon = mean(lon)), setNames(lapply(.SD, mean), paste0(EC, "_km"))), by = cell, .SDcols = EC], by = "cell")
  ce[, `:=`(repeating_ethane_free = drives_crossed >= MIN_DRIVES & drives_ethane_free >= drives_crossed/2,
            repeating_fossil = drives_crossed >= MIN_DRIVES & drives_fossil >= drives_crossed/2)]
  ce[, beside := beside_of(.SD), .SDcols = paste0(EC, "_km")]
  sm <- rbind(pk[, .(what = "peaks", n = .N), by = .(gas, beside)],
              pk[, .(what = "drives with such a peak", n = uniqueN(drive)), by = .(gas, beside)],
              ce[repeating_ethane_free == TRUE, .(what = "repeating road cells", gas = "ethane-free", n = .N), by = beside],
              ce[repeating_fossil == TRUE, .(what = "repeating road cells", gas = "fossil", n = .N), by = beside],
              ce[drives_crossed >= MIN_DRIVES, .(what = paste0("road cells crossed on >= ", MIN_DRIVES, " drives"), gas = "(any)", n = .N), by = beside], use.names = TRUE)
  setcolorder(sm, c("what", "gas", "beside", "n")); setorder(sm, what, gas, beside)
  list(G = G, m = m, peaks = pk, by_drive = bd, cells = ce, approach = ap, summary = cbind(geometry = gname, sm))
}
R <- lapply(c(split = "split", point = "point"), peak_positions)
fwrite(rbind(R$split$summary, R$point$summary), file.path(OUT, "methane_peak_summary.csv"))
fwrite(R$split$by_drive, file.path(OUT, "methane_peaks_by_drive.csv"))
fwrite(R$split$approach[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "methane_car_approach.csv"))
fwrite(R$split$peaks, file.path(LOC, "methane_peaks.csv")); fwrite(R$split$cells, file.path(LOC, "methane_road_cells.csv"))

# map (local only): road cells, facility footprints, peak apexes coloured by gas
png(file.path(LOC, "methane_peak_map.png"), width = 9, height = 6.5, units = "in", res = 150)
S <- R$split; cl <- c("ethane-free" = "#1b7837", fossil = "#b2182b", undetermined = "grey50")
plot(S$cells$lon, S$cells$lat, pch = 16, cex = 0.35, col = "grey80", asp = 1/cos(39.81*pi/180), xlab = "Longitude", ylab = "Latitude",
     main = sprintf("Car CH4 peaks near Hite, Oct 2025 (%d drives)", uniqueN(S$m$drive)))
F <- rbind(S$G[, .(name = part, lat, lon, radius_km)], METHANE_OTHERS[, .(name = facility, lat, lon, radius_km)]); a <- seq(0, 2*pi, length.out = 73)
for (i in seq_len(nrow(F))) { lines(F$lon[i] + F$radius_km[i]*sin(a)/(111.32*cos(F$lat[i]*pi/180)), F$lat[i] + F$radius_km[i]*cos(a)/110.54, col = "grey30")
  text(F$lon[i], F$lat[i], F$name[i], cex = 0.7) }
points(S$peaks$apex_lon, S$peaks$apex_lat, pch = 16, col = adjustcolor(cl[S$peaks$gas], 0.75), cex = 0.5 + 2.5*sqrt(S$peaks$apex_ppb/max(S$peaks$apex_ppb)))
legend("topright", names(cl), col = cl, pch = 16, bty = "n", cex = 0.8); dev.off()

cat("\nHow close the car came (km from footprint edge; split geometry):\n"); print(R$split$approach, digits = 2)
cat("\nPeaks by gas and position:\n"); print(dcast(rbind(R$split$summary, R$point$summary), what + gas + beside ~ geometry, value.var = "n", fill = 0), nrows = 100)
s <- R$split$peaks; record("methane_peak_positions", n_drives = uniqueN(R$split$m$drive), n_peaks = nrow(s),
  n_ethane_free_beside_hite = sum(s$gas == "ethane-free" & grepl("Hite", s$beside)), n_drives_ethane_free_beside_hite = uniqueN(s[gas == "ethane-free" & grepl("Hite", beside)]$drive))
