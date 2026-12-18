# Step 100: three-facility known-source simulation (Hite, Suncor, Phillips 66) with the repo's OSSE harness (R/osse.R).
# Frame: the 2025 frame of R/osse.R unchanged (5-min grid, CCND sites of step 30 Part B (CM6, CM9 excluded), real data
#   availability, CM8 Q1 2025 mask, CM8-scaled regional wind); random parts from osse_draw (same seeds as steps 50/51/63):
#   AR(1) wind direction error (sd dsd) with lognormal speed error (sd 0.3), per-site AR(1) noise and offsets, gain (original
#   sensors 0.70, T101 1), floor at 0, trailing-hour averaging, diurnal + slow regional background, lognormal hourly Hite
#   variability (S5); Suncor and P66 constant; asphalt plants at 9.3 t/yr (the harness value) in every truth.
# Truth sources: Hite = HiteMain + HiteNorth (area split, 3 m, as the repo). Suncor = uniform area source over its fence polygon
#   (polygon relayed by the coordinator; grid lat 39.7955..39.8100 by 0.0011 x lon -104.9560..-104.9385 by 0.0014 clipped to
#   it), 3 m; 20 m as a sensitivity. Phillips 66 (R/p66.R, data/reference/p66_*.csv): P66 reports no H2S, so its H2S geometry
#   is hypothetical: half from the 19 individual tanks (9.1 m, NEI 2020; weighted by TRI benzene) and half from the loading-rack
#   fugitives (2 m, assumed, at the fence-map rack point); the vapour combustion unit is left out (a combustor oxidises H2S).
#   P66 H2S truth is 0 in the primary truths; P66 3 t/yr appears only in hypothetical truths, to test Suncor/P66
#   cross-attribution. The P66 open-path fenceline paths (data/reference/p66_fenceline_paths.csv) are not used as receptors
#   (no line-receptor code in the repo).
# Estimator footprints (model wind, no error): "repo" geometry = Suncor as the SOURCES centroid at 20 m (as every repo
#   estimate); "matched" = the same Suncor polygon at 3 m as the truth. Both include P66 with the truth's geometry.
# Estimators: zeros-retained ratio (ratio_by_site, transport >= 0.8 m/s, dominance 0.3, as step 30) for Hite, Suncor, P66 and
#   Suncor + P66 combined ("Refinery" target), with the day-block bootstrap interval (boot_site_median, 200 draws);
#   binned NNLS (binned_nnls) with Hite, Suncor, P66 and asphalt as columns.
# Truths (t/yr Hite/Suncor/P66): H20_S7_P0, H5_S20_P0, placebo 0/0/0, hypothetical H20_S7_P3, and single sources H20 only,
#   S7 only, hypothetical P3 only (cross-attribution). Wind: none (perfect), dir 15 + speed, dir 30 + speed, dir 0 + speed only,
#   dir 15 without speed error; Suncor 20 m truth at dir 15 + speed. 30 replicates.
# Real data: the step-30 Part B estimate (2025, transport) for Hite, Suncor, P66 and Suncor + P66 with both geometries.
# Outputs: results/three_facility_osse/ (osse_rows.csv.gz, summary.csv, dominant.csv, cross_attribution.csv, real_2025.csv).
# Env: TF_NREP (30), TF_CORES (8).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "three_facility_osse"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("TF_NREP", "30")); CORES <- as.integer(envpath("TF_CORES", "8")); T0 <- Sys.time(); NBOOT <- 200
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
FPE <- list(repo = add_p66(footprints(S, A$U, A$V, A$hr, PARTS_REPO), A$U, A$V), matched = add_p66(footprints(S, A$U, A$V, A$hr, PARTS_MATCH), A$U, A$V))
spA <- sqrt(A$U^2 + A$V^2); TRANS <- !is.na(spA) & spA >= TRANSPORT_MIN_WS; WFA <- wind_from(A$U, A$V)
TRUTHS <- list(H20_S7_P0 = c(20, 7, 0), H5_S20_P0 = c(5, 20, 0), placebo_0_0_0 = c(0, 0, 0), hypothetical_H20_S7_P3 = c(20, 7, 3),
               only_H20 = c(20, 0, 0), only_S7 = c(0, 7, 0), hypothetical_only_P3 = c(0, 0, 3))
