# Step 130: one multipanel methane figure for results section 3.4 ("How large are Hite's methane emissions, and why do
# satellites and inventories miss them?"), from existing results plus one map built here.
# Methods
#  (a) Map: CDPHE daytime mobile-lab CH4 (5-s file of step 60, "Z" stamps = MST wall clock), excess over a rolling 20-min 10th
#      percentile within each lab-day (step 60's baseline), averaged in 200 m cells (>= 12 bins and >= 2 days per cell; cells
#      only, no tracks); Hite outlines (results/paper_figs/fig1_hite_outlines.csv) and the Suncor fence polygon
#      (data/reference/suncor_fence_polygon.csv). Inset: wind rose of the CM8-scaled regional wind (R/wind.R) in the 5-min
#      intervals with van CH4 data in the study box. Car (LI-COR) transects: the downwind transects of step 71's primary variant
#      ("split, Birch else CM8, min 0.8"; passes = car points within 3 km of the Hite parts, split at gaps > 120 s, as in
#      R/methane_flux.R), drawn as tracks with their peak dCH4 point labelled by the transect's rate (kg/h); needs CAR_1HZ_FILE
#      (merged_1hz.csv, rebuilt by car_methane/).
#  (b) CH4 excess over the local baseline by downwind sector (Hite only, Suncor only, both, control): daytime labs pooled over
#      2023-2025 (step 60, HRRR wind, hotspots + WNW masked; day-block 95% intervals) and each night survey (step 69, Birch wind;
#      block bootstrap). Labels: daytime Hite-only and Suncor-only excess minus control (methane_contrast_vs_control.csv).
#  (c) Hite CH4 emission estimates (kg/h): van zeros-retained, all days and by season (step 60); car transects, median and range
#      of the ethane-free downwind transects (step 71); bottom-up routes (step 73); aircraft inversion for Hite and Suncor
#      combined (cited, order of magnitude); digester CH4 burned in the CHP plant from EIA-923 2023-2025 (step 73), for scale.
#  (d) Carbon Mapper: emission rate at which the scenes over Hite give a 50% and a 95% chance of at least one detection, by
#      number of sources the plant is split into (step 70, methane_cm_max_hidden_rate.csv), against the van and car ranges.
#  (e) CH4:H2S molar ratio: Hite emission rates (step 60 CH4 over fixed-site 2025 H2S, and both from the same mobile bins)
#      against digester biogas composition (methane_reference_values.csv).
# Output: results/paper_figs/fig_methane.png (300 dpi) and fig_methane_panel_{a..e}.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressPackageStartupMessages({ library(ggplot2); library(patchwork) }); source(file.path(REPO, "R", "methane_common.R"))
MD <- file.path(RESULTS, "methane"); NM <- file.path(RESULTS, "night_mobile"); FIG <- file.path(RESULTS, "paper_figs")
rd <- function(...) fread(file.path(...)); wr <- function(d, p) fwrite(d[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)], file.path(FIG, sprintf("fig_methane_panel_%s.csv", p)))
th <- theme_bw(base_size = 9) + theme(plot.title = element_text(face = "bold", size = 9))

