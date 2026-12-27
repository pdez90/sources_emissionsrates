# Step 77: background-method selection with criteria fixed in advance, and a contamination test of the matched crosswind
# controls (review follow-up 1; extends step 65).
# Methods (as step 65): q10_6h (primary, centred rolling 10th percentile), q50_24h (signed 24-h rolling median), crosswind
# (matched controls: sites whose modelled known-source footprint < 0.01), upwind (crosswind controls upwind of Hite), gam
# (joint smooth). Crosswind variants for the sensitivity test (c): footprint threshold 0.003 / 0.03 / 0.1; angle windows
# (control = no modelled source within +/-X deg of the wind-from direction, X = 30/60/90); "clean" (fp < 0.01 and no
# known or suspected source, incl. the NW hotspot and the residual-scan peak, within +/-30 deg upwind).
# Criteria, fixed before looking at the Hite values and identical for every method:
#   C1 known-source recovery slope b and intercept a (Q_est = a + b Q_true over 5/20/50, S5: 15 deg, lognormal, background)
#   C2 recovery ratio at Q = 20 under 15 deg and under 30 deg wind error (S5 and S5 with 30 deg)
#   C3 false-positive floor at Q = 0 (median and p95)
#   C4 real-data placebos (step-64 clean nodes): median and p95, all nodes and distance-matched
#   C5 Hite percentile among distance-matched placebos
#   C6 day-block bootstrap relative width (95% interval / estimate) on the real data
# Score: rank of each method on |b - 1| + |a|/20 (C1), |ratio15 - 1| and |ratio30 - 1| (C2), fp median / 20 (C3), placebo
# p95 (C4, all nodes), 100 - percentile (C5) and relative width (C6); the sum of ranks decides; ties go to the simpler method.
# Contamination of the crosswind controls:
#   (a) simulation: Hite-only truth (20 t/yr) with plume width base / sigma x1.5,1.25 / alt (area + sigma + no stable
#       class) and wind error 0 / 15 / 30 deg; self-subtraction = 1 - sum(enhancement)/sum(truth) over the target's
#       Hite-downwind steps, and the share of control site-steps that carry > 0.1 ppb of true Hite signal
#   (b) real data: offset-adjusted control concentrations by what lies within +/-30 deg upwind of the control site
#   (c) the crosswind variants above: real Hite estimate, bootstrap, S5 recovery and distance-matched placebos
# Env: ES_NREP (20), ES_CORES (8), ES_NREP_A (5). Outputs: results/estimator_selection/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "estimator_selection"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("ES_NREP", "20")); CORES <- as.integer(envpath("ES_CORES", "8")); NREP_A <- as.integer(envpath("ES_NREP_A", "5")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A; S <- A$sites
sp <- sqrt(A$U^2 + A$V^2); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; wfr <- wind_from(A$U, A$V); wto <- (wfr + 180) %% 360
hrly <- as.integer(floor((as.numeric(A$t) - 1)/3600))
HOT <- c(39.823, -104.974); SCAN <- c(39.810, -104.962)
SRC <- list(Hite = list(SOURCES$HiteMain, SOURCES$HiteNorth), Suncor = list(SOURCES$Suncor), Asphalt = list(SOURCES$Trumbull, SOURCES$DenverRoofing),
            NW_hotspot = list(HOT), residual_scan = list(SCAN))
upsec <- function(src, win) sapply(S, function(s) { r <- rep(FALSE, length(wfr)); for (p in SRC[[src]]) { b <- bearing(SITES[[s]], p[1:2])["bearing"]; r <- r | (abs(angdiff(wfr, b)) <= win) }; r[is.na(r)] <- FALSE; r })

# ---- enhancement definitions -------------------------------------------------------------------------------------------
roll_enh <- function(M, p, w) { E <- M; for (j in seq_len(ncol(M))) E[, j] <- M[, j] - roll_q10_centered(M[, j], w*12, p = p); E }
ctl_enh <- function(M, ctl) {
  off <- sapply(seq_along(S), function(j) median(M[ctl[, j], j], na.rm = TRUE)); off[!is.finite(off)] <- 0
  X <- sweep(M, 2, off); X[!ctl] <- NA; E <- M
  for (j in seq_along(S)) { Xo <- X[, -j, drop = FALSE]; n <- rowSums(is.finite(Xo))
    b <- apply(Xo, 1, median, na.rm = TRUE); b[n < 2] <- NA; E[, j] <- M[, j] - (b + off[j]) }
  E }
