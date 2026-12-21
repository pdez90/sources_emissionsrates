# Step 148: tables and decisions from the simulations of step 147 (rules fixed in step 147's header and here before any result was seen).
# DETECTION. For each Hite rate h and each variant: threshold = 95th percentile of the statistic at Suncor 0 ("own"; Hite known), and the step 141 threshold
#   (Hite 21, Suncor 0, modelled background; "fixed", Hite unknown). Power = share above. Detection limit = smallest Suncor rate with 80% power, linear
#   interpolation between simulated rates (">60" if never reached); 95% interval from 500 bootstrap resamples of replicates (threshold re-estimated).
# DECOMPOSITION. Hite 21: base, no_transport, no_noise, true_background, ideal, real background; interference = Hite 0 row; geometry = HYP alone and
#   the network median with HYP added (statistics hyp, net_hyp).
# DOMINANT FACILITY. Grid cells with Hite != Suncor: correct if the larger fitted rate belongs to the facility with the larger true rate. Joint fit
#   (j_hite vs j_sun) primary; the two single-facility ratio estimates (hite vs sun) secondary. Equal fitted rates count as wrong.
# SCENARIOS (Hite/Suncor): A 21/0, B 21/7.7, C 15/15, D 5/20, E 0/21, F 0/0; Suncor as point, and as fence area for B-E (A and F have no Suncor).
#   Diagnostic families (10 values each, one per site): mean, hsec, ssec, lrat, cor (step 147), and all 50 together.
#   For each family: scenario mean m_k and the pooled within-scenario covariance S of the six point scenarios, shrunk half-way to its diagonal.
#   D_k = Mahalanobis distance of the observed vector from m_k; p_k = share of scenario-k replicates at least as far from m_k. Rejected: p_k < 0.05.
#   A versus D: replicates split by odd/even; linear discriminant trained on odd, accuracy on even; observed log-likelihood ratio (D_D^2 - D_A^2)/2.
#   Held-out monitors: every decision repeated with each site's five values left out.
#   Surface: p and D for every grid truth (for Figure 4F).
# Env: SC_GLOB (regex of the sim files; default ^sim_[0-9]+\.csv\.gz$), SD_CORES (8; bootstrap of the detection limits, resamples drawn in the parent). Output: results/scenario_test/*.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); set.seed(148)
OUT2 <- file.path(RESULTS, "scenario_test"); fl <- list.files(OUT2, envpath("SC_GLOB", "^sim_[0-9]+\\.csv\\.gz$"), full.names = TRUE); R <- rbindlist(lapply(fl, fread)); cat(length(fl), "files,", uniqueN(R$rep), "replicates\n")
SUN <- sort(unique(R[variant == "grid" & geom == "point" & h == 21]$s)); NB <- 500
# ---------------- detection ----------------
dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
T21 <- function(D, st) quantile(D[variant == "grid" & geom == "point" & h == 21 & s == 0][[st]], .95, na.rm = TRUE)
curves <- function(D, st, hh, vv, base) { Z <- D[variant == vv & geom == "point" & h == hh]; if (!nrow(Z)) return(NULL); th_own <- quantile(Z[s == 0][[st]], .95, na.rm = TRUE); th_fix <- T21(base, st)
  Z[, .(power_own = mean(get(st) > th_own, na.rm = TRUE), power_fixed = mean(get(st) > th_fix, na.rm = TRUE), median_stat = median(get(st), na.rm = TRUE)), by = s][order(s)][, `:=`(threshold_own = th_own, threshold_fixed = th_fix)][] }
STATS <- c(sun = "network median, point (primary)", j_sun = "joint fit", cm2 = "CM2 alone", hyp = "hypothetical monitor alone", net_hyp = "network median with the hypothetical monitor")
JOBS <- rbind(CJ(h = sort(unique(R[variant == "grid"]$h)), variant = "grid", stat = names(STATS)), CJ(h = 21, variant = c("no_transport", "no_noise", "true_background", "ideal", "real"), stat = names(STATS)))
CU <- rbindlist(lapply(seq_len(nrow(JOBS)), function(k) { j <- JOBS[k]; z <- curves(R, j$stat, j$h, j$variant, R); if (is.null(z)) NULL else cbind(j, z) }))
reps <- unique(R$rep); RR <- lapply(seq_len(NB), function(b) sample(reps, replace = TRUE))   # bootstrap resamples drawn once, in the parent (same for every job)
boot_dl <- function(j) { Z <- R[variant == j$variant & geom == "point" & h == j$h, .(rep, s, v = get(j$stat))]; B0 <- R[variant == "grid" & geom == "point" & h == 21 & s == 0, .(rep, v = get(j$stat))]
  setkey(Z, rep); setkey(B0, rep); sapply(RR, function(rr) { Zb <- Z[J(rr), allow.cartesian = TRUE]; th_own <- quantile(Zb[s == 0]$v, .95, na.rm = TRUE); th_fix <- quantile(B0[J(rr)]$v, .95, na.rm = TRUE)
    zb <- Zb[, .(po = mean(v > th_own, na.rm = TRUE), pf = mean(v > th_fix, na.rm = TRUE)), by = s][order(s)]; c(dl_of(zb$po, zb$s), dl_of(zb$pf, zb$s)) }) }
