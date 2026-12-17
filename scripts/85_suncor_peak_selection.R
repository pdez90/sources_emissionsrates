# Step 85 (review item H): does the peak-selection inflation found for Hite (step 55) also apply to Suncor? Same van record,
# HRRR wind and Toxics-paper chain (R/mobile_osse.R), with the source point moved to the Suncor refinery (SOURCES$Suncor,
# release height 20 m in the truth kernel; the chain keeps its 12.2 m). Pollutants: H2S and benzene. Benzene is carried on a
# mass-equivalent H2S scale (ppb x 78.11/34.08) so the H2S-based kernels and P08 constants return benzene t/yr; the chain's
# 1-ppb peak test is then applied on that scale (a stricter threshold than 1 ppb benzene; noted).
# Estimators (all van days, Suncor geometry):
#   peak         the P06-P08 chain (mean of kept encounter Q)
#   plume_cond   plume-conditioned ratio: sum of excess over plume-flagged points within 20 deg of the Suncor axis, 0.4-4 km,
#                over the sum of the repo kernel at those points
#   zeros        zeros-retained mean plume: every axis point (step 55 mean_plume), and off-axis corrected
# Real data: each estimator on the real H2S and benzene. Simulation: truth Q_T (H2S 7.32 t/yr, the network estimate; benzene
# 5 t/yr) x (repo kernel at the van with AR(1) wind error 15 deg + 10 deg meander, speed SD 0.3, filaments as step-55 M3) over
# the same pollutant's real van record circularly shifted within each van day (step 55 carrier), rounded to the instrument step
# (H2S integer ppb; benzene 0.1 ppb). Inflation = estimate / Q_T, compared with Hite's step-55 M3 values.
# Env: SPS_NREP (20), SPS_CORES (4). Outputs: results/suncor_peak/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R")); source(TOX_P00)
OUT <- file.path(RESULTS, "suncor_peak"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("SPS_NREP", "20")); CORES <- as.integer(envpath("SPS_CORES", "4")); T0 <- Sys.time()
WWTF <- c(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2])                  # the chain's source point -> Suncor
SUN <- list(Suncor = 1); MWR <- 78.11/34.08
e <- new.env(); load(file.path(dirname(RAW_MOBILE), "mobile_hrrr.RData"), e); D <- as.data.table(e$res); rm(e); gc()
D <- D[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S = as.numeric(H2S_raw), BZ = as.numeric(Benzene)*MWR,
           u10 = as.numeric(u10), v10 = as.numeric(v10), windspd = as.numeric(windspd), winddir = as.numeric(winddir), hpbl = as.numeric(hpbl),
           tcdc = as.numeric(tcdc), Temperature_F = as.numeric(Temperature_F), Pressure_mb = as.numeric(Pressure_mb))]
setorder(D, AssetSiteDay, date); D[, grp := AssetSiteDay]
D[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]))]
D[, Stab := determine_stability_class_daytime(windspd, pmin(pmax(tcdc, 0), 100))]
D[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := mst_hour(t, 0)]
D[, fp_model := fp_points(Latitude, Longitude, u10, v10, hr, parts = SUN)]
cat(sprintf("rows %d; within 0.4-4 km of Suncor %d; H2S finite %d; benzene finite %d\n", nrow(D), sum(D$dist_wwtp >= 0.4 & D$dist_wwtp <= 4), sum(is.finite(D$H2S)), sum(is.finite(D$BZ))))
plume_cond <- function(S) { ax <- S$dist_wwtp >= 0.4 & S$dist_wwtp <= 4 & abs(((S$winddir - S$wfd + 180) %% 360) - 180) <= 20 & S$plume %in% TRUE & is.finite(S$fp_model) & S$fp_model > 0
  sum(S$obs[ax] - S$base[ax])/sum(S$fp_model[ax])*TPY_PER_GS }
estim <- function(S) { S <- add_baseline(S, "obs"); pk <- peak_pipeline(S, "obs"); mp <- mean_plume(S, "obs")
  data.table(n_kept = pk$n_kept, peak = if (pk$n_kept) mean(pk$Q) else NA_real_, plume_cond = plume_cond(S), zeros = mp[["ratio"]], zeros_offaxis = mp[["ratio_offaxis_corrected"]]) }
