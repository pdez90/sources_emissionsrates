# Step 161: confirmation of the selected monitor sites and the main-text map (Figure 7) (owner, 21 Dec 2026: monitor-location map in the main text;
# confirm on simulated years not used for the selection, with alternative refinery geometries, backgrounds and realistic wind errors; give denominators).
# Inputs: results/paper_figs/fig1_hite_outlines.csv (step 56; plant outlines, so Figures 1 and 7 match) and results/monitor_grid/ from step 155: summary_grid.csv and rows_grid.csv.gz (225 sites x years 1-100, conditions c1-c3), summary_grid_c4.csv
#   (all sites, years 1-100, condition c4), rows_confirm.csv.gz (sites 136, 148, 135, years 1-500, c1-c3) and rows_confirm_c4.csv.gz (same, c4).
# Conditions: c1 modelled background, refinery a point (20 m); c2 modelled background, refinery the fence area (3 m); c3 real background (step 141's
#   shifted 2025 records), point; c4 real background, fence area (added after the grid run). Wind and dispersion errors in every simulated year
#   (step 141): direction error 15 deg x AR(1) series (hourly autocorrelation 0.8) plus a year-wide bias N(0, 5 deg); speed x lognormal (sd 0.3, same
#   AR(1)); plume spread sigma_y x lognormal(0, 0.2), sigma_z x lognormal(0, 0.3); night stability set to neutral in half of the years.
# FIXED BEFORE THE CONFIRMATION RESULTS WERE SEEN
#   Fresh years = 101-500 (not used to select the sites); reported separately from years 1-500. Detection limit as step 155 (threshold = 95th
#   percentile at Suncor 0 in the same years; 80% power; > 20 t/yr = not reached). Wrong ranking = scenario D years (Hite 5, Suncor 20) with fitted
#   Hite >= fitted Suncor, with counts. Statistics: jp (joint fit, refinery assumed a point), jf (joint fit, refinery assumed the fence area).
#   Map: detection limit of jf in c4 (real background, refinery the fence area, fit assuming the fence area: the matched geometry under the real
#   background) for every candidate; second panel jp in c3 (real background, point, fit assuming a point). Selected site = best jp mean over c1-c3.
# Output: results/monitor_grid/confirm_summary.csv, confirm_ranking_both_directions.csv, map_grid.png (all four conditions, point-assumed fit; diagnostic);
#   results/paper_figs/ms_fig7_monitor_grid.png and ms_fig7_panel_a.csv, _b.csv, _sites.csv. Base map: R/basemap.R (OpenStreetMap).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); source(file.path(REPO, "R", "p66.R")); source(file.path(REPO, "R", "basemap.R"))
library(data.table); G <- file.path(RESULTS, "monitor_grid"); FIG <- file.path(RESULTS, "paper_figs")
SUNR <- c(0, 5, 7.7, 10, 15, 20); dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
summ <- function(D, v, hv) D[, { y <- get(v); th <- quantile(y[h == 21 & s == 0], .95, na.rm = TRUE); pw <- sapply(SUNR, function(x) mean(y[h == 21 & s == x] > th, na.rm = TRUE)); d <- h == 5
  .(years = uniqueN(rep), threshold = th, power_7.7 = pw[SUNR == 7.7], power_20 = pw[SUNR == 20], detection_limit = dl_of(pw, SUNR), D_years = sum(d), D_wrong = sum(get(hv)[d] >= y[d], na.rm = TRUE)) }, by = .(id, cond)]
both <- function(Z) { Z0 <- Z[id == Z$id[1]][, id := 0L]
  rbind(summ(Z, "jp_sun", "jp_hite")[, statistic := "jp"], summ(Z, "jf_sun", "jf_hite")[, statistic := "jf"], summ(Z0, "jp0_sun", "jp0_hite")[, statistic := "jp"], summ(Z0, "jf0_sun", "jf0_hite")[, statistic := "jf"]) }
C <- rbindlist(lapply(c("rows_confirm.csv.gz", "rows_confirm_c4.csv.gz"), function(f) fread(file.path(G, f))))
CS <- rbind(both(C)[, years_used := "1-500"], both(C[rep > 100])[, years_used := "101-500 (fresh)"])[, wrong_share := D_wrong/D_years]
CS <- CS[order(years_used, statistic, cond, id)]; fwrite(CS, file.path(G, "confirm_summary.csv")); options(width = 220); print(CS)
# ranking in both directions (fresh years): years in which the fit names the refinery as the larger source, for Hite 21 with Suncor 0-20 and for Hite 5 / Suncor 20
rk <- function(D, a, b) D[, .(years = .N, refinery_named_larger = sum(get(a) >= get(b), na.rm = TRUE)), by = .(id, cond, h, s)]
RK <- rbind(rk(C[rep > 100], "jp_sun", "jp_hite")[, statistic := "jp"], rk(C[rep > 100], "jf_sun", "jf_hite")[, statistic := "jf"],
  rk(C[rep > 100 & id == C$id[1]][, id := 0L], "jp0_sun", "jp0_hite")[, statistic := "jp"], rk(C[rep > 100 & id == C$id[1]][, id := 0L], "jf0_sun", "jf0_hite")[, statistic := "jf"])
