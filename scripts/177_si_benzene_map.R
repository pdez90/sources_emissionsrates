# Step 177: SI map of the benzene measurements (owner's review, 24 Dec 2026), results/si/figS_benzene_map.png.
#  A  Study area (Figure 1A extent, OpenStreetMap base map): the CCND sites that reported benzene in 2025 (CM1, CM2, CM6, CM7, CM8 from April,
#     CM10; step 173), the other CCND sites, Birch St, the wastewater plant outlines (orange) and the refinery fence (green); the box is panel B.
#  B  Refinery fenceline (Figure 1B extent): the 16 Suncor Method 325 two-week passive samplers, the four southern samplers of step 149's
#     hotspot group marked (FL6, FL7, FL8, FL10; group column of suncor_method325_sampler_means.csv), the Suncor open-path FTIR paths (A1-E2;
#     A2 is drawn along A1, as in the reference file), the Phillips 66 open-path UV-DOAS paths (1-6), and CM2.
# Reads data/reference only (no private data). Writes the plotted points as results/si/figS_benzene_map_points.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); source(file.path(REPO, "R", "basemap.R"))
OUT <- file.path(RESULTS, "si"); dir.create(OUT, showWarnings = FALSE); FIG <- file.path(RESULTS, "paper_figs")
refcsv <- function(f) fread(cmd = sprintf("grep -v '^#' '%s'", file.path(REPO, "data", "reference", f)))
XL <- c(-105.0, -104.895); YL <- c(39.775, 39.835); bx <- c(-104.9565, -104.9365); by <- c(39.7945, 39.8108); ASP <- 1/cos(39.81*pi/180)
PLANT <- "#d95f02"; REF <- "#1b9e77"; BZ <- "#7570b3"; FTIR <- "#0b5d44"; DOAS <- "#6c3483"
HO <- fread(file.path(FIG, "fig1_hite_outlines.csv")); SF <- refcsv("suncor_fence_polygon.csv"); M3 <- refcsv("suncor_method325_sampler_means.csv")
SP <- refcsv("suncor_fenceline_paths.csv"); PP <- refcsv("p66_fenceline_paths.csv")
BZS <- c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10")
K <- load_keys()$ccnd_benzene_steps; if (!is.null(K$sites_with_benzene)) stopifnot(setequal(strsplit(K$sites_with_benzene, ", ?")[[1]], BZS))
S <- data.table(name = names(SITES), lat = sapply(SITES, `[`, 1), lon = sapply(SITES, `[`, 2))[, benzene_2025 := name %in% BZS]
stopifnot(nrow(M3) == 16, sum(M3$group == "hotspot") == 4)
fwrite(rbind(S[, .(layer = fifelse(benzene_2025, "CCND site with benzene in 2025", "CCND site, no benzene"), name, lat, lon)],
             M3[, .(layer = fifelse(group == "hotspot", "Method 325 sampler, southern hotspot group", "Method 325 sampler"), name = sampler, lat, lon)]), file.path(OUT, "figS_benzene_map_points.csv"))
outlines <- function() { for (g in unique(HO$group)) for (q in unique(HO[group == g, paste(part, ring)])) { d <- HO[group == g & paste(part, ring) == q]; polygon(d$lon, d$lat, col = adjustcolor(PLANT, 0.25), border = PLANT, lwd = 1.2) }
  polygon(SF$lon, SF$lat, col = adjustcolor(REF, 0.15), border = REF, lwd = 1.3) }
north_scale <- function(xl, yl, km = 1) { dx <- km/(111.32*cos(39.81*pi/180)); e <- diff(xl)/30; f <- diff(yl)/30
  arrows(xl[1] + e, yl[2] - 3*f, xl[1] + e, yl[2] - f, length = 0.05, lwd = 1.3); text(xl[1] + e, yl[2] - 3.6*f, "N", cex = 0.6)
  segments(xl[2] - e - dx, yl[1] + f, xl[2] - e, yl[1] + f, lwd = 2); text(xl[2] - e - dx/2, yl[1] + 1.6*f, sprintf("%s m", format(km*1000, big.mark = ",")), cex = 0.55) }
