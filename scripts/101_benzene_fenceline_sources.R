# Step 101 (benzene part of analysis B): which facility reproduces the Suncor Method 325 benzene pattern (south samplers
# FL6, FL7, FL8, FL10 about twice the rest of the fence): Suncor, Phillips 66 or the NuStar (Sunoco LP) terminal?
# Receptors: the 16 Method 325 samplers (data/reference/suncor_method325_sampler_means.csv; 2024-2025 means, 2018-2026 check).
# Wind: CM8-scaled regional wind (R/wind.R), 2024-2025, 5-min; time-mean concentration (ug/m3 per g/s) with the repo kernel
#   (R/gaussian.R via R/p66.R fp_table; receptor 3 m; Briggs buoyant rise for vapour combustion unit stacks).
# Source shapes (R/p66.R; data/reference/*.csv):
#   Suncor: uniform over the fence polygon (3 m; 20 m); Plant 1 south tanks (OSM cluster a; 9.1 m, 3 and 15 m); Plant 2 tanks
#     (cluster c; 9.1 m). P66: 19 tanks (9.1 m; 3, 15 m; tank area as alternative), rack fugitives (2 m), VCU (37.5 m + rise;
#     9, 15, 25 m; diameter 1.25/2.08 m; exit 500/1000 K; 3/12 m/s; moved 50 m N/S/E/W). NuStar: tank area (9.1 m; 3, 15 m),
#     VCU (split scenario; 37.5 m placeholder, 9 and 15 m). OSM cluster b (ownership unresolved) for reference.
# Inventory (forward) scenarios, t/yr benzene: P66 TRI 2025 (tanks 0.1036, rack 0.00527, VCU 0.14515) or NEI 2020 (tanks
#   0.1174 on the four gasoline tanks, VCU 1.1304); NuStar NEI 0.4895 (all tanks, or tanks 0.2098 + VCU 0.2797); Suncor inferred
#   the Suncor fixed-effects fit (R/p66.R suncor_m325_fit; 0.57 t/yr on the WebFIRE-based record) or reported 0.73, uniform or on the Plant 1 south tanks. Reported 0.73: ERG, "Colorado Refinery Assessment", prepared
#   for CDPHE APCD, 10 April 2026, Table 3-2 (Suncor Refinery Year 2022 Facility-Wide Emissions Comparisons), p. 3-4, benzene
#   0.73 tpy, from the 2022 NEI / EPA 2022v2 platform (Table 3-1, fn. 3); verified 18 Dec 2026 against the PDF at
#   ~/Downloads/CDPHE REFINERY  ERG RPT__4_10_2026.pdf (not in the repo). "tpy" there is NEI tons, i.e. US short tons:
#   the scenarios use 0.73 short tons x 0.90718 = 0.662 metric t/yr (SUNCOR_BZ_REPORTED_TPY, R/config.R; review 28 Dec 2026).
#   The scenario names keep "0.73" (the reported figure) because steps 109 and 90 read them; total_tpy and the note column carry the value used. Predicted sampler mean = b0 + sum Q x F with only the
#   background b0 fitted (b0 = mean residual, >= 0); scored by R^2 over the 16 samplers, the predicted hotspot excess (hotspot
#   mean minus low-group mean) against the observed, and the hotspot/low ratio.
# Free fits: NNLS of the sampler means on [1, shapes] (Q >= 0, b0 >= 0) for each facility alone and jointly; leave-one-sampler-
#   out cross-validation RMSE.
# Distances from each P66 and NuStar source to FL6, FL7, FL8, FL10.
# Outputs: results/benzene_fenceline/ (sampler_footprints.csv, inventory_forward.csv, inventory_contributions.csv,
#   free_fits.csv, distances.csv). Env: BZ_CORES (8).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time(); CORES <- as.integer(envpath("BZ_CORES", "8"))
OUT <- file.path(RESULTS, "benzene_fenceline"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
FL <- P66_REF("suncor_method325_sampler_means.csv"); hot <- FL[group == "hotspot"]$sampler; low <- FL[group == "low"]$sampler
P <- load_panel(); tt <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
W <- regional_wind(P, tt); ok <- is.finite(W$U) & is.finite(W$V); U <- W$U[ok]; V <- W$V[ok]; hr <- mst_hour(tt[ok]); rm(P); gc()
cat(sprintf("wind steps %d of %d\n", sum(ok), length(tt)))
vcu <- function(...) p66_points("vcu", list(...)); dv <- list(H = 37.5, d = 1.66, Ts = 807, vs = 7.25); mv <- function(...) modifyList(dv, list(...))
SH <- list(
  suncor_uniform_3m = suncor_fence_points(3), suncor_uniform_20m = suncor_fence_points(20),
  suncor_southtanks_9m = cluster_points("a", 9.1), suncor_southtanks_3m = cluster_points("a", 3), suncor_southtanks_15m = cluster_points("a", 15),
  suncor_plant2tanks_9m = cluster_points("c", 9.1), osm_cluster_b_9m = cluster_points("b", 9.1),
  p66_tanks_9m = p66_points("tanks"), p66_tanks_3m = p66_points("tanks", list(tank_H = 3)), p66_tanks_15m = p66_points("tanks", list(tank_H = 15)),
  p66_tanks_NEIweights_9m = p66_points("tanks", list(inventory = "NEI")), p66_tankarea_9m = p66_points("tanks", list(tank_geom = "area")),
  p66_rack_fug = p66_points("rack_fug"),
  p66_vcu = vcu(), p66_vcu_H9 = vcu(vcu = mv(H = 9)), p66_vcu_H15 = vcu(vcu = mv(H = 15)), p66_vcu_H25 = vcu(vcu = mv(H = 25)),
  p66_vcu_d1.25 = vcu(vcu = mv(d = 1.25)), p66_vcu_d2.08 = vcu(vcu = mv(d = 2.08)), p66_vcu_T500 = vcu(vcu = mv(Ts = 500)), p66_vcu_T1000 = vcu(vcu = mv(Ts = 1000)),
  p66_vcu_v3 = vcu(vcu = mv(vs = 3)), p66_vcu_v12 = vcu(vcu = mv(vs = 12)),
  p66_vcu_N50 = vcu(shift_m = c(50, 0)), p66_vcu_S50 = vcu(shift_m = c(-50, 0)), p66_vcu_E50 = vcu(shift_m = c(0, 50)), p66_vcu_W50 = vcu(shift_m = c(0, -50)),
  p66_rack_fug_N50 = p66_points("rack_fug", list(shift_m = c(50, 0))), p66_rack_fug_S50 = p66_points("rack_fug", list(shift_m = c(-50, 0))),
  p66_rack_fug_E50 = p66_points("rack_fug", list(shift_m = c(0, 50))), p66_rack_fug_W50 = p66_points("rack_fug", list(shift_m = c(0, -50))),
  nustar_tanks_9m = nustar_points("tanks"), nustar_tanks_3m = nustar_points("tanks", list(tank_H = 3)), nustar_tanks_15m = nustar_points("tanks", list(tank_H = 15)),
  nustar_vcu = nustar_points("vcu"), nustar_vcu_H9 = nustar_points("vcu", list(vcu = mv(H = 9))), nustar_vcu_H15 = nustar_points("vcu", list(vcu = mv(H = 15))))
for (s in FL$sampler) ALL_SITES[[s]] <- c(FL[sampler == s]$lat, FL[sampler == s]$lon)
JOB <- CJ(shape = names(SH), sampler = FL$sampler, sorted = FALSE)
JOB[, ugm3_per_gs := unlist(parallel::mclapply(seq_len(nrow(JOB)), function(j) mean(fp_table(ALL_SITES[[JOB$sampler[j]]], U, V, hr, SH[[JOB$shape[j]]]), na.rm = TRUE)/PPB_PER_UGM3, mc.cores = CORES))]
fwrite(JOB[, .(shape, sampler, ugm3_per_gs = signif(ugm3_per_gs, 5))], file.path(OUT, "sampler_footprints.csv"))
FM <- dcast(JOB, sampler ~ shape, value.var = "ugm3_per_gs"); FM <- FM[match(FL$sampler, sampler)]
GS <- 1/TPY_PER_GS   # g/s per t/yr
obs <- setNames(FL$mean_2024_2025_ugm3, FL$sampler); obs18 <- setNames(FL$mean_2018_2026_ugm3, FL$sampler)
score <- function(pr, y) { b0 <- max(0, mean(y - pr)); p <- pr + b0
  list(b0_ugm3 = b0, R2 = 1 - sum((y - p)^2)/sum((y - mean(y))^2), RMSE = sqrt(mean((y - p)^2)), pred_hot_excess = mean(pr[hot]) - mean(pr[low]), obs_hot_excess = mean(y[hot]) - mean(y[low]),
       pred_hot_low_ratio = mean(p[hot])/mean(p[low]), obs_hot_low_ratio = mean(y[hot])/mean(y[low])) }
P66_TRI <- c(p66_tanks_9m = 0.1036, p66_rack_fug = 0.00527, p66_vcu = 0.14515); P66_NEI <- c(p66_tanks_NEIweights_9m = 0.1174, p66_vcu = 1.1304)
NUS <- c(nustar_tanks_9m = 0.4895); NUS_SPLIT <- c(nustar_tanks_9m = 0.2098, nustar_vcu = 0.2797)
QFE <- suncor_m325_fit()$Q_suncor_tpy   # Suncor fixed-effects fit (WebFIRE-based record), read from the Suncor branch output
SUN <- list(uniform_fit = c(suncor_uniform_3m = QFE), uniform_0.73 = c(suncor_uniform_3m = SUNCOR_BZ_REPORTED_TPY), southtanks_fit = c(suncor_southtanks_9m = QFE), southtanks_0.73 = c(suncor_southtanks_9m = SUNCOR_BZ_REPORTED_TPY))
ALLC <- unlist(lapply(names(SUN), function(sn) list(c(SUN[[sn]], P66_TRI, NUS), c(SUN[[sn]], P66_NEI, NUS))), recursive = FALSE)
names(ALLC) <- unlist(lapply(names(SUN), function(sn) paste0("all_Suncor_", sn, c("_P66TRI_NuStar", "_P66NEI_NuStar"))))
INV <- c(list(P66_TRI = P66_TRI, P66_NEI = P66_NEI, NuStar = NUS, NuStar_split = NUS_SPLIT), setNames(SUN, paste0("Suncor_", names(SUN))),
  list(P66_TRI_VCU9m = c(p66_tanks_9m = 0.1036, p66_rack_fug = 0.00527, p66_vcu_H9 = 0.14515), P66_NEI_VCU9m = c(p66_tanks_NEIweights_9m = 0.1174, p66_vcu_H9 = 1.1304)), ALLC)
fwd <- function(q) { pr <- drop(as.matrix(FM[, names(q), with = FALSE]) %*% (q*GS)); setNames(pr, FM$sampler) }
FWD <- rbindlist(lapply(names(INV), function(n) { pr <- fwd(INV[[n]]); rbind(data.table(inventory = n, period = "2024-2025", total_tpy = sum(INV[[n]]), as.data.table(score(pr, obs)), FL10 = pr[["FL10"]], FL7 = pr[["FL7"]], FL1 = pr[["FL1"]]),
  data.table(inventory = n, period = "2018-2026", total_tpy = sum(INV[[n]]), as.data.table(score(pr, obs18))), fill = TRUE) }), fill = TRUE)
FWD[, note := fifelse(grepl("0.73", inventory), sprintf("Suncor reported 0.73 US short tons (ERG Table 3-2, 2022 NEI) = %.3f t/yr", SUNCOR_BZ_REPORTED_TPY), "")]
fwrite(FWD[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "inventory_forward.csv"))
CONTR <- rbindlist(lapply(c("P66_TRI", "P66_NEI", "NuStar", "Suncor_uniform_fit", "Suncor_southtanks_fit"), function(n) data.table(inventory = n, sampler = FM$sampler, ugm3 = fwd(INV[[n]]))))
fwrite(dcast(CONTR, sampler ~ inventory, value.var = "ugm3")[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "inventory_contributions.csv"))
ffit <- function(cols, y) { X <- cbind(b0 = 1, as.matrix(FM[, cols, with = FALSE])); f <- nnls::nnls(X, y); p <- setNames(drop(X %*% f$x), names(y))
  cv <- sapply(seq_along(y), function(i) { g <- nnls::nnls(X[-i, , drop = FALSE], y[-i]); sum(X[i, ]*g$x) })
  data.table(shapes = paste(cols, collapse = " + "), b0_ugm3 = f$x[1], t(setNames(f$x[-1]*TPY_PER_GS, paste0("Q_tpy_", cols))), R2 = 1 - sum((y - p)^2)/sum((y - mean(y))^2),
             RMSE = sqrt(mean((y - p)^2)), LOO_RMSE = sqrt(mean((y - cv)^2)), pred_hot_low_ratio = mean(p[hot])/mean(p[low])) }
SETS <- list("suncor_uniform_3m", "suncor_uniform_20m", "suncor_southtanks_9m", "suncor_southtanks_3m", "suncor_southtanks_15m", "suncor_plant2tanks_9m", "osm_cluster_b_9m",
  "p66_tanks_9m", "p66_tankarea_9m", "p66_rack_fug", "p66_vcu", "p66_vcu_H9", "nustar_tanks_9m", "nustar_tanks_3m", "nustar_tanks_15m", "nustar_vcu",
  c("p66_tanks_9m", "p66_rack_fug", "p66_vcu"), c("suncor_uniform_3m", "suncor_southtanks_9m"),
  c("suncor_uniform_3m", "suncor_southtanks_9m", "p66_tanks_9m", "p66_rack_fug", "p66_vcu", "nustar_tanks_9m"),
  c("suncor_uniform_3m", "suncor_southtanks_9m", "suncor_plant2tanks_9m", "p66_tanks_9m", "p66_rack_fug", "p66_vcu", "nustar_tanks_9m", "nustar_vcu"),
  c("suncor_southtanks_9m", "nustar_tanks_9m"), c("suncor_southtanks_9m", "p66_tanks_9m"), c("nustar_tanks_9m", "p66_tanks_9m"))
FF <- rbindlist(lapply(SETS, function(st) rbind(ffit(st, obs)[, period := "2024-2025"], ffit(st, obs18)[, period := "2018-2026"], fill = TRUE)), fill = TRUE); setcolorder(FF, c("period", "shapes"))
fwrite(FF[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "free_fits.csv"))
S6 <- P66_REF("p66_sources_for_simulation.csv"); N6 <- P66_REF("nustar_sources_for_simulation.csv"); PT <- p66_points("tanks")
PTS <- list(p66_rack_vcu = c(S6[source == "P66_VCU"]$lat, S6[source == "P66_VCU"]$lon), p66_tanks_centroid = c(weighted.mean(PT$lat, PT$w), weighted.mean(PT$lon, PT$w)),
            p66_T1301 = c(39.796023, -104.944956), nustar_tank_centroid = c(N6[source == "NUSTAR_TANKS_AREA"]$lat, N6[source == "NUSTAR_TANKS_AREA"]$lon),
            suncor_southtanks_centroid = c(mean(SH$suncor_southtanks_9m$lat), mean(SH$suncor_southtanks_9m$lon)))
DI <- rbindlist(lapply(names(PTS), function(p) data.table(source = p, sampler = hot, distance_m = sapply(hot, function(s) bearing(PTS[[p]], ALL_SITES[[s]])[["dist"]]))))
fwrite(dcast(DI, source ~ sampler, value.var = "distance_m")[, lapply(.SD, function(x) if (is.numeric(x)) round(x) else x)], file.path(OUT, "distances.csv"))
options(width = 250); print(FWD[period == "2024-2025", .(inventory, total_tpy, b0_ugm3, R2, pred_hot_excess, obs_hot_excess, pred_hot_low_ratio, obs_hot_low_ratio)])
print(FF[period == "2024-2025", !"period"]); print(dcast(DI, source ~ sampler, value.var = "distance_m"))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
