# R port of 05b_location_map_multistart.py. Section 12 location map, Tobit only, with the optimizer-start check of 04b: every
# Tobit fit of script 05 (background and each candidate cell, each of 5 day folds) is run from five starts and the start with
# the lowest training objective is kept. Starts: s0 = script 05's own start (log q 1e-4, warm background from the
# best-of-starts background fit), s1/s2 = log q 1e-6 / 1e-2 (same background), s3/s4 = s0 jittered N(0, 0.5) (seeds 1, 2),
# clipped to the bounds. Folds, subsamples and footprints are those of script 05 (shared code R/p66_locmap.R). The
# censored-lognormal arrays are copied from results/locmap/<WIND>.rds.
# Usage: Rscript 05b_location_map_multistart.R CM8 (repeat for CM10, CM6, CM6+15). Env P66_NCELLS: smoke test only.
# Out: results/locmap_multistart/<WIND>.rds with the keys of 05 plus per-start Tobit arrays (ll_tb_s0..s4, bg_tb_s0..s4)
# and the chosen start per cell and fold (start_chosen, bg_start_chosen; 0-based as in the Python).
source(file.path(dirname(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))), "R", "p66_locmap.R"))
OUT2 <- file.path(OUT, "locmap_multistart"); dir.create(OUT2, showWarnings = FALSE, recursive = TRUE)
fit_tb <- function(P_, th0) { k <- ncol(P_$X); r <- optim_lbfgsb(th0, function(t) nll_tb(t, P_), LB_tb(k), UB_tb(k), 3000); list(par = r$par, f = r$value) }
starts <- function(th0, k) {
  S_ <- list(th0)
  for (lq in c(log(1e-6), log(1e-2))) { t <- th0; t[seq_len(k)] <- lq; S_[[length(S_) + 1]] <- t }
  for (sd in 1:2) S_[[length(S_) + 1]] <- pmin(pmax(th0 + normal_draws(sd, length(th0)), LB_tb(k)), UB_tb(k))
  S_ }
NS <- 5
heldout_ms <- function(x, warm) {
  ll <- matrix(0, NS + 1, length(fold)); ch <- integer(5); qs <- numeric(0)
  for (f in 0:4) {
    P_ <- mk(M, fold != f, x, sub = TRUE, seed = f); k <- ncol(P_$X)
    th0 <- if (is.null(x)) c(rep(log(1e-4), k), rep(0, 12), rep(log(0.3), 12)) else c(log(1e-4), warm$th[[f + 1]])
    fits <- lapply(starts(th0, k), function(s) fit_tb(P_, s)); j <- which.min(sapply(fits, `[[`, "f")); ch[f + 1] <- j - 1L
    te <- fold == f; Pt <- mk(M, te, x)
    for (s in seq_len(NS)) ll[s, te] <- ll_tb(fits[[s]]$par, Pt)
    ll[NS + 1, te] <- ll_tb(fits[[j]]$par, Pt)
    if (!is.null(x)) qs <- c(qs, exp(fits[[j]]$par[1])) else warm$th[[f + 1]] <- fits[[j]]$par }
  list(agg = t(apply(ll, 1, day_sum)), ch = ch, q = if (length(qs)) mean(qs) else NA_real_) }
z0 <- readRDS(file.path(OUT, "locmap", paste0(tag, ".rds"))); stopifnot(z0$done == nrow(cells), identical(z0$days, days))
warm <- new.env(); warm$th <- list(); BGr <- heldout_ms(NULL, warm)
D <- array(0, c(NS + 1, nrow(cells), length(days))); CH <- matrix(0L, nrow(cells), 5); Q <- numeric(nrow(cells))
out <- file.path(OUT2, paste0(tag, ".rds")); t0 <- Sys.time()
save_map <- function(done) {
  kw <- list(lats = cells$lat, lons = cells$lon, done = done, bg_ln = z0$bg_ln, ll_ln = z0$ll_ln, q_ln = z0$q_ln,
             bg_tb = BGr$agg[NS + 1, ], ll_tb = D[NS + 1, , ], q_tb = Q, days = days, start_chosen = CH, bg_start_chosen = BGr$ch)
  for (s in seq_len(NS)) { kw[[sprintf("ll_tb_s%d", s - 1)]] <- D[s, , ]; kw[[sprintf("bg_tb_s%d", s - 1)]] <- BGr$agg[s, ] }
  saveRDS(kw, out) }
NLIM <- as.integer(Sys.getenv("P66_NCELLS", nrow(cells)))   # smoke test only
for (i in seq_len(NLIM)) {
  h <- heldout_ms(xcol(M, cell_G6(i)), warm); D[, i, ] <- h$agg; CH[i, ] <- h$ch; Q[i] <- h$q
  if ((i - 1) %% 20 == 0) { cat(tag, i - 1, round(as.numeric(Sys.time() - t0, units = "secs")), "\n"); save_map(i) } }
save_map(NLIM); cat(tag, "done", round(as.numeric(Sys.time() - t0, units = "secs")), "\n")
