# Step 56: publication figures (PNG, 300 dpi) with their data as CSV, in results/paper_figs/. New script; reads results.
#  fig1_site_map      Hite main/north outlines (the AERMOD 75-m area cells built from OSM ways 851439381 / 1482663200),
#                     Suncor, asphalt plants, CCND sites, Birch, highways; wind rose of the 2025 regional (CM8-scaled) wind
#  fig2_estimates     Hite H2S by method, log axis, with ranges; CDPHE TAC CY2024 reported 1.93 and permitted 4.8 t/yr
#  fig3_coverage      fraction of Hite-downwind transport time inside a detected Hite plume, by month (2025) and Q4 2025 (Birch)
#  fig4_simulation    OSSE recovery ratios, fixed sites (steps 50-51) and mobile routes (step 55)
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); source(file.path(REPO, "R", "basemap.R"))
FIG <- file.path(RESULTS, "paper_figs"); dir.create(FIG, showWarnings = FALSE, recursive = TRUE)
suppressPackageStartupMessages(library(sf))
png_open <- function(f, w, h) png(file.path(FIG, f), width = w, height = h, res = 300, family = "sans")
P <- load_panel()
t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
W2 <- regional_wind(P, t2); wf2 <- wind_from(W2$U, W2$V); ws2 <- sqrt(W2$U^2 + W2$V^2)

# ---------------- Fig 1: site map + wind rose ----------------
inp <- readLines(file.path(AERMOD_DIR, "aermod_CM8_2025.inp")); a <- grep("LOCATION +[MN][0-9]+ +AREA", inp, value = TRUE)
cells <- rbindlist(lapply(strsplit(trimws(a), " +"), function(z) data.table(id = z[2], x = as.numeric(z[4]), y = as.numeric(z[5]))))
cells[, group := fifelse(startsWith(id, "M"), "Hite main", "Hite north")]
polys <- rbindlist(lapply(split(cells, cells$group), function(d) {
  sq <- lapply(seq_len(nrow(d)), function(i) st_polygon(list(cbind(d$x[i] + c(0, 75, 75, 0, 0), d$y[i] + c(0, 0, 75, 75, 0)))))
  u <- st_transform(st_buffer(st_union(st_buffer(st_sfc(sq, crs = 32613), 2)), -2), 4326); cc <- st_coordinates(u)
  data.table(group = d$group[1], part = cc[, ncol(cc) - 1], ring = cc[, "L1"], lon = cc[, "X"], lat = cc[, "Y"]) }))
fwrite(polys, file.path(FIG, "fig1_hite_outlines.csv"))
pts <- rbind(data.table(name = names(SITES), lat = sapply(SITES, `[`, 1), lon = sapply(SITES, `[`, 2), type = fifelse(names(SITES) %in% T101_SITES, "CCND (T101 from 2025)", "CCND (original sensor)")),
             data.table(name = "Birch", lat = BIRCH[1], lon = BIRCH[2], type = "CDPHE Birch St (T101 reference)"),
             data.table(name = c("Suncor", "Trumbull", "Denver roofing"), lat = c(SOURCES$Suncor[1], SOURCES$Trumbull[1], SOURCES$DenverRoofing[1]),
                        lon = c(SOURCES$Suncor[2], SOURCES$Trumbull[2], SOURCES$DenverRoofing[2]), type = c("Refinery", "Asphalt plant", "Asphalt plant")))
