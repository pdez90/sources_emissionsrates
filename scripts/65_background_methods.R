# Step 65: does the background method drive Hite's estimate and its false-positive floor? (review item B)
# Primary (2025, CM8-scaled wind, transport hours, sites CM1-5/7/8/10, CM8 masked Q1, zeros-retained ratio, site median) with
# the enhancement re-defined by:
#   q{p}_{w}h  centred rolling p-th percentile over w hours (primary = q10_6h): p = 5/10/25, w = 3/6/12/24
#   crosswind  matched controls: at each 5-min step, the median of the sites that are not downwind of any modelled source
#              (total modelled footprint < 0.01 ppb per g/s), each control shifted by its own median offset (the site's median
#              when it is itself a control), plus the target site's offset; >= 2 controls
#   upwind     as crosswind, but only controls that lie upwind of Hite (site -> Hite bearing within 60 deg of the wind-to direction)
#   gam        joint model per site, hourly means: H2S/gain = s(time, k = 120) + s(hour, cyclic) + Q_H f_H + Q_S f_S + Q_A f_A
#              (mgcv::bam, transport hours); Q_H = the Hite coefficient; site median
#   q50_{6,24}h signed enhancement: centred rolling median baseline, so noise enters with both signs (nothing is clipped or floored
#              anywhere in the estimator; the CCND publisher floors concentrations at 0, which no method here can undo)
# For each: the real 2025 Hite estimate; the whole step-64 placebo map (370 clean nodes; distance-matched subset +/-30%) on the
# real data; and the realistic OSSE (S5_bg_lognormal of R/osse.R, same seeds) at Q_Hite = 0 (false positive), 5, 20, 50 t/yr,
# fitted as Q_est = a + b Q_true over 5/20/50. Outputs: results/background/*. Env: BG_NREP (20), BG_CORES (10).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "background"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("BG_NREP", "20")); CORES <- as.integer(envpath("BG_CORES", "10")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A; S <- A$sites
sp <- sqrt(A$U^2 + A$V^2); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; wto <- (wind_from(A$U, A$V) + 180) %% 360
hrly <- as.integer(floor((as.numeric(A$t) - 1)/3600))                         # hour index (hour ending)

# ---- background methods ---------------------------------------------------------------------------------------------
ROLL <- rbind(CJ(p = c(0.05, 0.10, 0.25), w = c(3, 6, 12, 24))[!(p != 0.10 & w != 6)], data.table(p = 0.5, w = c(6, 24)))   # percentile at 6 h, window at q10; signed (median) baselines
roll_enh <- function(M, p, w) { E <- M; for (j in seq_len(ncol(M))) E[, j] <- M[, j] - roll_q10_centered(M[, j], w*12, p = p); E }
totfp <- sapply(S, function(s) Reduce(`+`, A$FP[[s]]))                       # modelled known-source footprint per site
isctl <- !is.na(totfp) & totfp < 0.01
upw <- sapply(S, function(s) { b <- bearing(SITES[[s]], SOURCES$HiteMain[1:2])["bearing"]; abs(angdiff(wto, b)) <= 60 })
ctl_enh <- function(M, ctl) {
  off <- sapply(seq_along(S), function(j) median(M[ctl[, j], j], na.rm = TRUE))
  X <- sweep(M, 2, off); X[!ctl] <- NA; E <- M
  for (j in seq_along(S)) { Xo <- X[, -j, drop = FALSE]; n <- rowSums(is.finite(Xo))
    b <- apply(Xo, 1, median, na.rm = TRUE); b[n < 2] <- NA; E[, j] <- M[, j] - (b + off[j]) }
  E
}
gam_q <- function(M, FP, target = "Hite", gain = CCND_GAIN) {
  q <- c()
  for (j in seq_along(S)) { s <- S[j]; m <- base & hour_end(A$t) & is.finite(M[, j]); if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]   # hour-end rows (R/hourly.R)
    g <- site_gain(s, A$t, "instrument")
    F <- FP[[s]]; d <- data.table(h = hrly[m], o = M[m, j]/g[m]); for (k in names(F)) d[[k]] <- F[[k]][m]
    d <- d[, lapply(.SD, mean, na.rm = TRUE), by = h]; d <- d[complete.cases(d)]
    if (nrow(d) < 200) next
    d[, `:=`(td = h/24, hr = h %% 24)]
    f <- as.formula(paste("o ~ s(td, k = 120) + s(hr, bs = 'cc', k = 8) +", paste(names(F), collapse = " + ")))
    fit <- tryCatch(mgcv::bam(f, data = d, discrete = TRUE), error = function(e) NULL); if (is.null(fit)) next
    q[s] <- coef(fit)[target]*TPY_PER_GS }
  if (length(q)) median(q) else NA_real_
}
enh_list <- function(M) { E <- list(); for (i in seq_len(nrow(ROLL))) E[[sprintf("q%02d_%dh", round(100*ROLL$p[i]), ROLL$w[i])]] <- roll_enh(M, ROLL$p[i], ROLL$w[i])
  E$crosswind <- ctl_enh(M, isctl); E$upwind <- ctl_enh(M, isctl & upw); E }