# ---------------- (a) map ----------------
HO <- rd(FIG, "fig1_hite_outlines.csv"); SF <- fread(file.path(REPO, "data", "reference", "suncor_fence_polygon.csv"), skip = "vertex")
mfile <- file.path(dirname(RAW_MOBILE), "mobile_methane.csv")
pa <- if (file.exists(mfile)) {
  C <- fread(mfile, select = c("Asset", "date", "ch4_ppm", "Latitude", "Longitude"), colClasses = list(character = "date"))[is.finite(ch4_ppm)]
  C[, t := as.POSIXct(substr(date, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST)]
  C[, t5 := floor(as.numeric(t)/5)*5]; C <- C[, .(ch4 = 1000*mean(ch4_ppm), lat = mean(Latitude), lon = mean(Longitude)), by = .(Asset, t5)]
  C[, d := as.Date(format(.POSIXct(t5, tz = TZ_MST), "%Y-%m-%d"))]; setorder(C, Asset, t5)
  rq <- function(x, k = 241) if (length(x) >= k) as.numeric(caTools::runquantile(x, k, 0.1, endrule = "quantile")) else rep(quantile(x, .1, names = FALSE), length(x))
  C[, dch4 := ch4 - rq(ch4), by = .(Asset, d)]
  C <- C[in_bbox(lat, lon)]
  G <- C[, .(gx = round((lon + 105)/0.0024), gy = round((lat - 39.76)/0.0018), dch4, d)][, .(lon = -105 + gx[1]*0.0024, lat = 39.76 + gy[1]*0.0018, bins = .N, days = uniqueN(d),
          mean_excess_ppb = mean(dch4)), by = .(gx, gy)][bins >= 12 & days >= 2][, -c("gx", "gy")]
  wr(G, "a"); message("panel a: ", nrow(G), " cells, ", uniqueN(C$d), " survey days")
  P <- load_panel(); tt <- P$t[P$t %in% unique(.POSIXct(ceiling(C$t5/300)*300, tz = TZ_MST))]; W <- regional_wind(P, tt)
  R <- data.table(wd = wind_from(W$U, W$V), ws = sqrt(W$U^2 + W$V^2))[is.finite(ws) & ws >= TRANSPORT_MIN_WS]
  R <- R[, .(n = .N), by = .(sector = (round(wd/22.5) %% 16)*22.5)][, freq := n/sum(n)]; wr(R, "a_windrose")
  rose <- ggplot(R, aes(sector, freq)) + geom_col(width = 22.5, fill = "steelblue", colour = "white") + coord_polar(start = -pi/32) +
    scale_x_continuous(limits = c(-11.25, 348.75), breaks = c(0, 90, 180, 270), labels = c("N", "E", "S", "W")) + theme_void(base_size = 7) + labs(title = "regional wind from,\nsurvey intervals")
  m <- ggplot() + geom_tile(data = G, aes(lon, lat, fill = pmin(mean_excess_ppb, 300)), width = 0.0024, height = 0.0018) +
    scale_fill_viridis_c(name = "CH4 excess\n(ppb, capped 300)", option = "magma", direction = -1) +
    geom_path(data = HO, aes(lon, lat, group = interaction(group, part, ring)), colour = "darkgreen", linewidth = .6) +
    geom_polygon(data = SF, aes(lon, lat), fill = NA, colour = "black", linewidth = .5) +
    annotate("text", x = mean(range(HO$lon)), y = max(HO$lat) + .003, label = "Hite", colour = "darkgreen", size = 3) +
    annotate("text", x = max(SF$lon) + .002, y = mean(range(SF$lat)), label = "Suncor", size = 3, hjust = 0) +
    coord_quickmap() + th + labs(x = NULL, y = NULL, title = "a. Daytime mobile-lab CH4 excess, 200 m cells (2023-2025)")
  if (car_available()) {
    CT <- rd(MD, "methane_car_flux_transects.csv")[variant == "split, Birch else CM8, min 0.8"]
    K <- car_load()[is.finite(ch4_licor)]; GG <- hite_geometry("split"); K[, dist_km := dist_to_geom(GG, lat, lon)]; K <- K[dist_km <= 3][order(drive, sec)]
    K[, pass := paste0(drive, "_p", cumsum(c(TRUE, diff(sec) > 120))), by = drive]
    K[, time_mst := format(as.POSIXct(median(sec), origin = "1970-01-01", tz = TZ_MST), "%Y-%m-%d %H:%M"), by = pass]
    K <- K[CT[, .(drive, time_mst, Q_kg_hr, ethane_free)], on = .(drive, time_mst), nomatch = 0]
    stopifnot(uniqueN(K$pass) == nrow(CT))
    PK <- K[, .SD[which.max(d_ch4)], by = pass][, lab := sprintf("%s\n%.0f kg/h%s", substr(time_mst, 6, 10), Q_kg_hr, ifelse(ethane_free, "", " (C2H6)"))]
    wr(K[, .(n_1hz_points = .N, lon_min = min(lon), lon_max = max(lon), lat_min = min(lat), lat_max = max(lat), peak_dch4_ppb = max(d_ch4, na.rm = TRUE), Q_kg_hr = Q_kg_hr[1], ethane_free = ethane_free[1]), by = .(drive, time_mst)], "a_car"); message("panel a: ", nrow(PK), " car transects")
    m <- m + geom_path(data = K, aes(lon, lat, group = pass), colour = "deepskyblue3", linewidth = .5) +
      geom_point(data = PK, aes(lon, lat), colour = "deepskyblue4", size = 1.4) +
      ggrepel::geom_label_repel(data = PK, aes(lon, lat, label = lab), size = 2, colour = "deepskyblue4", label.padding = unit(.08, "lines"),
                                force = 3, box.padding = .4, min.segment.length = 0, segment.colour = "deepskyblue4", alpha = .85, seed = 1, xlim = c(-105.0, -104.96)) +
      labs(caption = "blue: car downwind transects (Oct 2025, LI-COR), peak and rate (step 71)")
  } else message("car 1-Hz file not found: car transects not mapped")
  m + inset_element(rose, 0.72, 0.68, 1.0, 1.0)
} else { message("mobile_methane.csv not found: panel a left empty"); plot_spacer() }

# ---------------- (b) sector excess, day vs night ----------------
SE <- rd(MD, "methane_sector_excess.csv")[variant == "HRRR wind, hotspots + WNW stretch masked" & tracer == "ch4", .(survey = "day labs 2023-2025 (pooled)", sector, n_5s, days, excess, lo, hi)]
NE <- rd(NM, "night_sector_excess.csv")[tracer == "dch4" & is.finite(excess), .(survey = paste("night", gsub("\\.", "-", night)), sector, n_5s, days = blocks, excess, lo, hi)]
B <- rbind(SE, NE); B[, sector := factor(sector, c("Hite only", "Suncor only", "both", "control"))]; wr(B, "b")
CV <- rd(MD, "methane_contrast_vs_control.csv")[variant == "hotspots + WNW masked"]
lab <- sprintf("day, minus control: Hite only %+.0f ppb (%.0f to %.0f), %d days; Suncor only %+.0f (%.0f to %.0f), %d days",
               CV[sector == "Hite only"]$ch4_excess_minus_control_ppb, CV[sector == "Hite only"]$lo, CV[sector == "Hite only"]$hi, CV[sector == "Hite only"]$days,
               CV[sector == "Suncor only"]$ch4_excess_minus_control_ppb, CV[sector == "Suncor only"]$lo, CV[sector == "Suncor only"]$hi, CV[sector == "Suncor only"]$days)
pb <- ggplot(B, aes(sector, excess, colour = survey)) + geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = .6), size = .3) + th +
  labs(x = NULL, y = "CH4 excess over local baseline (ppb)", colour = NULL, title = "b. CH4 excess by downwind sector, day vs night", caption = lab) + theme(legend.position = "bottom") +
  guides(colour = guide_legend(nrow = 2))