totfp <- sapply(S, function(s) Reduce(`+`, A$FP[[s]]))
upw <- sapply(S, function(s) { b <- bearing(SITES[[s]], SOURCES$HiteMain[1:2])["bearing"]; abs(angdiff(wto, b)) <= 60 })
upw[is.na(upw)] <- FALSE
modsec <- function(X) Reduce(`|`, lapply(c("Hite", "Suncor", "Asphalt"), upsec, win = X))
known_any30 <- Reduce(`|`, lapply(names(SRC), upsec, win = 30))
CTL <- list(crosswind = !is.na(totfp) & totfp < 0.01,
            cw_fp0.003 = !is.na(totfp) & totfp < 0.003, cw_fp0.03 = !is.na(totfp) & totfp < 0.03, cw_fp0.1 = !is.na(totfp) & totfp < 0.1,
            cw_ang30 = !modsec(30) & !is.na(wfr), cw_ang60 = !modsec(60) & !is.na(wfr), cw_ang90 = !modsec(90) & !is.na(wfr))
CTL$cw_clean <- CTL$crosswind & !known_any30
CTL$upwind <- CTL$crosswind & upw
print(sapply(CTL, function(m) round(mean(m[base, ]), 3)))
MAIN <- c("q10_6h", "q50_24h", "crosswind", "upwind", "gam")
enh_list <- function(M) { E <- list(q10_6h = roll_enh(M, 0.10, 6), q50_24h = roll_enh(M, 0.50, 24)); for (k in names(CTL)) E[[k]] <- ctl_enh(M, CTL[[k]]); E }
gam_fit <- function(M, FP, target = "Hite", days = NULL) {
  q <- c()
  for (j in seq_along(S)) { s <- S[j]; m <- base & hour_end(A$t) & is.finite(M[, j]); if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]   # hour-end rows (R/hourly.R)
    g <- site_gain(s, A$t, "instrument"); F <- FP[[s]]; d <- data.table(h = hrly[m], dd = A$day[m], o = M[m, j]/g[m]); for (k in names(F)) d[[k]] <- F[[k]][m]
    d <- d[, lapply(.SD, mean, na.rm = TRUE), by = .(h, dd)]; d <- d[complete.cases(d)]
    if (!is.null(days)) { w <- table(days)[as.character(d$dd)]; w[is.na(w)] <- 0; d[, wt := as.numeric(w)]; d <- d[wt > 0] } else d[, wt := 1]
    if (nrow(d) < 200) next
    d[, `:=`(td = h/24, hr = h %% 24)]
    f <- as.formula(paste("o ~ s(td, k = 120) + s(hr, bs = 'cc', k = 8) +", paste(names(F), collapse = " + ")))
    fit <- tryCatch(mgcv::bam(f, data = d, weights = wt, discrete = TRUE), error = function(e) NULL); if (is.null(fit)) next
    q[s] <- coef(fit)[target]*TPY_PER_GS }
  if (length(q)) median(q) else NA_real_ }
rq <- function(E, FP, target = "Hite") ratio_by_site(E, FP, target, base, A$day, A$t, site_mask = A$site_mask)
methods_q <- function(M, FP, target = "Hite", EL = enh_list(M), gam = TRUE) {
  out <- sapply(EL, function(E) { q <- rq(E, FP, target)$q; if (length(q)) median(q) else NA_real_ }); if (gam) out["gam"] <- gam_fit(M, FP, target); out }

# ---- real data: estimate and bootstrap ------------------------------------------------------------------------------
EL_real <- enh_list(A$real); real <- methods_q(A$real, A$FP, EL = EL_real); print(round(real, 2))
BOOT <- rbindlist(lapply(names(EL_real), function(k) { r <- rq(EL_real[[k]], A$FP); b <- boot_site_median(r$daily, 500, 77)
  data.table(method = k, Q = real[[k]], boot_lo = b[1], boot_hi = b[3]) }))
