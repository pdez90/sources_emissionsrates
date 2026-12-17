# Step 81: which Hite source configuration do the monitors support, judged on held-out data? (review item 5)
# Process areas from OpenStreetMap (Overpass API, 2026-12-17; data/reference/hite_process_areas_osm.csv, ODbL): the two
# man_made=wastewater_plant outlines (main campus 52 ha, north campus 14 ha), 37 water=wastewater basins (clarifiers and
# aeration basins: the liquid train) and 20 storage tanks in the block 39.807-39.810 N, 104.954-104.957 W (twelve 31-m
# tanks in two rows plus smaller tanks: read as the digesters and gas/solids storage; OSM does not tag their use). The
# headworks are not mapped in OSM: placed at the north-west corner of the main campus, where Metro's odour study puts the
# Delgany / South Thornton interceptor entry (approximate). Delgany odour-control facility: 6450 York St (approximate).
# No Metro process map was available.
# Configurations (each Hite component is a set of points; Suncor and the asphalt plants enter at fixed rates):
#   C0 point pair       HiteMain + HiteNorth points, fixed 52:14 split (the current primary geometry)        1 Hite parameter
#   C1 uniform          100-m grid over both campus outlines, equal weight per area                          1
#   C2 main + north     the same grid, main and north as separate components                                 2
#   C3 headworks+liquid headworks point + the basin centroids (area-weighted)                                 2
#   C4 digesters/solids the tank block (tank centroids, area-weighted; release height 10 m)                   1
#   C5 digesters+liquid C4 + the basins                                                                      2
#   C6 plant + Delgany  C1 + the Delgany odour-control point                                                 2
# Fit: zeros-retained sums per site and day over transport steps (q10_6h enhancement / gain, every step kept); Suncor (7.32 t/yr,
# primary) and the asphalt plants (9.3 t/yr, CDPHE inventory) are subtracted at fixed rates (fitting them freely let the broad
# asphalt footprint absorb background: 60-93 t/yr); non-negative least squares of the remaining site-day sums on the Hite
# component footprint sums.
# Held-out scores (fit without the held-out data, predict it):
#   leave-one-site-out (8 folds): |log(sum obs / sum pred)| at the held-out site over its Hite-dominated steps, and the
#     Spearman correlation of its daily sums on days with Hite footprint;
#   leave-one-month-out (12 folds): RMSE of log(obs/pred) over the held-out month's site totals, and Spearman r of site-days.
# Also the in-sample fit and each configuration's total Hite rate on all data. Outputs: results/source_configs/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "source_configs"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); T0 <- Sys.time()
suppressMessages(library(sf))
fr <- osse_frames(); A <- fr$A; S <- A$sites; n <- length(A$t)
sp <- sqrt(A$U^2 + A$V^2); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
OSM <- fread(file.path(REPO, "data", "reference", "hite_process_areas_osm.csv"))
poly_of <- function(k) { x <- OSM[osm_way_id == k][order(vertex)]; st_polygon(list(as.matrix(rbind(x[, .(lon, lat)], x[1, .(lon, lat)])))) }
ways <- unique(OSM[, .(kind, osm_way_id)]); P <- st_sfc(lapply(ways$osm_way_id, poly_of), crs = 4326); P <- st_transform(st_make_valid(st_sf(ways, geometry = P)), 26913)
P$area <- as.numeric(st_area(P)); cent <- st_coordinates(st_transform(st_centroid(P), 4326)); P$lat <- cent[, 2]; P$lon <- cent[, 1]
camp <- P[P$kind == "plant_boundary", ]; camp$campus <- ifelse(camp$lat > 39.8125, "north", "main"); print(st_drop_geometry(camp)[, c("osm_way_id", "campus", "area")])
grid_pts <- function(pl) { g <- st_make_grid(pl, cellsize = 100, what = "centers"); g <- g[lengths(st_intersects(g, pl)) > 0]; xy <- st_coordinates(st_transform(g, 4326)); data.table(lat = xy[, 2], lon = xy[, 1]) }
GM <- grid_pts(camp[camp$campus == "main", ]); GN <- grid_pts(camp[camp$campus == "north", ])
bas <- as.data.table(st_drop_geometry(P[P$kind == "wastewater_basin", ]))[, .(lat, lon, w = area)]
tnk <- as.data.table(st_drop_geometry(P[P$kind == "tank_digester_area", ]))[, .(lat, lon, w = area)]
mainxy <- st_coordinates(st_transform(camp[camp$campus == "main", ], 4326))[, 1:2]; nw <- mainxy[which.max(mainxy[, 2] - (mainxy[, 1] - min(mainxy[, 1]))*0.9), ]
HEAD <- c(nw[2] - 50/110540, nw[1] + 50/(111320*cos(39.81*pi/180)))     # 50 m inside the NW corner
DELG <- c(39.8132, -104.9596)
cat(sprintf("grid points: main %d, north %d; basins %d; tanks %d; headworks %.5f, %.5f\n", nrow(GM), nrow(GN), nrow(bas), nrow(tnk), HEAD[1], HEAD[2]))
# component footprints: register points in SOURCES, weights sum to 1
comp_fp <- function(pts, H = 3) { nm <- paste0("X", seq_len(nrow(pts))); w <- if ("w" %in% names(pts)) pts$w/sum(pts$w) else rep(1/nrow(pts), nrow(pts))
  for (i in seq_along(nm)) SOURCES[[nm[i]]] <<- c(pts$lat[i], pts$lon[i], H); parts <- setNames(as.list(w), nm)
  sapply(S, function(s) footprint(s, A$U, A$V, A$hr, parts)) }
