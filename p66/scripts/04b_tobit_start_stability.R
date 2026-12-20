# R port of 04b_tobit_start_stability.py: optimizer-stability check for the section 11 Tobit held-out comparison (script 04,
# notebook cell 103). Every Tobit fit of cell 103 is repeated from five starts, with the same folds and subsamples as script
# 04, so only the optimizer start differs:
#   s0 = script 04's start (log q = log 1e-4, background 0, log sigma = log 0.3)
#   s1, s2 = log q = log 1e-6 and log 1e-2
#   s3, s4 = script 04's start plus N(0, 0.5) jitter on every parameter (seeds 1, 2), clipped to the bounds
# dLL_best_of_starts: in each fold the start with the highest training likelihood is kept (for every configuration,
# bg_only included), then held-out dLL and a day-bootstrap interval as script 04.
# Model code: R/p66_model.R (shared with script 04). Random draws as there (P66_PY_DRAWS for the numpy draws).
# Out: results/p66_tobit_start_stability.csv, results/p66_tobit_start_fits.csv
source(file.path(dirname(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))), "R", "p66_model.R"))
options(width = 250)
set.seed(20261218)   # bootstrap stream
NG <- 12
starts <- function(k) {
  base <- tobit_th0(k, NG); lo <- c(rep(-25, k), rep(-5, NG), rep(-5, NG)); hi <- c(rep(0, k), rep(5, NG), rep(3, NG))
  out <- list(s0 = base, s1 = c(rep(log(1e-6), k), base[seq_along(base) > k]), s2 = c(rep(log(1e-2), k), base[seq_along(base) > k]))
  for (j in 3:4) { z <- normal_draws(j - 2, length(base)); out[[paste0("s", j)]] <- pmin(pmax(base + z, lo), hi) }
  out }
rows <- list(); fits <- list(); t0 <- Sys.time()
for (w in WIND) {
  tag <- wind_tag(w); D <- design(w[[1]], w[[2]], w[[3]]); fold <- day_folds(D); res <- list()
  for (name in names(CONF2)) { cl <- CONF2[[name]]; cols <- colsof(cl); st <- starts(length(cols))
    ll <- lapply(c(st, list(best = 0)), function(x) numeric(length(fold)))
    for (f in 0:4) { P_ <- prepL(D, fold != f, cols, f); te <- fold == f; best <- Inf
      for (s in names(st)) { F_ <- fitL(P_, th0 = st[[s]]); ll[[s]][te] <- perobs_tobit(D, te, cols, F_$par)
        if (F_$r$value < best) { best <- F_$r$value; ll$best[te] <- ll[[s]][te] }     # the training-likelihood maximum over the starts
        fits[[length(fits) + 1]] <- data.table(wind = tag, config = name, fold = f, start = s, objective = F_$r$value,
                                               converged = F_$r$convergence == 0, nit = unname(F_$r$counts[1])) } }
    for (s in names(ll)) res[[paste(name, s)]] <- tapply(ll[[s]], D$day, sum) }
  for (name in setdiff(names(CONF2), "bg_only")) {
    ref <- if (name == "full(rackNE)-rackNE") "full(rackNE)" else "bg_only"
    d <- sapply(paste0("s", 0:4), function(s) sum(res[[paste(name, s)]] - res[[paste(ref, s)]]))
    diff <- as.numeric(res[[paste(name, "best")]] - res[[paste(ref, "best")]]); n <- length(diff)
    bs <- vapply(1:2000, function(i) sum(diff[sample.int(n, n, replace = TRUE)]), 0)
    rows[[length(rows) + 1]] <- as.data.table(c(list(wind = tag, config = name, vs = ref), as.list(setNames(round(d, 1), paste0("dLL_", names(d)))),
      list(dLL_min = round(min(d), 1), dLL_max = round(max(d), 1), spread = round(max(d) - min(d), 1), dLL_best_of_starts = round(sum(diff), 1),
           ci95_best = sprintf("%.1f to %.1f", quantile(bs, .025, type = 7), quantile(bs, .975, type = 7)), frac_days_better_best = round(mean(diff > 0), 3),
           sign_same_all_starts = all(d > 0) || all(d < 0)))) }
  cat(tag, sprintf("%.1f min", as.numeric(Sys.time() - t0, units = "mins")), "\n") }
R <- rbindlist(rows); print(R); fwrite(R, file.path(OUT, "p66_tobit_start_stability.csv"))
F <- rbindlist(fits); fwrite(F, file.path(OUT, "p66_tobit_start_fits.csv"))
# best objective per (wind, config, fold) and how far each start's optimum is from it
F[, gap_to_best := objective - min(objective), by = .(wind, config, fold)]
print(F[, .(converged = round(mean(converged), 2), median_gap = round(median(gap_to_best), 2), max_gap = round(max(gap_to_best), 2)), keyby = start])