refcsv <- function(f) fread(cmd = sprintf("grep -v '^#' '%s'", file.path(REPO, "data", "reference", f)))
SF <- refcsv("suncor_fence_polygon.csv"); NU <- refcsv("nustar_tank_polygon.csv"); M3 <- refcsv("suncor_method325_sampler_means.csv"); SP <- refcsv("suncor_fenceline_paths.csv"); PP <- refcsv("p66_fenceline_paths.csv")
P66_PT <- c(39.79668, -104.94236)                                                    # P66 terminal (facility point used in the P66 work)
pts <- rbind(pts, data.table(name = c("Phillips 66", "NuStar"), lat = c(P66_PT[1], mean(NU$lat)), lon = c(P66_PT[2], mean(NU$lon)), type = "Fuel terminal"))
fwrite(pts, file.path(FIG, "fig1_points.csv"))
rd <- if (file.exists(file.path(PROCESSED, "road_points.csv"))) fread(file.path(PROCESSED, "road_points.csv")) else NULL
ok <- is.finite(wf2) & ws2 >= TRANSPORT_MIN_WS; sec <- (round(wf2[ok]/22.5) %% 16); spc <- cut(ws2[ok], c(0.8, 2, 4, 6, Inf), right = FALSE, labels = c("0.8-2", "2-4", "4-6", ">6"))
rose <- as.data.table(table(sector = sec, speed = spc))[, freq := N/sum(N)]; rose[, sector := as.integer(as.character(sector))]
fwrite(rose[, .(sector_deg_from = sector*22.5, speed_ms = speed, n = N, freq = round(freq, 5))], file.path(FIG, "fig1_windrose_2025_regional.csv"))
png_open("fig1_site_map.png", 3300, 2000); layout(matrix(c(1, 1, 2, 3), 2), widths = c(2, 1.15), heights = c(1.15, 1)); par(mar = c(4, 4, 1.5, 1), mgp = c(2.2, 0.6, 0), cex.axis = 0.8)
xl <- c(-105.0, -104.895); yl <- c(39.775, 39.835);   # step 161 (Figure 7) uses the same limits
 asp <- 1/cos(39.81*pi/180)
plot(NA, xlim = xl, ylim = yl, asp = asp, xlab = "Longitude", ylab = "Latitude", main = "A  Study area", adj = 0, font.main = 2, cex.main = 1); basemap("fig1_study_area", zoom = 15)
if (!is.null(rd)) { rr <- rd[lon > xl[1] - 0.01 & lon < xl[2] + 0.01 & lat > yl[1] - 0.01 & lat < yl[2] + 0.01]
  hw <- if ("group" %in% names(rr)) rr[group == "Highways"] else rr
  points(hw$lon, hw$lat, pch = 16, cex = 0.12, col = "grey70") }
for (g in unique(polys$group)) for (p in unique(polys[group == g, paste(part, ring)])) { d <- polys[group == g & paste(part, ring) == p]
  polygon(d$lon, d$lat, col = adjustcolor("#d95f02", if (g == "Hite main") 0.35 else 0.2), border = "#d95f02", lwd = 1.2) }