png(file.path(OUT, "figS_benzene_map.png"), width = 3300, height = 1500, res = 300, family = "sans"); layout(matrix(1:2, 1), widths = c(1.35, 1)); par(mar = c(2.2, 2.6, 1.8, 0.6), mgp = c(1.6, 0.5, 0))
plot(NA, xlim = XL, ylim = YL, asp = ASP, xlab = "", ylab = "", cex.axis = 0.7); basemap("fig1_study_area", zoom = 15, cex = 0.4); outlines()
points(S$lon, S$lat, pch = ifelse(S$benzene_2025, 21, 24), bg = ifelse(S$benzene_2025, BZ, "white"), cex = ifelse(S$benzene_2025, 1.5, 0.9))
text(S$lon, S$lat, S$name, pos = 3, cex = 0.6, offset = 0.55, font = ifelse(S$benzene_2025, 2, 1)); points(BIRCH[2], BIRCH[1], pch = 23, bg = "white", cex = 0.9)
text(SOURCES$HiteMain[2] - 0.0045, SOURCES$HiteMain[1], "wastewater\nplant", cex = 0.6, font = 2, col = PLANT, adj = 1); text(SOURCES$Suncor[2] + 0.009, SOURCES$Suncor[1] - 0.007, "refinery", cex = 0.65, font = 2, col = REF)
rect(bx[1], by[1], bx[2], by[2], lty = 3, border = "grey20"); text(bx[2], by[1], "panel B", cex = 0.55, adj = c(1, 1.3), col = "grey20"); north_scale(XL, YL)
legend("bottomleft", c("CCND site with benzene, 2025", "CCND site, no benzene", "Birch St monitor", "wastewater plant", "refinery fence (Suncor)"), pch = c(21, 24, 23, 22, 22),
  pt.bg = c(BZ, "white", "white", adjustcolor(PLANT, 0.25), adjustcolor(REF, 0.15)), col = c("black", "black", "black", PLANT, REF), pt.cex = c(1.3, 0.9, 0.9, 1.4, 1.4), cex = 0.6, bg = "white")
mtext("A  CCND benzene sites (2025)", adj = 0, font = 2, cex = 0.8, line = 0.4)
plot(NA, xlim = bx, ylim = by, asp = ASP, axes = FALSE, xlab = "", ylab = "", cex.axis = 0.7); basemap("fig1_fenceline", zoom = 16, cex = 0.4); box(); outlines()
segments(SP$lon1, SP$lat1, SP$lon2, SP$lat2, col = FTIR, lwd = 2.5); segments(PP$analyzer_lon, PP$analyzer_lat, PP$reflector_lon, PP$reflector_lat, col = DOAS, lwd = 2.5)
hs <- M3$group == "hotspot"; points(M3$lon, M3$lat, pch = 21, bg = ifelse(hs, "#e7298a", "white"), cex = ifelse(hs, 1.4, 1.0), lwd = ifelse(hs, 1.5, 1))
text(M3$lon, M3$lat, M3$sampler, pos = 3, cex = 0.45, offset = 0.4, font = ifelse(hs, 2, 1))
c2 <- S[name == "CM2"]; points(c2$lon, c2$lat, pch = 21, bg = BZ, cex = 1.5); text(c2$lon, c2$lat, "CM2", pos = 2, cex = 0.6, font = 2, offset = 0.5)
north_scale(bx, by, 0.25)
legend("topright", c("Method 325 passive sampler (2 weeks)", "southern hotspot group (FL6, 7, 8, 10)", "Suncor open-path FTIR", "Phillips 66 open-path UV-DOAS", "CCND site with benzene, 2025"),
  pch = c(21, 21, NA, NA, 21), pt.bg = c("white", "#e7298a", NA, NA, BZ), lty = c(NA, NA, 1, 1, NA), lwd = c(NA, NA, 2.5, 2.5, NA), col = c("black", "black", FTIR, DOAS, "black"), cex = 0.55, bg = "white")
mtext("B  Refinery fenceline benzene monitors", adj = 0, font = 2, cex = 0.8, line = 0.4); dev.off(); cat("wrote figS_benzene_map.png\n")
