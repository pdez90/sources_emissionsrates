# R port of 05_location_map_heldout_job.py (README section 12): held-out fit of a single point source placed on each of 176
# grid cells, censored lognormal and Tobit, 5 day folds. Usage: Rscript 05_location_map_heldout_job.R CM8 (repeat for CM10,
# CM6, CM6+15; they can run in parallel). Shared code: R/p66_locmap.R.
# Out: results/locmap/<WIND>.rds, a list with the keys of the Python .npz (lats, lons, done, bg_ln, bg_tb, ll_ln, ll_tb,
# q_ln, q_tb, days); saved every 20 cells so a stopped run keeps what it has.
source(file.path(dirname(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))), "R", "p66_locmap.R"))
dir.create(file.path(OUT, "locmap"), showWarnings = FALSE, recursive = TRUE)
out <- file.path(OUT, "locmap", paste0(tag, ".rds"))
heldout <- function(x, model, warm) {
  ll <- numeric(length(fold)); qs <- numeric(0)
  for (f in 0:4) {
    P_ <- mk(M, fold != f, x, sub = TRUE, seed = f)
    th <- fit(model, P_, if (is.null(x)) NULL else c(log(1e-4), warm[[model]][[f + 1]]))
    te <- fold == f; Pt <- mk(M, te, x); ll[te] <- (if (model == "ln") ll_ln else ll_tb)(th, Pt)
    if (!is.null(x)) qs <- c(qs, exp(th[1])) else warm[[model]][[f + 1]] <- th }
  list(ll = day_sum(ll), q = if (length(qs)) mean(qs) else NA_real_) }
warm <- new.env(); warm$ln <- list(); warm$tb <- list()
bg <- lapply(c(ln = "ln", tb = "tb"), function(mo) heldout(NULL, mo, warm)$ll)
D <- list(ln = matrix(0, nrow(cells), length(days)), tb = matrix(0, nrow(cells), length(days))); Q <- list(ln = numeric(nrow(cells)), tb = numeric(nrow(cells)))
save_map <- function(done) saveRDS(list(lats = cells$lat, lons = cells$lon, done = done, bg_ln = bg$ln, bg_tb = bg$tb, ll_ln = D$ln, ll_tb = D$tb,
                                        q_ln = Q$ln, q_tb = Q$tb, days = days), out)
t0 <- Sys.time()
for (i in seq_len(nrow(cells))) {
  x <- xcol(M, cell_G6(i))
  for (mo in c("ln", "tb")) { h <- heldout(x, mo, warm); D[[mo]][i, ] <- h$ll; Q[[mo]][i] <- h$q }
  if ((i - 1) %% 20 == 0) { cat(tag, i - 1, round(as.numeric(Sys.time() - t0, units = "secs")), "\n"); save_map(i) } }
save_map(nrow(cells)); cat(tag, "done", round(as.numeric(Sys.time() - t0, units = "secs")), "\n")