sty <- list("CCND (T101 from 2025)" = c(21, "#1b6ca8"), "CCND (original sensor)" = c(24, "#7fb3d5"), "CDPHE Birch St (T101 reference)" = c(23, "#2e8b57"), "Refinery" = c(22, "#1b9e77"), "Asphalt plant" = c(22, "#a0a0a0"), "Fuel terminal" = c(25, "#8e6bb0"))
polygon(SF$lon, SF$lat, col = adjustcolor("#1b9e77", 0.2), border = "#1b9e77", lwd = 1.2); bx <- c(-104.9565, -104.9365); by <- c(39.7945, 39.8108); rect(bx[1], by[1], bx[2], by[2], lty = 3, border = "grey30")
for (ty in names(sty)) { d <- pts[type == ty]; points(d$lon, d$lat, pch = as.integer(sty[[ty]][1]), bg = sty[[ty]][2], cex = 1.3) }
d0 <- pts[!name %in% c("Phillips 66", "NuStar")]; lp <- c(CM4 = 4, Birch = 2, Trumbull = 3, "Denver roofing" = 1, CM9 = 2, CM6 = 4); pp <- ifelse(d0$name %in% names(lp), lp[d0$name], 3)
text(d0$lon, d0$lat, sub("^Suncor$", "refinery\n(Suncor)", d0$name), pos = pp, cex = 0.6, offset = 0.5, col = ifelse(d0$name == "Suncor", "#1b9e77", "black"), font = ifelse(d0$name == "Suncor", 2, 1))
text(SOURCES$HiteMain[2] - 0.0045, SOURCES$HiteMain[1], "wastewater\nplant (main)", cex = 0.62, col = "#d95f02", font = 2, adj = 1); text(SOURCES$HiteNorth[2] - 0.0045, SOURCES$HiteNorth[1], "wastewater\nplant (north)", cex = 0.6, col = "#d95f02", font = 2, adj = 1)
dx <- 1/(111.32*cos(39.81*pi/180)); segments(xl[2] - 0.004 - dx, yl[1] + 0.003, xl[2] - 0.004, yl[1] + 0.003, lwd = 2); text(xl[2] - 0.004 - dx/2, yl[1] + 0.0045, "1 km", cex = 0.65)
arrows(xl[1] + 0.004, yl[2] - 0.008, xl[1] + 0.004, yl[2] - 0.002, length = 0.06, lwd = 1.5); text(xl[1] + 0.004, yl[2] - 0.0095, "N", cex = 0.7)
legend("bottomleft", c(sub("^Refinery$", "Refinery (Suncor)", names(sty)), "Wastewater plant outline (Metro Hite)", "Refinery fence (Suncor)"), pch = c(sapply(sty, function(s) as.integer(s[1])), 15, 0), pt.bg = c(sapply(sty, `[`, 2), NA, NA), col = c(rep("black", 6), "#d95f02", "#1b9e77"), cex = 0.55, bg = "white", pt.cex = c(rep(1, 6), 1.4, 1.4))
text(bx[2], by[1], "panel B", cex = 0.55, adj = c(1, 1.3), col = "grey30")
# close-up of the refinery and the two fuel terminals, with the fenceline monitors
par(mar = c(1, 1, 1.5, 1)); plot(NA, xlim = bx, ylim = by, asp = asp, axes = FALSE, xlab = "", ylab = "", main = "B  Fenceline monitors", adj = 0, font.main = 2, cex.main = 0.9); basemap("fig1_fenceline", zoom = 16, cex = 0.4)
polygon(SF$lon, SF$lat, col = adjustcolor("#1b9e77", 0.15), border = "#1b9e77", lwd = 1.2); polygon(NU$lon, NU$lat, col = "#8e6bb044", border = "#8e6bb0")
segments(SP$lon1, SP$lat1, SP$lon2, SP$lat2, col = "#0b5d44", lwd = 2); segments(PP$analyzer_lon, PP$analyzer_lat, PP$reflector_lon, PP$reflector_lat, col = "#6c3483", lwd = 2)
points(M3$lon, M3$lat, pch = 21, bg = "white", cex = 0.8); for (ty in names(sty)) { d <- pts[type == ty]; points(d$lon, d$lat, pch = as.integer(sty[[ty]][1]), bg = sty[[ty]][2], cex = 1.2) }
d <- pts[lon > bx[1] & lon < bx[2] & lat > by[1] & lat < by[2]]; text(d$lon, d$lat, sub("^Suncor$", "refinery (Suncor)", d$name), pos = fifelse(d$name == "Phillips 66", 1, fifelse(d$name == "NuStar", 4, 3)), cex = 0.6, offset = 0.5)
legend("topright", c("Suncor light paths", "Phillips 66 light paths", "Method 325 benzene sampler", "Refinery fence (Suncor)"), lty = c(1, 1, NA, NA), lwd = c(2, 2, NA, NA), pch = c(NA, NA, 21, 22), pt.bg = c(NA, NA, "white", adjustcolor("#1b9e77", 0.15)), col = c("#0b5d44", "#6c3483", "black", "#1b9e77"), cex = 0.5, bg = "white")
par(mar = c(1, 1, 1.5, 1)); plot(NA, xlim = c(-1.15, 1.15), ylim = c(-1.15, 1.15), asp = 1, axes = FALSE, xlab = "", ylab = "", main = "C  Wind at CM8, 2025 (hourly, speed scaled to Birch St)", adj = 0, font.main = 2, cex.main = 0.9)
mx <- max(rose[, .(f = sum(freq)), by = sector]$f); rings <- pretty(c(0, mx), 3); rings <- rings[rings > 0 & rings <= mx*1.05]
for (r in rings) { th <- seq(0, 2*pi, length.out = 200); lines(r/mx*sin(th), r/mx*cos(th), col = "grey85"); text(r/mx*sin(pi*0.62), r/mx*cos(pi*0.62), sprintf("%.0f%%", 100*r), cex = 0.5, col = "grey40") }
cols <- c("#d6eaf8", "#85c1e9", "#2e86c1", "#1b4f72")
for (s in 0:15) { cum <- 0; for (k in seq_along(levels(spc))) { f <- rose[sector == s & speed == levels(spc)[k], freq]; if (!length(f)) f <- 0
  a0 <- (s*22.5 - 10)*pi/180; a1 <- (s*22.5 + 10)*pi/180; th <- seq(a0, a1, length.out = 10); r0 <- cum/mx; r1 <- (cum + f)/mx
  polygon(c(r0*sin(th), rev(r1*sin(th))), c(r0*cos(th), rev(r1*cos(th))), col = cols[k], border = "white", lwd = 0.3); cum <- cum + f } }
