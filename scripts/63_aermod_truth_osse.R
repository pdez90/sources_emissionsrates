# Step 63: independent-transport OSSE ("inverse crime" test). Steps 50-51 generate the synthetic H2S with the same Gaussian
# kernel the estimator uses. Here the truth comes from AERMOD (data/aermod/aermod_footprints.csv.gz from step 127, dated receptors: CM8 met, 2025, hourly,
# unit emission from HMAIN, HNORTH and SUNCOR at the 10 CCND sites) and is inverted with the unchanged Gaussian zeros-retained
# estimator; and the reverse: Gaussian truth inverted with AERMOD footprints. Everything else is the realistic OSSE scenario
# S5_bg_lognormal of R/osse.R (AR(1) noise, site offsets, gain 0.70 at the original sensors, flooring at 0, trailing-hour mean,
# diurnal + slow regional background, lognormal hourly Hite emissions), same seeds, Q_Hite = 5, 20, 50 t/yr, Suncor 7, asphalt 9.3.
# Frame: 2025, CM8-scaled regional wind, sites as the primary run (CM6, CM9 out; CM8 masked Q1). AERMOD covers neither the Q4
# Birch frame nor the asphalt plants, so: only the 2025 estimators (transport ratio = primary, all hours, binned NNLS); the
# asphalt plants always use the Gaussian kernel (truth and estimator). AERMOD hours are spread over their twelve 5-min steps.
# Wind error: AERMOD's truth wind is fixed (CM8 hourly through AERMET), so AERMOD-truth runs carry no added direction error;
# Gaussian-truth runs are given both with no added error (like-for-like) and with the S5 15-deg error.
# Outputs (results/osse/): aermod_osse_recovery.csv, aermod_osse_summary.csv, aermod_osse_calibration.csv, aermod_osse.png
# Env: OSSE_NREP (30), OSSE_CORES (10).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "osse"); NREP <- as.integer(envpath("OSSE_NREP", "30")); CORES <- as.integer(envpath("OSSE_CORES", "10")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A

# ---- AERMOD footprints on the 2025 5-min grid (ppb per g/s) ----------------------------------------------------------
AE <- fread(AERMOD_FP)[met == "CM8" & year == 2025 & group %in% c("HMAIN", "HNORTH", "SUNCOR")]
d <- sprintf("%08d", AE$date_mst_hour_ending)
AE[, t := as.POSIXct(sprintf("20%s-%s-%s", substr(d, 1, 2), substr(d, 3, 4), substr(d, 5, 6)), tz = TZ_MST) + as.integer(substr(d, 7, 8))*3600]
AE[, ppb := conc_ug_m3_per_gps*PPB_PER_UGM3]; AW <- dcast(AE, t + site ~ group, value.var = "ppb")
he <- ceiling(as.numeric(A$t)/3600)*3600                                       # hour ending of each 5-min step
FP_AER <- setNames(lapply(A$sites, function(s) { w <- AW[site == s][match(he, as.numeric(t))]
  list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR, Asphalt = A$FP[[s]]$Asphalt) }), A$sites)
# AERMOD has no 2025 value in calm or missing-met hours (daytime from May, all hours from September; step 127). The AERMOD truth is NA there, so its calibration line
# is read with the real Gaussian estimate over the same hours (A$real_valid).
A$real_valid <- A$real; for (s in A$sites) A$real_valid[!is.finite(FP_AER[[s]]$Hite), s] <- NA
cat(sprintf("AERMOD on the 5-min grid: %.1f%% of Hite steps finite\n", 100*mean(sapply(FP_AER, function(f) mean(is.finite(f$Hite))))))