methods_q <- function(M, FP, target = "Hite", EL = enh_list(M)) {           # EL: the enhancement matrices (target-independent)
  rq <- function(E) { q <- ratio_by_site(E, FP, target, base, A$day, A$t, site_mask = A$site_mask)$q; if (length(q)) median(q) else NA_real_ }
  out <- sapply(EL, rq); out["gam"] <- gam_q(M, FP, target); out
}

# ---- real data: Hite and distance-matched placebos -------------------------------------------------------------------
EL_real <- enh_list(A$real); real <- methods_q(A$real, A$FP, EL = EL_real); print(round(real, 2))
pg <- fread(file.path(RESULTS, "placebo", "placebo_grid.csv"))
hd <- sum(unlist(HITE_SPLIT)*sapply(c("HiteMain", "HiteNorth"), function(k) median(sapply(SITES[S], function(p) bearing(SOURCES[[k]][1:2], p[1:2])["dist"]))))
pn <- pg[flag == "" & n_sites >= 3][, dm := abs(d_med_site_m/hd - 1) <= 0.3]   # the whole clean step-64 map; dm = distance-matched
PL <- parallel::mclapply(seq_len(nrow(pn)), function(k) tryCatch({
  SOURCES$Placebo <<- c(pn$lat[k], pn$lon[k], 3)
  FP <- setNames(lapply(S, function(s) c(list(Placebo = footprint(s, A$U, A$V, A$hr, list(Placebo = 1))), A$FP[[s]])), S)
  q <- methods_q(A$real, FP, "Placebo", EL_real); data.table(node = pn$node[k], dm = pn$dm[k], method = names(q), Q = unname(q)) }, error = function(e) conditionMessage(e)), mc.cores = CORES)
bad <- !sapply(PL, is.data.table); if (any(bad)) { cat(sum(bad), "placebo nodes failed:\n"); print(head(unique(unlist(lapply(PL[bad], as.character))))) }; PL <- rbindlist(PL[!bad])
fwrite(PL, file.path(OUT, "background_real_placebos.csv"))

# ---- OSSE ----------------------------------------------------------------------------------------------------------
QS <- c(0, 5, 20, 50)
run1 <- function(r) tryCatch({ rnd <- osse_draw(fr, r); TF <- truth_fp(A, rnd, 15, "A"); rows <- list()
  old <- CCND_GAIN; assign("CCND_GAIN", 0.70, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  for (Q in QS) { sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE, Q = Q)
    pub <- osse_synth(fr, rnd, sc, TF, fr$B$FP)$pubA; q <- methods_q(pub, A$FP)
    rows[[length(rows) + 1]] <- data.table(replicate = r, Q_true = Q, method = names(q), Q_est = unname(q)) }
  rbindlist(rows) }, error = function(e) data.table(replicate = r, Q_true = NA_real_, method = paste("ERROR", conditionMessage(e)), Q_est = NA_real_))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE))
if (any(grepl("^ERROR", R$method))) print(unique(R[grepl("^ERROR", method)]$method)); R <- R[!grepl("^ERROR", method)]
fwrite(R[, .(replicate, Q_true, method, Q_est = round(Q_est, 3))], file.path(OUT, "background_osse.csv"))
CAL <- R[Q_true > 0 & is.finite(Q_est), { cf <- coef(lm(Q_est ~ Q_true)); .(a = cf[1], b = cf[2]) }, by = .(method, replicate)]
CAL <- merge(CAL, data.table(method = names(real), Q_real = unname(real)), by = "method")[, Qi := (Q_real - a)/b]
SUM <- merge(CAL[, .(intercept = median(a), slope = median(b), Q_real = Q_real[1], Q_true_implied = median(Qi),
                     implied_p05 = quantile(Qi, 0.05, names = FALSE), implied_p95 = quantile(Qi, 0.95, names = FALSE)), by = method],
             R[Q_true == 0, .(fp_osse_median = median(Q_est, na.rm = TRUE), fp_osse_p95 = quantile(Q_est, 0.95, na.rm = TRUE, names = FALSE)), by = method], by = "method")