udays <- sort(unique(A$day[base])); set.seed(77)
DS <- lapply(1:40, function(i) sample(udays, length(udays), TRUE))   # drawn here, not in the workers, so the interval repeats
gb <- unlist(parallel::mclapply(DS, function(d) gam_fit(A$real, A$FP, days = d), mc.cores = CORES))
BOOT <- rbind(BOOT, data.table(method = "gam", Q = real[["gam"]], boot_lo = quantile(gb, 0.025, na.rm = TRUE, names = FALSE), boot_hi = quantile(gb, 0.975, na.rm = TRUE, names = FALSE)))
BOOT[, rel_width := (boot_hi - boot_lo)/abs(Q)]

# ---- placebos (step-64 clean nodes) ---------------------------------------------------------------------------------
pg <- fread(file.path(RESULTS, "placebo", "placebo_grid.csv"))
hd <- sum(unlist(HITE_SPLIT)*sapply(c("HiteMain", "HiteNorth"), function(k) median(sapply(SITES[S], function(p) bearing(SOURCES[[k]][1:2], p[1:2])["dist"]))))
pn <- pg[flag == "" & n_sites >= 3][, dm := abs(d_med_site_m/hd - 1) <= 0.3]
old <- fread(file.path(RESULTS, "background", "background_real_placebos.csv"))     # step 65: q10_6h, q50_24h, crosswind, upwind, gam (same nodes)
newk <- setdiff(names(EL_real), unique(old$method))
PL <- parallel::mclapply(seq_len(nrow(pn)), function(k) tryCatch({
  SOURCES$Placebo <<- c(pn$lat[k], pn$lon[k], 3)
  FP <- setNames(lapply(S, function(s) c(list(Placebo = footprint(s, A$U, A$V, A$hr, list(Placebo = 1))), A$FP[[s]])), S)
  q <- sapply(EL_real[newk], function(E) { x <- rq(E, FP, "Placebo")$q; if (length(x)) median(x) else NA_real_ })
  data.table(node = pn$node[k], dm = pn$dm[k], method = names(q), Q = unname(q)) }, error = function(e) conditionMessage(e)), mc.cores = CORES)
PL <- rbind(old[method %in% c(MAIN, names(EL_real))], rbindlist(PL[sapply(PL, is.data.table)]))
fwrite(PL, file.path(OUT, "es_real_placebos.csv"))

# ---- OSSE: S5 (15 deg) at 0/5/20/50 and S5 with 30 deg at 5/20/50 ----------------------------------------------------
run1 <- function(r) tryCatch({ rnd <- osse_draw(fr, r); rows <- list()
  old <- CCND_GAIN; assign("CCND_GAIN", 0.70, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  for (dsd in c(15, 30)) { TF <- truth_fp(A, rnd, dsd, "A")
    for (Q in if (dsd == 15) c(0, 5, 20, 50) else c(5, 20, 50)) { sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = dsd, var = "lognorm", bg = TRUE, Q = Q)
      pub <- osse_synth(fr, rnd, sc, TF, fr$B$FP)$pubA; q <- methods_q(pub, A$FP)
      rows[[length(rows) + 1]] <- data.table(replicate = r, dsd = dsd, Q_true = Q, method = names(q), Q_est = unname(q)) } }
  rbindlist(rows) }, error = function(e) data.table(replicate = r, dsd = NA_real_, Q_true = NA_real_, method = paste("ERROR", conditionMessage(e)), Q_est = NA_real_))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE))
if (any(grepl("^ERROR", R$method))) print(unique(R[grepl("^ERROR", method)]$method)); R <- R[!grepl("^ERROR", method)]
fwrite(R[, .(replicate, dsd, Q_true, method, Q_est = round(Q_est, 3))], file.path(OUT, "es_osse.csv"))