BO <- parallel::mclapply(seq_len(nrow(JOBS)), function(k) boot_dl(JOBS[k]), mc.cores = as.integer(envpath("SD_CORES", "8")))
DL <- rbindlist(lapply(seq_len(nrow(JOBS)), function(k) { j <- JOBS[k]; z <- CU[h == j$h & variant == j$variant & stat == j$stat]; if (!nrow(z)) return(NULL)
  bo <- BO[[k]]
  cbind(j, data.table(threshold_own = z$threshold_own[1], fp_at_fixed_threshold = z[s == 0]$power_fixed, dl_own = dl_of(z$power_own, z$s), dl_own_lo = quantile(bo[1, ], .025), dl_own_hi = quantile(bo[1, ], .975),
    dl_fixed = dl_of(z$power_fixed, z$s), dl_fixed_lo = quantile(bo[2, ], .025), dl_fixed_hi = quantile(bo[2, ], .975), power_at_7.7 = z[s == 7.7]$power_own)) }))
DL[, stat_label := STATS[stat]]; CU[, stat_label := STATS[stat]]
fwrite(CU, file.path(OUT2, "detection_curves.csv")); fwrite(DL, file.path(OUT2, "detection_limits.csv"))
# ---------------- dominant facility ----------------
G <- R[variant == "grid" & geom == "point" & h != s]
DOM <- G[, .(correct_joint = mean(sign(j_hite - j_sun) == sign(h - s), na.rm = TRUE), correct_ratio = mean(sign(hite - sun) == sign(h - s), na.rm = TRUE), n = .N), by = .(h, s)][order(h, s)]
fwrite(DOM, file.path(OUT2, "dominant_grid.csv"))
# ---------------- competing scenarios ----------------
obs <- fread(file.path(OUT2, "observed_features.csv")); FAM <- c("mean", "hsec", "ssec", "lrat", "cor"); allc <- names(obs)
SC <- data.table(scen = c("A", "B", "C", "D", "E", "F"), h = c(21, 21, 15, 5, 0, 0), s = c(0, 7.7, 15, 20, 21, 0))
pick <- function(sc, geom) { g <- if (SC[scen == sc]$s == 0) "point" else geom; R[variant == "grid" & geom == g & h == SC[scen == sc]$h & s == SC[scen == sc]$s] }
mah <- function(X, m, Si) { Y <- sweep(X, 2, m); rowSums((Y %*% Si)*Y) }
prep <- function(cols, geom) { L <- lapply(SC$scen, function(k) { X <- as.matrix(pick(k, geom)[, ..cols]); X[complete.cases(X), , drop = FALSE] }); names(L) <- SC$scen
  W <- Reduce(`+`, lapply(L, function(X) crossprod(sweep(X, 2, colMeans(X)))))/(sum(sapply(L, nrow)) - length(L)); S <- 0.5*W + 0.5*diag(diag(W)); list(L = L, Si = solve(S), m = lapply(L, colMeans)) }
decide <- function(cols, geom) { P <- prep(cols, geom); o <- unlist(obs[, ..cols])
  rbindlist(lapply(SC$scen, function(k) { d0 <- mah(matrix(o, 1), P$m[[k]], P$Si); ds <- mah(P$L[[k]], P$m[[k]], P$Si); data.table(scen = k, D2_obs = d0, p = mean(ds >= d0), rejected = mean(ds >= d0) < 0.05) }))[,
    llr_D_over_A := (mah(matrix(o, 1), P$m$A, P$Si) - mah(matrix(o, 1), P$m$D, P$Si))/2][] }
lda_AD <- function(cols, geom) { P <- prep(cols, geom); a <- pick("A", geom); d <- pick("D", geom); tr <- function(Z) as.matrix(Z[rep %% 2 == 1, ..cols]); te <- function(Z) as.matrix(Z[rep %% 2 == 0, ..cols])
  Xa <- tr(a); Xd <- tr(d); Xa <- Xa[complete.cases(Xa), , drop = FALSE]; Xd <- Xd[complete.cases(Xd), , drop = FALSE]; W <- (crossprod(sweep(Xa, 2, colMeans(Xa))) + crossprod(sweep(Xd, 2, colMeans(Xd))))/(nrow(Xa) + nrow(Xd) - 2)
  Si <- solve(0.5*W + 0.5*diag(diag(W))); w <- Si %*% (colMeans(Xd) - colMeans(Xa)); c0 <- sum(w*(colMeans(Xd) + colMeans(Xa))/2)
  Ta <- te(a); Td <- te(d); Ta <- Ta[complete.cases(Ta), , drop = FALSE]; Td <- Td[complete.cases(Td), , drop = FALSE]
  data.table(accuracy_A_vs_D = (sum(Ta %*% w < c0) + sum(Td %*% w >= c0))/(nrow(Ta) + nrow(Td)), obs_side = if (sum(unlist(obs[, ..cols])*w) >= c0) "D" else "A") }