# ---- the 2025 estimators, with a chosen footprint set -------------------------------------------------------------
est_2025 <- function(pub, FP, gain = 0.70) {
  old <- CCND_GAIN; assign("CCND_GAIN", gain, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  sp <- sqrt(A$U^2 + A$V^2); enh <- enhancement(pub); tr <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
  nn <- tryCatch(binned_nnls(enh, FP, tr, wind_from(A$U, A$V), sp, A$hr, A$t, site_mask = A$site_mask), error = function(e) c(Hite = NA))
  c(ratio_transport_2025 = median(ratio_by_site(enh, FP, "Hite", tr, A$day, A$t, site_mask = A$site_mask)$q),
    ratio_allhours_2025 = median(ratio_by_site(enh, FP, "Hite", !is.na(sp), A$day, A$t, site_mask = A$site_mask)$q),
    nnls_transport_2025 = unname(nn["Hite"]))
}
# real data through both footprint sets
REAL <- rbind(data.table(inversion = "Gaussian", estimator = names(e <- est_2025(A$real, A$FP, CCND_GAIN)), Q_real = unname(e)),
              data.table(inversion = "AERMOD", estimator = names(e <- est_2025(A$real, FP_AER, CCND_GAIN)), Q_real = unname(e)),
              data.table(inversion = "Gaussian, AERMOD hours", estimator = names(e <- est_2025(A$real_valid, A$FP, CCND_GAIN)), Q_real = unname(e)))
print(REAL)

# ---- pairings x Q ---------------------------------------------------------------------------------------------------
PAIR <- data.table(pairing = c("Gaussian truth (15 deg wind error), Gaussian inversion", "Gaussian truth (no wind error), Gaussian inversion",
                               "AERMOD truth, Gaussian inversion", "Gaussian truth (no wind error), AERMOD inversion",
                               "Gaussian truth (15 deg wind error), AERMOD inversion", "AERMOD truth, AERMOD inversion"),
                   id = c("GG15", "GG0", "AG", "GA0", "GA15", "AA"), truth = c("G15", "G0", "A", "G0", "G15", "A"), inv = c("G", "G", "G", "A", "A", "A"))
QS <- c(5, 20, 50)
run1 <- function(r) tryCatch({
  rnd <- osse_draw(fr, r); TF <- list(G0 = A$FP, G15 = truth_fp(A, rnd, 15, "A"), A = FP_AER); rows <- list()
  for (Q in QS) {
    sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE, Q = Q)
    pubs <- lapply(TF, function(F) osse_synth(fr, rnd, sc, F, fr$B$FP)$pubA)
    for (k in seq_len(nrow(PAIR))) { p <- PAIR[k]; e <- est_2025(pubs[[p$truth]], if (p$inv == "G") A$FP else FP_AER)
      rows[[length(rows) + 1]] <- data.table(id = p$id, replicate = r, Q_true = Q, estimator = names(e), Q_est = unname(e)) }
  }
  rbindlist(rows) }, error = function(e) data.table(id = "ERROR", replicate = r, Q_true = NA_real_, estimator = conditionMessage(e), Q_est = NA_real_))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE))
if (any(R$id == "ERROR")) print(R[id == "ERROR"]); R <- R[id != "ERROR"][, ratio := Q_est/Q_true]
R <- merge(R, PAIR[, .(id, pairing)], by = "id")
fwrite(R[, .(pairing, id, estimator, replicate, Q_true, Q_est = round(Q_est, 3), ratio = round(ratio, 4))], file.path(OUT, "aermod_osse_recovery.csv"))

S <- R[, .(n = sum(is.finite(ratio)), median_ratio = median(ratio, na.rm = TRUE), p05 = quantile(ratio, 0.05, na.rm = TRUE, names = FALSE),
           p95 = quantile(ratio, 0.95, na.rm = TRUE, names = FALSE), median_Q = median(Q_est, na.rm = TRUE)), by = .(pairing, id, estimator, Q_true)]
S[, id := factor(id, PAIR$id)]; setorder(S, id, estimator, Q_true)
num <- c("median_ratio", "p05", "p95", "median_Q"); S[, (num) := lapply(.SD, round, 3), .SDcols = num]
fwrite(S, file.path(OUT, "aermod_osse_summary.csv"))