# ---- selection table ------------------------------------------------------------------------------------------------
CAL <- R[Q_true > 0 & is.finite(Q_est), { cf <- coef(lm(Q_est ~ Q_true)); .(a = cf[1], b = cf[2]) }, by = .(method, dsd, replicate)]
CAL <- merge(CAL, data.table(method = names(real), Q_real = unname(real)), by = "method")[, Qi := (Q_real - a)/b]
cal_s <- function(d) CAL[dsd == d, .(a = median(a), b = median(b), implied = median(Qi), implied_lo = quantile(Qi, .05, names = FALSE), implied_hi = quantile(Qi, .95, names = FALSE)), by = method]
c15 <- cal_s(15); c30 <- cal_s(30); setnames(c30, c("a", "b", "implied", "implied_lo", "implied_hi"), paste0(c("a", "b", "implied", "implied_lo", "implied_hi"), "_30"))
TAB <- Reduce(function(x, y) merge(x, y, by = "method", all.x = TRUE), list(BOOT, c15, c30,
  R[Q_true == 20, .(ratio20_15 = median(Q_est[dsd == 15]/20, na.rm = TRUE), ratio20_30 = median(Q_est[dsd == 30]/20, na.rm = TRUE)), by = method],
  R[Q_true == 0, .(fp_median = median(Q_est, na.rm = TRUE), fp_p95 = quantile(Q_est, .95, na.rm = TRUE, names = FALSE)), by = method],
  PL[, .(pl_all_median = median(Q, na.rm = TRUE), pl_all_p95 = quantile(Q, .95, na.rm = TRUE, names = FALSE)), by = method],
  PL[dm == TRUE, .(pl_dm_median = median(Q, na.rm = TRUE), pl_dm_p95 = quantile(Q, .95, na.rm = TRUE, names = FALSE)), by = method]))
for (m in TAB$method) TAB[method == m, hite_pct_dm := 100*mean(PL[method == m & dm == TRUE]$Q < real[[m]], na.rm = TRUE)]
TAB[, `:=`(c1 = abs(b - 1) + abs(a)/20, c2a = abs(ratio20_15 - 1), c2b = abs(ratio20_30 - 1), c3 = abs(fp_median)/20, c4 = pl_all_p95, c5 = 100 - hite_pct_dm, c6 = rel_width)]
rk <- function(d) { cr <- c("c1", "c2a", "c2b", "c3", "c4", "c5", "c6"); d <- copy(d); for (c in cr) d[, paste0("rank_", c) := frank(get(c), ties.method = "min", na.last = "keep")]
  d[, score := rowSums(.SD, na.rm = TRUE), .SDcols = paste0("rank_", cr)][order(score)] }
SEL <- rk(TAB[method %in% MAIN]); ALLR <- rk(TAB)
num <- function(d) { d <- copy(d); n <- names(d)[sapply(d, is.numeric)]; d[, (n) := lapply(.SD, signif, 4), .SDcols = n]; d }
fwrite(num(SEL), file.path(OUT, "es_selection_main.csv")); fwrite(num(ALLR), file.path(OUT, "es_selection_all_variants.csv")); print(num(SEL)); print(num(ALLR)[, .(method, Q, boot_lo, boot_hi, b, a, implied, implied_30, ratio20_15, ratio20_30, fp_median, pl_dm_median, pl_dm_p95, hite_pct_dm, score)])

# ---- (a) self-subtraction in simulation ------------------------------------------------------------------------------
SS <- rbindlist(lapply(seq_len(NREP_A), function(r) { rnd <- osse_draw(fr, 1000 + r)
  rbindlist(lapply(c("base", "sigma", "alt"), function(kn) rbindlist(lapply(c(0, 15, 30), function(dsd) {
    TF <- truth_fp(A, rnd, dsd, "A", kn); Mh <- sapply(S, function(s) 20/TPY_PER_GS*TF[[s]]$Hite); Mh[!is.finite(Mh)] <- 0; Mh[!A$avail] <- NA
    dw <- sapply(S, function(s) base & is.finite(A$FP[[s]]$Hite) & A$FP[[s]]$Hite > 0.05)
    EL <- list(q10_6h = roll_enh(Mh, 0.10, 6), q50_24h = roll_enh(Mh, 0.50, 24)); for (k in names(CTL)) EL[[k]] <- ctl_enh(Mh, CTL[[k]])
    rbindlist(lapply(names(EL), function(k) { E <- EL[[k]]; ok <- dw & is.finite(E) & is.finite(Mh)
      ctl <- if (k %in% names(CTL)) CTL[[k]] & base & is.finite(Mh) else NULL
      data.table(replicate = r, kernel = kn, wind_err = dsd, method = k, self_subtraction = 1 - sum(E[ok])/sum(Mh[ok]),
                 ctl_share_gt0.1 = if (is.null(ctl)) NA_real_ else mean(Mh[ctl] > 0.1), ctl_mean_hite_ppb = if (is.null(ctl)) NA_real_ else mean(Mh[ctl]),
                 target_mean_hite_ppb = mean(Mh[ok])) })) }))) ) }))
