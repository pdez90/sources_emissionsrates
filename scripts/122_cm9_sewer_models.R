# Step 122: CM9 and the Metro interceptor sewer: four competing source models (owner's review, 18 Dec 2026).
# CM9 stays out of every primary inversion; this is a source-discovery test.
# Data: step-106 hourly frame, Apr-Dec 2025, transport hours (regional wind >= 0.8 m/s; the steady plume has no meaning in
# stagnation), every CCND site, y = max(enhancement, 0) (gain-corrected, as step 119). Steady plume = R/gaussian.R footprint.
# Candidate sources (all 1 m release, equal emission per element):
#   Hite   = HiteMain/HiteNorth split (HITE_SPLIT), 3 m, as every estimate;
#   Struct = Metro sewer devices (data/reference/metro_gis) within +-15 deg of CM9's signal bearing (step 119) and 3 km of CM9,
#            merged into locations 30 m apart (siphon structures carry many device records), one rate shared by all locations;
#   Line   = the Platte River interceptor as a line source, traced through Metro's PLATTE RIVER devices (the service publishes
#            no line geometry, README) in along-river order, every 100 m, within 6 km of CM9 and > 400 m from Hite's points.
# Every model also carries Suncor and the asphalt plants (non-negative nuisance rates) and one intercept per site.
#   (0) baseline: nuisance only; (a) Hite; (b) Struct; (c) Hite + Struct; (d) Hite + Line.
# Held-out test: 5-fold CV over calendar-week blocks (seed 122); fits by NNLS on all training rows; held-out MSE at CM9 and at
# the other monitors (pooled and by site). Two fitting variants: with CM9 in the fit, and without it (other monitors only,
# then CM9 is fully out of sample). Week-block bootstrap (1000) of held-out MSE differences against (a). Full-data rates with a
# week-block bootstrap (200).
# Synthetic check first (same winds, hours and sites): truth T0 = Hite only, T1 = Hite + Line, T2 = Hite + Struct, at the
# rates fitted to the real data by (a) and by (d)/(c) (a floor of 1 t/yr for the planted sewer source if the fit gives less),
# plus noise = the real-data residuals of model (a) shifted by a random whole number of weeks within each site. Each truth is
# generated with the measured wind and with the wind direction rotated by a per-day N(0, 15 deg) or N(0, 30 deg) error, then fitted with the
# measured wind. 40 replicates each. Reports how often each model wins held-out (other monitors; all monitors; CM9), the held-out gain of
# each sewer model over (a) as a share of the baseline MSE (synthetic_gains.csv, to set against the real gain), and recovered rates.
# Env: S122_NREP (40), S122_NBOOT (1000).
# Outputs: results/cm9_sewer_models/{sources.csv, cv_by_site.csv, cv_summary.csv, cv_differences.csv, rates.csv,
#          synthetic_wins.csv, synthetic_gains.csv, synthetic_rates.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "cm9_sewer_models"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("S122_NREP", "40")); NBOOT <- as.integer(envpath("S122_NBOOT", "1000"))
r3 <- function(D) D[, lapply(setNames(names(.SD), names(.SD)), function(k) { x <- .SD[[k]]; if (k %in% c("lat", "lon")) round(x, 6) else if (is.double(x)) signif(x, 4) else x })]
H <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025" & t >= as.POSIXct("2025-04-01 01:00:00", tz = TZ_MST)]
H <- H[is.finite(enh) & is.finite(u) & is.finite(v) & regime != "stagnation"]; H[, y := pmax(enh, 0)]
H[, wk := as.integer(format(t - 1, "%U", tz = TZ_MST))]; H[, dayk := as.integer(as.Date(t - 1, tz = TZ_MST))]
SITES <- sort(unique(H$site)); cat("rows", nrow(H), "sites", paste(SITES, collapse = " "), "\n")
# ---------------- candidate sources ----------------
BRG <- fread(file.path(RESULTS, "cm9_signal", "summary.csv"))[item == "refined bearing (deg from N)"]$value
cm9 <- ALL_SITES$CM9; ll2xy <- function(lat, lon) xy(lat, lon); xy2ll <- function(x, y) cbind(39.81 + y/110540, -104.94 + x/(111320*cos(39.81*pi/180)))
dv <- jsonlite::fromJSON(file.path(REPO, "data", "reference", "metro_gis", "metro_sewer_devices.geojson"), simplifyVector = FALSE)$features
DV <- rbindlist(lapply(dv, function(f) data.table(type = f$properties$ASSETTYPE_name, icp = if (is.null(f$properties$INTERCEPTOR_name)) NA_character_ else trimws(f$properties$INTERCEPTOR_name),
  lat = f$geometry$coordinates[[2]], lon = f$geometry$coordinates[[1]])))
