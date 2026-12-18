# Step 125: does a different Hite geometry explain the step-122 "sewer structure" gain? (follow-up to step 122, 18 Dec 2026)
# Step 122 found that Metro structures north of CM9 ("Struct", 42 locations) improve held-out predictions over Hite alone,
# mostly at CM2 and CM8, but the structures lie on the same bearings as Hite from those monitors. Here Hite's geometry is
# varied, as truth in synthetic data and as model (a) in the real data:
#   pair      HiteMain + HiteNorth points, 52:14, 3 m (every published estimate; step 122)
#   area      100-m grid over both OSM campus outlines, equal weight per cell, 3 m (step 81 C1)
#   units     three components with separate rates: headworks point (NW corner of the main campus, approximate; step 81),
#             liquid train (37 OSM basins, area-weighted, 3 m) and digesters/solids (20 OSM tanks, area-weighted, 10 m)
#   shift200, shift400   the pair moved 200 m / 400 m toward the centroid of the Struct locations
# Same frame, hours, sites, folds (week blocks, seed 122), NNLS fits, Suncor and asphalt nuisance terms and site intercepts as
# step 122; Struct = results/cm9_sewer_models/sources.csv.
# (1) Real data: held-out skill vs the no-source baseline for (a) with each Hite geometry and (c) = that Hite + Struct, at
#     CM9, CM2, CM8 and the other nine monitors pooled.
# (2) Synthetic: truth = Hite only in each non-pair geometry at the rates fitted to the real data, noise = real residuals of
#     that model shifted by whole weeks within site, wind error 0 or 15 deg per day; fitted with the step-122 models (a pair)
#     and (c pair + Struct). The held-out gain of (c) over (a) at the other monitors, as a share of the baseline MSE, is set
#     against the real gain (step 122: 0.0554 = 0.0903 - 0.0349).
# (3) Why step 122's Hite rate (8.5 t/yr) differs from the primary estimate: the same NNLS on the same hours without site
#     intercepts, and with y = enhancement (negatives kept).
# Env: S125_NREP (20). Outputs: results/cm9_hite_geometry/ (hite_geometries.csv, real_cv.csv, real_rates.csv,
# synthetic_gains.csv, rate_decomposition.csv).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressMessages(library(sf))
OUT <- file.path(RESULTS, "cm9_hite_geometry"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("S125_NREP", "20")); T0 <- Sys.time()
r3 <- function(D) D[, lapply(setNames(names(.SD), names(.SD)), function(k) { x <- .SD[[k]]; if (k %in% c("lat", "lon")) round(x, 6) else if (is.double(x)) signif(x, 4) else x })]
H <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025" & t >= as.POSIXct("2025-04-01 01:00:00", tz = TZ_MST)]
H <- H[is.finite(enh) & is.finite(u) & is.finite(v) & regime != "stagnation"]; H[, y := pmax(enh, 0)]
H[, wk := as.integer(format(t - 1, "%U", tz = TZ_MST))]; H[, dayk := as.integer(as.Date(t - 1, tz = TZ_MST))]
SITES <- sort(unique(H$site)); OTH <- setdiff(SITES, "CM9")
# ---------------- Hite geometries ----------------
OSM <- fread(file.path(REPO, "data", "reference", "hite_process_areas_osm.csv"))
poly_of <- function(k) { x <- OSM[osm_way_id == k][order(vertex)]; st_polygon(list(as.matrix(rbind(x[, .(lon, lat)], x[1, .(lon, lat)])))) }
ways <- unique(OSM[, .(kind, osm_way_id)]); P <- st_sfc(lapply(ways$osm_way_id, poly_of), crs = 4326); P <- st_transform(st_make_valid(st_sf(ways, geometry = P)), 26913)
P$area <- as.numeric(st_area(P)); cent <- st_coordinates(st_transform(st_centroid(P), 4326)); P$lat <- cent[, 2]; P$lon <- cent[, 1]
camp <- P[P$kind == "plant_boundary", ]; camp$campus <- ifelse(camp$lat > 39.8125, "north", "main")
grid_pts <- function(pl) { g <- st_make_grid(pl, cellsize = 100, what = "centers"); g <- g[lengths(st_intersects(g, pl)) > 0]; xy <- st_coordinates(st_transform(g, 4326)); data.table(lat = xy[, 2], lon = xy[, 1]) }
GA <- rbind(grid_pts(camp[camp$campus == "main", ]), grid_pts(camp[camp$campus == "north", ]))
mainxy <- st_coordinates(st_transform(camp[camp$campus == "main", ], 4326))[, 1:2]; nw <- mainxy[which.max(mainxy[, 2] - (mainxy[, 1] - min(mainxy[, 1]))*0.9), ]
HEAD <- c(nw[2] - 50/110540, nw[1] + 50/(111320*cos(39.81*pi/180)))
bas <- as.data.table(st_drop_geometry(P[P$kind == "wastewater_basin", ]))[, .(lat, lon, w = area)]
tnk <- as.data.table(st_drop_geometry(P[P$kind == "tank_digester_area", ]))[, .(lat, lon, w = area)]
ST <- fread(file.path(RESULTS, "cm9_sewer_models", "sources.csv"))[group == "Struct"]
pair <- data.table(lat = c(SOURCES$HiteMain[1], SOURCES$HiteNorth[1]), lon = c(SOURCES$HiteMain[2], SOURCES$HiteNorth[2]), w = c(52, 14), h = 3)
mxy <- function(lat, lon) cbind((lon + 104.94)*111320*cos(39.81*pi/180), (lat - 39.81)*110540)
pc <- mxy(sum(pair$lat*pair$w)/66, sum(pair$lon*pair$w)/66); sc <- mxy(mean(ST$lat), mean(ST$lon)); dvec <- (sc - pc)/sqrt(sum((sc - pc)^2))
shift <- function(D, m) { D <- copy(D); D[, lat := lat + m*dvec[2]/110540][, lon := lon + m*dvec[1]/(111320*cos(39.81*pi/180))]; D }
GEO <- list(pair = list(Hite = pair), area = list(Hite = GA[, .(lat, lon, w = 1, h = 3)]),
            units = list(Head = data.table(lat = HEAD[1], lon = HEAD[2], w = 1, h = 3), Liquid = bas[, .(lat, lon, w, h = 3)], Digest = tnk[, .(lat, lon, w, h = 10)]),
            shift200 = list(Hite = shift(pair, 200)), shift400 = list(Hite = shift(pair, 400)))
