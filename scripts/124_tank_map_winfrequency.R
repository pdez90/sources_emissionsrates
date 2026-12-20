# Step 124: Suncor tanks, Method 325 samplers and the CDPHE vans: is benzene higher where the flagged tanks are?
# Port to main (20 Dec 2026) of suncor/scripts/20_tank_sampler_van_map.R (map and nearest-sampler table), 10_van_tankfarm.R (van near the
# high and the low samplers, paired by day) and the sampler contrast of 07/12 (branch suncor-import-fixes). Part 4 (van near each tank
# group) is new: no earlier script for it was found. The four-panel win-frequency map belongs to Phillips 66 (p66/scripts/07 and 07b).
# Inputs: data/reference/suncor_method325_samples.csv (two-week samples 2018-2026: WebFIRE 2022 Q3-2025 Q4, EIP copies otherwise),
#   suncor_osm_tanks.json (OpenStreetMap, ODbL), suncor_tank_clusters_osm.csv, suncor_fence_polygon.csv;
#   MOBILE_EXT_RDATA (default ~/Downloads/Suncor/mobile_ext/mobile_ext.RData): CDPHE CAT/EMU 1-Hz record, 288 days; not in the repository.
# Tank placement: no coordinates are published for single tanks. The July 2024 EPA/CDPHE Notice of Violation names T70, T75, T777 and T778
#   (open sewer boxes; rim-seal or vacuum-breaker emissions at T70, T777, T778). Suncor's 2021 stormwater plan places T-774 to T-778 north
#   of Plant 1 by Sand Creek and T-71/T-75 on its south-east boundary. Positions here are group level, placed from those descriptions
#   relative to samplers, so they are approximate and the distances follow from the placement.
# Van enhancement: 1-s benzene minus the median of the asset's day. Per 50-m cell: median over days of the day-median (>= 5 days).
# Outputs: results/suncor_tanks/ (aggregates only: cells, day-paired summaries).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressMessages({ library(data.table); library(ggplot2); library(jsonlite) })
OUT <- file.path(RESULTS, "suncor_tanks"); dir.create(OUT, showWarnings = FALSE); REF <- file.path(REPO, "data", "reference")
MOB <- envpath("MOBILE_EXT_RDATA", "~/Downloads/Suncor/mobile_ext/mobile_ext.RData"); HIGH <- c("FL6", "FL7", "FL8", "FL10")
M3 <- fread(file.path(REF, "suncor_method325_samples.csv"))

# ---- 1. samplers: south group against the rest, two-week period by period -------------------------------------------------
P <- M3[SamplerType == "Regular Monitor" & is.finite(benz), .(south = mean(benz[SamplerName %in% HIGH]), others = mean(benz[!SamplerName %in% HIGH]), n_south = sum(SamplerName %in% HIGH), n_others = sum(!SamplerName %in% HIGH)), by = start][order(start)]
PK <- P[n_south > 0 & n_others > 0]
CON <- data.table(periods = nrow(PK), first = min(PK$start), last = max(PK$start), periods_south_higher = sum(PK$south > PK$others), median_ratio = median(PK$south/PK$others), min_ratio = min(PK$south/PK$others), max_ratio = max(PK$south/PK$others))
fwrite(PK[, .(start, south = signif(south, 4), others = signif(others, 4), n_south, n_others)], file.path(OUT, "samplers_south_vs_others_by_period.csv")); fwrite(CON, file.path(OUT, "samplers_south_vs_others.csv")); print(CON)

# ---- 2. flagged tank groups and their nearest samplers --------------------------------------------------------------------
mx <- function(lat, lon) cbind((lon + 104.95)*111320*cos(39.8*pi/180), (lat - 39.80)*110540)
SAM <- M3[source == "WebFIRE" & SamplerType == "Regular Monitor" & is.finite(benz) & skipped != "yes",
  .(n = .N, mean_ugm3 = mean(benz), lat = lat[1], lon = lon[1]), by = SamplerName]
TK <- rbindlist(lapply(fromJSON(file.path(REF, "suncor_osm_tanks.json"), simplifyVector = FALSE)$elements, function(e) data.table(lat = e$center$lat, lon = e$center$lon)))
CL <- fread(file.path(REF, "suncor_tank_clusters_osm.csv"))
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

# ---- 3. van: 50-m cells, and near the high against the low samplers paired by day ------------------------------------------
e <- new.env(); load(path.expand(MOB), e); V <- as.data.table(get(ls(e)[1], e)); rm(e)
SP <- c("Benzene_ppb", "Toluene_ppb", "Xylene_ppb", "Trimethylbenzene_ppb")
dto <- function(D, la, lo) sqrt(((D$Latitude - la)*110540)^2 + ((D$Longitude - lo)*111320*cos(39.8*pi/180))^2)
pairs <- function(D, vars, g) { W <- D[, lapply(.SD, median, na.rm = TRUE), by = c("day", g), .SDcols = vars]
  rbindlist(lapply(vars, function(s) { w <- dcast(W, reformulate(g, "day"), value.var = s); a <- w[["TRUE"]]; b <- w[["FALSE"]]; k <- is.finite(a) & is.finite(b)
    data.table(species = s, paired_days = sum(k), median_near = median(a[k]), median_comparison = median(b[k]), median_diff_ppb = median(a[k] - b[k]), share_days_higher = mean(a[k] > b[k]), ties = sum(a[k] == b[k]),
               sign_test_p = if (sum(k) > 5) binom.test(sum(a[k] > b[k]), sum(k))$p.value else NA_real_) })) }