text(c(0, 1.1, 0, -1.1), c(1.1, 0, -1.1, 0), c("N", "E", "S", "W"), cex = 0.7)
legend("bottomright", paste(levels(spc), "m/s"), fill = cols, cex = 0.55, bty = "n", title = "from; speed")
dev.off()

# ---------------- Fig 2: estimates by method ----------------
E <- fread(file.path(RESULTS, "estimates.csv")); K <- load_keys()
g <- function(...) { k <- list(...); r <- E; for (n in names(k)) r <- r[r[[n]] == k[[n]]]; r[1] }
b25 <- g(part = "B_cm8wind", target = "Hite", regime = "transport", period = "2025"); qa <- g(part = "A_Q4_2025_birchwind", target = "Hite", geometry = "split", regime = "transport")
nat <- g(part = "C_native5min", target = "Hite", period = "2025")
cal <- fread(file.path(RESULTS, "osse", "osse_calibration_all.csv")); c15 <- cal[estimator == "ratio_transport_2025" & grepl("^S5 \\(15", family)]
c30 <- cal[estimator == "ratio_transport_2025" & family == "S5 30 deg"]; cz <- cal[estimator == "ratio_transport_2025" & family == "S7 zeros noise"]
bw <- fread(file.path(RESULTS, "birch_wind", "birch_wind_rerun.csv"))[wind == "birch" & receptors == "birch_only" & period == "pooled_Q4_2025_Q2_2026" & regime == "transport" & target == "Hite"]
mc <- fread(file.path(RESULTS, "mobile_check", "mobile_43ppb_check.csv")); rc <- fread(file.path(RESULTS, "osse", "osse_real_data_check.csv"))
th86 <- fread(file.path(RESULTS, "transport_plausibility", "transport_harmonised_estimates.csv")); f78 <- fread(file.path(RESULTS, "instrument_gap", "instrument_background_factorial.csv"))
pcq <- fread(file.path(RESULTS, "q4_2025_plume_conditioned_Hite.csv"))[, .(q = median(Q_tpy)), by = ev]$q
# (fig 2 AERMOD row: the harmonised hourly value of step 86; the 5-min-frame AERMOD screen of earlier versions is retired)
F2 <- rbindlist(list(
  data.table(group = "Fixed sites, zeros-retained", method = "2025, transport (primary)", est = b25$site_median, lo = b25$ci_lo, hi = b25$ci_hi),
  data.table(group = "Fixed sites, zeros-retained", method = "2025, all hours", est = K$invert_2024_2025$hite_2025_all, lo = NA, hi = NA),
  data.table(group = "Fixed sites, zeros-retained", method = "2025, binned NNLS", est = E[part == "B_cm8wind" & target == "NNLS" & regime == "transport" & period == 2025, hite][1], lo = NA, hi = NA),
  data.table(group = "Fixed sites, zeros-retained", method = "2025, native 5-min H2S", est = nat$site_median, lo = nat$ci_lo, hi = nat$ci_hi),
  data.table(group = "Fixed sites, zeros-retained", method = "2025, hourly, Gaussian (harmonised)", est = th86[transport == "base", Q], lo = th86[transport == "base", lo], hi = th86[transport == "base", hi]),
  data.table(group = "Fixed sites, zeros-retained", method = "2025, hourly, AERMOD (harmonised)", est = th86[transport == "AERMOD", Q], lo = th86[transport == "AERMOD", lo], hi = th86[transport == "AERMOD", hi]),
  data.table(group = "Fixed sites, zeros-retained", method = "Q4 2025, Birch wind (CCND sites)", est = qa$site_median, lo = qa$ci_lo, hi = qa$ci_hi),
  data.table(group = "Fixed sites, zeros-retained", method = "Q4 2025-Q2 2026, Birch only", est = bw$Q_tpy, lo = bw$ci_lo, hi = bw$ci_hi),
  data.table(group = "Simulation-calibrated", method = "2025 transport, 15 deg wind error", est = c15$Q_true_implied, lo = c15$p05, hi = c15$p95),
  data.table(group = "Simulation-calibrated", method = "2025 transport, real share of zeros", est = cz$Q_true_implied, lo = cz$p05, hi = cz$p95),
  data.table(group = "Simulation-calibrated", method = "2025 transport, 30 deg wind error", est = c30$Q_true_implied, lo = c30$p05, hi = c30$p95),
  data.table(group = "Simulation-calibrated", method = "T101 sites, rolling background (preferred)", est = f78[transport == "Gaussian" & row == "T101" & background == "q10_6h", calibrated], lo = f78[transport == "Gaussian" & row == "T101" & background == "q10_6h", cal_p05], hi = f78[transport == "Gaussian" & row == "T101" & background == "q10_6h", cal_p95]),
  data.table(group = "Simulation-calibrated", method = "T101 sites, crosswind background", est = f78[transport == "Gaussian" & row == "T101" & background == "crosswind", calibrated], lo = f78[transport == "Gaussian" & row == "T101" & background == "crosswind", cal_p05], hi = f78[transport == "Gaussian" & row == "T101" & background == "crosswind", cal_p95]),
  data.table(group = "Simulation-calibrated", method = "T101 sites, joint background model", est = f78[transport == "Gaussian" & row == "T101" & background == "gam", calibrated], lo = f78[transport == "Gaussian" & row == "T101" & background == "gam", cal_p05], hi = f78[transport == "Gaussian" & row == "T101" & background == "gam", cal_p95]),
  data.table(group = "Simulation-calibrated", method = "T101 sites, AERMOD, rolling background", est = f78[transport == "AERMOD" & row == "T101" & background == "q10_6h", calibrated], lo = f78[transport == "AERMOD" & row == "T101" & background == "q10_6h", cal_p05], hi = f78[transport == "AERMOD" & row == "T101" & background == "q10_6h", cal_p95]),
  data.table(group = "Mobile labs", method = "Mean excess on plume axis (0.2-2 km)", est = mean(mc$Q_implied_by_excess), lo = min(mc$Q_implied_by_excess), hi = max(mc$Q_implied_by_excess)),
  data.table(group = "Peak-selected (not bounds)", method = "Fixed sites, plume-conditioned (Q4 2025)", est = median(pcq), lo = quantile(pcq, 0.25, names = FALSE), hi = quantile(pcq, 0.75, names = FALSE)),
  data.table(group = "Peak-selected (not bounds)", method = "Fixed sites, peak 5-min (Q4 2025)", est = rc[estimator == "peak_based_q4", Q_real], lo = NA, hi = NA),
  data.table(group = "Peak-selected (not bounds)", method = "Mobile plume encounters, Toxics paper (4 plumes)", est = 1036, lo = 471, hi = 1964)))
