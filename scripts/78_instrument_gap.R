# Step 78: instrument x background x transport factorial for the Hite estimate (review follow-ups: the T101-only 16.5 vs
# original-sensor-only 43.6 t/yr gap, then the full factorial).
# Rows (receptor sets):
#   T101      CM1, CM2, CM7, CM8, CM10 (T101 analysers from 2025-01-01, gain 1); 2025, CM8-scaled wind; CM8 masked Q1 2025
#   original  CM3, CM4, CM5 (original electrochemical sensors, published values / 0.70); 2025, CM8-scaled wind
#   all       the primary network (the 8 sites above); 2025, CM8-scaled wind
#   Birch     CDPHE MT GOAT T101 at Birch St (1-min, gain 1); Q4 2025 (Oct-Dec), Birch wind (the only frame the simulation
#             covers for Birch; CCND sites of that frame serve as crosswind controls)
# Columns (background): q10_6h (centred rolling 10th percentile, primary), crosswind (matched crosswind controls: sites with
#   modelled known-source footprint < 0.01, offset-adjusted median, >= 2 controls), gam (joint smooth: hourly means,
#   H2S/gain = s(time) + s(hour) + known-source footprints, Hite coefficient).
# Transport: the Gaussian (Briggs urban) kernel; repeated with AERMOD footprints (CM8 met 2025, CCND sites only, so not Birch).
# Each cell: uncorrected estimate (site median) with a day-block 95% interval (ratio estimators: 500 resamples; gam: 40), and
# the calibrated true rate from that cell's own simulation line (Q_est = a + b Q_true over 5/20/50 t/yr): S5 (15 deg wind
# error, lognormal hourly emissions, regional background, noise, gain, floor, trailing-hour mean) for the Gaussian cells;
# for the AERMOD cells the truth is AERMOD (S5 without added wind error, since AERMOD's met is fixed) and the estimator AERMOD.
# Also for the T101 vs original gap: common 5-min steps (all 8 sites reporting, Apr-Dec 2025), post-stratified to a common
# wind speed x stability mix, gain-free (gain 1 everywhere), and per-site geometry and instrument diagnostics.
# Env: IG_NREP (20), IG_CORES (8). Outputs: results/instrument_gap/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "instrument_gap"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("IG_NREP", "20")); CORES <- as.integer(envpath("IG_CORES", "8")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A; B <- fr$B
# frames: everything an estimator needs
mkF <- function(X, nm) { sp <- sqrt(X$U^2 + X$V^2); X$sp <- sp; X$base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
  X$hrly <- as.integer(floor((as.numeric(X$t) - 1)/3600)); X$name <- nm; X }
FA <- mkF(A, "2025"); FB <- mkF(list(t = B$t, U = B$U, V = B$V, hr = B$hr, day = B$day, sites = B$sites, FP = B$FP, site_mask = list()), "Q4_2025")
FB$real <- B$real_pq$X$h2s[, FB$sites]
# AERMOD footprints on the 2025 grid (as step 63)
AE <- fread(AERMOD_FP)[met == "CM8" & year == 2025 & group %in% c("HMAIN", "HNORTH", "SUNCOR")]
d <- sprintf("%08d", AE$date_mst_hour_ending)
AE[, t := as.POSIXct(sprintf("20%s-%s-%s", substr(d, 1, 2), substr(d, 3, 4), substr(d, 5, 6)), tz = TZ_MST) + as.integer(substr(d, 7, 8))*3600]
AE[, ppb := conc_ug_m3_per_gps*PPB_PER_UGM3]; AW <- dcast(AE, t + site ~ group, value.var = "ppb"); he <- ceiling(as.numeric(A$t)/3600)*3600
FP_AER <- setNames(lapply(A$sites, function(s) { w <- AW[site == s][match(he, as.numeric(t))]
  list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR, Asphalt = A$FP[[s]]$Asphalt) }), A$sites)
