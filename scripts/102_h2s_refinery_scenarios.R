# Step 102: which refinery source can reproduce CM2's Suncor-sector H2S signal? Five competing scenarios (owner's list):
#   A Suncor only; B Phillips 66 tanks only; C P66 loading-rack fugitives only; D Suncor + P66 (tanks, rack) jointly;
#   E Hite + Suncor + P66 (tanks, rack) + asphalt jointly.
# Data: the step 30 Part B frame (2025, 5-min, CM8-scaled regional wind, transport >= 0.8 m/s, CCND sites except CM6 and CM9,
#   CM8 Q1 2025 masked); observations = enhancement (minus centred 6-h 10th percentile) / instrument gain, as ratio_by_site.
# Footprints (R/gaussian.R kernel, R/p66.R): Suncor = uniform over the fence polygon (75 points, 3 m; repo centroid 20 m as a
#   sensitivity), P66 tanks = 19 individual tanks at 9.1 m (TRI-weighted), P66 rack fugitives = rack point at 2 m, Hite and
#   asphalt as the repo. P66 reports no H2S: B and C ask only whether the geometry could produce the signal.
# Refinery sector at each site: hourly wind-from within 30 deg of the bearing to the Suncor fence centroid or the P66 tank
#   centroid. Fit: NNLS of hourly mean observation on hourly mean footprints (no intercept) over CM2's refinery-sector hours
#   (A-D) or all CM2 transport hours (E, which includes Hite and asphalt); every score is on refinery-sector hours.
# Reported per scenario: the rate(s) required to reproduce CM2; the mean predicted vs observed enhancement in each other
#   site's refinery-sector hours; the wind-direction profile (10-deg bins within 60 deg of the refinery bearing) at every site,
#   correlation and normalised RMSE predicted vs observed; 5-fold day-block cross-validation at CM2 (R^2 and sum ratio on the
#   withheld days); footprint correlations (sector hours) at every site.
# Outputs: results/refinery_scenarios/ (fits.csv, other_sites.csv, profiles.csv, profile_scores.csv, cv.csv, fp_correlations.csv).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time()
OUT <- file.path(RESULTS, "refinery_scenarios"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
P <- load_panel(); t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
i2 <- match(as.numeric(t2), as.numeric(P$t)); W <- regional_wind(P, t2); U <- W$U; V <- W$V; hr <- mst_hour(t2); day <- day_of(t2)
S <- setdiff(SITE_LIST, c("CM6", "CM9")); enh <- enhancement(P$h2s[i2, S, drop = FALSE]); sp <- sqrt(U^2 + V^2)
mask <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; cm8 <- !(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST))
SUN <- suncor_fence_points(3); SUNC20 <- data.table(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], H = 20, w = 1)
PT <- p66_points("tanks"); PR <- p66_points("rack_fug")
CEN <- list(Suncor = c(mean(SUN$lat), mean(SUN$lon)), P66 = c(weighted.mean(PT$lat, PT$w), weighted.mean(PT$lon, PT$w)))
FPS <- parallel::mclapply(S, function(s) { f <- footprint(s, U, V, hr, HITE_SPLIT); a <- footprint(s, U, V, hr, ASPHALT_SPLIT)
  list(Hite = f, Asphalt = a, Suncor = fp_table(SITES[[s]], U, V, hr, SUN), Suncor_c20 = fp_table(SITES[[s]], U, V, hr, SUNC20),
       P66_tanks = fp_table(SITES[[s]], U, V, hr, PT), P66_rack = fp_table(SITES[[s]], U, V, hr, PR)) }, mc.cores = 8); names(FPS) <- S
# hourly rows = hour-end stamps (R/hourly.R hour_end(): the published value and the footprint of the trailing-hour wind there are clock-hour
# means; averaging the 12 stamps again was a two-hour smoothing; code audit 27 Dec 2026)
hid <- as.integer(floor((as.numeric(t2) - 1)/3600))
H <- rbindlist(lapply(S, function(s) { o <- enh[, s]/site_gain(s, t2); m <- mask & hour_end(t2) & is.finite(o) & is.finite(FPS[[s]]$Hite); if (s == "CM8") m <- m & cm8
  d <- data.table(site = s, h = hid[m], day = day[m], o = o[m], U = U[m], V = V[m]); for (k in names(FPS[[s]])) d[[k]] <- FPS[[s]][[k]][m]
  d[, c(list(n = .N, day = day[1]), lapply(.SD, mean)), by = .(site, h), .SDcols = c("o", "U", "V", names(FPS[[s]]))][n >= 1] }))
H[, wf := wind_from(U, V)]
BR <- rbindlist(lapply(S, function(s) data.table(site = s, b_suncor = bearing(SITES[[s]], CEN$Suncor)[["bearing"]], b_p66 = bearing(SITES[[s]], CEN$P66)[["bearing"]],
  d_suncor_m = bearing(SITES[[s]], CEN$Suncor)[["dist"]], d_p66_m = bearing(SITES[[s]], CEN$P66)[["dist"]], b_hite = bearing(SITES[[s]], SOURCES$HiteMain[1:2])[["bearing"]])))
H <- BR[H, on = "site"]; H[, sector := abs(angdiff(wf, b_suncor)) <= 30 | abs(angdiff(wf, b_p66)) <= 30]
H[, b_ref := (b_suncor + angdiff(b_p66, b_suncor)/2) %% 360]
print(BR); print(H[, .(hours = .N, sector_hours = sum(sector)), by = site])
SCEN <- list(A_Suncor_only = "Suncor", B_P66_tanks_only = "P66_tanks", C_P66_rack_fugitives_only = "P66_rack", D_Suncor_P66 = c("Suncor", "P66_tanks", "P66_rack"),
             E_Hite_Suncor_P66 = c("Hite", "Suncor", "P66_tanks", "P66_rack", "Asphalt"))