bd <- t(sapply(seq_len(nrow(DV)), function(i) bearing(cm9, c(DV$lat[i], DV$lon[i])))); DV[, `:=`(brg = bd[, 1], dist = bd[, 2])]
merge30 <- function(D) { p <- ll2xy(D$lat, D$lon); cl <- cutree(hclust(dist(p), "complete"), h = 30)
  D[, cl := cl][, .(lat = mean(lat), lon = mean(lon), n_devices = .N, types = paste(unique(type), collapse = "; "), icp = paste(unique(icp), collapse = "; ")), by = cl] }
ST <- merge30(DV[abs(angdiff(brg, BRG)) <= 15 & dist <= 3000])
hp <- do.call(rbind, SOURCES[c("HiteMain", "HiteNorth", "HitePoint")]); hxy <- ll2xy(hp[, 1], hp[, 2])
PR <- DV[icp == "PLATTE RIVER" & dist <= 6500]; pxy <- ll2xy(PR$lat, PR$lon)
# order along the river: greedy nearest-neighbour chain from the southern end (largest gap allowed 600 m, else the chain breaks)
ord <- integer(0); left <- seq_len(nrow(PR)); cur <- which.min(PR$lat); segs <- list(); seg <- cur; left <- setdiff(left, cur)
while (length(left)) { d2 <- sqrt((pxy[left, 1] - pxy[cur, 1])^2 + (pxy[left, 2] - pxy[cur, 2])^2); j <- left[which.min(d2)]
  if (min(d2) > 600) { segs[[length(segs) + 1]] <- seg; seg <- j } else seg <- c(seg, j); cur <- j; left <- setdiff(left, j) }
segs[[length(segs) + 1]] <- seg
dens <- function(P) { if (nrow(P) < 2) return(P); L <- c(0, cumsum(sqrt(rowSums(diff(P)^2)))); s <- seq(0, max(L), by = 100); cbind(approx(L, P[, 1], s)$y, approx(L, P[, 2], s)$y) }
LXY <- do.call(rbind, lapply(segs, function(s) dens(pxy[s, , drop = FALSE])))
dH <- apply(LXY, 1, function(p) min(sqrt((hxy[, 1] - p[1])^2 + (hxy[, 2] - p[2])^2))); dC <- sqrt(rowSums((LXY - matrix(ll2xy(cm9[1], cm9[2]), nrow(LXY), 2, byrow = TRUE))^2))
LXY <- LXY[dH > 400 & dC <= 6000, , drop = FALSE]; LL <- xy2ll(LXY[, 1], LXY[, 2])
SRC <- rbind(data.table(group = "Struct", lat = ST$lat, lon = ST$lon, n_devices = ST$n_devices, note = ST$types),
             data.table(group = "Line", lat = LL[, 1], lon = LL[, 2], n_devices = NA_integer_, note = "Platte River interceptor, 100 m element"))
SRC[, c("brg_from_cm9", "dist_from_cm9") := as.data.table(t(sapply(seq_len(.N), function(i) bearing(cm9, c(lat[i], lon[i])))))]
fwrite(r3(copy(SRC)), file.path(OUT, "sources.csv"))
cat(sprintf("bearing %.1f; Struct locations %d (%d devices); Line elements %d (%d chain segments)\n", BRG, nrow(ST), sum(ST$n_devices), nrow(LL), length(segs)))
# ---------------- footprints ----------------
group_fp <- function(site, U, V, hr, g) {
  P <- SRC[group == g]; nm <- paste0("tmp_", seq_len(nrow(P))); for (i in seq_along(nm)) SOURCES[[nm[i]]] <<- c(P$lat[i], P$lon[i], 1)
  on.exit(for (n in nm) SOURCES[[n]] <<- NULL); footprint(site, U, V, hr, setNames(as.list(rep(1/length(nm), length(nm))), nm)) }