FAE <- FA; FAE$FP <- FP_AER; FAE$name <- "2025_AERMOD"

ROWS <- list(T101 = list(F = "A", sites = intersect(A$sites, T101_SITES)), original = list(F = "A", sites = setdiff(A$sites, T101_SITES)),
             all = list(F = "A", sites = A$sites), Birch = list(F = "B", sites = "BIRCH"))
print(lapply(ROWS, `[[`, "sites"))

# ---- background methods ----------------------------------------------------------------------------------------------
roll_enh <- function(M) { E <- M; for (j in seq_len(ncol(M))) E[, j] <- M[, j] - roll_q10_centered(M[, j], 72, p = 0.10); E }
isctl_of <- function(F) { tf <- sapply(F$sites, function(s) Reduce(`+`, F$FP[[s]])); !is.na(tf) & tf < 0.01 }
ctl_enh <- function(M, ctl) { S <- colnames(M); off <- sapply(seq_along(S), function(j) median(M[ctl[, j], j], na.rm = TRUE)); off[!is.finite(off)] <- 0
  X <- sweep(M, 2, off); X[!ctl] <- NA; E <- M
  for (j in seq_along(S)) { Xo <- X[, -j, drop = FALSE]; n <- rowSums(is.finite(Xo)); b <- apply(Xo, 1, median, na.rm = TRUE); b[n < 2] <- NA; E[, j] <- M[, j] - (b + off[j]) }
  E }
ratio_q <- function(F, E, sites, b = F$base, gain = NULL, FP = F$FP) { r <- ratio_by_site(E[, sites, drop = FALSE], FP[sites], "Hite", b, F$day, F$t, gain = gain, site_mask = F$site_mask)
  list(Q = if (length(r$q)) median(r$q) else NA_real_, q = r$q, daily = r$daily) }
gam_q <- function(F, M, sites, FP = F$FP, days = NULL) {
  q <- c()
  for (s in sites) { m <- F$base & hour_end(F$t) & is.finite(M[, s]);   # hour-end rows (R/hourly.R)
    if (!is.null(F$site_mask[[s]])) m <- m & F$site_mask[[s]]
    g <- site_gain(s, F$t, "instrument"); Fp <- FP[[s]]; dd <- data.table(h = F$hrly[m], dy = F$day[m], o = M[m, s]/g[m]); for (k in names(Fp)) dd[[k]] <- Fp[[k]][m]
    dd <- dd[, lapply(.SD, mean, na.rm = TRUE), by = .(h, dy)]; dd <- dd[complete.cases(dd)]
    if (!is.null(days)) { w <- table(days)[as.character(dd$dy)]; w[is.na(w)] <- 0; dd[, wt := as.numeric(w)]; dd <- dd[wt > 0] } else dd[, wt := 1]
    if (nrow(dd) < 200) next
    dd[, `:=`(td = h/24, hr = h %% 24)]; kk <- max(10, min(120, floor(uniqueN(dd$dy)/3)))
    f <- as.formula(paste0("o ~ s(td, k = ", kk, ") + s(hr, bs = 'cc', k = 8) + ", paste(names(Fp), collapse = " + ")))
    fit <- tryCatch(mgcv::bam(f, data = dd, weights = wt, discrete = TRUE), error = function(e) NULL); if (is.null(fit)) next
    q[s] <- coef(fit)["Hite"]*TPY_PER_GS }
  if (length(q)) median(q) else NA_real_ }
cells <- function(F, M, FP = F$FP, which_rows) { E <- list(q10_6h = roll_enh(M), crosswind = ctl_enh(M, isctl_of(F)))
  rbindlist(lapply(which_rows, function(rn) { st <- ROWS[[rn]]$sites
    rbind(rbindlist(lapply(names(E), function(bk) data.table(row = rn, background = bk, Q = ratio_q(F, E[[bk]], st, FP = FP)$Q))),
          data.table(row = rn, background = "gam", Q = gam_q(F, M, st, FP))) })) }