RK[, refinery_truly_larger := s > h]; fwrite(RK[order(statistic, cond, id, h, s)], file.path(G, "confirm_ranking_both_directions.csv"))
# ---- map ----
CAND <- fread(file.path(G, "candidates.csv")); S3 <- fread(file.path(G, "summary_grid.csv")); S4 <- fread(file.path(G, "summary_grid_c4.csv"))
best <- S3[statistic == "jp" & id > 0, .(score = mean(pmin(detection_limit, 40))), by = id][order(score)]$id[1]
PA <- merge(CAND[, .(id, lat, lon)], S4[statistic == "jf" & cond == "c4" & id > 0, .(id, detection_limit, wrong_rank_D)], by = "id"); PB <- merge(CAND[, .(id, lat, lon)], S3[statistic == "jp" & cond == "c3" & id > 0, .(id, detection_limit, wrong_rank_D)], by = "id")
ex_a <- S4[statistic == "jf" & cond == "c4" & id == 0]$detection_limit; ex_b <- S3[statistic == "jp" & cond == "c3" & id == 0]$detection_limit
fwrite(PA, file.path(FIG, "ms_fig7_panel_a.csv")); fwrite(PB, file.path(FIG, "ms_fig7_panel_b.csv"))
SI <- rbind(data.table(name = names(SITES)[names(SITES) %in% c("CM1", "CM2", "CM3", "CM4", "CM5", "CM7", "CM8", "CM10")], type = "existing monitor"), data.table(name = "selected", type = "selected site"))
SI[, `:=`(lat = c(sapply(name[-.N], function(s) SITES[[s]][1]), CAND[id == best]$lat), lon = c(sapply(name[-.N], function(s) SITES[[s]][2]), CAND[id == best]$lon))]; fwrite(SI, file.path(FIG, "ms_fig7_sites.csv"))
POLY <- c(list(Suncor = as.matrix(P66_REF("suncor_fence_polygon.csv")[, .(lon, lat)]), NuStar = as.matrix(P66_REF("nustar_tank_polygon.csv")[, .(lon, lat)])),
  lapply(split(fread(file.path(REPO, "data", "reference", "hite_process_areas_osm.csv"))[kind == "plant_boundary"][order(osm_way_id, vertex)], by = "osm_way_id"), function(d) as.matrix(d[, .(lon, lat)])))
brk <- c(0, 2.5, 5, 7.5, 10, 15, 20, Inf); lab <- c("< 2.5", "2.5-5", "5-7.5", "7.5-10", "10-15", "15-20", "> 20 (not reached)"); pal <- c("#08306b", "#2171b5", "#6baed6", "#c6dbef", "#fdd0a2", "#fd8d3c", "#d9d9d9")
palA <- c(adjustcolor(pal[1:6], 0.75), adjustcolor(pal[7], 0.25))   # semi-transparent so the base map shows; "not reached" fainter
HO <- fread(file.path(FIG, "fig1_hite_outlines.csv"))   # wastewater plant outlines drawn in Figure 1 (step 56: AERMOD area cells from the OSM ways)
XL <- c(-105.0, -104.895); YL <- c(39.775, 39.835)   # same limits as Figure 1A (step 56)
lat0 <- mean(PA$lat); draw <- function(P, title, ex) { k <- cut(pmin(P$detection_limit, 1e9), brk, right = FALSE, labels = FALSE)
  plot(NA, xlim = XL, ylim = YL, asp = 1/cos(39.81*pi/180), xlab = "Longitude", ylab = "Latitude", main = title, cex.main = 0.85, font.main = 2, adj = 0); basemap("fig1_study_area", zoom = 15)
  sz <- 125/111320/cos(lat0*pi/180); rect(P$lon - sz, P$lat - 125/110540, P$lon + sz, P$lat + 125/110540, col = palA[k], border = adjustcolor("grey40", 0.25), lwd = 0.3)
  polygon(POLY$Suncor[, 1], POLY$Suncor[, 2], border = "#1b9e77", lwd = 1.6); polygon(POLY$NuStar[, 1], POLY$NuStar[, 2], border = "grey25", lty = 3, lwd = 1)
  for (g in unique(HO$group)) for (q in unique(HO[group == g, paste(part, ring)])) { d <- HO[group == g & paste(part, ring) == q]; polygon(d$lon, d$lat, col = adjustcolor("#d95f02", 0.25), border = "#d95f02", lwd = 1.4) }
  e <- SI[type == "existing monitor"]; points(e$lon, e$lat, pch = 24, bg = "white", cex = 1.1); text(e$lon, e$lat, e$name, pos = 3, cex = 0.6, offset = 0.45)
  b <- SI[type == "selected site"]; points(b$lon, b$lat, pch = 23, bg = "yellow", cex = 1.6, lwd = 1.5)
  text(SOURCES$Suncor[2] + 0.009, SOURCES$Suncor[1] - 0.006, "refinery", cex = 0.7, font = 2, col = "#1b9e77"); text(SOURCES$HiteMain[2] - 0.0045, SOURCES$HiteMain[1], "wastewater\nplant", cex = 0.65, font = 2, col = "#d95f02", adj = 1)
  dx <- 1/(111.32*cos(39.81*pi/180)); u <- par("usr"); segments(u[2] - 0.004 - dx, u[3] + 0.003, u[2] - 0.004, u[3] + 0.003, lwd = 2); text(u[2] - 0.004 - dx/2, u[3] + 0.0047, "1 km", cex = 0.6)
  arrows(u[1] + 0.004, u[4] - 0.008, u[1] + 0.004, u[4] - 0.002, length = 0.05, lwd = 1.5); text(u[1] + 0.004, u[4] - 0.0095, "N", cex = 0.65)
  mtext(sprintf("existing network alone: %s", if (is.finite(ex)) sprintf("%.1f t/yr", ex) else "> 20 t/yr (not reached)"), side = 3, line = 0.1, cex = 0.6) }