F2[, range_note := fifelse(group == "Fixed sites, zeros-retained", "95% day-block bootstrap", fifelse(group == "Simulation-calibrated", "5-95% over replicates",
                   fifelse(group == "Mobile labs", "range over wind/model choices", fifelse(grepl("plume-conditioned", method), "per-event IQR", fifelse(grepl("Toxics", method), "paper's 95% CI", "")))))]
fwrite(F2[, .(group, method, est = round(est, 2), lo = round(lo, 2), hi = round(hi, 2), range_note)], file.path(FIG, "fig2_estimates.csv"))
png_open("fig2_estimates.png", 2600, 2000); par(mar = c(4, 17, 1, 1), mgp = c(2.2, 0.6, 0)); n <- nrow(F2); gi <- as.integer(factor(F2$group, unique(F2$group))); yy <- -(seq_len(n) + 0.8*(gi - 1))
gc_ <- c("Fixed sites, zeros-retained" = "#1b6ca8", "Simulation-calibrated" = "#8e44ad", "Mobile labs" = "#2e8b57", "Peak-selected (not bounds)" = "#c0392b")
plot(NA, xlim = c(1, 3000), ylim = range(yy) + c(-0.6, 1.1), log = "x", yaxt = "n", xlab = "Hite H2S emission (t/yr)", ylab = "", xaxt = "n")
axis(1, at = c(1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000), labels = c(1, 2, 5, 10, 20, 50, 100, 200, 500, "1,000", "2,000"), cex.axis = 0.75)
abline(v = c(1.93, 4.8), lty = c(2, 3), col = "grey30"); text(1.93, max(yy) + 0.55, "reported\n1.93", cex = 0.55, pos = 2); text(4.8, max(yy) + 0.55, "permitted\n4.8", cex = 0.55, pos = 4)
for (k in unique(gi)) text(3000, max(yy[gi == k]) + 0.55, unique(F2$group)[k], adj = c(1, 0.5), cex = 0.6, font = 3, col = gc_[unique(F2$group)[k]])
segments(F2$lo, yy, F2$hi, yy, col = gc_[F2$group], lwd = 2); points(F2$est, yy, pch = 21, bg = gc_[F2$group], cex = 1.1)
axis(2, at = yy, labels = F2$method, las = 1, cex.axis = 0.68, tick = FALSE)
dev.off()