# ---------------- (c) emission estimates ----------------
SS <- rd(MD, "methane_hite_emission_by_season.csv")
CF <- rd(MD, "methane_car_flux_summary.csv")[variant == "split, Birch else CM8, min 0.8" & subset == "ethane-free"]
BU <- rd(MD, "methane_bottom_up.csv"); IM <- rd(MD, "methane_bottom_up_implied.csv"); CX <- rd(MD, "methane_bottom_up_context.csv")
eia <- as.numeric(strsplit(CX[grepl("EIA-923", quantity)]$value, " / ")[[1]])
E <- rbind(SS[, .(group = "van (CDPHE labs), zeros-retained", label = fifelse(season == "all", "van: all 40 days", paste("van:", season)), central = kg_h, lo = kg_h_lo, hi = kg_h_hi)],
           CF[, .(group = "car transects (LI-COR)", label = sprintf("car: %d ethane-free transects (median, range)", n), central = Q_median, lo = Q_min, hi = Q_max)],
           BU[unit == "kg CH4/h", .(group = "bottom-up", label = route, central, lo = low, hi = high)],
           IM[grepl("Aircraft", estimate), .(group = "aircraft (cited)", label = "aircraft inversion: Hite + Suncor combined", central = kg_hr, lo = NA_real_, hi = NA_real_)],
           data.table(group = "for scale", label = "digester CH4 burned in CHP, EIA-923 2023-2025", central = eia[2], lo = eia[1], hi = eia[3]))
