# R port of 07_location_win_frequency.py: bootstrap win frequency per candidate cell. For each wind source and model, days
# are resampled 2000 times (seed 20261218 in R's generator) and the cell with the largest held-out gain over background is
# recorded; a cell's win frequency is the share of draws it wins. Reads results/<P66_LOCMAP>/<wind>.rds from 05/05b.
# Env: P66_LOCMAP, P66_SUFFIX as script 06. Out: results/p66_source_location_win_frequency<SFX>.csv (maps: 07b_tobit_maps.R)
suppressPackageStartupMessages(library(data.table))
OUT <- file.path(dirname(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))), "results")
LM <- Sys.getenv("P66_LOCMAP", "locmap"); SFX <- Sys.getenv("P66_SUFFIX", "")
RACK <- c(39.797649, -104.938393)
dist_m <- function(la, lo) sqrt(((la - RACK[1])*111000)^2 + ((lo - RACK[2])*85400)^2)
MODEL <- c(ln = "censored lognormal", tb = "Tobit")
set.seed(20261218); rows <- list()
for (tag in c("CM8", "CM10", "CM6", "CM6+15")) {
  z <- readRDS(file.path(OUT, LM, paste0(tag, ".rds"))); stopifnot(z$done == length(z$lats))
  nd <- length(z$bg_ln); B <- matrix(sample.int(nd, 2000*nd, replace = TRUE), 2000, nd, byrow = TRUE)
  cnt <- t(apply(B, 1, tabulate, nbins = nd))
  for (mo in c("ln", "tb")) {
    L <- sweep(z[[paste0("ll_", mo)]], 2, z[[paste0("bg_", mo)]]); tot <- rowSums(L)
    win <- tabulate(max.col(cnt %*% t(L), ties.method = "first"), nbins = length(tot))/nrow(B)
    rows[[length(rows) + 1]] <- data.table(wind = tag, model = MODEL[[mo]], lat = z$lats, lon = z$lons, heldout_dLL_vs_background = round(tot, 1),
      win_frequency = round(win, 4), dist_to_plan_rack_m = round(dist_m(z$lats, z$lons))) } }
R <- rbindlist(rows); fwrite(R, file.path(OUT, paste0("p66_source_location_win_frequency", SFX, ".csv")))
options(width = 250); print(R[win_frequency > 0][order(wind, model, -win_frequency)][, head(.SD, 5), by = .(wind, model)])