# ---- calibration Q_est = a + b Q_true per replicate; implied true rate for the real estimate of the matching inversion --
CAL <- R[is.finite(Q_est), { cf <- coef(lm(Q_est ~ Q_true)); .(a = cf[1], b = cf[2]) }, by = .(id, pairing, estimator, replicate)]
CAL <- merge(CAL, PAIR[, .(id, inv)], by = "id"); CAL[, inversion := fifelse(id == "AG", "Gaussian, AERMOD hours", fifelse(inv == "G", "Gaussian", "AERMOD"))]
CAL <- merge(CAL, REAL, by = c("inversion", "estimator"))[, Qi := (Q_real - a)/b]
C2 <- CAL[, .(intercept = round(median(a), 2), slope = round(median(b), 3), real_estimate = round(Q_real[1], 2),
              Q_true_implied = round(median(Qi), 1), p05 = round(quantile(Qi, 0.05, names = FALSE), 1), p95 = round(quantile(Qi, 0.95, names = FALSE), 1)),
          by = .(id, pairing, inversion, estimator)]
C2[, id := factor(id, PAIR$id)]; setorder(C2, id, estimator); fwrite(C2, file.path(OUT, "aermod_osse_calibration.csv"))
print(C2[estimator == "ratio_transport_2025"]); print(dcast(S[estimator == "ratio_transport_2025"], pairing ~ Q_true, value.var = "median_ratio"))

# ---- figure: transport-ratio recovery by pairing and Q -----------------------------------------------------------------
cols <- c("#7fb3d5", "#1b6ca8", "#c0392b", "#2e8b57", "#8e44ad", "#555555")
png(file.path(OUT, "aermod_osse.png"), width = 2200, height = 1200, res = 200); par(mar = c(4, 5, 3, 1))
s <- S[estimator == "ratio_transport_2025"]; xx <- match(s$Q_true, QS) + (as.integer(s$id) - 3.5)*0.12
plot(NA, xlim = c(0.5, 3.5), ylim = c(0.1, 5), log = "y", xaxt = "n", xlab = "True Hite emission (t/yr)", ylab = "Q_est / Q_true (transport ratio, 2025)",
     main = sprintf("Independent-transport OSSE: AERMOD vs Gaussian truth and inversion (%d replicates)", NREP))
axis(1, at = 1:3, labels = QS); abline(h = 1, lwd = 2, col = "grey30"); abline(h = c(0.5, 2), lty = 3, col = "grey60")
segments(xx, s$p05, xx, s$p95, col = cols[as.integer(s$id)], lwd = 2); points(xx, s$median_ratio, pch = 21, bg = cols[as.integer(s$id)], cex = 1.2)
legend("topright", PAIR$pairing, pt.bg = cols, col = cols, pch = 21, lwd = 2, cex = 0.65, bg = "white"); dev.off()

g <- function(i, col) C2[id == i & estimator == "ratio_transport_2025"][[col]]; r20 <- function(i) S[id == i & estimator == "ratio_transport_2025" & Q_true == 20]$median_ratio
record("aermod_osse", real_gaussian_transport = REAL[inversion == "Gaussian" & estimator == "ratio_transport_2025"]$Q_real,
       real_aermod_transport = REAL[inversion == "AERMOD" & estimator == "ratio_transport_2025"]$Q_real,
       gg15_slope = g("GG15", "slope"), gg15_intercept = g("GG15", "intercept"), gg15_implied = g("GG15", "Q_true_implied"),
       ag_ratio_q20 = r20("AG"), ag_slope = g("AG", "slope"), ag_intercept = g("AG", "intercept"), ag_implied = g("AG", "Q_true_implied"),
       ag_implied_p05 = g("AG", "p05"), ag_implied_p95 = g("AG", "p95"),
       ga0_ratio_q20 = r20("GA0"), ga0_slope = g("GA0", "slope"), ga0_intercept = g("GA0", "intercept"), ga0_implied = g("GA0", "Q_true_implied"),
       ga15_implied = g("GA15", "Q_true_implied"), gg0_ratio_q20 = r20("GG0"), aa_ratio_q20 = r20("AA"))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
