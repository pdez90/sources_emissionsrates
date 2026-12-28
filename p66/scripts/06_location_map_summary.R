# R port of 06_location_map_summary.py: summarise the four runs of 05_location_map_heldout_job.R: held-out gain per cell,
# best cell, cells indistinguishable from the best (day bootstrap, 2000 draws, seed 20261218 in R's generator).
# Env: P66_LOCMAP (locmap; locmap_multistart for 05b), P66_SUFFIX ("" or _multistart).
# Out: results/p66_source_location_heldout_map<SFX>.csv, results/p66_source_location_heldout_summary<SFX>.csv, and (P66_SUFFIX "" only)
#   results/p66_source_location_scan.csv, the website's map input: censored lognormal, winds CM8, CM10 and CM6 (unrotated; CM6+15
#   is the 15-degree rotation sensitivity), one row per cell and wind, columns wind, lat, lon, dLL (held-out gain over
#   background), q_g_s (fitted rate, g/s, mean of the five fold fits). Grid: 11 x 16 cells, 0.0005 deg lat x 0.0007 deg lon (~56 x 60 m).
suppressPackageStartupMessages(library(data.table))
OUT <- file.path(dirname(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))), "results")
LM <- Sys.getenv("P66_LOCMAP", "locmap"); SFX <- Sys.getenv("P66_SUFFIX", "")
RACK <- c(39.797649, -104.938393)
dist_m <- function(la, lo) sqrt(((la - RACK[1])*111000)^2 + ((lo - RACK[2])*85400)^2)
pq <- function(v, p) unname(quantile(v, p, type = 7))
MODEL <- c(ln = "censored lognormal", tb = "Tobit")
set.seed(20261218); rows <- list(); summ <- list(); scan <- list()
for (tag in c("CM8", "CM10", "CM6", "CM6+15")) {
  z <- readRDS(file.path(OUT, LM, paste0(tag, ".rds"))); stopifnot(z$done == length(z$lats))
  nd <- length(z$bg_ln); B <- matrix(sample.int(nd, 2000*nd, replace = TRUE), 2000, nd, byrow = TRUE)
  cnt <- t(apply(B, 1, tabulate, nbins = nd))                       # bootstrap day counts, 2000 x days
  for (mo in c("ln", "tb")) {
    L <- sweep(z[[paste0("ll_", mo)]], 2, z[[paste0("bg_", mo)]])  # per cell x day held-out gain over background
    tot <- rowSums(L); ib <- which.max(tot)
    bs_best <- drop(cnt %*% L[ib, ])                                # bootstrap of the best cell's gain
    bsd <- cnt %*% t(matrix(L[ib, ], nrow(L), nd, byrow = TRUE) - L) # 2000 x cells: best minus each cell
    indist <- apply(bsd, 2, pq, .025) <= 0                          # 95% CI of (best - cell) includes 0
    beats_bg <- apply(cnt %*% t(L), 2, pq, .025) > 0
    rows[[length(rows) + 1]] <- data.table(wind = tag, model = MODEL[[mo]], lat = z$lats, lon = z$lons, heldout_dLL_vs_background = round(tot, 1),
      beats_background_95 = beats_bg, indistinguishable_from_best_95 = indist, q_g_s_mean_folds = z[[paste0("q_", mo)]], dist_to_plan_rack_m = round(dist_m(z$lats, z$lons)))
    if (mo == "ln" && tag %in% c("CM8", "CM10", "CM6")) scan[[length(scan) + 1]] <- data.table(wind = tag, lat = z$lats, lon = z$lons, dLL = tot, q_g_s = z$q_ln)
    d_ind <- dist_m(z$lats[indist], z$lons[indist])
    summ[[length(summ) + 1]] <- data.table(wind = tag, model = MODEL[[mo]], best_lat = z$lats[ib], best_lon = z$lons[ib], best_dLL = round(tot[ib], 1),
      best_ci95 = sprintf("%.1f to %.1f", pq(bs_best, .025), pq(bs_best, .975)), best_dist_to_rack_m = round(dist_m(z$lats[ib], z$lons[ib])),
      n_cells = length(tot), n_beat_background = sum(beats_bg), n_indistinguishable = sum(indist),
      indist_dist_to_rack_m = sprintf("%.0f-%.0f", min(d_ind), max(d_ind)), rack_cell_indistinguishable = indist[which.min(dist_m(z$lats, z$lons))], n_days = nd) } }
fwrite(rbindlist(rows), file.path(OUT, paste0("p66_source_location_heldout_map", SFX, ".csv")))
Sm <- rbindlist(summ); fwrite(Sm, file.path(OUT, paste0("p66_source_location_heldout_summary", SFX, ".csv"))); options(width = 250); print(Sm)
if (SFX == "") fwrite(rbindlist(scan), file.path(OUT, "p66_source_location_scan.csv"))