fps <- function(U, V) { F <- matrix(0, nrow(H), 5, dimnames = list(NULL, c("Hite", "Suncor", "Asphalt", "Struct", "Line")))
  for (s in SITES) { k <- which(H$site == s); u <- U[k]; v <- V[k]; hr <- H$hr[k]
    F[k, "Hite"] <- footprint(s, u, v, hr, HITE_SPLIT); F[k, "Suncor"] <- footprint(s, u, v, hr, list(Suncor = 1))
    F[k, "Asphalt"] <- footprint(s, u, v, hr, ASPHALT_SPLIT); F[k, "Struct"] <- group_fp(s, u, v, hr, "Struct"); F[k, "Line"] <- group_fp(s, u, v, hr, "Line") }
  F }
F <- fps(H$u, H$v); cat("footprints done\n")
MODELS <- list(`0 baseline` = character(0), `a Hite` = "Hite", `b Struct` = "Struct", `c Hite+Struct` = c("Hite", "Struct"), `d Hite+Line` = c("Hite", "Line"))
SI <- model.matrix(~ 0 + factor(H$site, levels = SITES)); colnames(SI) <- SITES
X_of <- function(F, m) cbind(SI, F[, c("Suncor", "Asphalt", MODELS[[m]]), drop = FALSE])
fitm <- function(X, y, k) { f <- nnls::nnls(X[k, , drop = FALSE], y[k]); setNames(f$x, colnames(X)) }
set.seed(122); WK <- sort(unique(H$wk)); fold_of <- setNames(sample(rep(1:5, length.out = length(WK))), WK); H[, fold := fold_of[as.character(wk)]]
cvpred <- function(F, y, train_sites = SITES) { P <- matrix(NA_real_, nrow(H), length(MODELS), dimnames = list(NULL, names(MODELS)))
  for (m in names(MODELS)) { X <- X_of(F, m); for (fo in 1:5) { k <- which(H$fold != fo & H$site %in% train_sites); b <- fitm(X, y, k); o <- which(H$fold == fo); P[o, m] <- X[o, ] %*% b } }
  P }
summ <- function(P, y, sites_other) { E <- (P - y)^2
  data.table(model = names(MODELS), mse_cm9 = colMeans(E[H$site == "CM9", , drop = FALSE]), mse_other = colMeans(E[H$site %in% sites_other, , drop = FALSE]), mse_all = colMeans(E)) }
OTH <- setdiff(SITES, "CM9")
# ---------------- synthetic check ----------------
Xd <- X_of(F, "d Hite+Line"); Xc <- X_of(F, "c Hite+Struct"); Xa <- X_of(F, "a Hite"); all_k <- seq_len(nrow(H))
ba <- fitm(Xa, H$y, all_k); bd_ <- fitm(Xd, H$y, all_k); bc <- fitm(Xc, H$y, all_k)
res_a <- H$y - Xa %*% ba
TRUTH <- list(T0_Hite = c(Hite = ba[["Hite"]]),
              T1_HiteLine = c(Hite = bd_[["Hite"]], Line = max(bd_[["Line"]], 1/TPY_PER_GS)),
              T2_HiteStruct = c(Hite = bc[["Hite"]], Struct = max(bc[["Struct"]], 1/TPY_PER_GS)))