SUM <- merge(SUM, R[Q_true == 20, .(ratio_q20 = median(Q_est/20, na.rm = TRUE)), by = method], by = "method")
SUM <- merge(SUM, PL[dm == TRUE, .(placebo_real_median = median(Q, na.rm = TRUE), placebo_real_p95 = quantile(Q, 0.95, na.rm = TRUE, names = FALSE)), by = method], by = "method")
SUM <- merge(SUM, PL[, .(placebo_all_median = median(Q, na.rm = TRUE), placebo_all_p95 = quantile(Q, 0.95, na.rm = TRUE, names = FALSE), placebo_all_gt5 = mean(Q > 5, na.rm = TRUE)), by = method], by = "method")
for (m in SUM$method) SUM[method == m, `:=`(hite_pct_among_placebos = 100*mean(PL[method == m & dm == TRUE]$Q < real[m], na.rm = TRUE), hite_pct_all = 100*mean(PL[method == m]$Q < real[m], na.rm = TRUE))]
SUM[, `:=`(signal_over_placebo = Q_real - placebo_real_median)]
ord <- c(sprintf("q%02d_%dh", round(100*ROLL$p), ROLL$w), "crosswind", "upwind", "gam"); SUM[, method := factor(method, ord)]; setorder(SUM, method)
num <- names(SUM)[sapply(SUM, is.numeric)]; SUM[, (num) := lapply(.SD, round, 3), .SDcols = num]
fwrite(SUM, file.path(OUT, "background_summary.csv")); print(SUM)

png(file.path(OUT, "background_methods.png"), width = 2200, height = 1200, res = 200); par(mfrow = c(1, 2), mar = c(7, 4.5, 2.5, 1))
x <- seq_len(nrow(SUM)); b <- barplot(SUM$Q_real, names.arg = SUM$method, las = 2, col = "#c0392b", ylab = "t/yr", main = "Real 2025 Hite vs distance-matched placebos", ylim = c(0, max(SUM$Q_real, SUM$placebo_real_p95, na.rm = TRUE)*1.15))
points(b, SUM$placebo_real_median, pch = 21, bg = "#7fb3d5", cex = 1.3); arrows(b, SUM$placebo_real_median, b, SUM$placebo_real_p95, length = 0.03, angle = 90, col = "#1b6ca8")
legend("topright", c("Hite (real)", "placebo median, to 95th pct"), fill = c("#c0392b", NA), border = c("black", NA), pch = c(NA, 21), pt.bg = c(NA, "#7fb3d5"), cex = 0.7, bg = "white")
plot(SUM$slope, SUM$fp_osse_median, pch = 21, bg = "#2e8b57", cex = 1.3, xlab = "OSSE slope b (Q_est = a + b Q_true)", ylab = "OSSE false positive at Q = 0 (t/yr)", main = "Recovery vs false positive")
text(SUM$slope, SUM$fp_osse_median, SUM$method, pos = 3, cex = 0.6); dev.off()
k <- function(m, col) SUM[method == m][[col]]
record("background_methods", real_q10_6h = k("q10_6h", "Q_real"), real_crosswind = k("crosswind", "Q_real"), real_upwind = k("upwind", "Q_real"), real_gam = k("gam", "Q_real"),
       fp_q10_6h = k("q10_6h", "fp_osse_median"), fp_crosswind = k("crosswind", "fp_osse_median"), fp_upwind = k("upwind", "fp_osse_median"), fp_gam = k("gam", "fp_osse_median"),
       slope_q10_6h = k("q10_6h", "slope"), slope_crosswind = k("crosswind", "slope"), slope_gam = k("gam", "slope"),
       implied_q10_6h = k("q10_6h", "Q_true_implied"), implied_crosswind = k("crosswind", "Q_true_implied"), implied_gam = k("gam", "Q_true_implied"),
       placebo_median_q10_6h = k("q10_6h", "placebo_real_median"), placebo_p95_q10_6h = k("q10_6h", "placebo_real_p95"),
       placebo_median_crosswind = k("crosswind", "placebo_real_median"), placebo_p95_crosswind = k("crosswind", "placebo_real_p95"),
       placebo_median_gam = k("gam", "placebo_real_median"), placebo_p95_gam = k("gam", "placebo_real_p95"))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