png(file.path(FIG, "ms_fig7_monitor_grid.png"), width = 3300, height = 1750, res = 300); layout(matrix(c(1, 2, 3, 3), 2, byrow = TRUE), heights = c(1, 0.13)); par(mar = c(3.2, 3.2, 2.6, 0.6), mgp = c(1.9, 0.5, 0))
draw(PA, "A  Refinery as its fence area, real background, area fit", ex_a); draw(PB, "B  Refinery as a point, real background, point fit", ex_b)
par(mar = c(0, 0, 0, 0)); plot.new(); legend("center", c(lab, "existing monitor", "selected site"), fill = c(palA, NA, NA), border = c(rep("white", 7), NA, NA), pch = c(rep(NA, 7), 24, 23), pt.bg = c(rep(NA, 7), "white", "yellow"),
  horiz = TRUE, bty = "n", cex = 0.72, title = "Refinery detection limit with one added monitor at that location (t/yr; 80% power, 5% false positives; wastewater plant 21 t/yr)", title.cex = 0.75)
dev.off()
# diagnostic map of every condition (point-assumed fit), formerly drawn by step 155
SG <- rbind(S3, S4); png(file.path(G, "map_grid.png"), width = 3300, height = 1000, res = 300); par(mfrow = c(1, 4), mar = c(3, 3, 2.2, 0.6), mgp = c(1.8, 0.5, 0))
for (cc in c("c1", "c2", "c3", "c4")) { z <- merge(CAND[, .(id, lat, lon)], SG[statistic == "jp" & cond == cc & id > 0, .(id, detection_limit)], by = "id"); k <- cut(pmin(z$detection_limit, 1e9), brk, right = FALSE, labels = FALSE)
  plot(z$lon, z$lat, type = "n", asp = 1/cos(lat0*pi/180), xlab = "Longitude", ylab = "Latitude", cex.axis = 0.7, main = sprintf("%s, point-assumed fit (existing network %s)", cc,
    { e <- SG[statistic == "jp" & cond == cc & id == 0]$detection_limit; if (is.finite(e)) sprintf("%.1f t/yr", e) else "> 20 t/yr" }), cex.main = 0.7, font.main = 1); basemap("monitor_grid", zoom = 16, cex = 0.35)
  sz <- 125/111320/cos(lat0*pi/180); rect(z$lon - sz, z$lat - 125/110540, z$lon + sz, z$lat + 125/110540, col = palA[k], border = NA)
  for (P in POLY) polygon(P[, 1], P[, 2], border = "grey20"); e <- SI[type == "existing monitor"]; points(e$lon, e$lat, pch = 24, bg = "white", cex = 0.8) }
dev.off()
do.call(record, c(list("monitor_grid_confirm"), list(selected = best, map_existing_jf_c4 = ex_a, map_existing_jp_c3 = ex_b, sites_jf_c4_below10 = sum(PA$detection_limit < 10), sites = nrow(PA))))
for (st in c("jp", "jf")) for (cc in c("c1", "c2", "c3", "c4")) { z <- CS[years_used == "101-500 (fresh)" & id == best & statistic == st & cond == cc]; if (!nrow(z)) next
  do.call(record, c(list("monitor_grid_confirm"), setNames(list(z$detection_limit, z$D_wrong, z$D_years), paste0(c("fresh_dl_", "fresh_wrong_", "fresh_Dyears_"), st, "_", cc)))) }
