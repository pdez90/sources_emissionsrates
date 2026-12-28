# Step 87: the cross-model calibration of step 63 redone in the harmonised hourly configuration of step 86 (review follow-up).
# Same synthetic data as step 63 (S5_bg_lognormal: AR(1) noise, offsets, gains, flooring, trailing-hour mean, background,
# lognormal hourly Hite emission; Q_Hite 5/20/50 t/yr; Suncor 7; asphalt 9.3; truth from the Gaussian kernel with 0 or 15 deg
# wind error, or from AERMOD hours spread over their 5-min steps). Only the estimator changes: hourly means of the 5-min
# q10_6h enhancement, hourly-mean wind for the transport gate (>= 0.8 m/s), hourly predicted footprints (Gaussian: hourly mean
# of the 5-min kernel; AERMOD: the AERMOD hour; asphalt Gaussian in both), same receptors (OSSE frame sites), the same
# dominance screen (Suncor + asphalt < 0.3 x Hite) and CM8 masked in Q1. Calibration Q_est = a + b Q_true per replicate;
# implied true rate = (real harmonised estimate - a)/b with the real estimate of the matching inversion (step 86: Gaussian 27.3,
# AERMOD 14.9). Outputs: results/osse/aermod_osse_harmonised_{summary,calibration}.csv. Env: OSSE_NREP (20), OSSE_CORES (3).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "osse"); NREP <- as.integer(envpath("OSSE_NREP", "20")); CORES <- as.integer(envpath("OSSE_CORES", "3")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A; sA <- A$sites
AE <- fread(AERMOD_FP)[met == "CM8" & year == 2025 & group %in% c("HMAIN", "HNORTH", "SUNCOR")]
d <- sprintf("%08d", AE$date_mst_hour_ending)
AE[, t := as.POSIXct(sprintf("20%s-%s-%s", substr(d, 1, 2), substr(d, 3, 4), substr(d, 5, 6)), tz = TZ_MST) + as.integer(substr(d, 7, 8))*3600]
AE[, ppb := conc_ug_m3_per_gps*PPB_PER_UGM3]; AW <- dcast(AE, t + site ~ group, value.var = "ppb")
he <- ceiling(as.numeric(A$t)/3600)*3600                                       # hour ending of each 5-min step
FP_AER <- setNames(lapply(A$sites, function(s) { w <- AW[site == s][match(he, as.numeric(t))]
  list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR, Asphalt = A$FP[[s]]$Asphalt) }), A$sites)
cat(sprintf("AERMOD on the 5-min grid: %.1f%% of Hite steps finite\n", 100*mean(sapply(FP_AER, function(f) mean(is.finite(f$Hite))))))

# ---- hourly harmonisation (as step 86) --------------------------------------------------------------------------------
H <- sort(unique(he)); ih <- match(he, H)
# hourly values = hour-end stamps, as step 86 (R/hourly.R hour_end()): the published value and the synthetic published value are
# trailing-hour means, so the hour-end stamp is the clock-hour mean; averaging the 12 stamps again was a two-hour smoothing
# (code audit 27-28 Dec 2026; rule committed before the rerun)
nH <- length(H); at_end <- (as.numeric(A$t) %% 3600) == 0
hmean <- function(x) { o <- rep(NA_real_, nH); o[ih[at_end]] <- x[at_end]; o }
Uh <- hmean(A$U); Vh <- hmean(A$V); th <- as.POSIXct(H, origin = "1970-01-01", tz = TZ_MST); dh <- day_of(th - 1)
sph <- sqrt(Uh^2 + Vh^2); trh <- !is.na(sph) & sph >= TRANSPORT_MIN_WS; mh <- list(CM8 = th > as.POSIXct("2025-04-01 00:30:00", tz = TZ_MST))
fp_h <- function(FP) lapply(FP, function(f) lapply(f, hmean))
FPH <- list(G = fp_h(A$FP), A = setNames(lapply(sA, function(s) { w <- AW[site == s][match(H, as.numeric(t))]
  list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR, Asphalt = hmean(A$FP[[s]]$Asphalt)) }), sA))
est_h <- function(pub, inv) { Eh <- sapply(sA, function(s) hmean(enhancement(pub[, s, drop = FALSE])[, 1]))
  median(ratio_by_site(Eh, FPH[[inv]], "Hite", trh, dh, th, site_mask = mh)$q) }
