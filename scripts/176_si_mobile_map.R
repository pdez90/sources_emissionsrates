# Step 176: SI map of the mobile measurements (owner's review, 24 Dec 2026), results/si/figS_mobile_map.png.
# Panels (same extent as Figure 1A, north up, OpenStreetMap base map, wastewater plant outlines in orange and the refinery fence in green,
# CCND sites and Birch St):
#  A  CDPHE mobile laboratories, 2023-2025 (EMIS_RAW_MOBILE, 1 Hz): seconds with H2S or benzene, counted in 150 m cells.
#  B  CDPHE mobile laboratories, CH4 (mobile_methane.csv beside EMIS_RAW_MOBILE, 5 s): seconds with CH4 in 150 m cells (5 s each).
#  C  DMML car survey, October 2025 (CAR_1HZ_FILE): all seconds with CH4 in 150 m cells (grey) and the four downwind transects of
#     step 71's primary variant (blue; passes formed exactly as R/methane_flux.R does).
#  D  CDPHE evening surveys (NIGHT_XLSX: 8 Dec 2025, 9 Mar 2026, 8 Jun 2026, 24 Aug 2026): routes coloured by night (earlier nights
#     drawn with larger dots, since the routes overlap).
# Only cell counts are written (results/si/figS_mobile_map_cells.csv); no per-second positions leave the private inputs.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); source(file.path(REPO, "R", "basemap.R"))
for (f in c("methane_common", "methane_flux")) source(file.path(REPO, "R", paste0(f, ".R")))
OUT <- file.path(RESULTS, "si"); dir.create(OUT, showWarnings = FALSE); FIG <- file.path(RESULTS, "paper_figs")
XL <- c(-105.0, -104.895); YL <- c(39.775, 39.835); ASP <- 1/cos(39.81*pi/180); PLANT <- "#d95f02"; REF <- "#1b9e77"
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
refcsv <- function(f) fread(cmd = sprintf("grep -v '^#' '%s'", file.path(REPO, "data", "reference", f)))
HO <- fread(file.path(FIG, "fig1_hite_outlines.csv")); SF <- refcsv("suncor_fence_polygon.csv")
DX <- 0.150/(111.32*cos(39.81*pi/180)); DY <- 0.150/110.57
cells <- function(lat, lon, w = 1) { d <- data.table(i = floor((lon - XL[1])/DX), j = floor((lat - YL[1])/DY), w = w)[is.finite(i) & is.finite(j)]
  d <- d[i >= -2 & i <= diff(XL)/DX + 2 & j >= -2 & j <= diff(YL)/DY + 2]; d[, .(seconds = sum(w)), by = .(i, j)][, `:=`(lon0 = XL[1] + i*DX, lat0 = YL[1] + j*DY)][] }
# A, B: CDPHE vans
e <- new.env(); load(RAW_MOBILE, e); M <- as.data.table(get(ls(e)[1], e)); rm(e)
CA <- cells(M[is.finite(Hydrogen_Sulfide_ppb) | is.finite(Benzene_ppb)]$Latitude, M[is.finite(Hydrogen_Sulfide_ppb) | is.finite(Benzene_ppb)]$Longitude)
MM <- fread(file.path(dirname(RAW_MOBILE), "mobile_methane.csv"), select = c("ch4_ppm", "Latitude", "Longitude"))[is.finite(ch4_ppm)]
CB <- cells(MM$Latitude, MM$Longitude, 5); rm(M, MM); gc()
# C: DMML
m <- car_load(c("drive", "time_utc", "lat", "lon", "ch4_licor", "c2h6", "d_ch4", "d_c2h6")); CC <- cells(m[is.finite(ch4_licor)]$lat, m[is.finite(ch4_licor)]$lon)
G <- hite_geometry("split"); rng <- as.POSIXct(range(m$sec), origin = "1970-01-01", tz = TZ_MST); W <- valley_wind(rng[1], rng[2])
TRP <- car_flux(m, G, W, 0.8, c("BIRCH", "CM8R"))[status == "downwind transect"]$pass
p <- copy(m)[is.finite(ch4_licor)][, dist_km := dist_to_geom(G, lat, lon)][dist_km <= MF$PASS_KM][order(drive, sec)]
p[, pass := paste0(drive, "_p", cumsum(c(TRUE, diff(sec) > 120))), by = drive]; PT <- p[pass %in% TRP]; stopifnot(uniqueN(PT$pass) == length(TRP))
# D: evening surveys
SH <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE)
NV <- rbindlist(lapply(SH, function(s) { x <- suppressWarnings(as.data.table(readxl::read_excel(NIGHT_XLSX, sheet = s, guess_max = 1e5))); data.table(night = gsub("\\.", "-", s), lat = as.numeric(x[[17]]), lon = as.numeric(x[[18]])) }))
NV <- NV[is.finite(lat) & is.finite(lon) & lat > 39 & lon < -104]
CD <- NV[, cells(lat, lon), by = night]
fwrite(rbind(CA[, panel := "A CDPHE vans, H2S or benzene (s)"], CB[, panel := "B CDPHE vans, CH4 (s)"], CC[, panel := "C DMML car, CH4 (s)"], CD[, panel := paste("D evening survey", night)][, night := NULL])[, .(panel, i, j, lon0 = round(lon0, 5), lat0 = round(lat0, 5), seconds)],
  file.path(OUT, "figS_mobile_map_cells.csv"))