FPc <- list(pair = sapply(S, function(s) A$FP[[s]]$Hite), main = comp_fp(GM), north = comp_fp(GN), liquid = comp_fp(bas), digest = comp_fp(tnk, 10),
            head = comp_fp(data.table(lat = HEAD[1], lon = HEAD[2])), delg = comp_fp(data.table(lat = DELG[1], lon = DELG[2])),
            suncor = sapply(S, function(s) A$FP[[s]]$Suncor), asphalt = sapply(S, function(s) A$FP[[s]]$Asphalt))
am <- nrow(GM)*1; an <- nrow(GN); FPc$uniform <- (am*FPc$main + an*FPc$north)/(am + an)
CFG <- list(C0_point_pair = "pair", C1_uniform = "uniform", C2_main_north = c("main", "north"), C3_headworks_liquid = c("head", "liquid"),
            C4_digesters_solids = "digest", C5_digesters_liquid = c("digest", "liquid"), C6_plant_delgany = c("uniform", "delg"))
# site-day sums (zeros retained) over transport steps
E <- enhancement(A$real); day <- A$day; mon <- as.integer(format(A$t - 1, "%m", tz = TZ_MST))
SD <- rbindlist(lapply(S, function(s) { m <- base & is.finite(E[, s]) & Reduce(`&`, lapply(FPc, function(f) is.finite(f[, s]))); if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]
  d <- data.table(site = s, day = day[m], mon = mon[m], o = E[m, s]/site_gain(s, A$t[m])); for (k in names(FPc)) d[[k]] <- FPc[[k]][m, s]
  d[, c(list(n = .N, o = sum(o)), lapply(.SD, sum)), by = .(site, day, mon), .SDcols = names(FPc)] }))
SD <- SD[n >= 48]
# Hite-dominated share per site-day (for scoring): Hite (pair) footprint > 3x others
FIXED <- c(suncor = 7.32, asphalt = 9.3)
fitQ <- function(d, comps) { X <- as.matrix(d[, comps, with = FALSE]); y <- d$o - (d$suncor*FIXED[["suncor"]] + d$asphalt*FIXED[["asphalt"]])/TPY_PER_GS
  f <- nnls::nnls(X, y); c(setNames(f$x, colnames(X))*TPY_PER_GS, FIXED) }