# ---- real data --------------------------------------------------------------------------------------------------------
rowsA <- c("T101", "original", "all")
REAL <- rbind(cbind(transport = "Gaussian", cells(FA, A$real, which_rows = rowsA)), cbind(transport = "Gaussian", cells(FB, FB$real, which_rows = "Birch")),
              cbind(transport = "AERMOD", cells(FAE, A$real, FP_AER, rowsA)))
# intervals
boot_cell <- function(F, M, FP, rn, bk) { st <- ROWS[[rn]]$sites
  if (bk == "gam") { ud <- sort(unique(F$day[F$base])); set.seed(78)
    DS <- lapply(1:40, function(i) sample(ud, length(ud), TRUE))   # drawn here, not in the workers, so the interval repeats
    b <- unlist(parallel::mclapply(DS, function(d) gam_q(F, M, st, FP, days = d), mc.cores = CORES))
    return(quantile(b, c(.025, .975), na.rm = TRUE, names = FALSE)) }
  E <- if (bk == "q10_6h") roll_enh(M) else ctl_enh(M, isctl_of(F)); r <- ratio_q(F, E, st, FP = FP); boot_site_median(r$daily, 500, 78)[c(1, 3)] }
REAL[, c("lo", "hi") := { F <- if (row == "Birch") FB else if (transport == "AERMOD") FAE else FA; M <- if (row == "Birch") FB$real else A$real
  as.list(boot_cell(F, M, F$FP, row, background)) }, by = .(transport, row, background)]
print(REAL)

# coverage of each row
COV <- rbindlist(lapply(names(ROWS), function(rn) { F <- if (rn == "Birch") FB else FA; M <- if (rn == "Birch") FB$real else A$real
  rbindlist(lapply(ROWS[[rn]]$sites, function(s) { p <- F$FP[[s]]$Hite; ok <- is.finite(M[, s]) & (if (is.null(F$site_mask[[s]])) TRUE else F$site_mask[[s]])
    cen <- c(sum(unlist(HITE_SPLIT)*c(SOURCES$HiteMain[1], SOURCES$HiteNorth[1])), sum(unlist(HITE_SPLIT)*c(SOURCES$HiteMain[2], SOURCES$HiteNorth[2])))
    b <- bearing(ALL_SITES[[s]], cen)
    data.table(row = rn, site = s, period = F$name, first = format(min(F$t[ok])), last = format(max(F$t[ok])), steps = sum(ok), months = uniqueN(format(F$t[ok], "%Y-%m")),
               hite_downwind_steps = sum(ok & F$base & is.finite(p) & p > 0.05), dist_to_hite_m = round(b[["dist"]]), bearing_site_to_hite = round(b[["bearing"]])) })) }))
fwrite(COV, file.path(OUT, "instrument_gap_coverage.csv")); print(COV)

# ---- T101 vs original: common steps, stratification, gain, per-site diagnostics ---------------------------------------
M <- A$real; EQ <- roll_enh(M); EC <- ctl_enh(M, isctl_of(FA)); EL <- list(q10_6h = EQ, crosswind = EC)
cls <- stab(pmax(FA$sp, 0.5), A$hr); strat <- paste(findInterval(FA$sp, c(1.5, 3)), cls)
common <- FA$base & rowSums(is.finite(M)) == ncol(M) & (A$t >= as.POSIXct("2025-04-01", tz = TZ_MST))
strat_q <- function(E, sites, b) {
  w <- tapply(unlist(lapply(A$sites, function(s) { p <- A$FP[[s]]$Hite; ifelse(b & is.finite(p) & p > 0.05, p, 0) })), rep(strat, length(A$sites)), sum); w <- w/sum(w)
  q <- sapply(sites, function(s) { ts <- target_split(A$FP[[s]], "Hite"); m <- b & ifelse(is.na(ts$oth), 0, ts$oth) < 0.3*ifelse(is.na(ts$pt), 0, ts$pt)
    if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]; o <- E[, s]/site_gain(s, A$t); dw <- m & is.finite(o) & is.finite(ts$pt) & ts$pt > 0.05
    dd <- data.table(st = strat[dw], o = o[dw], p = ts$pt[dw])[, .(r = sum(o)/sum(p), n = .N), by = st][n >= 10]
    ww <- w[dd$st]; if (sum(ww) < 0.5) return(NA_real_); sum(dd$r*ww)/sum(ww)*TPY_PER_GS })
  list(Q = median(q, na.rm = TRUE), q = q) }