SCEN_c20 <- lapply(SCEN, function(x) sub("^Suncor$", "Suncor_c20", x)); names(SCEN_c20) <- paste0(names(SCEN), "_suncor_centroid20m")
ALLS <- c(SCEN, SCEN_c20[c(1, 4, 5)])
fitq <- function(d, cols) { f <- nnls::nnls(as.matrix(d[, cols, with = FALSE]), d$o); setNames(f$x, cols) }
pred <- function(d, q) drop(as.matrix(d[, names(q), with = FALSE]) %*% q)
r2 <- function(o, p) 1 - sum((o - p)^2)/sum((o - mean(o))^2)
C2 <- H[site == "CM2" & sector == TRUE]; C2all <- H[site == "CM2"]
CM2d <- function(sn) if (sn %like% "^E_") C2all else C2      # E (with Hite and asphalt) is fitted on all CM2 transport hours
FIT <- rbindlist(lapply(names(ALLS), function(sn) { q <- fitq(CM2d(sn), ALLS[[sn]]); p <- pred(C2, q)
  data.table(scenario = sn, t(setNames(q*TPY_PER_GS, paste0("Q_tpy_", names(q)))), Q_refinery_tpy = sum(q[intersect(names(q), c("Suncor", "Suncor_c20", "P66_tanks", "P66_rack"))])*TPY_PER_GS,
             fit_hours = nrow(CM2d(sn)), cm2_sector_hours = nrow(C2), cm2_R2 = r2(C2$o, p), cm2_cor = cor(C2$o, p), cm2_pred_over_obs = sum(p)/sum(C2$o)) }), fill = TRUE)
QS <- lapply(names(ALLS), function(sn) fitq(CM2d(sn), ALLS[[sn]])); names(QS) <- names(ALLS)
OTH <- rbindlist(lapply(names(ALLS), function(sn) H[sector == TRUE, { p <- pred(.SD, QS[[sn]]); .(sector_hours = .N, obs_mean_ppb = mean(o), pred_mean_ppb = mean(p), pred_over_obs = sum(p)/sum(o), cor = cor(o, p)) }, by = site][, scenario := sn]))
PR_ <- rbindlist(lapply(names(ALLS), function(sn) { d <- H[abs(angdiff(wf, b_ref)) <= 60]; d[, p := pred(d, QS[[sn]])]
  d[, .(n = .N, obs = mean(o), pred = mean(p)), by = .(site, bin = (wf %/% 10)*10 + 5)][n >= 10][, scenario := sn] }))
PSC <- PR_[, .(bins = .N, profile_cor = cor(obs, pred), profile_nrmse = sqrt(mean((obs - pred)^2))/mean(obs)), by = .(scenario, site)]
set.seed(20261218); dd <- unique(H[site == "CM2"]$day); fold <- setNames(sample(rep(1:5, length.out = length(dd))), dd)
CV <- rbindlist(lapply(names(ALLS), function(sn) { z <- rbindlist(lapply(1:5, function(k) { dset <- CM2d(sn); tr <- dset[fold[as.character(day)] != k]; te <- dset[fold[as.character(day)] == k]; q <- fitq(tr, ALLS[[sn]]); p <- pred(te, q)
  data.table(fold = k, o = te$o, p = p, sector = te$sector) })); z <- z[sector == TRUE]; data.table(scenario = sn, cv_R2 = r2(z$o, z$p), cv_cor = cor(z$o, z$p), cv_pred_over_obs = sum(z$p)/sum(z$o), cv_rmse_ppb = sqrt(mean((z$o - z$p)^2))) }))
FC <- rbindlist(lapply(S, function(s) { d <- H[site == s & sector == TRUE]; cm <- cor(d[, .(Suncor, Suncor_c20, P66_tanks, P66_rack, Hite)])
  data.table(site = s, pair = c("Suncor~P66_tanks", "Suncor~P66_rack", "P66_tanks~P66_rack", "Suncor_c20~P66_tanks", "Suncor~Hite"),
             r = c(cm["Suncor", "P66_tanks"], cm["Suncor", "P66_rack"], cm["P66_tanks", "P66_rack"], cm["Suncor_c20", "P66_tanks"], cm["Suncor", "Hite"])) }))
sg <- function(x) x[, lapply(.SD, function(v) if (is.numeric(v)) signif(v, 4) else v)]
fwrite(sg(FIT), file.path(OUT, "fits.csv")); fwrite(sg(OTH), file.path(OUT, "other_sites.csv")); fwrite(sg(PR_), file.path(OUT, "profiles.csv"))
fwrite(sg(PSC), file.path(OUT, "profile_scores.csv")); fwrite(sg(CV), file.path(OUT, "cv.csv")); fwrite(sg(FC), file.path(OUT, "fp_correlations.csv")); fwrite(sg(BR), file.path(OUT, "bearings.csv"))
options(width = 250); print(sg(FIT)); print(sg(CV)); print(dcast(sg(OTH), site ~ scenario, value.var = "pred_over_obs")); print(dcast(sg(PSC), site ~ scenario, value.var = "profile_cor")); print(dcast(sg(FC), site ~ pair, value.var = "r"))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