nuis_part <- function(FF) SI %*% ba[SITES] + FF[, "Suncor"] * ba[["Suncor"]] + FF[, "Asphalt"] * ba[["Asphalt"]]
daylist <- sort(unique(H$dayk)); SW <- list(); SR <- list()
for (sg in c(0, 15, 30)) for (r in seq_len(NREP)) {
  set.seed(1000*sg + r)
  if (sg > 0) { rot <- setNames(rnorm(length(daylist), 0, sg), daylist)[as.character(H$dayk)] * pi/180
    U2 <- H$u*cos(rot) + H$v*sin(rot); V2 <- -H$u*sin(rot) + H$v*cos(rot); FT <- fps(U2, V2) } else FT <- F
  noise <- numeric(nrow(H)); for (s in SITES) { k <- which(H$site == s); sh <- sample(7*24*(1:8), 1); noise[k] <- res_a[k][((seq_along(k) - 1 + sh) %% length(k)) + 1] }
  for (tn in names(TRUTH)) { tr <- TRUTH[[tn]]; ys <- as.vector(nuis_part(FT) + FT[, names(tr), drop = FALSE] %*% tr + noise)
    P <- cvpred(F, ys); S <- summ(P, ys, OTH)
    SW[[length(SW) + 1]] <- data.table(truth = tn, wind_error_deg = sg, rep = r, win_other = S$model[which.min(S$mse_other)], win_all = S$model[which.min(S$mse_all)],
      win_cm9 = S$model[which.min(S$mse_cm9)], gain_other_b = (S$mse_other[2] - S$mse_other[3])/S$mse_other[1], gain_other_c = (S$mse_other[2] - S$mse_other[4])/S$mse_other[1],
      gain_other_d = (S$mse_other[2] - S$mse_other[5])/S$mse_other[1], gain_cm9_c = (S$mse_cm9[2] - S$mse_cm9[4])/S$mse_cm9[1], gain_cm9_d = (S$mse_cm9[2] - S$mse_cm9[5])/S$mse_cm9[1])
    for (m in names(MODELS)[-1]) { b <- fitm(X_of(F, m), ys, all_k)
      SR[[length(SR) + 1]] <- data.table(truth = tn, wind_error_deg = sg, rep = r, model = m, Hite = if ("Hite" %in% names(b)) b[["Hite"]]*TPY_PER_GS else NA,
        Struct = if ("Struct" %in% names(b)) b[["Struct"]]*TPY_PER_GS else NA, Line = if ("Line" %in% names(b)) b[["Line"]]*TPY_PER_GS else NA) } }
  cat("synthetic", sg, r, "\n") }
SW <- rbindlist(SW); SR <- rbindlist(SR)
WIN <- rbind(SW[, .(criterion = "held-out other monitors", winner = win_other), by = .(truth, wind_error_deg, rep)],
             SW[, .(criterion = "held-out all monitors", winner = win_all), by = .(truth, wind_error_deg, rep)],
             SW[, .(criterion = "held-out CM9", winner = win_cm9), by = .(truth, wind_error_deg, rep)])[, .N, by = .(truth, wind_error_deg, criterion, winner)][, share := N/NREP][order(truth, wind_error_deg, criterion, -N)]
TRT <- rbindlist(lapply(names(TRUTH), function(tn) data.table(truth = tn, source = names(TRUTH[[tn]]), true_t_per_yr = TRUTH[[tn]]*TPY_PER_GS)))
REC <- melt(SR, id.vars = c("truth", "wind_error_deg", "rep", "model"), variable.name = "source", value.name = "t_per_yr")[is.finite(t_per_yr)][,
  .(median = median(t_per_yr), p05 = quantile(t_per_yr, .05), p95 = quantile(t_per_yr, .95)), by = .(truth, wind_error_deg, model, source)]
REC <- merge(REC, TRT, by = c("truth", "source"), all.x = TRUE)
GN <- SW[, .(gain_other_b_med = median(gain_other_b), gain_other_c_med = median(gain_other_c), gain_other_c_p95 = quantile(gain_other_c, .95), gain_other_d_med = median(gain_other_d),
  gain_other_d_p95 = quantile(gain_other_d, .95), gain_cm9_c_med = median(gain_cm9_c), gain_cm9_c_p95 = quantile(gain_cm9_c, .95), gain_cm9_d_med = median(gain_cm9_d), gain_cm9_d_p95 = quantile(gain_cm9_d, .95)), by = .(truth, wind_error_deg)]