E[, label := factor(label, rev(label))]; wr(E, "c"); E[, lo_plot := pmax(lo, 10)]   # log axis: lower bounds below 10 kg/h (negative for summer/autumn) drawn at 10
pc <- ggplot(E, aes(central, label, colour = group)) + geom_errorbarh(aes(xmin = lo_plot, xmax = hi), height = .3, na.rm = TRUE) + geom_point(size = 1.6) +
  scale_x_log10() + th + labs(x = "CH4 (kg/h, log scale)", y = NULL, colour = NULL, title = "c. Hite CH4 emission estimates") + theme(legend.position = "bottom") + guides(colour = guide_legend(nrow = 2))

# ---------------- (d) satellite detection limits ----------------
SD <- rd(MD, "methane_cm_max_hidden_rate.csv")[geometry == "split"]; SC <- unique(rd(MD, "methane_cm_scene_pod.csv")[, .(scene, instrument)]); nsc <- nrow(SC); ninst <- SC[, .N, by = instrument]
SD[, arrangement := factor(sprintf("%d source%s: %s", n_sources, fifelse(n_sources > 1, "s", ""), arrangement), rev(sprintf("%d source%s: %s", n_sources, fifelse(n_sources > 1, "s", ""), arrangement)))]
wr(SD[, .(n_sources, arrangement, rate_50pct_chance_kg_hr, rate_95pct_chance_kg_hr, scenes = nsc)], "d")
van <- SS[season == "all"]
pd <- ggplot(SD) + annotate("rect", xmin = van$kg_h_lo, xmax = van$kg_h_hi, ymin = -Inf, ymax = Inf, fill = "grey60", alpha = .3) +
  annotate("rect", xmin = CF$Q_min, xmax = CF$Q_max, ymin = -Inf, ymax = Inf, fill = "orange", alpha = .2) +
  geom_segment(aes(x = rate_50pct_chance_kg_hr, xend = rate_95pct_chance_kg_hr, y = arrangement, yend = arrangement), linewidth = 1.2) +
  geom_point(aes(rate_95pct_chance_kg_hr, arrangement), shape = 21, fill = "white") + scale_x_log10() + th +
  labs(x = "emission rate (kg/h): 50% -> 95% chance of >= 1 detection (white)", y = NULL,
       title = sprintf("d. Carbon Mapper: no detection in %d scenes (%s)", nsc, paste(ninst$N, toupper(ninst$instrument), collapse = ", ")),
       subtitle = "shaded: van 95% interval (grey), car transect range (orange)")

# ---------------- (e) CH4:H2S molar ratio ----------------
RR <- rd(MD, "methane_ch4_h2s_ratio.csv")[, .(basis, ratio = molar_ratio_CH4_H2S)]
RF <- rd(MD, "methane_reference_values.csv")[grepl("biogas", reference)]
rng <- as.numeric(gsub(",", "", regmatches(RF$molar_ratio_CH4_H2S, gregexpr("[0-9][0-9,]*", RF$molar_ratio_CH4_H2S))[[1]]))
wr(rbind(RR, data.table(basis = c("digester biogas, low", "digester biogas, high"), ratio = rng)), "e")
pe <- ggplot(RR, aes(ratio, basis)) + annotate("rect", xmin = rng[1], xmax = rng[2], ymin = -Inf, ymax = Inf, fill = "darkgreen", alpha = .15) + geom_point(size = 2) +
  scale_x_log10() + th + labs(x = "CH4:H2S molar ratio (log)", y = NULL, title = "e. CH4:H2S molar ratio of Hite's emissions", subtitle = sprintf("green: digester biogas composition (%s-%s)", format(rng[1], big.mark = ","), format(rng[2], big.mark = ",")))

fig <- (pa | (pb / pe)) / (pc | pd) + plot_layout(heights = c(1.15, 1))
ggsave(file.path(FIG, "fig_methane.png"), fig, width = 15, height = 12, dpi = 300)
record("methane_figure", van_all_kg_h = van$kg_h, car_median_kg_h = CF$Q_median, cm_scenes = nsc, map_cells = if (exists("G")) nrow(G) else NA)
cat("wrote", file.path(FIG, "fig_methane.png"), "\n")