pred <- function(d, q) as.numeric(as.matrix(d[, names(q), with = FALSE]) %*% (q/TPY_PER_GS))
spear <- function(a, b) suppressWarnings(cor(a, b, method = "spearman"))
RES <- list(); QFULL <- list()
for (cf in names(CFG)) { cp <- CFG[[cf]]; q <- fitQ(SD, cp); pr <- pred(SD, q)
  QFULL[[cf]] <- data.table(config = cf, component = names(q), Q_tpy = q)
  ins <- SD[, .(lr = log(sum(o)/sum(pr[.I]))), by = site]
  # leave one site out
  lo <- rbindlist(lapply(S, function(s) { tr <- SD[site != s]; te <- SD[site == s]; if (!nrow(te)) return(NULL); qq <- fitQ(tr, cp); p <- pred(te, qq)
    hd <- te$pair > 3*(te$suncor + te$asphalt) & te$pair > 0
    data.table(site = s, abs_log_ratio = abs(log(sum(te$o[hd])/sum(p[hd]))), r_daily = spear(te$o[te$pair > 0], p[te$pair > 0]), hite_Q_fit = sum(qq[cp])) }))
  # leave one month out
  lm_ <- rbindlist(lapply(sort(unique(SD$mon)), function(m) { tr <- SD[mon != m]; te <- SD[mon == m]; qq <- fitQ(tr, cp); p <- pred(te, qq)
    st <- te[, .(o = sum(o), p = sum(p[.I])), by = site][o > 0 & p > 0]; data.table(mon = m, rmse_log = sqrt(mean(log(st$o/st$p)^2)), r_sd = spear(te$o, p)) }))
  RES[[cf]] <- data.table(config = cf, n_hite_params = length(cp), hite_Q_total = sum(q[cp]), insample_site_spread = sd(ins$lr),
    loso_median_abs_log_ratio = median(lo$abs_log_ratio, na.rm = TRUE), loso_mean_r_daily = mean(lo$r_daily, na.rm = TRUE), loso_hite_Q_range = sprintf("%.1f-%.1f", min(lo$hite_Q_fit), max(lo$hite_Q_fit)),
    lomo_median_rmse_log = median(lm_$rmse_log, na.rm = TRUE), lomo_mean_r = mean(lm_$r_sd, na.rm = TRUE)) }
RES <- rbindlist(RES); QF <- rbindlist(QFULL)
RES[, `:=`(rank_loso = frank(loso_median_abs_log_ratio), rank_lomo = frank(lomo_median_rmse_log), rank_r = frank(-loso_mean_r_daily))][, score := rank_loso + rank_lomo + rank_r]
setorder(RES, score)
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(RES), file.path(OUT, "source_config_scores.csv")); fwrite(num(QF), file.path(OUT, "source_config_fits.csv")); print(num(RES)); print(num(QF))
fwrite(data.table(item = c("headworks (approx.)", "Delgany odour control (approx.)", "main campus grid points", "north campus grid points", "basins", "tanks"),
  lat = c(HEAD[1], DELG[1], mean(GM$lat), mean(GN$lat), weighted.mean(bas$lat, bas$w), weighted.mean(tnk$lat, tnk$w)),
  lon = c(HEAD[2], DELG[2], mean(GM$lon), mean(GN$lon), weighted.mean(bas$lon, bas$w), weighted.mean(tnk$lon, tnk$w)),
  n = c(1, 1, nrow(GM), nrow(GN), nrow(bas), nrow(tnk))), file.path(OUT, "source_config_geometry.csv"))
record("source_configs", best = RES$config[1], ranking = paste(RES$config, collapse = ">"), pair_Q = RES[config == "C0_point_pair"]$hite_Q_total,
       uniform_Q = RES[config == "C1_uniform"]$hite_Q_total, delg_share = QF[config == "C6_plant_delgany" & component == "delg"]$Q_tpy)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