fwrite(r3(GN), file.path(OUT, "synthetic_gains.csv")); print(GN)
fwrite(WIN, file.path(OUT, "synthetic_wins.csv")); fwrite(r3(REC), file.path(OUT, "synthetic_rates.csv"))
options(width = 220); print(WIN); print(REC[order(truth, wind_error_deg, model, source)])
# ---------------- real data ----------------
CV <- list(); DIF <- list(); BS <- list()
wb <- split(seq_len(nrow(H)), H$wk)
for (variant in c("fit with CM9", "fit without CM9")) {
  P <- cvpred(F, H$y, if (variant == "fit with CM9") SITES else OTH); E <- (P - H$y)^2
  CV[[variant]] <- rbind(data.table(variant, site = "CM9", t(colMeans(E[H$site == "CM9", ]))), data.table(variant, site = "other (pooled)", t(colMeans(E[H$site %in% OTH, ]))),
    rbindlist(lapply(OTH, function(s) data.table(variant, site = s, t(colMeans(E[H$site == s, , drop = FALSE]))))))
  set.seed(7); for (b in seq_len(NBOOT)) { k <- unlist(wb[sample(length(wb), length(wb), TRUE)], use.names = FALSE); kc <- k[H$site[k] == "CM9"]; ko <- k[H$site[k] != "CM9"]
    BS[[length(BS) + 1]] <- data.table(variant, b, model = names(MODELS), d_cm9 = colMeans(E[kc, ]) - mean(E[kc, "a Hite"]), d_other = colMeans(E[ko, ]) - mean(E[ko, "a Hite"])) }
  DIF[[variant]] <- data.table(variant, model = names(MODELS), d_cm9 = colMeans(E[H$site == "CM9", ]) - mean(E[H$site == "CM9", "a Hite"]),
    d_other = colMeans(E[H$site %in% OTH, ]) - mean(E[H$site %in% OTH, "a Hite"]))
}
CV <- rbindlist(CV); BS <- rbindlist(BS); DIF <- rbindlist(DIF)
CI <- BS[, .(d_cm9_lo = quantile(d_cm9, .025), d_cm9_hi = quantile(d_cm9, .975), p_cm9_better_than_a = mean(d_cm9 < 0),
  d_other_lo = quantile(d_other, .025), d_other_hi = quantile(d_other, .975), p_other_better_than_a = mean(d_other < 0)), by = .(variant, model)]
DIF <- merge(DIF, CI, by = c("variant", "model"))
CVL <- melt(CV, id.vars = c("variant", "site"), variable.name = "model", value.name = "heldout_mse")
CVL[, skill_vs_baseline := 1 - heldout_mse/heldout_mse[model == "0 baseline"], by = .(variant, site)]
fwrite(r3(CVL), file.path(OUT, "cv_by_site.csv")); fwrite(r3(DIF), file.path(OUT, "cv_differences.csv"))
fwrite(r3(CVL[site %in% c("CM9", "other (pooled)")]), file.path(OUT, "cv_summary.csv"))
# full-data rates with week-block bootstrap
RT <- rbindlist(lapply(names(MODELS)[-1], function(m) { X <- X_of(F, m); b0 <- fitm(X, H$y, all_k)
  set.seed(9); B <- replicate(200, { k <- unlist(wb[sample(length(wb), length(wb), TRUE)], use.names = FALSE); fitm(X, H$y, k) })
  src <- c("Suncor", "Asphalt", MODELS[[m]]); data.table(model = m, source = src, t_per_yr = b0[src]*TPY_PER_GS,
    lo = apply(B[src, , drop = FALSE], 1, quantile, .025)*TPY_PER_GS, hi = apply(B[src, , drop = FALSE], 1, quantile, .975)*TPY_PER_GS) }))
fwrite(r3(RT), file.path(OUT, "rates.csv"))
print(dcast(CVL[site %in% c("CM9", "other (pooled)")], variant + site ~ model, value.var = "skill_vs_baseline")); print(DIF); print(RT)
print(dcast(CVL[variant == "fit with CM9"], site ~ model, value.var = "skill_vs_baseline"))
