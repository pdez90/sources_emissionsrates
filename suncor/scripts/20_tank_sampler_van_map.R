# Map of EPA-flagged Suncor tanks, OSM tanks, Method 325 sampler mean benzene and CDPHE mobile-lab benzene enhancement
# (owner's review, 18 Dec 2026, "a figure overlaying EPA inspection findings, tank locations, passive sampler concentrations
# and mobile benzene enhancements").
# Sources:
#   EPA/CDPHE Notice of Violation, 2 July 2024 (raw/epa/nov.txt; findings of the 2023 inspection): para 127, open boxes in the
#     sewer line at T2010, T34, T55, T67, T77, T78, T70, T75, T775, T777, T778, T80; para 258 and the OGI table, emissions
#     from the rim seals or vacuum breakers of external floating-roof tanks T38, T58, T67, T70, T78, T777, T778.
#   Tank placement: no coordinates are published for individual tanks. Suncor's 2021 Stormwater Management Plan (EPA copy,
#     2021 inspection appendix C; positions only, no emission findings) puts T-774 to T-778 north of Plant 1 by Sand Creek (near FL1/FL16) and T-71 and T-75 on Plant 1's
#     south-east boundary (near FL7/FL10); the NOV names T70 and T75, not T71. The labelled positions below are therefore
#     APPROXIMATE (group level, placed from those descriptions), and drawn as dashed circles of 150 m.
#   OSM storage tanks (raw/osm/suncor_tanks.json, centres) and the south tank-cluster hulls (results/south_tank_clusters_osm.csv).
#   Sampler means: 07's WebFIRE parse (primary record 2022 Q3 - 2025 Q4, results/method325_benzene_samples.csv).
#   Van: CDPHE mobile labs, extended 288-day record (MOBILE_RDATA, default ~/Downloads/Suncor/mobile_ext/mobile_ext.RData; not
#     included), 1-Hz PTR-ToF-MS benzene; enhancement = value minus the asset-day median; per 50-m cell, the median over days of
#     the day-median enhancement; cells with >= 5 days shown.
# Outputs: results/tank_sampler_van_map.png, results/tank_sampler_van_table.csv, results/tank_sampler_van_cells.csv
suppressMessages({ library(data.table); library(ggplot2); library(jsonlite) })
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results")
MOB <- Sys.getenv("MOBILE_RDATA", "~/Downloads/Suncor/mobile_ext/mobile_ext.RData")
mx <- function(lat, lon) cbind((lon + 104.95)*111320*cos(39.8*pi/180), (lat - 39.80)*110540)
SAM <- fread(file.path(OUT, "method325_benzene_samples.csv"))[SamplerType == "Regular Monitor" & is.finite(benz) & skipped != "yes",
  .(n = .N, mean_ugm3 = mean(benz), lat = lat[1], lon = lon[1]), by = SamplerName]
TK <- rbindlist(lapply(fromJSON(file.path(BASE, "raw", "osm", "suncor_tanks.json"), simplifyVector = FALSE)$elements, function(e) data.table(lat = e$center$lat, lon = e$center$lon)))
CL <- fread(file.path(OUT, "south_tank_clusters_osm.csv"))
xy_of <- function(s) unlist(SAM[SamplerName == s, .(lat, lon)])
FLAG <- rbind(
  data.table(group = "T70, T75 (NOV: open sewer box; T70 rim-seal emissions)", where = "Plant 1 south-east boundary (stormwater plan; approx.)",
             lat = mean(c(xy_of("FL7")[1], xy_of("FL10")[1])) + 0.0006, lon = mean(c(xy_of("FL7")[2], xy_of("FL10")[2]))),
  data.table(group = "Plant 2 South Tank Farm (named in the 2021 SWMP; no NOV finding)", where = "OSM cluster in_east (centroid; approx.)",
             lat = CL[cluster == "in_east", mean(lat)], lon = CL[cluster == "in_east", mean(lon)]),
  data.table(group = "T777, T778 (NOV: rim-seal / vacuum-breaker emissions; open sewer box)", where = "north of Plant 1 by Sand Creek (stormwater plan; approx.)",
             lat = mean(c(xy_of("FL1")[1], xy_of("FL16")[1])) - 0.0006, lon = mean(c(xy_of("FL1")[2], xy_of("FL16")[2]))))
FLAG[, label := c("T70/T75 (NOV)", "Plant 2 South Tank Farm\n(SWMP; no NOV finding)", "T777/T778 (NOV)")]
TAB <- rbindlist(lapply(seq_len(nrow(FLAG)), function(i) { d <- sqrt(rowSums((mx(SAM$lat, SAM$lon) - matrix(mx(FLAG$lat[i], FLAG$lon[i]), nrow(SAM), 2, byrow = TRUE))^2))
  o <- order(d)[1:2]; data.table(flagged = FLAG$group[i], placement = FLAG$where[i], nearest_samplers = paste(SAM$SamplerName[o], collapse = ", "),
    distance_m = paste(round(d[o]), collapse = ", "), sampler_mean_benzene_ugm3 = paste(sprintf("%.2f", SAM$mean_ugm3[o]), collapse = ", ")) }))
TAB <- rbind(TAB, data.table(flagged = "all 16 samplers (reference)", placement = "", nearest_samplers = "", distance_m = "",
  sampler_mean_benzene_ugm3 = sprintf("median %.2f, range %.2f-%.2f", median(SAM$mean_ugm3), min(SAM$mean_ugm3), max(SAM$mean_ugm3))))