fwrite(r3(rbindlist(lapply(names(GEO), function(g) rbindlist(lapply(names(GEO[[g]]), function(k) GEO[[g]][[k]][, .(geometry = g, component = k, lat, lon, weight = w/sum(w), height_m = h)]))))),
       file.path(OUT, "hite_geometries.csv"))
cat(sprintf("area grid %d points; basins %d; tanks %d; Struct centroid %.0f m from the Hite pair centroid\n", nrow(GA), nrow(bas), nrow(tnk), sqrt(sum((sc - pc)^2))))
# ---------------- footprints ----------------
pts_fp <- function(site, U, V, hr, D) { nm <- paste0("tmp_", seq_len(nrow(D))); for (i in seq_along(nm)) SOURCES[[nm[i]]] <<- c(D$lat[i], D$lon[i], D$h[i])
  on.exit(for (n in nm) SOURCES[[n]] <<- NULL); footprint(site, U, V, hr, setNames(as.list(D$w/sum(D$w)), nm)) }
COMP <- c(list(Suncor = data.table(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], w = 1, h = SOURCES$Suncor[3]), Struct = ST[, .(lat, lon, w = 1, h = 1)]),
          unlist(lapply(names(GEO), function(g) setNames(GEO[[g]], paste(g, names(GEO[[g]]), sep = "_"))), recursive = FALSE))
fps <- function(U, V) { F <- matrix(0, nrow(H), length(COMP) + 1, dimnames = list(NULL, c(names(COMP), "Asphalt")))
  for (s in SITES) { k <- which(H$site == s); for (cn in names(COMP)) F[k, cn] <- pts_fp(s, U[k], V[k], H$hr[k], COMP[[cn]])
    F[k, "Asphalt"] <- footprint(s, U[k], V[k], H$hr[k], ASPHALT_SPLIT) }
  F }
F <- fps(H$u, H$v); cat("footprints done", round(as.numeric(Sys.time() - T0, units = "mins"), 1), "min\n")
hcols <- function(g) paste(g, names(GEO[[g]]), sep = "_")
MODELS <- c(list(`0 baseline` = character(0)), setNames(lapply(names(GEO), hcols), paste0("a ", names(GEO))), setNames(lapply(names(GEO), function(g) c(hcols(g), "Struct")), paste0("c ", names(GEO), "+Struct")))
SI <- model.matrix(~ 0 + factor(H$site, levels = SITES)); colnames(SI) <- SITES
X_of <- function(F, m, icpt = TRUE) cbind(if (icpt) SI else NULL, F[, c("Suncor", "Asphalt", MODELS[[m]]), drop = FALSE])
fitm <- function(X, y, k) { f <- nnls::nnls(X[k, , drop = FALSE], y[k]); setNames(f$x, colnames(X)) }
set.seed(122); WK <- sort(unique(H$wk)); fold_of <- setNames(sample(rep(1:5, length.out = length(WK))), WK); H[, fold := fold_of[as.character(wk)]]
cvpred <- function(F, y, models) { P <- matrix(NA_real_, nrow(H), length(models), dimnames = list(NULL, models))
  for (m in models) { X <- X_of(F, m); for (fo in 1:5) { k <- which(H$fold != fo); b <- fitm(X, y, k); o <- which(H$fold == fo); P[o, m] <- X[o, ] %*% b } }
  P }