# ---------------- Fig 3: plume coverage ----------------
dwn <- function(tt, U, V, sites) { wf <- wind_from(U, V); sp <- sqrt(U^2 + V^2); dw <- rep(FALSE, length(tt))
  for (s in sites) for (src in c("HiteMain", "HiteNorth")) { bd <- bearing(ALL_SITES[[s]], SOURCES[[src]][1:2]); if (bd["dist"] <= 3500) dw <- dw | (!is.na(wf) & abs(angdiff(wf, bd["bearing"])) <= 20) }
  dw & !is.na(sp) & sp >= TRANSPORT_MIN_WS }
inev <- function(tt, file) { EV <- fread(file, colClasses = list(character = c("t0", "t1")))[final == "Hite"]; m <- rep(FALSE, length(tt))
  for (r in seq_len(nrow(EV))) m[tt >= as.POSIXct(EV$t0[r], tz = TZ_MST) & tt <= as.POSIXct(EV$t1[r], tz = TZ_MST)] <- TRUE; m }
dw2 <- dwn(t2, W2$U, W2$V, setdiff(SITE_LIST, "CM9")); ie2 <- inev(t2, file.path(RESULTS, "events_2025.csv")); mo <- format(t2 - 1, "%Y-%m", tz = TZ_MST)
C3 <- data.table(month = mo, dw = dw2, ie = ie2)[, .(downwind_h = sum(dw)/12, in_plume_h = sum(dw & ie)/12), by = month][, frac := in_plume_h/downwind_h][, frame := "2025, CM8-scaled wind (step 43 events)"]
b5 <- birch_five_min(); tq <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); Wq <- regional_wind(P, tq, birch5 = b5)
dwq <- dwn(tq, Wq$U, Wq$V, c(setdiff(SITE_LIST, "CM6"), "BIRCH")); ieq <- inev(tq, file.path(RESULTS, "q4_2025_events.csv")); moq <- format(tq - 1, "%Y-%m", tz = TZ_MST)
C3 <- rbind(C3, data.table(month = moq, dw = dwq, ie = ieq)[, .(downwind_h = sum(dw)/12, in_plume_h = sum(dw & ie)/12), by = month][, frac := in_plume_h/downwind_h][, frame := "Q4 2025, Birch wind (step 20 events)"])
fwrite(C3[, .(frame, month, downwind_h = round(downwind_h, 1), in_plume_h = round(in_plume_h, 1), frac = round(frac, 4))], file.path(FIG, "fig3_coverage.csv"))
png_open("fig3_coverage.png", 2400, 1300); par(mar = c(3, 4.6, 1, 1), mgp = c(2.6, 0.6, 0), las = 1)
m12 <- sprintf("2025-%02d", 1:12); a <- C3[frame %like% "^2025"][match(m12, month)]; q <- C3[frame %like% "^Q4"]
bp <- barplot(100*a$frac, names.arg = month.abb, ylim = c(0, max(100*C3$frac, na.rm = TRUE)*1.25), col = "#7fb3d5", border = NA, ylab = "% of Hite-downwind time in a Hite plume", cex.names = 0.75, cex.axis = 0.75)
points(bp[10:12], 100*q$frac[match(m12[10:12], q$month)], pch = 23, bg = "#2e8b57", cex = 1.2)
text(bp, 100*a$frac, sprintf("%.0f h", a$downwind_h), pos = 3, cex = 0.5, col = "grey30")
abline(h = 100*sum(a$in_plume_h, na.rm = TRUE)/sum(a$downwind_h, na.rm = TRUE), lty = 2, col = "#1b6ca8")
legend("topleft", c("2025, CM8-scaled wind (bar; label = downwind hours)", "Q4 2025, Birch wind", "2025 overall"), fill = c("#7fb3d5", NA, NA), border = NA,
       pch = c(NA, 23, NA), pt.bg = c(NA, "#2e8b57", NA), lty = c(NA, NA, 2), col = c(NA, "black", "#1b6ca8"), cex = 0.6, bty = "n"); dev.off()