NC <- setNames(c("#e7298a", "#7570b3", "#66a61e", "#a6761d")[seq_along(SH)], gsub("\\.", "-", SH))
frame <- function(lab, sub) { plot(NA, xlim = XL, ylim = YL, asp = ASP, xlab = "", ylab = "", cex.axis = 0.7); basemap("fig1_study_area", zoom = 15, cex = 0.4)
  mtext(paste0(lab, "  ", sub), adj = 0, font = 2, cex = 0.75, line = 0.4) }
overlay <- function() {
  for (g in unique(HO$group)) for (q in unique(HO[group == g, paste(part, ring)])) { d <- HO[group == g & paste(part, ring) == q]; polygon(d$lon, d$lat, border = PLANT, lwd = 1.4) }
  polygon(SF$lon, SF$lat, border = REF, lwd = 1.4); s <- names(SITES)
  points(sapply(SITES, `[`, 2), sapply(SITES, `[`, 1), pch = 24, bg = "white", cex = 0.8); text(sapply(SITES, `[`, 2), sapply(SITES, `[`, 1), s, pos = 3, cex = 0.5, offset = 0.35)
  points(BIRCH[2], BIRCH[1], pch = 23, bg = "white", cex = 0.8)
  text(SOURCES$HiteMain[2] - 0.0045, SOURCES$HiteMain[1], "wastewater\nplant", cex = 0.55, font = 2, col = PLANT, adj = 1); text(SOURCES$Suncor[2] + 0.008, SOURCES$Suncor[1] - 0.006, "refinery", cex = 0.6, font = 2, col = REF)
  u <- par("usr"); arrows(u[1] + 0.004, u[4] - 0.009, u[1] + 0.004, u[4] - 0.003, length = 0.04, lwd = 1.2); text(u[1] + 0.004, u[4] - 0.0105, "N", cex = 0.55)
  dx <- 1/(111.32*cos(39.81*pi/180)); segments(u[2] - 0.004 - dx, u[3] + 0.003, u[2] - 0.004, u[3] + 0.003, lwd = 2); text(u[2] - 0.004 - dx/2, u[3] + 0.0047, "1 km", cex = 0.5) }
brk <- c(1, 10, 100, 1000, 1e4, Inf); BL <- c("1-10", "10-100", "100-1,000", "1,000-10,000", "> 10,000"); pal <- function(col) adjustcolor(colorRampPalette(c("grey85", col))(5), 0.8)
draw_cells <- function(C, col) { k <- cut(C$seconds, brk, right = FALSE, labels = FALSE); rect(C$lon0, C$lat0, C$lon0 + DX, C$lat0 + DY, col = pal(col)[k], border = NA) }
png(file.path(OUT, "figS_mobile_map.png"), width = 3300, height = 2600, res = 300, family = "sans"); par(mfrow = c(2, 2), mar = c(2.2, 2.6, 1.6, 0.6), mgp = c(1.6, 0.5, 0))
frame("A", "CDPHE mobile labs, H2S and benzene, 2023-2025 (measured)"); draw_cells(CA, "#2166ac"); overlay()
legend("topright", c("CCND monitor", "Birch St monitor"), pch = c(24, 23), pt.bg = "white", cex = 0.6, bg = "white")
legend("bottomleft", BL, fill = pal("#2166ac"), border = NA, title = "seconds per 150 m cell", cex = 0.55, bg = "white")
frame("B", "CDPHE mobile labs, CH4 (measured)"); draw_cells(CB, "#2166ac"); overlay()
legend("bottomleft", BL, fill = pal("#2166ac"), border = NA, title = "seconds per 150 m cell", cex = 0.55, bg = "white")
frame("C", "DMML car survey, CH4, October 2025 (measured)"); draw_cells(CC, "grey40"); for (q in unique(PT$pass)) { z <- PT[pass == q]; lines(z$lon, z$lat, col = "#2166ac", lwd = 2) }; overlay()
legend("bottomleft", c("all drives (seconds per 150 m cell)", "downwind transects used for the emission rate"), fill = c("grey55", NA), border = NA, col = c(NA, "#2166ac"), lwd = c(NA, 2), cex = 0.55, bg = "white")
frame("D", "CDPHE evening surveys (measured)"); CX <- setNames(seq(0.55, 0.15, length.out = length(NC)), names(NC))   # routes overlap: earlier nights drawn larger so every night stays visible
  for (n in names(NC)) { z <- NV[night == n]; points(z$lon, z$lat, pch = 16, cex = CX[n], col = NC[n]) }; overlay()
legend("bottomleft", names(NC), col = NC, pch = 16, cex = 0.6, bg = "white", title = "night")
dev.off(); cat("wrote figS_mobile_map.png;", nrow(CA), nrow(CB), nrow(CC), "cells;", uniqueN(PT$pass), "transects;", nrow(NV), "evening points\n")
