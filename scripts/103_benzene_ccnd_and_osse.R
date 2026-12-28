# Step 103 (benzene part of analysis B, steps 2-3): can the transport model tell Suncor, Phillips 66 and the NuStar terminal
# apart with benzene, and does that carry over to H2S?
# Frame: Apr-Dec 2025 (Q1 2025 dropped: its CCND wind sheets have unusable timestamps, step 104), CM8-scaled regional wind,
#   5-min, transport >= 0.8 m/s. Shapes as step 101 (R/p66.R): Suncor uniform fence (3 m), Suncor Plant 1 south tanks (OSM
#   cluster a, 9.1 m), P66 = 19 tanks (9.1 m) + rack fugitives (2 m) + VCU (37.5 m + Briggs rise) in TRI 2025 proportions
#   (one combined column), NuStar tank area (9.1 m).
# Part 1, real CCND benzene (CM1, CM2, CM6, CM7, CM8, CM10; the sites with BTEX): hourly enhancement (minus the centred 6-h
#   10th percentile, ppb); "tank sector" = hourly wind-from within 30 deg of the bearing to the Suncor south tanks, the P66 tanks
#   or the NuStar tanks; per site: observed mean enhancement in sector hours vs forward predictions from each inventory
#   (benzene ppb = ug/m3 x 28.64/78.11 at the H2S reference conditions of R/config.R); directional profile correlation per shape;
#   joint NNLS over all sites' sector hours (no intercept) with 5-fold day-block cross-validation.
# Part 2, known-source benzene simulation (20 replicates, fixed seeds): truths (t/yr Suncor south / Suncor uniform / P66 / NuStar)
#   inventory_mix 0.60/0/0.254/0.4895; P66_NEI_only 0/0/1.248/0; NuStar_only 0/0/0/0.4895; Suncor_south_only 1.5/0/0/0;
#   Suncor_uniform_mix 0/0.662/0.254/0.4895 (Suncor reported 0.73 US short tons = 0.662 t; SUNCOR_BZ_REPORTED_TPY, R/config.R). Truth footprints use the wind with AR(1) direction error (sd 15 or 30 deg, 1-h
#   decorrelation) and lognormal speed error (sd 0.3); estimators use the model wind.
#   Samplers: period mean = truth mean + 1.0 ug/m3 background + noise N(0, (0.05 + 0.1 x value)^2); NNLS on [1, shapes].
#   CCND: hourly truth (ppb) + the real hourly benzene enhancement of the same site circularly shifted by a random whole number
#   of days (real non-modelled variability as carrier); NNLS over sector hours.
#   Reported: recovery (estimate/truth), dominant source identified, cross-attribution (single-source truths).
# Part 3 (carry-over to H2S): footprint correlations between the shapes at the 8 H2S sites and the 6 BTEX sites and the 16
#   samplers (sector hours / time means), to compare with the H2S simulation of step 100.
# Outputs: results/benzene_ccnd/ (real_by_site.csv, real_profiles.csv, real_nnls.csv, osse_rows.csv.gz, osse_summary.csv,
#   osse_cross_attribution.csv, fp_correlations.csv). Env: BZ_NREP (20), BZ_CORES (6).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time(); NREP <- as.integer(envpath("BZ_NREP", "20")); CORES <- as.integer(envpath("BZ_CORES", "6"))
OUT <- file.path(RESULTS, "benzene_ccnd"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
PPB_BZ <- 28.64/78.11          # ppb benzene per ug/m3 (H2S: ug/m3 = 1.19 ppb -> 34.08/1.19 = 28.64 L/mol)
P <- load_panel(gases = TRUE); tt <- seq(as.POSIXct("2025-04-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
i2 <- match(as.numeric(tt), as.numeric(P$t)); W <- regional_wind(P, tt); U <- W$U; V <- W$V; hr <- mst_hour(tt); day <- day_of(tt); sp <- sqrt(U^2 + V^2)
TR <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
BZS <- c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10"); H2SS <- setdiff(SITE_LIST, c("CM6", "CM9"))
BZ <- P$benz[i2, BZS, drop = FALSE]; ENH <- enhancement(BZ)
cat("benzene 5-min availability Apr-Dec 2025:", round(colMeans(is.finite(BZ)), 2), "\n")
FL <- P66_REF("suncor_method325_sampler_means.csv"); for (s in FL$sampler) ALL_SITES[[s]] <- c(FL[sampler == s]$lat, FL[sampler == s]$lon)
P66TRI <- c(tanks = 0.1036, rack_fug = 0.00527, vcu = 0.14515)
SHAPES <- list(Suncor_south = cluster_points("a", 9.1), Suncor_uniform = suncor_fence_points(3),
  P66 = rbind(p66_points("tanks")[, w := w*P66TRI[["tanks"]]/sum(P66TRI)], p66_points("rack_fug")[, w := P66TRI[["rack_fug"]]/sum(P66TRI)], p66_points("vcu")[, w := P66TRI[["vcu"]]/sum(P66TRI)], fill = TRUE),
  NuStar = nustar_points("tanks"))
SN <- names(SHAPES); cen <- function(x) c(weighted.mean(x$lat, x$w), weighted.mean(x$lon, x$w))
CEN <- list(Suncor_south = cen(SHAPES$Suncor_south), P66 = cen(p66_points("tanks")), NuStar = cen(SHAPES$NuStar))
fps <- function(recs, U, V) setNames(lapply(recs, function(r) setNames(lapply(SN, function(k) fp_table(ALL_SITES[[r]], U, V, hr, SHAPES[[k]])/PPB_PER_UGM3), SN)), recs)   # ug/m3 per g/s
cat("model-wind footprints ...\n")
FPM <- parallel::mclapply(unique(c(BZS, H2SS, FL$sampler)), function(r) fps(r, U, V)[[1]], mc.cores = CORES); names(FPM) <- unique(c(BZS, H2SS, FL$sampler))
cat(sprintf("footprints done %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
# hourly rows = hour-end stamps (R/hourly.R hour_end(): the published value and the footprint of the trailing-hour wind there are clock-hour
# means; averaging the 12 stamps again was a two-hour smoothing; code audit 27 Dec 2026)
GS <- 1/TPY_PER_GS; hid <- as.integer(floor((as.numeric(tt) - 1)/3600))
hourly <- function(s, obs, FP) { m <- TR & hour_end(tt) & is.finite(obs) & is.finite(FP[[1]]); d <- data.table(h = hid[m], day = day[m], o = obs[m], U = U[m], V = V[m]); for (k in SN) d[[k]] <- FP[[k]][m]*PPB_BZ
  d <- d[, c(list(n = .N, day = day[1]), lapply(.SD, mean)), by = h, .SDcols = c("o", "U", "V", SN)][n >= 1]; d[, wf := wind_from(U, V)]
  sec <- Reduce(`|`, lapply(CEN, function(cc) abs(angdiff(d$wf, bearing(ALL_SITES[[s]], cc)[["bearing"]])) <= 30)); d[, `:=`(site = s, sector = sec)][] }
# ---- Part 1: real CCND benzene ----
HR <- rbindlist(lapply(BZS, function(s) hourly(s, ENH[, s], FPM[[s]])))
INV <- list(Suncor_south_0.60 = c(Suncor_south = 0.60), Suncor_uniform_0.73 = c(Suncor_uniform = SUNCOR_BZ_REPORTED_TPY), P66_TRI = c(P66 = 0.254), P66_NEI_scaled = c(P66 = 1.248), NuStar = c(NuStar = 0.4895))
RB <- HR[sector == TRUE, c(list(sector_hours = .N, obs_mean_enh_ppb = mean(o)), lapply(INV, function(q) mean(as.matrix(.SD[, names(q), with = FALSE]) %*% (q*GS)))), by = site]
fwrite(RB[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "real_by_site.csv")); print(RB)
PRF <- rbindlist(lapply(BZS, function(s) { d <- HR[site == s]; br <- (bearing(ALL_SITES[[s]], CEN$Suncor_south)[["bearing"]] + angdiff(bearing(ALL_SITES[[s]], CEN$P66)[["bearing"]], bearing(ALL_SITES[[s]], CEN$Suncor_south)[["bearing"]])/2) %% 360
  d <- d[abs(angdiff(wf, br)) <= 60][, bin := (wf %/% 10)*10 + 5]; b <- d[, c(list(n = .N, obs = mean(o)), lapply(.SD, mean)), by = bin, .SDcols = SN][n >= 10]
  data.table(site = s, shape = SN, profile_cor = sapply(SN, function(k) cor(b$obs, b[[k]])), bins = nrow(b)) }))
fwrite(PRF[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "real_profiles.csv")); print(dcast(PRF, site ~ shape, value.var = "profile_cor"))
nn <- function(d, cols) setNames(nnls::nnls(as.matrix(d[, cols, with = FALSE]), d$o)$x*TPY_PER_GS, cols)
set.seed(20261218); dd <- unique(HR$day); fold <- setNames(sample(rep(1:5, length.out = length(dd))), dd)
CSETS <- list(all4 = SN, Suncor_south = "Suncor_south", Suncor_uniform = "Suncor_uniform", P66 = "P66", NuStar = "NuStar", Suncor_south_NuStar = c("Suncor_south", "NuStar"), Suncor_south_P66 = c("Suncor_south", "P66"))
RN <- rbindlist(lapply(names(CSETS), function(cn) { cols <- CSETS[[cn]]; d <- HR[sector == TRUE]; q <- nn(d, cols)
  z <- rbindlist(lapply(1:5, function(k) { tr <- d[fold[as.character(day)] != k]; te <- d[fold[as.character(day)] == k]; qq <- nn(tr, cols); data.table(o = te$o, p = drop(as.matrix(te[, cols, with = FALSE]) %*% (qq*GS))) }))
  data.table(set = cn, t(setNames(q, paste0("Q_tpy_", cols))), sector_hours = nrow(d), cv_R2 = 1 - sum((z$o - z$p)^2)/sum((z$o - mean(z$o))^2), cv_cor = cor(z$o, z$p)) }), fill = TRUE)
fwrite(RN[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "real_nnls.csv")); print(RN)
# ---- Part 3: footprint correlations ----
FC <- rbindlist(lapply(c(BZS, setdiff(H2SS, BZS)), function(s) { d <- hourly(s, rep(0, length(tt)), FPM[[s]])[sector == TRUE]; cm <- cor(d[, SN, with = FALSE])
  data.table(receptor = s, kind = paste(c(if (s %in% BZS) "BTEX", if (s %in% H2SS) "H2S"), collapse = "+"), sector_hours = nrow(d),
             r_Suncor_south_P66 = cm["Suncor_south", "P66"], r_Suncor_south_NuStar = cm["Suncor_south", "NuStar"], r_P66_NuStar = cm["P66", "NuStar"], r_Suncor_uniform_P66 = cm["Suncor_uniform", "P66"]) }))
SM <- sapply(SN, function(k) sapply(FL$sampler, function(s) mean(FPM[[s]][[k]], na.rm = TRUE))); cs <- cor(SM)
FC <- rbind(FC, data.table(receptor = "16 Method 325 samplers (time means across samplers)", kind = "fence", r_Suncor_south_P66 = cs["Suncor_south", "P66"], r_Suncor_south_NuStar = cs["Suncor_south", "NuStar"], r_P66_NuStar = cs["P66", "NuStar"], r_Suncor_uniform_P66 = cs["Suncor_uniform", "P66"]), fill = TRUE)
fwrite(FC[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "fp_correlations.csv")); print(FC)
# ---- Part 2: simulation ----
TRUTHS <- list(inventory_mix = c(Suncor_south = 0.60, Suncor_uniform = 0, P66 = 0.254, NuStar = 0.4895), P66_NEI_only = c(0, 0, 1.248, 0), NuStar_only = c(0, 0, 0, 0.4895),
               Suncor_south_only = c(1.5, 0, 0, 0), Suncor_uniform_mix = c(0, SUNCOR_BZ_REPORTED_TPY, 0.254, 0.4895)); TRUTHS <- lapply(TRUTHS, setNames, SN)
rotate_wind <- function(U, V, dth, sf) { th <- dth*pi/180; list(U = sf*(U*cos(th) + V*sin(th)), V = sf*(V*cos(th) - U*sin(th))) }   # as R/osse.R
ar1 <- function(n, phi) { e <- rnorm(n); x <- numeric(n); x[1] <- e[1]; for (i in 2:n) x[i] <- phi*x[i - 1] + sqrt(1 - phi^2)*e[i]; x }
RECS <- c(BZS, FL$sampler); smean <- function(F) sapply(SN, function(k) mean(F[[k]], na.rm = TRUE))
run_rep <- function(rep) { set.seed(20261218 + rep); n <- length(tt); dz <- ar1(n, exp(-1/12)); sz <- ar1(n, exp(-1/12)); shifts <- sample(30:200, length(BZS), TRUE); rows <- list()
  for (dsd in c(15, 30)) { Wt <- rotate_wind(U, V, dsd*dz, exp(0.3*sz)); FT <- setNames(lapply(RECS, function(r) fps(r, Wt$U, Wt$V)[[1]]), RECS)
    for (tn in names(TRUTHS)) { q <- TRUTHS[[tn]]*GS
      # samplers
      y <- sapply(FL$sampler, function(s) { m <- sum(smean(FT[[s]])*q); m + 1.0 + rnorm(1, 0, 0.05 + 0.1*m) })
      X <- cbind(1, t(sapply(FL$sampler, function(s) smean(FPM[[s]])))); f <- nnls::nnls(X, y)
      rows[[length(rows) + 1]] <- data.table(replicate = rep, wind_dir_sd = dsd, truth = tn, receptors = "16 fence samplers", shape = SN, Q_true = TRUTHS[[tn]], Q_est = f$x[-1]*TPY_PER_GS)
      # CCND hourly
      HS <- rbindlist(lapply(seq_along(BZS), function(j) { s <- BZS[j]; tru <- Reduce(`+`, lapply(SN, function(k) FT[[s]][[k]]*q[[k]]))*PPB_BZ
        car <- ENH[, s]; k <- shifts[j]*288; car <- c(car[-(1:k)], car[1:k]); hourly(s, tru + car, FPM[[s]]) }))
      rows[[length(rows) + 1]] <- data.table(replicate = rep, wind_dir_sd = dsd, truth = tn, receptors = "6 CCND BTEX sites", shape = SN, Q_true = TRUTHS[[tn]], Q_est = nn(HS[sector == TRUE], SN)) } }
  rbindlist(rows) }
RS <- rbindlist(parallel::mclapply(seq_len(NREP), run_rep, mc.cores = CORES, mc.preschedule = FALSE))
fwrite(RS[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "osse_rows.csv.gz"))
SUM <- RS[, .(Q_true = Q_true[1], est_median = median(Q_est), est_p05 = quantile(Q_est, .05, names = FALSE), est_p95 = quantile(Q_est, .95, names = FALSE),
              ratio_median = if (Q_true[1] > 0) median(Q_est/Q_true) else NA_real_), by = .(receptors, wind_dir_sd, truth, shape)]
DOMI <- RS[, .(true_dom = shape[which.max(Q_true)], est_dom = shape[which.max(Q_est)]), by = .(receptors, wind_dir_sd, truth, replicate)][, .(share_correct_dominant = mean(true_dom == est_dom), true_dominant = true_dom[1]), by = .(receptors, wind_dir_sd, truth)]
SUM <- DOMI[SUM, on = .(receptors, wind_dir_sd, truth)]
fwrite(SUM[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "osse_summary.csv"))
CA <- dcast(RS[truth %in% c("P66_NEI_only", "NuStar_only", "Suncor_south_only"), .(v = median(Q_est)/max(TRUTHS[[truth[1]]])), by = .(receptors, wind_dir_sd, truth, shape)], receptors + wind_dir_sd + truth ~ shape, value.var = "v")
fwrite(CA[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "osse_cross_attribution.csv"))
options(width = 220); print(SUM[wind_dir_sd == 15]); print(CA)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