WINDS <- list(perfect = c(dsd = 0, spd = 0), dir15 = c(15, 1), dir30 = c(30, 1), speed_only = c(0, 1), dir15_nospeed = c(15, 0))
truth_fps <- function(rnd, w, parts) { d <- WINDS[[w]]; if (d[1] == 0 && d[2] == 0) return(add_p66(footprints(S, A$U, A$V, A$hr, parts), A$U, A$V))
  W <- rotate_wind(A$U, A$V, d[1]*rnd$dirA, exp(d[2]*OSSE_SPEED_SD*rnd$spdA)); add_p66(footprints(S, W$U, W$V, A$hr, parts), W$U, W$V) }
synth <- function(rnd, FPT, Q) {      # osse_synth's 2025 frame with three facilities (S5 settings: noise, instrument, background, lognormal Hite)
  C <- sapply(S, function(s) (Q[1]*rnd$ln*FPT[[s]]$Hite + Q[2]*FPT[[s]]$Suncor + Q[3]*FPT[[s]]$P66 + 9.3*FPT[[s]]$Asphalt)/TPY_PER_GS)
  X <- osse_gain(S, A$t)*(C + background(A$t, rnd$slowA)) + rnd$noiseA + matrix(rnd$off[S], length(A$t), length(S), byrow = TRUE)
  X <- pmax(X, 0); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X[!A$avail] <- NA; colnames(X) <- S; X }
estimate <- function(pub, geom) { enh <- enhancement(pub); FP <- FPE[[geom]]; out <- list()
  for (tg in c("Hite", "Suncor", "P66", "Refinery")) { r <- ratio_by_site(enh, FP, tg, TRANS, A$day, A$t, site_mask = A$site_mask)
    ci <- if (length(r$daily)) boot_site_median(r$daily, nb = NBOOT) else c(NA, NA, NA)
    out[[length(out) + 1]] <- data.table(geometry = geom, estimator = "zeros-retained", target = tg, Q_est = if (length(r$q)) median(r$q) else NA_real_, lo = ci[1], hi = ci[3], n_sites = length(r$q)) }
  nn <- tryCatch(binned_nnls(enh, FP, TRANS, WFA, spA, A$hr, A$t, site_mask = A$site_mask), error = function(e) c(Hite = NA, Suncor = NA, P66 = NA))
  rbind(rbindlist(out), data.table(geometry = geom, estimator = "NNLS", target = c("Hite", "Suncor", "P66", "Refinery"),
    Q_est = c(nn[["Hite"]], nn[["Suncor"]], nn[["P66"]], nn[["Suncor"]] + nn[["P66"]]), lo = NA_real_, hi = NA_real_, n_sites = NA_integer_)) }
run_rep <- function(rep) { rnd <- osse_draw(fr, rep); rows <- list()
  for (w in names(WINDS)) { FPT <- truth_fps(rnd, w, PARTS_TRUTH3)
    for (tn in names(TRUTHS)) { pub <- synth(rnd, FPT, TRUTHS[[tn]])
      for (g in names(FPE)) rows[[length(rows) + 1]] <- estimate(pub, g)[, `:=`(replicate = rep, wind = w, truth = tn, suncor_truth_height = "3 m")] } }
  FPT <- truth_fps(rnd, "dir15", PARTS_TRUTH20)
  for (tn in names(TRUTHS)) { pub <- synth(rnd, FPT, TRUTHS[[tn]]); for (g in names(FPE)) rows[[length(rows) + 1]] <- estimate(pub, g)[, `:=`(replicate = rep, wind = "dir15", truth = tn, suncor_truth_height = "20 m")] }
  rbindlist(rows) }
# ---- real 2025 data (step 30 Part B frame) ----
enhR <- enhancement(A$real)
REAL <- rbindlist(lapply(names(FPE), function(g) { FP <- FPE[[g]]
  z <- rbindlist(lapply(c("Hite", "Suncor", "P66", "Refinery"), function(tg) { r <- ratio_by_site(enhR, FP, tg, TRANS, A$day, A$t, site_mask = A$site_mask); ci <- boot_site_median(r$daily, nb = 300)
    data.table(geometry = g, estimator = "zeros-retained (median over sites)", target = tg, Q_tpy = median(r$q), lo = ci[1], hi = ci[3], n_sites = length(r$q), CM2 = if ("CM2" %in% names(r$q)) unname(r$q["CM2"]) else NA_real_,
               by_site = paste(sprintf("%s %.1f", names(r$q), r$q), collapse = "; ")) }))
  nn <- binned_nnls(enhR, FP, TRANS, WFA, spA, A$hr, A$t, site_mask = A$site_mask)
  rbind(z, data.table(geometry = g, estimator = "NNLS", target = c("Hite", "Suncor", "P66", "Refinery", "Asphalt"), Q_tpy = c(nn[["Hite"]], nn[["Suncor"]], nn[["P66"]], nn[["Suncor"]] + nn[["P66"]], nn[["Asphalt"]])), fill = TRUE) }))