GAP <- list(); persite <- list()
for (bk in names(EL)) for (g in rowsA) { st <- ROWS[[g]]$sites
  r0 <- ratio_q(FA, EL[[bk]], st); r1 <- ratio_q(FA, EL[[bk]], st, common); r2 <- strat_q(EL[[bk]], st, common); r3 <- ratio_q(FA, EL[[bk]], st, gain = 1)
  GAP[[length(GAP) + 1]] <- data.table(background = bk, row = g, Q = r0$Q, Q_common_steps = r1$Q, Q_common_stratified = r2$Q, Q_gain1 = r3$Q)
  if (g == "all") persite[[bk]] <- data.table(site = names(r0$q), background = bk, Q = r0$q, Q_common = r1$q[names(r0$q)], Q_common_strat = r2$q[names(r0$q)], Q_gain1 = r3$q[names(r0$q)]) }
GAP <- rbindlist(GAP); print(GAP); fwrite(GAP[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "instrument_gap_groups.csv"))
nosrc <- FA$base & isctl_of(FA)
DG <- rbindlist(lapply(A$sites, function(s) { j <- match(s, A$sites); p <- A$FP[[s]]$Hite; dw <- FA$base & is.finite(p) & p > 0.05 & is.finite(M[, j]); bl <- M[, j] - EQ[, j]
  data.table(site = s, instrument = if (s %in% T101_SITES) "T101" else "original", median_fp_downwind = median(p[dw]), mean_obs_downwind_ppb = mean(M[dw, j]),
             share_zero = mean(M[is.finite(M[, j]), j] == 0), median_ppb = median(M[, j], na.rm = TRUE), q10_baseline_median = median(bl, na.rm = TRUE),
             offplume_mad_ppb = mad(EQ[nosrc[, j], j], na.rm = TRUE), offplume_mean_enh_q10 = mean(EQ[nosrc[, j], j], na.rm = TRUE),
             offplume_mean_enh_crosswind = mean(EC[nosrc[, j], j], na.rm = TRUE), gain = site_gain(s, as.POSIXct("2025-06-01", tz = TZ_MST))) }))
PS <- merge(merge(dcast(rbindlist(persite), site ~ background, value.var = c("Q", "Q_common", "Q_common_strat", "Q_gain1")), DG, by = "site"), COV[row == "all", .(site, dist_to_hite_m, bearing_site_to_hite, hite_downwind_steps)], by = "site")
fwrite(PS[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "instrument_gap_by_site.csv")); print(PS)
fit <- lm(log(Q_q10_6h) ~ log(dist_to_hite_m) + instrument, data = PS[Q_q10_6h > 0]); print(summary(fit)$coefficients)