B <- V[is.finite(Latitude) & is.finite(Longitude) & Latitude > 39.78 & Latitude < 39.83 & Longitude > -104.98 & Longitude < -104.92]
dh <- do.call(pmin, lapply(HIGH, function(s) dto(B, SAM[SamplerName == s]$lat, SAM[SamplerName == s]$lon))); dl <- do.call(pmin, lapply(setdiff(SAM$SamplerName, HIGH), function(s) dto(B, SAM[SamplerName == s]$lat, SAM[SamplerName == s]$lon)))
B[, near := fifelse(dh <= 150, TRUE, fifelse(dl <= 150, FALSE, NA))]
VS <- pairs(B[!is.na(near)], SP, "near"); num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 3), .SDcols = k]; d }
fwrite(num(VS), file.path(OUT, "van_high_vs_low_samplers.csv")); print(num(VS))
M <- V[is.finite(Benzene_ppb) & Latitude > 39.790 & Latitude < 39.815 & Longitude > -104.962 & Longitude < -104.932]
M[, enh := Benzene_ppb - median(Benzene_ppb), by = AssetSiteDay]
p <- mx(M$Latitude, M$Longitude); M[, `:=`(cx = floor(p[, 1]/50), cy = floor(p[, 2]/50))]
DM <- M[, .(e = median(enh)), by = .(cx, cy, day)]
CE <- DM[, .(days = .N, median_enh_ppb = median(e)), by = .(cx, cy)][days >= 5]
CE[, `:=`(lon = -104.95 + (cx + 0.5)*50/(111320*cos(39.8*pi/180)), lat = 39.80 + (cy + 0.5)*50/110540)]
fwrite(CE[, .(lat = round(lat, 6), lon = round(lon, 6), days, median_enh_ppb = signif(median_enh_ppb, 3))], file.path(OUT, "tank_sampler_van_cells.csv"))
cat(sprintf("van: %d seconds, %d days in the box; %d cells with >= 5 days\n", nrow(M), uniqueN(M$day), nrow(CE)))

# ---- 4. van near each flagged tank group against the rest of the map area, same days -----------------------------------------
NT <- rbindlist(lapply(seq_len(nrow(FLAG)), function(i) rbindlist(lapply(c(150, 250, 350), function(r) { M[, near := dto(M, FLAG$lat[i], FLAG$lon[i]) <= r]
  cc <- CE[sqrt(((lat - FLAG$lat[i])*110540)^2 + ((lon - FLAG$lon[i])*111320*cos(39.8*pi/180))^2) <= r]; nd <- uniqueN(M[near == TRUE]$day)
  x <- if (nd >= 5) pairs(M, "enh", "near")[, species := NULL] else data.table(paired_days = nd)
  cbind(data.table(tanks = gsub("\n", " ", FLAG$label[i]), radius_m = r, van_seconds = sum(M$near), cells = nrow(cc), median_cell_enh_ppb = median(cc$median_enh_ppb)), x) }), fill = TRUE)), fill = TRUE)
NT[, nearest_van_m := sapply(match(tanks, gsub("\n", " ", FLAG$label)), function(i) min(dto(V[is.finite(Benzene_ppb) & is.finite(Latitude)], FLAG$lat[i], FLAG$lon[i])))]
fwrite(num(NT), file.path(OUT, "van_near_flagged_tanks.csv")); print(num(NT))
# the same comparison in distance bands around each group and around the two samplers nearest T777/T778 (placement-free check)
PT <- rbind(FLAG[, .(point = gsub("\n", " ", label), lat, lon)], SAM[SamplerName %in% c("FL1", "FL16"), .(point = SamplerName, lat, lon)])
BD <- rbindlist(lapply(seq_len(nrow(PT)), function(i) { d <- dto(M, PT$lat[i], PT$lon[i]); b <- cut(d, c(0, 150, 350, 500, 750, 1000), include.lowest = TRUE)
  M[, band := b]; M[!is.na(band), .(point = PT$point[i], seconds = .N, days = uniqueN(day), median_day_enh_ppb = median(.SD[, median(enh), by = day]$V1)), by = band][order(band)] }))
fwrite(num(BD), file.path(OUT, "van_distance_bands.csv")); print(num(BD))

# ---- 5. map ---------------------------------------------------------------------------------------------------------------
FEN <- fread(file.path(REF, "suncor_fence_polygon.csv")); FEN <- rbind(FEN, FEN[1])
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
record("suncor_tanks", periods = CON$periods, periods_south_higher = CON$periods_south_higher, south_over_others_median = CON$median_ratio,
       van_share_days_min = min(VS$share_days_higher), van_share_days_max = max(VS$share_days_higher), van_days_min = min(VS$paired_days), van_days_max = max(VS$paired_days),
       t777_van_seconds_350m = NT[grepl("T777", tanks) & radius_m == 350]$van_seconds, t777_nearest_van_m = NT[grepl("T777", tanks) & radius_m == 350]$nearest_van_m)