FAMS <- c(setNames(lapply(FAM, function(f) grep(paste0("^", f, "_"), allc, value = TRUE)), FAM), list(all = allc))
DEC <- rbindlist(lapply(c("point", "fence"), function(geom) rbindlist(lapply(names(FAMS), function(f) cbind(geom = geom, family = f, decide(FAMS[[f]], geom), lda_AD(FAMS[[f]], geom))))))
fwrite(DEC, file.path(OUT2, "scenario_decisions.csv"))
S10 <- sub("^mean_", "", grep("^mean_", allc, value = TRUE))
LOO <- rbindlist(lapply(S10, function(st) { cols <- allc[!grepl(paste0("_", st, "$"), allc)]; cbind(left_out = st, decide(cols, "point"), lda_AD(cols, "point")) }))
fwrite(LOO, file.path(OUT2, "scenario_leave_one_site_out.csv"))
FT <- rbindlist(lapply(c("point", "fence"), function(geom) rbindlist(lapply(SC$scen, function(k) { Z <- pick(k, geom); rbindlist(lapply(allc, function(cn) data.table(geom = geom, scen = k, feature = cn,
  observed = obs[[cn]], sim_median = median(Z[[cn]], na.rm = TRUE), sim_p05 = quantile(Z[[cn]], .05, na.rm = TRUE), sim_p95 = quantile(Z[[cn]], .95, na.rm = TRUE),
  obs_percentile = 100*mean(Z[[cn]] <= obs[[cn]], na.rm = TRUE)))) }))))
fwrite(FT, file.path(OUT2, "scenario_feature_table.csv"))
# ADDED AFTER THE RESULTS WERE SEEN (21 Dec 2026), so exploratory: the misfit is concentrated at CM3, CM4 and CM5 (RAMP sensors all 2025, unresolved offsets) and CM8
#   (RAMP until 2 Apr 2025). The same test, each family, on the four sites with T101 analysers all year (CM1, CM2, CM7, CM10) and on the three RAMP sites.
SETS <- list(T101_all_year = c("CM1", "CM2", "CM7", "CM10"), RAMP_all_year = c("CM3", "CM4", "CM5"))
BYI <- rbindlist(lapply(names(SETS), function(nm) rbindlist(lapply(c(FAM, "all"), function(f) { cols <- if (f == "all") as.vector(outer(FAM, SETS[[nm]], paste, sep = "_")) else paste(f, SETS[[nm]], sep = "_")
  cbind(sites = nm, family = f, decide(cols, "point")) }))))
fwrite(BYI, file.path(OUT2, "scenario_decisions_by_instrument_POSTHOC.csv")); print(dcast(BYI, sites + family ~ scen, value.var = "p"))
P <- prep(allc, "point"); o <- unlist(obs[, ..allc])
SURF <- R[variant == "grid" & geom == "point", { X <- as.matrix(.SD); X <- X[complete.cases(X), , drop = FALSE]; m <- colMeans(X); d0 <- mah(matrix(o, 1), m, P$Si); list(D2_obs = d0, p = mean(mah(X, m, P$Si) >= d0)) }, by = .(h, s), .SDcols = allc]
fwrite(SURF, file.path(OUT2, "scenario_surface.csv"))
if (!nzchar(Sys.getenv("SC_NORECORD"))) do.call(record, c(list("scenario_test"), list(nrep = uniqueN(R$rep), dl_primary_h21 = DL[h == 21 & variant == "grid" & stat == "sun"]$dl_own, dl_primary_h21_fixed = DL[h == 21 & variant == "grid" & stat == "sun"]$dl_fixed,
  A_p_all = DEC[geom == "point" & family == "all" & scen == "A"]$p, D_p_all = DEC[geom == "point" & family == "all" & scen == "D"]$p, acc_AD_all = DEC[geom == "point" & family == "all" & scen == "A"]$accuracy_A_vs_D,
  llr_D_over_A_all = DEC[geom == "point" & family == "all" & scen == "A"]$llr_D_over_A)))
options(width = 250); print(DL[, .(h, variant, stat, threshold_own, fp_at_fixed_threshold, dl_own, dl_own_lo, dl_own_hi, dl_fixed, power_at_7.7)]); print(dcast(DOM, h ~ s, value.var = "correct_joint"))
print(DEC[, .(geom, family, scen, D2_obs = signif(D2_obs, 3), p, rejected, llr_D_over_A = signif(llr_D_over_A, 3), accuracy_A_vs_D, obs_side)]); print(LOO[scen %in% c("A", "D"), .(left_out, scen, p, llr_D_over_A, accuracy_A_vs_D)])
print(SURF[order(-p)][1:10])