# ---- simulation calibration per cell ----------------------------------------------------------------------------------
QS <- c(0, 5, 20, 50)
run1 <- function(r) tryCatch({ rnd <- osse_draw(fr, r); out <- list()
  old <- CCND_GAIN; assign("CCND_GAIN", 0.70, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  TFA <- truth_fp(A, rnd, 15, "A"); TFB <- truth_fp(B, rnd, 15, "B")
  for (Q in QS) { sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE, Q = Q)
    SY <- osse_synth(fr, rnd, sc, TFA, TFB)
    out[[length(out) + 1]] <- cbind(transport = "Gaussian", cells(FA, SY$pubA, which_rows = rowsA), Q_true = Q)
    pb <- SY$X$h2s[, FB$sites]; out[[length(out) + 1]] <- cbind(transport = "Gaussian", cells(FB, pb, which_rows = "Birch"), Q_true = Q)
    sc0 <- sc; sc0$dsd <- 0; SE <- osse_synth(fr, rnd, sc0, FP_AER, B$FP)
    out[[length(out) + 1]] <- cbind(transport = "AERMOD", cells(FAE, SE$pubA, FP_AER, rowsA), Q_true = Q) }
  cbind(replicate = r, rbindlist(out)) }, error = function(e) data.table(replicate = r, err = conditionMessage(e)))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
if ("err" %in% names(R)) { print(unique(R[!is.na(err)]$err)); R <- R[is.na(err)][, err := NULL] }
fwrite(R, file.path(OUT, "instrument_gap_osse.csv"))
CAL <- R[Q_true > 0 & is.finite(Q), { cf <- coef(lm(Q ~ Q_true)); .(a = cf[1], b = cf[2]) }, by = .(transport, row, background, replicate)]
CAL <- merge(CAL, REAL[, .(transport, row, background, Q_real = Q)], by = c("transport", "row", "background"))[, Qi := (Q_real - a)/b]
CS <- CAL[, .(a = median(a), b = median(b), calibrated = median(Qi), cal_p05 = quantile(Qi, .05, names = FALSE), cal_p95 = quantile(Qi, .95, names = FALSE)), by = .(transport, row, background)]
CS <- merge(CS, R[Q_true == 0, .(fp_median = median(Q, na.rm = TRUE)), by = .(transport, row, background)], by = c("transport", "row", "background"))
CS <- merge(CS, R[Q_true == 20, .(ratio20 = median(Q/20, na.rm = TRUE)), by = .(transport, row, background)], by = c("transport", "row", "background"))
TAB <- merge(REAL, CS, by = c("transport", "row", "background"), all.x = TRUE)
TAB[, `:=`(row = factor(row, names(ROWS)), background = factor(background, c("q10_6h", "crosswind", "gam")))]; setorder(TAB, transport, row, background)
fwrite(TAB[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "instrument_background_factorial.csv")); print(TAB)
k <- function(tr, rn, bk, c) TAB[transport == tr & row == rn & background == bk][[c]]
record("instrument_gap", t101_q10 = k("Gaussian", "T101", "q10_6h", "Q"), orig_q10 = k("Gaussian", "original", "q10_6h", "Q"),
       t101_cw = k("Gaussian", "T101", "crosswind", "Q"), orig_cw = k("Gaussian", "original", "crosswind", "Q"), birch_q10 = k("Gaussian", "Birch", "q10_6h", "Q"),
       t101_q10_cal = k("Gaussian", "T101", "q10_6h", "calibrated"), t101_cw_cal = k("Gaussian", "T101", "crosswind", "calibrated"), t101_gam_cal = k("Gaussian", "T101", "gam", "calibrated"),
       all_q10_cal = k("Gaussian", "all", "q10_6h", "calibrated"), birch_q10_cal = k("Gaussian", "Birch", "q10_6h", "calibrated"),
       t101_q10_aermod = k("AERMOD", "T101", "q10_6h", "Q"), t101_q10_aermod_cal = k("AERMOD", "T101", "q10_6h", "calibrated"),
       orig_gain1_q10 = GAP[background == "q10_6h" & row == "original"]$Q_gain1, t101_common_strat = GAP[background == "q10_6h" & row == "T101"]$Q_common_stratified,
       orig_common_strat = GAP[background == "q10_6h" & row == "original"]$Q_common_stratified, nrep = NREP)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