cols <- c("grp", "Asset", "date", "dist_wwtp", "wfd", "winddir", "windspd", "hpbl", "Stab", "Temperature_F", "Pressure_mb", "fp_model")
REAL <- rbindlist(lapply(c(H2S = "H2S", benzene = "BZ"), function(v) estim(D[, ..cols][, obs := D[[v]]])), idcol = "pollutant"); print(REAL)
gidx <- split(seq_len(nrow(D)), D$grp)
ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }
TRUTH <- c(H2S = 7.32, benzene = 5); STEP <- c(H2S = 1, benzene = 0.1*MWR); VAR <- c(H2S = "H2S", benzene = "BZ")
one_rep <- function(r) { set.seed(8500 + r); n <- nrow(D); dirE <- spdE <- fI <- fA <- numeric(n); lagv <- integer(length(gidx))
  for (g in seq_along(gidx)) { ix <- gidx[[g]]; m <- length(ix); dirE[ix] <- ar1(m, 0.8^(1/3600), 15) + ar1(m, exp(-1/300), 10); spdE[ix] <- ar1(m, 0.8^(1/3600), 0.3)
    fI[ix] <- ar1(m, exp(-1/10), 1); fA[ix] <- ar1(m, exp(-1/5), 1); lagv[g] <- if (m > 7200) sample(1800:(m - 1800), 1) else max(1, m %/% 2) }
  F <- as.numeric(fI > qnorm(1 - 0.6))/0.6*exp(0.6*fA - 0.18); W <- rotate_wind(D$u10, D$v10, dirE, exp(spdE))
  fpt <- fp_points(D$Latitude, D$Longitude, W$U, W$V, D$hr, parts = SUN)
  rbindlist(lapply(names(TRUTH), function(p) { x <- D[[VAR[p]]]; car <- rep(NA_real_, n)
    for (g in seq_along(gidx)) { ix <- gidx[[g]]; m <- length(ix); y <- x[ix][((seq_len(m) - 1 + lagv[g]) %% m) + 1]; y[!is.finite(y)] <- median(x[ix], na.rm = TRUE); car[ix] <- y }
    cc <- TRUTH[[p]]/TPY_PER_GS*fpt*F; cc[!is.finite(cc)] <- 0; obs <- round((car + cc)/STEP[[p]])*STEP[[p]]; obs[!is.finite(x)] <- NA
    cbind(pollutant = p, rep = r, Q_true = TRUTH[[p]], estim(D[, ..cols][, obs := obs])) })) }
SIM <- rbindlist(parallel::mclapply(seq_len(NREP), function(r) tryCatch(one_rep(r), error = function(e) data.table(pollutant = "ERROR", err = conditionMessage(e))), mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
if ("err" %in% names(SIM)) print(unique(SIM[!is.na(err), err])); SIM <- SIM[pollutant != "ERROR"]
fwrite(SIM, file.path(OUT, "suncor_peak_sim.csv"))
q <- function(x, p) quantile(x, p, na.rm = TRUE, names = FALSE)
SUMM <- melt(SIM, id.vars = c("pollutant", "rep", "Q_true", "n_kept"), measure.vars = c("peak", "plume_cond", "zeros", "zeros_offaxis"), variable.name = "estimator")[
  , .(inflation_median = median(value/Q_true, na.rm = TRUE), p05 = q(value/Q_true, .05), p95 = q(value/Q_true, .95), share_reps_with_value = mean(is.finite(value)), kept_median = median(n_kept)), by = .(pollutant, estimator)]
H <- fread(file.path(RESULTS, "mobile_osse", "mobile_osse_summary.csv"))[scenario == "M3_filaments"]
SUMM <- rbind(SUMM, data.table(pollutant = "H2S (Hite, step 55 M3)", estimator = c("peak", "zeros", "zeros_offaxis"),
  inflation_median = c(H$peak_ratio_median, H$meanplume_ratio_median, H$meanplume_offaxis_ratio_median), p05 = c(H$peak_ratio_p05, H$meanplume_p05, NA), p95 = c(H$peak_ratio_p95, H$meanplume_p95, NA),
  share_reps_with_value = c(1 - H$frac_reps_no_plume, 1, 1), kept_median = H$kept_median), fill = TRUE)
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(REAL), file.path(OUT, "suncor_peak_real.csv")); fwrite(num(SUMM), file.path(OUT, "suncor_peak_inflation.csv")); print(num(SUMM))
record("suncor_peak", h2s_peak_real = REAL[pollutant == "H2S"]$peak, h2s_zeros_real = REAL[pollutant == "H2S"]$zeros, bz_peak_real = REAL[pollutant == "benzene"]$peak,
       h2s_peak_inflation = SUMM[pollutant == "H2S" & estimator == "peak"]$inflation_median, bz_peak_inflation = SUMM[pollutant == "benzene" & estimator == "peak"]$inflation_median,
       h2s_plumecond_inflation = SUMM[pollutant == "H2S" & estimator == "plume_cond"]$inflation_median, nrep = NREP)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