SSs <- SS[, .(self_subtraction = median(self_subtraction), ctl_share_gt0.1 = median(ctl_share_gt0.1), ctl_mean_hite_ppb = median(ctl_mean_hite_ppb), target_mean_hite_ppb = median(target_mean_hite_ppb)), by = .(method, kernel, wind_err)]
fwrite(num(SSs), file.path(OUT, "es_self_subtraction.csv")); print(num(SSs[method %in% c("q10_6h", "crosswind", "cw_clean", "cw_ang60", "upwind")]))

# ---- (b) real control hours by upwind sector ------------------------------------------------------------------------
ctl <- CTL$crosswind; off <- sapply(seq_along(S), function(j) median(A$real[ctl[, j], j], na.rm = TRUE)); X <- sweep(A$real, 2, off)
SECT <- lapply(names(SRC), upsec, win = 30); names(SECT) <- names(SRC)
lab <- matrix("none", nrow(X), ncol(X)); for (k in rev(names(SRC))) lab[SECT[[k]]] <- k
ok <- ctl & base & is.finite(X); dd <- data.table(site = S[col(X)[ok]], sector = lab[ok], x = X[ok], day = A$day[row(X)[ok]])
CB <- dd[, .(n_steps = .N, share = .N/nrow(dd), mean_ppb = mean(x), median_ppb = median(x), p90_ppb = quantile(x, .9, names = FALSE)), by = sector]
set.seed(78); udd <- unique(dd$day)
bt <- replicate(300, { k <- sample(udd, length(udd), TRUE); z <- dd[data.table(day = k), on = "day", allow.cartesian = TRUE]; z[, mean(x), by = sector][, setNames(V1, sector)] - z[sector == "none", mean(x)] })
bt <- if (is.list(bt)) rbindlist(lapply(bt, as.list), fill = TRUE) else as.data.table(t(bt))
CB <- merge(CB, data.table(sector = names(bt), diff_vs_none_lo = sapply(bt, quantile, .025, na.rm = TRUE), diff_vs_none_hi = sapply(bt, quantile, .975, na.rm = TRUE)), by = "sector", all.x = TRUE)
CB[, diff_vs_none := mean_ppb - CB[sector == "none", mean_ppb]]
CBs <- dd[, .(n = .N, mean_ppb = mean(x)), by = .(site, sector)]
fwrite(num(CB), file.path(OUT, "es_control_sectors.csv")); fwrite(num(CBs), file.path(OUT, "es_control_sectors_by_site.csv")); print(num(CB))

k <- function(m, c) SEL[method == m][[c]]
record("estimator_selection", winner = SEL$method[1], ranking = paste(SEL$method, collapse = ">"),
       q10_Q = k("q10_6h", "Q"), q10_implied = k("q10_6h", "implied"), cw_Q = k("crosswind", "Q"), cw_implied = k("crosswind", "implied"),
       cw_clean_Q = ALLR[method == "cw_clean"]$Q, cw_selfsub_base15 = SSs[method == "crosswind" & kernel == "base" & wind_err == 15]$self_subtraction,
       q10_selfsub_base15 = SSs[method == "q10_6h" & kernel == "base" & wind_err == 15]$self_subtraction,
       ctl_suncor_diff = CB[sector == "Suncor"]$diff_vs_none, nrep = NREP)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