# ---------------- Fig 4: simulation recovery ----------------
o1 <- fread(file.path(RESULTS, "osse", "osse_summary.csv")); o2 <- fread(file.path(RESULTS, "osse", "osse_ext_summary.csv"))
fx <- rbind(o1[, .(scenario, estimator, median = median_ratio, p05, p95)], o2[, .(scenario, estimator, median = median_ratio, p05, p95)])
keep_s <- c("S0_perfect", "S1_noise", "S2_instrument", "S3_wind15", "S3_wind30", "S4_lognormal", "S4_onoff20", "S5_bg_lognormal", "S5_bg_onoff20", "S7_zeros_Q20", "S8_kernel_Q20", "S9_realistic_Q20")
keep_e <- c(ratio_transport_2025 = "Ratio, transport", nnls_transport_2025 = "Binned NNLS", plume_conditioned_q4 = "Plume-conditioned", peak_based_q4 = "Peak 5-min")
fx <- fx[scenario %in% keep_s & estimator %in% names(keep_e)][, `:=`(panel = "a  Fixed sites (Q = 20 t/yr)", label = keep_e[estimator])]
mf <- file.path(RESULTS, "mobile_osse", "mobile_osse_recovery.csv"); mb <- NULL
if (file.exists(mf)) { m <- melt(fread(mf), id.vars = c("scenario", "replicate", "Q_true"), measure.vars = c("peak_mean", "meanplume", "meanplume_offaxis"), variable.name = "estimator")
  mb <- m[, .(median = median(value/Q_true, na.rm = TRUE), p05 = quantile(value/Q_true, .05, na.rm = TRUE), p95 = quantile(value/Q_true, .95, na.rm = TRUE)), by = .(scenario, estimator)]
  mb[, `:=`(panel = "b  Mobile routes (Q = 25 t/yr)", label = c(peak_mean = "Toxics peak chain", meanplume = "Mean plume, q20 baseline", meanplume_offaxis = "Mean plume, off-axis corrected")[as.character(estimator)])] }
F4 <- rbind(fx, mb, fill = TRUE); fwrite(F4[, .(panel, scenario, estimator, label, median = round(median, 3), p05 = round(p05, 3), p95 = round(p95, 3))], file.path(FIG, "fig4_simulation.csv"))
png_open("fig4_simulation.png", 3300, 1500); layout(matrix(1:2, 1), widths = c(2.2, 1)); par(mar = c(8, 4.2, 1.5, 0.5), mgp = c(2.4, 0.6, 0))
pal <- c("Ratio, transport" = "#1b6ca8", "Binned NNLS" = "#2e8b57", "Plume-conditioned" = "#d35400", "Peak 5-min" = "#c0392b", "Toxics peak chain" = "#c0392b", "Mean plume, q20 baseline" = "#7fb3d5", "Mean plume, off-axis corrected" = "#1b6ca8")
for (pn in unique(F4$panel)) { d <- F4[panel == pn]; sc <- unique(d$scenario); lb <- unique(d$label); ns <- length(sc)
  plot(NA, xlim = c(0.5, ns + 0.5), ylim = c(0.05, 150), log = "y", xaxt = "n", xlab = "", ylab = "Estimated / true emission", main = pn, adj = 0, font.main = 1, cex.main = 0.9, yaxt = "n")
  axis(2, at = c(0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100), labels = c(0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100), las = 1, cex.axis = 0.7)
  abline(h = 1, lwd = 1.5); abline(h = c(0.5, 2), lty = 3, col = "grey60"); axis(1, at = seq_len(ns), labels = sub("_Q20$", "", sc), las = 2, cex.axis = 0.65)
  off <- seq(-0.27, 0.27, length.out = length(lb))
  for (j in seq_along(lb)) { e <- d[label == lb[j]][match(sc, scenario)]; x <- seq_len(ns) + off[j]
    segments(x, pmax(e$p05, 0.05), x, pmin(e$p95, 150), col = pal[lb[j]], lwd = 1.5); points(x, pmin(pmax(e$median, 0.05), 150), pch = 21, bg = pal[lb[j]], cex = 0.9) }
  legend(if (grepl("Mobile", pn)) "bottomright" else "topleft", lb, pt.bg = pal[lb], pch = 21, cex = 0.6, bg = "white") }
dev.off(); cat("figures written to", FIG, "\n")
