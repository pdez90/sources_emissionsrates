# Step 112: calibration and placebo decomposition of the H2S estimators (owner's review, 18 Dec 2026; extends step 100).
# Frame, Suncor polygon, P66 geometry, synthetic-data model and estimator footprints copied from scripts/100 (R/osse.R 2025
# frame; truth Suncor = fence polygon 3 m; estimator geometry "repo" = Suncor point 20 m, as every published estimate).
# (1) Grid: true Hite 0, 2, 5, 10, 20, 30 t/yr x true refinery complex 0, 2, 5, 7, 10, 15 t/yr (all on Suncor; P66 truth 0;
#     asphalt 9.3 t/yr as in every truth), wind error 15 deg + speed (the step 100 central case), NREP replicates (same
#     replicate draws in every cell). Estimators: zeros-retained ratio (step 30; dominance 0.3) for Hite and for the refinery
#     complex (Suncor + P66 target), with the day-block interval (200 draws); binned NNLS. Per cell: median and IQR of the
#     estimate, median ratio to truth, interval coverage; the placebo (truth 0) estimate.
# (2) Placebo decomposition (truth Hite 0, complex 0): switch off one ingredient at a time:
#     no_background (data without the diurnal + slow regional background), oracle_background (enhancement = data minus the
#     true background x gain, instead of the rolling 10th percentile), no_noise (no instrument noise or offsets), no_floor
#     (no truncation of the data at 0), no_other_facilities (asphalt plants off), no_source_selection (dominance test off:
#     every transport step), all_hours (stagnant and variable hours included), and all_off (background, noise, floor and
#     asphalt all off).
# Outputs: results/calibration/ (grid_rows.csv.gz, grid_summary.csv, placebo_decomposition.csv). Env: CAL_NREP (200), CAL_CORES (8).
# Every replicate is reproducible on its own (osse_draw() sets the seed from the replicate number), and the step stops if any
# parallel call fails to deliver its replicate. Summaries are computed from grid_rows.csv.gz as written (4 significant digits), read back.
# CAL_RESUME=1: keep the replicates already in grid_rows.csv.gz and compute only the missing ones. First the replicates in
#   CAL_CHECK_REPS (default 1,100,200) are recomputed and must equal the stored rows exactly; afterwards replicates 1..CAL_NREP
#   must each be present once with the same number of rows, or the step stops. Can be run with Rscript -e 'source("scripts/112_...R")'.
.f <- grep("--file=", commandArgs(FALSE), value = TRUE)[1]; .f <- if (is.na(.f)) sys.frame(1)$ofile else sub("--file=", "", .f)
.repo <- normalizePath(file.path(dirname(.f), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "calibration"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("CAL_NREP", "200")); CORES <- as.integer(envpath("CAL_CORES", "8")); T0 <- Sys.time(); NBOOT <- 200
# ---- Suncor polygon grid ----
POLY <- matrix(c(-104.95042,39.80994, -104.95113,39.80888, -104.94979,39.80729, -104.94979,39.80538, -104.95206,39.80538, -104.95218,39.80486,
  -104.95283,39.80421, -104.95356,39.80367, -104.95421,39.80256, -104.95501,39.80206, -104.95549,39.80193, -104.95551,39.80128, -104.95457,39.80104,
  -104.95471,39.80046, -104.95416,39.79983, -104.95366,39.79873, -104.95331,39.79835, -104.95258,39.79830, -104.95178,39.79825, -104.95120,39.79780,
  -104.95229,39.79717, -104.95065,39.79624, -104.94887,39.79568, -104.94687,39.79830, -104.94552,39.80006, -104.94198,39.79993, -104.94189,39.79836,
  -104.94023,39.79834, -104.93877,39.80033, -104.94041,39.80185, -104.94041,39.80491, -104.94096,39.80528), ncol = 2, byrow = TRUE)
inpoly <- function(x, y, P) { n <- nrow(P); ins <- logical(length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i, 1]; yi <- P[i, 2]; xj <- P[j, 1]; yj <- P[j, 2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
G <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); G <- G[inpoly(lon, lat, POLY)]
cat(sprintf("Suncor polygon grid: %d points; centroid %.5f, %.5f\n", nrow(G), mean(G$lat), mean(G$lon)))
for (k in seq_len(nrow(G))) { SOURCES[[sprintf("SUN3_%02d", k)]] <- c(G$lat[k], G$lon[k], 3); SOURCES[[sprintf("SUN20_%02d", k)]] <- c(G$lat[k], G$lon[k], 20) }
SUN3 <- setNames(as.list(rep(1/nrow(G), nrow(G))), sprintf("SUN3_%02d", seq_len(nrow(G)))); SUN20 <- setNames(SUN3, sprintf("SUN20_%02d", seq_len(nrow(G))))
source(file.path(REPO, "R", "p66.R")); P66H2S <- rbind(p66_points("tanks")[, w := w/2], p66_points("rack_fug")[, w := w/2])
cat(sprintf("P66 H2S geometry: %d tank points + rack fugitive point (2 m)\n", nrow(P66H2S) - 1))
add_p66 <- function(FP, U, V) { for (s in names(FP)) FP[[s]]$P66 <- fp_table(SITES[[s]], U, V, A$hr, P66H2S); FP }
PARTS_REPO <- list(Hite = HITE_SPLIT, Suncor = list(Suncor = 1), Asphalt = ASPHALT_SPLIT)
PARTS_MATCH <- list(Hite = HITE_SPLIT, Suncor = SUN3, Asphalt = ASPHALT_SPLIT)
PARTS_TRUTH3 <- PARTS_MATCH; PARTS_TRUTH20 <- list(Hite = HITE_SPLIT, Suncor = SUN20, Asphalt = ASPHALT_SPLIT)
# ---- frame ----
fr <- osse_frames(); A <- fr$A; S <- A$sites
FPE <- add_p66(footprints(S, A$U, A$V, A$hr, PARTS_REPO), A$U, A$V)
spA <- sqrt(A$U^2 + A$V^2); TRANS <- !is.na(spA) & spA >= TRANSPORT_MIN_WS; WFA <- wind_from(A$U, A$V); ALLH <- rep(TRUE, length(A$t))
HG <- c(0, 2, 5, 10, 20, 30); CG <- c(0, 2, 5, 7, 10, 15); NBOOT <- 200
synth <- function(rnd, FPT, Q, bg = TRUE, noise = TRUE, floor0 = TRUE, asph = 9.3) {
  C <- sapply(S, function(s) (Q[1]*rnd$ln*FPT[[s]]$Hite + Q[2]*FPT[[s]]$Suncor + Q[3]*FPT[[s]]$P66 + asph*FPT[[s]]$Asphalt)/TPY_PER_GS)
  B0 <- if (bg) background(A$t, rnd$slowA) else 0
  X <- osse_gain(S, A$t)*(C + B0); if (noise) X <- X + rnd$noiseA + matrix(rnd$off[S], length(A$t), length(S), byrow = TRUE)
  if (floor0) X <- pmax(X, 0); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X[!A$avail] <- NA; colnames(X) <- S; X }
est <- function(enh, base = TRANS, dom = 0.3, boot = TRUE) {
  z <- rbindlist(lapply(c("Hite", "Refinery"), function(tg) { r <- ratio_by_site(enh, FPE, tg, base, A$day, A$t, dom = dom, site_mask = A$site_mask)
    ci <- if (boot && length(r$daily)) boot_site_median(r$daily, nb = NBOOT) else c(NA, NA, NA)
    data.table(estimator = "zeros-retained", target = tg, Q_est = if (length(r$q)) median(r$q) else NA_real_, lo = ci[1], hi = ci[3]) }))
  nn <- tryCatch(binned_nnls(enh, FPE, base, WFA, spA, A$hr, A$t, site_mask = A$site_mask), error = function(e) c(Hite = NA, Suncor = NA, P66 = NA))
  rbind(z, data.table(estimator = "NNLS", target = c("Hite", "Refinery"), Q_est = c(nn[["Hite"]], nn[["Suncor"]] + nn[["P66"]]), lo = NA_real_, hi = NA_real_)) }
run_rep <- function(rep) { rnd <- osse_draw(fr, rep); W <- rotate_wind(A$U, A$V, 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FPT <- add_p66(footprints(S, W$U, W$V, A$hr, PARTS_TRUTH3), W$U, W$V)
  g <- rbindlist(lapply(HG, function(h) rbindlist(lapply(CG, function(cq) est(enhancement(synth(rnd, FPT, c(h, cq, 0))))[, `:=`(true_hite = h, true_complex = cq)]))))[, `:=`(part = "grid", variant = "full")]
  gain <- osse_gain(S, A$t); bgm <- gain*background(A$t, rnd$slowA); z0 <- c(0, 0, 0)
  V <- list(no_background = function() est(enhancement(synth(rnd, FPT, z0, bg = FALSE)), boot = FALSE),
            oracle_background = function() { X <- synth(rnd, FPT, z0); E <- X - bgm; est(E, boot = FALSE) },
            no_noise = function() est(enhancement(synth(rnd, FPT, z0, noise = FALSE)), boot = FALSE),
            no_floor = function() est(enhancement(synth(rnd, FPT, z0, floor0 = FALSE)), boot = FALSE),
            no_other_facilities = function() est(enhancement(synth(rnd, FPT, z0, asph = 0)), boot = FALSE),
            no_source_selection = function() est(enhancement(synth(rnd, FPT, z0)), dom = Inf, boot = FALSE),
            all_hours = function() est(enhancement(synth(rnd, FPT, z0)), base = ALLH, boot = FALSE),
            all_off = function() est(enhancement(synth(rnd, FPT, z0, bg = FALSE, noise = FALSE, floor0 = FALSE, asph = 0)), boot = FALSE))
  p <- rbindlist(lapply(names(V), function(v) V[[v]]()[, variant := v]))[, `:=`(part = "placebo", true_hite = 0, true_complex = 0)]
  rbind(g, p, fill = TRUE)[, replicate := rep] }
run_reps <- function(reps) { L <- parallel::mclapply(reps, run_rep, mc.cores = CORES, mc.preschedule = FALSE)
  bad <- length(L) != length(reps) | vapply(L, function(x) is.null(x) || inherits(x, "try-error"), TRUE)
  if (any(bad)) stop(sprintf("replicate(s) %s did not deliver a result", paste(reps[bad], collapse = ", ")))
  R <- rbindlist(L); R[, Q_true := fifelse(target == "Hite", true_hite, true_complex)][, target := fifelse(target == "Refinery", "Suncor + P66", target)]
  R[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)] }
as_stored <- function(X) { f <- tempfile(fileext = ".csv"); fwrite(X, f); Y <- fread(f); unlink(f); Y }   # the rows as grid_rows.csv.gz holds them
GRF <- file.path(OUT, "grid_rows.csv.gz"); RESUME <- envpath("CAL_RESUME", "0") == "1"
if (RESUME) {
  S0 <- fread(GRF); CHK <- as.integer(strsplit(envpath("CAL_CHECK_REPS", "1,100,200"), ",")[[1]]); stopifnot(all(CHK %in% S0$replicate))
  C <- as_stored(run_reps(CHK)); setcolorder(C, names(S0))
  same <- isTRUE(all.equal(C[order(replicate)], S0[replicate %in% CHK][order(replicate)], check.attributes = FALSE, tolerance = 0))
  cat(sprintf("resume check: replicates %s recomputed, identical to the stored rows: %s\n", paste(CHK, collapse = ", "), same))
  if (!same) stop("recomputed check replicates differ from the stored rows: resume not used")
  MISS <- setdiff(seq_len(NREP), S0$replicate); cat(sprintf("resume: %d replicates stored, computing %s\n", uniqueN(S0$replicate), paste(MISS, collapse = ", ")))
  N <- if (length(MISS)) as_stored(run_reps(MISS)) else S0[0]; setcolorder(N, names(S0)); R <- rbind(S0, N)[order(replicate)]
  nr <- R[, .N, by = replicate]; stopifnot(identical(sort(nr$replicate), seq_len(NREP)), uniqueN(nr$N) == 1, !anyDuplicated(R))
} else { R <- run_reps(seq_len(NREP)); CHK <- integer(0); MISS <- integer(0); same <- NA }
fwrite(R, GRF); R <- fread(GRF)   # summaries always from the rows as written to grid_rows.csv.gz, in a full run and a resume alike
G <- R[part == "grid", .(n = sum(is.finite(Q_est)), est_median = median(Q_est, na.rm = TRUE), est_q25 = quantile(Q_est, .25, na.rm = TRUE, names = FALSE), est_q75 = quantile(Q_est, .75, na.rm = TRUE, names = FALSE),
  ratio_median = if (Q_true[1] > 0) median(Q_est/Q_true[1], na.rm = TRUE) else NA_real_, coverage = if (all(is.na(lo))) NA_real_ else mean(Q_true >= lo & Q_true <= hi, na.rm = TRUE)),
  by = .(estimator, target, true_hite, true_complex, Q_true)]
fwrite(G[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "grid_summary.csv"))
PL <- rbind(R[part == "grid" & true_hite == 0 & true_complex == 0][, variant := "full"], R[part == "placebo"])[, .(n = sum(is.finite(Q_est)), est_median = median(Q_est, na.rm = TRUE),
  est_q25 = quantile(Q_est, .25, na.rm = TRUE, names = FALSE), est_q75 = quantile(Q_est, .75, na.rm = TRUE, names = FALSE)), by = .(variant, estimator, target)]
fwrite(PL[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "placebo_decomposition.csv"))
options(width = 220); print(dcast(G[estimator == "zeros-retained"], target + true_hite ~ true_complex, value.var = "est_median")); print(PL)
record("calibration", nrep = NREP, runtime_min = round(as.numeric(Sys.time() - T0, units = "mins"), 1), resumed = RESUME,
  resume_computed_reps = MISS, resume_check_reps = CHK, resume_check_identical = same)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