fwrite(TAB, file.path(OUT, "tank_sampler_van_table.csv")); print(TAB)
# van cells
e <- new.env(); load(path.expand(MOB), e); M <- as.data.table(get(ls(e)[1], e)); rm(e)
M <- M[is.finite(Benzene_ppb) & Latitude > 39.790 & Latitude < 39.815 & Longitude > -104.962 & Longitude < -104.932]
M[, enh := Benzene_ppb - median(Benzene_ppb), by = AssetSiteDay]
p <- mx(M$Latitude, M$Longitude); M[, `:=`(cx = floor(p[, 1]/50), cy = floor(p[, 2]/50))]
DM <- M[, .(e = median(enh)), by = .(cx, cy, day)]
CE <- DM[, .(days = .N, median_enh_ppb = median(e)), by = .(cx, cy)][days >= 5]
CE[, `:=`(lon = -104.95 + (cx + 0.5)*50/(111320*cos(39.8*pi/180)), lat = 39.80 + (cy + 0.5)*50/110540)]
fwrite(CE[, .(lat = round(lat, 6), lon = round(lon, 6), days, median_enh_ppb = signif(median_enh_ppb, 3))], file.path(OUT, "tank_sampler_van_cells.csv"))
cat(sprintf("van: %d seconds, %d days in the box; %d cells with >= 5 days\n", nrow(M), uniqueN(M$day), nrow(CE)))
FEN <- matrix(c(-104.95042,39.80994, -104.95113,39.80888, -104.94979,39.80729, -104.94979,39.80538, -104.95206,39.80538, -104.95218,39.80486,
  -104.95283,39.80421, -104.95356,39.80367, -104.95421,39.80256, -104.95501,39.80206, -104.95549,39.80193, -104.95551,39.80128, -104.95457,39.80104,
  -104.95471,39.80046, -104.95416,39.79983, -104.95366,39.79873, -104.95331,39.79835, -104.95258,39.79830, -104.95178,39.79825, -104.95120,39.79780,
  -104.95229,39.79717, -104.95065,39.79624, -104.94887,39.79568, -104.94687,39.79830, -104.94552,39.80006, -104.94198,39.79993, -104.94189,39.79836,
  -104.94023,39.79834, -104.93877,39.80033, -104.94041,39.80185, -104.94041,39.80491, -104.94096,39.80528), ncol = 2, byrow = TRUE)
FEN <- data.table(lon = c(FEN[, 1], FEN[1, 1]), lat = c(FEN[, 2], FEN[1, 2]))
circ <- rbindlist(lapply(seq_len(nrow(FLAG)), function(i) { a <- seq(0, 2*pi, length.out = 60)
  data.table(label = FLAG$label[i], lon = FLAG$lon[i] + 150*cos(a)/(111320*cos(39.8*pi/180)), lat = FLAG$lat[i] + 150*sin(a)/110540) }))
lim <- quantile(CE$median_enh_ppb, c(.02, .98))
g <- ggplot() + geom_tile(data = CE, aes(lon, lat, fill = pmin(pmax(median_enh_ppb, lim[1]), lim[2])), width = 50/(111320*cos(39.8*pi/180)), height = 50/110540, alpha = 0.85) +
  scale_fill_gradient2(low = "#2166ac", mid = "grey92", high = "#b2182b", midpoint = 0, name = "van benzene\nenhancement (ppb)\n50-m cell median") +
  geom_path(data = FEN, aes(lon, lat), colour = "grey30", linewidth = 0.4) +
  geom_polygon(data = CL, aes(lon, lat, group = cluster), fill = NA, colour = "grey45", linetype = "dotted") +
  geom_point(data = TK, aes(lon, lat), shape = 1, size = 0.9, colour = "grey40") +
  geom_path(data = circ, aes(lon, lat, group = label), colour = "black", linetype = "dashed", linewidth = 0.5) +
  geom_text(data = FLAG, aes(lon, lat, label = label), size = 3, vjust = -3.2, fontface = "bold") +
  geom_point(data = SAM, aes(lon, lat, colour = mean_ugm3), size = 4.2) + geom_text(data = SAM, aes(lon, lat, label = SamplerName), size = 2.4, vjust = 2.1) +
  scale_colour_viridis_c(option = "magma", direction = -1, name = "Method 325 mean\nbenzene (ug/m3)\n2022 Q3-2025 Q4") +
  coord_quickmap(xlim = c(-104.9585, -104.9355), ylim = c(39.7930, 39.8125)) + theme_bw(9) + labs(x = "longitude", y = "latitude",
  title = "Suncor fenceline: EPA-flagged tanks, OSM tanks, Method 325 samplers and van benzene",
  caption = paste("Dashed circles: T70/T75 and T777/T778, emission findings in the 2024 EPA/CDPHE NOV (2023 inspection);",
                  "Plant 2 South Tank Farm, named in Suncor's 2021 Stormwater Management Plan, no NOV finding.",
                  "Positions are approximate, from the 2021 plan's descriptions (no tank coordinates are published).",
                  "Small circles: OSM storage tanks; dotted outlines: south tank clusters.", "An observed leak does not by itself predict its contribution to ambient concentrations.", sep = "\n"))
ggsave(file.path(OUT, "tank_sampler_van_map.png"), g, width = 9, height = 8.5, dpi = 160)
