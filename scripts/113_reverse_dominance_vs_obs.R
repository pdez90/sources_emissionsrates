# Step 113: is the reverse-dominance world (Hite 5, Suncor 20 t/yr) consistent with the observations? (owner's review,
# 18 Dec 2026). In step 100 the estimator misreads a Suncor-dominated truth (Hite 5, Suncor 20) as Hite-dominated, so the
# real data must be checked directly. Frame: step 111's hourly frame (= step 105/102: 2025, CM8-scaled regional wind,
# transport, 8 CCND sites, CM8 Q1 2025 masked, gain-corrected enhancement; cached in data/interim by step 111).
# Cases, each with both Suncor geometries (SOURCES point 20 m; fence polygon 3 m):
#   fitted: Hite, Suncor and asphalt rates by joint NNLS on the training folds (5-fold day-block CV, the folds of step 105);
#   reverse: Hite fixed at 5 and Suncor at 20 t/yr, asphalt by NNLS on the training folds;
#   also the step-30 point rates (Hite 20.7, Suncor 7.3) fixed, as a reference.
# Per site: held-out SSE of each case, the reverse/fitted SSE ratio, and the wind-direction profile correlation (10-degree
# bins of hourly mean observed vs predicted, bins with >= 10 hours) of each case; day-block bootstrap (B = 1000) for the SSE
# ratio and for the difference in profile correlation (reverse minus fitted).
# Output: results/three_facility_osse/reverse_dominance_vs_obs.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "three_facility_osse"); f <- file.path(INTERIM, "s111_frame.rds")
if (!file.exists(f)) system2("Rscript", file.path(.repo, "scripts", "111_p66_cv_bootstrap.R")); H <- readRDS(f)$H
set.seed(20261218); dd <- unique(H$day); fold <- setNames(sample(rep(1:5, length.out = length(dd))), dd)   # step 105 folds
K <- jsonlite::fromJSON(file.path(RESULTS, "key_numbers.json"))$invert_2024_2025
CASES <- list(fitted = NULL, reverse_H5_S20 = c(Hite = 5, Suncor = 20), step30_H20.7_S7.3 = c(Hite = K$hite_2025_transport, Suncor = K$suncor_2025_transport))
fitp <- function(d, fix) { if (is.null(fix)) { q <- nnls::nnls(as.matrix(d[, .(Hite, Suncor, Asphalt)]), d$o)$x; return(setNames(q, c("Hite", "Suncor", "Asphalt"))) }
  y <- d$o - (fix[["Hite"]]*d$Hite + fix[["Suncor"]]*d$Suncor)/TPY_PER_GS; a <- nnls::nnls(as.matrix(d[, .(Asphalt)]), y)$x; c(Hite = fix[["Hite"]]/TPY_PER_GS, Suncor = fix[["Suncor"]]/TPY_PER_GS, Asphalt = a) }
SG <- list(repo_point_20m = "Suncor_c20", fence_3m = "Suncor"); PR <- list()
for (sg in names(SG)) { D <- copy(H); D[, Suncor := get(SG[[sg]])]
  for (cn in names(CASES)) { p <- numeric(nrow(D))
    for (k in 1:5) { tr <- fold[as.character(D$day)] != k; q <- fitp(D[tr], CASES[[cn]]); te <- !tr; p[te] <- drop(as.matrix(D[te, .(Hite, Suncor, Asphalt)]) %*% q) }
    PR[[length(PR) + 1]] <- D[, .(site, day, wf, o)][, `:=`(p = p, case = cn, suncor_geometry = sg)] } }
PR <- rbindlist(PR)
prof <- function(d) { b <- d[, .(n = .N, o = mean(o), p = mean(p)), by = .(bin = wf %/% 10)][n >= 10]; if (nrow(b) < 5) NA_real_ else cor(b$o, b$p) }
set.seed(113); B <- 1000; RES <- list()
for (sg in names(SG)) for (s in unique(PR$site)) { X <- PR[suncor_geometry == sg & site == s]; days <- unique(X$day); X[, e2 := (o - p)^2]
  DS <- dcast(X[, .(sse = sum(e2)), by = .(day, case)], day ~ case, value.var = "sse", fill = 0); setkey(X, day)
  bt <- t(replicate(B, { b <- sample(days, length(days), TRUE); xb <- X[.(b), allow.cartesian = TRUE]; ib <- match(b, DS$day)
    c(sse_ratio = sum(DS$reverse_H5_S20[ib])/sum(DS$fitted[ib]), dcor = prof(xb[case == "reverse_H5_S20"]) - prof(xb[case == "fitted"])) }))
  pc <- sapply(names(CASES), function(cn) prof(X[case == cn]))
  RES[[length(RES) + 1]] <- data.table(suncor_geometry = sg, site = s, n_hours = nrow(X[case == "fitted"]), n_days = length(days),
    sse_fitted = sum(DS$fitted), sse_reverse = sum(DS$reverse_H5_S20), sse_step30 = sum(DS$step30_H20.7_S7.3),
    sse_ratio_reverse_vs_fitted = sum(DS$reverse_H5_S20)/sum(DS$fitted), ratio_lo = quantile(bt[, 1], .025, na.rm = TRUE), ratio_hi = quantile(bt[, 1], .975, na.rm = TRUE),
    profile_cor_fitted = pc[["fitted"]], profile_cor_reverse = pc[["reverse_H5_S20"]], profile_cor_step30 = pc[["step30_H20.7_S7.3"]],
    dcor_reverse_minus_fitted = pc[["reverse_H5_S20"]] - pc[["fitted"]], dcor_lo = quantile(bt[, 2], .025, na.rm = TRUE), dcor_hi = quantile(bt[, 2], .975, na.rm = TRUE)) }
RES <- rbindlist(RES)
fwrite(RES[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "reverse_dominance_vs_obs.csv"))
options(width = 220); print(RES[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)][, !c("sse_fitted", "sse_reverse", "sse_step30")])