REAL[, target := fifelse(target == "Refinery", "Suncor + P66", target)]
pub <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & target == "Hite" & regime == "transport" & period == "2025"]
cat(sprintf("real 2025 Hite, repo geometry with P66 as its own source: %.2f (primary without P66 column: %.2f)\n", REAL[geometry == "repo" & target == "Hite" & estimator %like% "zeros"]$Q_tpy, pub$site_median))
fwrite(REAL[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "real_2025.csv")); print(REAL[, !"by_site"])
# ---- simulation ----
R <- rbindlist(parallel::mclapply(seq_len(NREP), run_rep, mc.cores = CORES, mc.preschedule = FALSE))
R[, target := fifelse(target == "Refinery", "Suncor + P66", target)]
tv <- function(tn, tg) { q <- TRUTHS[[tn]]; switch(tg, Hite = q[1], Suncor = q[2], P66 = q[3], `Suncor + P66` = q[2] + q[3]) }
R[, Q_true := mapply(tv, truth, target)]
fwrite(R[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "osse_rows.csv.gz"))
SM <- R[, .(n = sum(is.finite(Q_est)), Q_true = Q_true[1], est_median = median(Q_est, na.rm = TRUE), est_p05 = quantile(Q_est, .05, na.rm = TRUE, names = FALSE), est_p95 = quantile(Q_est, .95, na.rm = TRUE, names = FALSE),
            ratio_median = if (Q_true[1] > 0) median(Q_est/Q_true, na.rm = TRUE) else NA_real_, within_50pct = if (Q_true[1] > 0) mean(abs(Q_est/Q_true - 1) <= 0.5, na.rm = TRUE) else NA_real_,
            coverage = if (all(is.na(lo))) NA_real_ else mean(Q_true >= lo & Q_true <= hi, na.rm = TRUE), ci_width_median = median(hi - lo, na.rm = TRUE)),
        by = .(truth, wind, suncor_truth_height, geometry, estimator, target)]
fwrite(SM[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "summary.csv"))
# dominant source: largest of Hite, Suncor, P66 estimates vs largest true (truths with a unique largest source)
DM <- dcast(R[target %in% c("Hite", "Suncor", "P66")], truth + wind + suncor_truth_height + geometry + estimator + replicate ~ target, value.var = "Q_est")
DM[, true_dom := sapply(truth, function(tn) { q <- TRUTHS[[tn]]; if (max(q) == 0 || sum(q == max(q)) > 1) NA_character_ else c("Hite", "Suncor", "P66")[which.max(q)] })]
DM[, est_dom := c("Hite", "Suncor", "P66")[max.col(as.matrix(replace(cbind(Hite, Suncor, P66), is.na(cbind(Hite, Suncor, P66)), -Inf)), "first")]]
DOM <- DM[!is.na(true_dom), .(true_dominant = true_dom[1], share_correct = mean(est_dom == true_dom), n = .N), by = .(truth, wind, suncor_truth_height, geometry, estimator)]
fwrite(DOM, file.path(OUT, "dominant.csv"))
# cross-attribution: single-source truths, estimate per t/yr of the true source (median over replicates)
CA <- R[truth %like% "only_", .(est_per_true = median(Q_est, na.rm = TRUE)/max(TRUTHS[[truth[1]]])), by = .(true_source = truth, wind, suncor_truth_height, geometry, estimator, target)]
CA <- dcast(CA, true_source + wind + suncor_truth_height + geometry + estimator ~ target, value.var = "est_per_true")
fwrite(CA[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "cross_attribution.csv"))
options(width = 250); print(SM[geometry == "repo" & suncor_truth_height == "3 m" & wind == "dir15"]); print(DOM[wind == "dir15"]); print(CA[wind == "dir15"])
record("three_facility_osse", nrep = NREP, suncor_grid_points = nrow(G), runtime_min = round(as.numeric(Sys.time() - T0, units = "mins"), 1))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