all_k <- seq_len(nrow(H))
# ---------------- (1) real data ----------------
PR <- cvpred(F, H$y, names(MODELS)); E <- (PR - H$y)^2
grp <- list(CM9 = H$site == "CM9", CM2 = H$site == "CM2", CM8 = H$site == "CM8", `other (pooled)` = H$site %in% OTH)
RC <- rbindlist(lapply(names(grp), function(g) data.table(site = g, model = names(MODELS), heldout_mse = colMeans(E[grp[[g]], , drop = FALSE]))))
RC[, skill_vs_baseline := 1 - heldout_mse/heldout_mse[model == "0 baseline"], by = site]
fwrite(r3(RC), file.path(OUT, "real_cv.csv"))
RR <- rbindlist(lapply(names(MODELS)[-1], function(m) { b <- fitm(X_of(F, m), H$y, all_k); src <- c("Suncor", "Asphalt", MODELS[[m]])
  data.table(model = m, source = src, t_per_yr = b[src]*TPY_PER_GS) }))
fwrite(r3(RR), file.path(OUT, "real_rates.csv"))
options(width = 220); print(dcast(RC, model ~ site, value.var = "skill_vs_baseline")); print(RR[t_per_yr > 0 | source != "Asphalt"])
# ---------------- (3) rate decomposition (pair geometry) ----------------
DEC <- rbindlist(list(
  data.table(fit = "step 122 model (a): site intercepts, y = max(enh, 0)", t_per_yr = fitm(X_of(F, "a pair"), H$y, all_k)[["pair_Hite"]]*TPY_PER_GS),
  data.table(fit = "no site intercepts, y = max(enh, 0)", t_per_yr = fitm(X_of(F, "a pair", FALSE), H$y, all_k)[["pair_Hite"]]*TPY_PER_GS),
  data.table(fit = "site intercepts, y = enh (negatives kept)", t_per_yr = fitm(X_of(F, "a pair"), H$enh, all_k)[["pair_Hite"]]*TPY_PER_GS),
  data.table(fit = "no site intercepts, without CM9", t_per_yr = fitm(X_of(F, "a pair", FALSE), H$y, which(H$site != "CM9"))[["pair_Hite"]]*TPY_PER_GS)))
fwrite(r3(DEC), file.path(OUT, "rate_decomposition.csv")); print(DEC)
# ---------------- (2) synthetic ----------------
daylist <- sort(unique(H$dayk)); SG <- list()
TRUE_G <- setdiff(names(GEO), "pair")
BT <- lapply(setNames(TRUE_G, TRUE_G), function(g) { X <- X_of(F, paste0("a ", g)); b <- fitm(X, H$y, all_k); list(b = b, res = as.vector(H$y - X %*% b)) })
for (sg in c(0, 15)) for (r in seq_len(NREP)) {
  set.seed(5000 + 1000*sg + r)
  if (sg > 0) { rot <- setNames(rnorm(length(daylist), 0, sg), daylist)[as.character(H$dayk)] * pi/180
    FT <- fps(H$u*cos(rot) + H$v*sin(rot), -H$u*sin(rot) + H$v*cos(rot)) } else FT <- F
  shifts <- sapply(SITES, function(s) sample(7*24*(1:8), 1))
  for (g in TRUE_G) { b <- BT[[g]]$b; X <- X_of(FT, paste0("a ", g)); noise <- numeric(nrow(H))
    for (s in SITES) { k <- which(H$site == s); noise[k] <- BT[[g]]$res[k][((seq_along(k) - 1 + shifts[[s]]) %% length(k)) + 1] }
    ys <- as.vector(X %*% b + noise)
    Pm <- cvpred(F, ys, c("0 baseline", "a pair", "c pair+Struct", paste0("a ", g))); Es <- (Pm - ys)^2
    mo <- colMeans(Es[H$site %in% OTH, ]); m2 <- colMeans(Es[H$site == "CM2", ]); m8 <- colMeans(Es[H$site == "CM8", ])
    SG[[length(SG) + 1]] <- data.table(truth = g, wind_error_deg = sg, rep = r, gain_other_c = (mo[2] - mo[3])/mo[1], gain_other_true_geom = (mo[2] - mo[4])/mo[1],
      gain_cm2_c = (m2[2] - m2[3])/m2[1], gain_cm8_c = (m8[2] - m8[3])/m8[1], c_wins_other = mo[3] < mo[2]) }
  cat("synthetic", sg, r, round(as.numeric(Sys.time() - T0, units = "mins"), 1), "min\n") }
SG <- rbindlist(SG)
GS <- SG[, .(n = .N, c_wins_share = mean(c_wins_other), gain_other_c_med = median(gain_other_c), gain_other_c_p95 = quantile(gain_other_c, .95), gain_other_c_max = max(gain_other_c),
  gain_other_true_geom_med = median(gain_other_true_geom), gain_cm2_c_med = median(gain_cm2_c), gain_cm8_c_med = median(gain_cm8_c)), by = .(truth, wind_error_deg)]
real_gain <- RC[site == "other (pooled)" & model == "c pair+Struct", skill_vs_baseline] - RC[site == "other (pooled)" & model == "a pair", skill_vs_baseline]
GS[, real_gain_other_c := real_gain]
fwrite(r3(GS), file.path(OUT, "synthetic_gains.csv")); print(GS)
record("cm9_hite_geometry", nrep = NREP, real_gain_other_c = signif(real_gain, 3), runtime_min = round(as.numeric(Sys.time() - T0, units = "mins"), 1))