# real Gaussian estimate over the hours AERMOD can compute (steps 127, 138), for the AERMOD-truth calibration
real_valid <- A$real; for (s in sA) real_valid[!is.finite(FP_AER[[s]]$Hite), s] <- NA
REAL <- data.table(inv = c("G", "A", "Gv"), Q_real = c(est_h(A$real, "G"), est_h(A$real, "A"), est_h(real_valid, "G"))); print(REAL)
PAIR <- data.table(pairing = c("Gaussian truth (15 deg wind error), Gaussian inversion", "Gaussian truth (no wind error), Gaussian inversion",
                               "AERMOD truth, Gaussian inversion", "Gaussian truth (no wind error), AERMOD inversion",
                               "Gaussian truth (15 deg wind error), AERMOD inversion", "AERMOD truth, AERMOD inversion"),
                   id = c("GG15", "GG0", "AG", "GA0", "GA15", "AA"), truth = c("G15", "G0", "A", "G0", "G15", "A"), inv = c("G", "G", "G", "A", "A", "A"))
QS <- c(5, 20, 50)
run1 <- function(r) tryCatch({ rnd <- osse_draw(fr, r); TF <- list(G0 = A$FP, G15 = truth_fp(A, rnd, 15, "A"), A = FP_AER); rows <- list()
  for (Q in QS) { sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE, Q = Q)
    pubs <- lapply(TF, function(F) osse_synth(fr, rnd, sc, F, fr$B$FP)$pubA)
    for (k in seq_len(nrow(PAIR))) { p <- PAIR[k]; rows[[length(rows) + 1]] <- data.table(id = p$id, replicate = r, Q_true = Q, Q_est = est_h(pubs[[p$truth]], p$inv)) } }
  rbindlist(rows) }, error = function(e) data.table(id = "ERROR", replicate = r, Q_true = NA_real_, Q_est = NA_real_, err = conditionMessage(e)))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
if (any(R$id == "ERROR")) print(unique(R[id == "ERROR"]$err)); R <- R[id != "ERROR"][, ratio := Q_est/Q_true]; R <- merge(R, PAIR, by = "id")
S <- R[, .(median_ratio = median(ratio, na.rm = TRUE), p05 = quantile(ratio, .05, na.rm = TRUE, names = FALSE), p95 = quantile(ratio, .95, na.rm = TRUE, names = FALSE)), by = .(id, pairing, Q_true)]
CAL <- R[is.finite(Q_est), { cf <- coef(lm(Q_est ~ Q_true)); .(a = cf[1], b = cf[2]) }, by = .(id, pairing, inv, replicate)]
CAL[id == "AG", inv := "Gv"]; CAL <- merge(CAL, REAL, by = "inv")[, Qi := (Q_real - a)/b]
C2 <- CAL[, .(intercept = median(a), slope = median(b), real_estimate = Q_real[1], Q_true_implied = median(Qi), p05 = quantile(Qi, .05, names = FALSE), p95 = quantile(Qi, .95, names = FALSE)), by = .(id, pairing)]
C2 <- merge(C2, S[Q_true == 20, .(id, ratio20 = median_ratio)], by = "id"); C2[, id := factor(id, PAIR$id)]; setorder(C2, id)
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(S), file.path(OUT, "aermod_osse_harmonised_summary.csv")); fwrite(num(C2), file.path(OUT, "aermod_osse_harmonised_calibration.csv")); print(num(C2))
g <- function(i, col) C2[id == i][[col]]
record("aermod_osse_harmonised", real_gaussian = REAL[inv == "G"]$Q_real, real_aermod = REAL[inv == "A"]$Q_real,
       gg15_slope = g("GG15", "slope"), gg15_implied = g("GG15", "Q_true_implied"), ag_slope = g("AG", "slope"), ag_ratio20 = g("AG", "ratio20"), ag_implied_hourly_step87 = g("AG", "Q_true_implied"),
       ga0_slope = g("GA0", "slope"), ga0_ratio20 = g("GA0", "ratio20"), ga0_implied = g("GA0", "Q_true_implied"), aa_slope = g("AA", "slope"), aa_implied = g("AA", "Q_true_implied"), nrep = NREP)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
