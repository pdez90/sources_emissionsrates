# R port of 04_source_config_heldout_section11.py (README section 11): which source configuration predicts held-out days of
# the P66 fenceline benzene best. Censored-lognormal (cells 87-91) and Tobit (cells 101-103) fits, 5-fold day cross-validation,
# day-bootstrap intervals, and the inventory detection check (cell 105). Shared model code: R/p66_model.R.
# Differences from the Python version, by design:
#  - random draws (day folds, non-detect subsamples, bootstrap) come from R's generator unless P66_PY_DRAWS points to the
#    numpy draws (tools/export_numpy_draws.py), which is how the port was checked against the Python outputs;
#  - the optimizer is R's L-BFGS-B (optim) with scipy's settings (10 corrections, factr 1e7, pgtol 1e-5, same bounds,
#    starts and iteration limits);
#  - cell 85's exploratory full-data fit uses the analytic gradient (scipy used finite differences); it is printed only;
#  - cell 93 (inventory-rate likelihood test) is not ported: its output was declared not valid (degenerate lognormal
#    background) and is not among the kept results.
# Env: P66_PY_DRAWS (optional), P66_SKIP_TOBIT=1 to stop after the lognormal part.
# Out (results/): p66_source_config_heldout_bootstrap.csv, p66_source_config_heldout_tobit.csv,
#   p66_source_config_rates_tobit.csv, p66_inventory_detection_check.csv; intermediates p66_cv_rows.csv, p66_cv_Q.csv
source(file.path(dirname(dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))), "R", "p66_model.R"))
options(width = 220)
set.seed(20261218)   # bootstrap stream (numpy: default_rng(20261218), shared by cells 91 and 103)
boot_sum <- function(diff, B = 2000) { n <- length(diff); vapply(seq_len(B), function(i) sum(diff[sample.int(n, n, replace = TRUE)]), 0) }
pq <- function(v, p) unname(quantile(v, p, type = 7))

cat("Fb", round(Fb, 1), "\n")
for (k in names(SRC)) cat(k, paste(sprintf("%s: %.2e", names(recv), sapply(names(recv), function(p) max(sapply(0:3, function(st) max(G[[paste(k, p, st, sep = "|")]]))))), collapse = ", "), "\n")
cat("VCU", paste(sprintf("%s: %.2e", names(recv), sapply(names(recv), function(p) max(GV[[paste(p, 3, sep = "|")]]))), collapse = ", "), "\n")

# ---- notebook cell 85 (exploratory fit, printed only)
t0 <- Sys.time(); D8 <- design("CM8", wscale = 1/0.37); cat("design", round(as.numeric(Sys.time() - t0, units = "secs"), 1), dim(D8$X), round(mean(D8$det), 4), "\n")
allidx <- rep(TRUE, length(D8$det))
t0 <- Sys.time(); P0 <- full_P(D8, allidx, 1:7)
r0 <- optim_lbfgsb(c(rep(log(1e-3), 7), rep(log(0.05), 12), 0), function(th) nll_g(th, P0), maxit = 500)
cat("fit s", round(as.numeric(Sys.time() - t0, units = "secs"), 1), r0$convergence, r0$message, "\n")
print(round(setNames(exp(r0$par[1:7]), SOURCES), 5)); cat("sigma", round(exp(r0$par[20]), 2), "\n")

# ---- notebook cell 87: gradient check and full fit
Pt <- prep(D8, seq_along(D8$det) <= 20000, 1:7)
th <- c(rep(-6, 7), rep(-3, 12), 0.1)
g0 <- nll_g(th, Pt)$g; f0 <- nll_g(th, Pt)$f
gn <- vapply(seq_along(th), function(i) { e <- th; e[i] <- e[i] + 1e-6; (nll_g(e, Pt)$f - f0)/1e-6 }, 0)
cat("grad check max rel err", round(max(abs(g0 - gn)/(abs(gn) + 1e-3)), 4), "\n")
t0 <- Sys.time(); P8 <- prep(D8, allidx, 1:7); F8 <- fit2(P8)
cat("fit s", round(as.numeric(Sys.time() - t0, units = "secs"), 1), F8$r$convergence, F8$r$counts[1], "n", length(P8$w), "\n")
print(signif(setNames(exp(F8$par[1:7]), SOURCES), 3)); cat("sigma", round(exp(F8$par[20]), 2), "\n")

# ---- notebook cell 89: 5-fold day cross-validation, censored lognormal
S <- SOURCES
CONF <- list(bg_only = character(), tanks = "tanks", rackNE = "rackNE", rackNC = "rackNC", additive = "additive", VCU = "VCU",
  `offsite(NuStar+Suncor)` = c("NuStar", "Suncor"),
  `P66_all(rackNE)` = c("tanks", "rackNE", "additive", "VCU"), `P66_all(rackNC)` = c("tanks", "rackNC", "additive", "VCU"),
  `full(rackNE)` = c("tanks", "rackNE", "additive", "VCU", "NuStar", "Suncor"), `full(rackNC)` = c("tanks", "rackNC", "additive", "VCU", "NuStar", "Suncor"),
  `full(both racks)` = S)
for (drop in c("tanks", "rackNE", "additive", "VCU", "NuStar", "Suncor")) CONF[[paste0("full(rackNE)-", drop)]] <- setdiff(CONF[["full(rackNE)"]], drop)
rows <- list(); QF <- list(); FOLDTH <- list(); DES <- list()
for (w in WIND) {
  tag <- wind_tag(w); D <- design(w[[1]], w[[2]], w[[3]]); DES[[tag]] <- D; fold <- day_folds(D)
  for (name in names(CONF)) { cl <- CONF[[name]]; cols <- colsof(cl); lls <- numeric(5); aucs <- numeric(5)
    for (f in 0:4) { tr <- fold != f; te <- fold == f
      th <- fit2(prep(D, tr, cols, rng_seed = f))$par; FOLDTH[[paste(tag, name, f)]] <- th
      sc <- score2(D, te, cols, th); lls[f + 1] <- sc[["ll"]]*sum(te); aucs[f + 1] <- sc[["auc"]] }
    th <- fit2(prep(D, rep(TRUE, length(fold)), cols, rng_seed = 99))$par
    rows[[length(rows) + 1]] <- data.table(wind = tag, config = name, heldout_ll_per_obs = sum(lls)/length(fold), auc = mean(aucs), n = length(fold))
    QF[[length(QF) + 1]] <- as.data.table(c(list(wind = tag, config = name), as.list(setNames(exp(th[seq_along(cl)]), cl)), list(sigma = exp(th[length(th)])))) }
  fwrite(rbindlist(rows), file.path(OUT, "p66_cv_rows.csv")); fwrite(rbindlist(QF, fill = TRUE), file.path(OUT, "p66_cv_Q.csv"))
  cat(tag, "done", format(Sys.time(), "%H:%M:%S"), "\n") }
R <- rbindlist(rows)
R[, dLL_vs_bg_x1000 := (heldout_ll_per_obs - heldout_ll_per_obs[config == "bg_only"])*1000, by = wind]
print(dcast(R, config ~ wind, value.var = "dLL_vs_bg_x1000")[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)])
print(dcast(R, config ~ wind, value.var = "auc")[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)])

# ---- notebook cell 91: per-day held-out log-likelihood and day bootstrap (fold fits of cell 89 reused: same data and draws)
Q <- fread(file.path(OUT, "p66_cv_Q.csv"))
print(Q[config %in% c("full(rackNE)", "rackNE", "tanks", "offsite(NuStar+Suncor)", "full(both racks)")])
out <- list()
for (w in WIND) {
  tag <- wind_tag(w); D <- DES[[tag]]; fold <- day_folds(D); res <- list()
  for (name in c("bg_only", "rackNE", "tanks", "rackNC", "offsite(NuStar+Suncor)", "full(rackNE)")) {
    cols <- colsof(CONF[[name]]); ll <- numeric(length(fold))
    for (f in 0:4) { te <- fold == f; ll[te] <- perday_ll(D, te, cols, FOLDTH[[paste(tag, name, f)]]) }
    res[[name]] <- tapply(ll, D$day, sum) }
  for (name in c("rackNE", "tanks", "rackNC", "offsite(NuStar+Suncor)", "full(rackNE)")) {
    diff <- as.numeric(res[[name]] - res[["bg_only"]]); bs <- boot_sum(diff)
    out[[length(out) + 1]] <- data.table(wind = tag, config = name, dLL_total = round(sum(diff), 1),
      ci95 = sprintf("%.1f to %.1f", pq(bs, .025), pq(bs, .975)), frac_days_better = round(mean(diff > 0), 3), n_days = length(diff)) }
  cat(tag, "ok\n") }
B <- rbindlist(out); print(B); fwrite(B, file.path(OUT, "p66_source_config_heldout_bootstrap.csv"))

if (Sys.getenv("P66_SKIP_TOBIT") != "1") {
# ---- notebook cell 101: Tobit gradient check and example fits (on the last wind setting, as in the notebook)
D <- DES[[wind_tag(WIND[[4]])]]
Pt <- prepL(D, seq_along(D$det) <= 20000, c(1, 2, 6))
th <- c(rep(-8, 3), rep(-0.2, 12), rep(-1, 12)); f0 <- tobit(th, Pt)$f; g0 <- tobit(th, Pt)$g
gn <- vapply(seq_along(th), function(i) { e <- th; e[i] <- e[i] + 1e-6; (tobit(e, Pt)$f - f0)/1e-6 }, 0)
cat("grad rel err", round(max(abs(g0 - gn)/(abs(gn) + 1e-3)), 4), "\n")
for (cl in list(character(), "rackNE", "tanks", S)) { cols <- colsof(cl); F_ <- fitL(prepL(D, rep(TRUE, length(D$det)), cols, 5)); k <- length(cols)
  cat(paste(cl, collapse = ","), F_$r$convergence, round(F_$ll, 1), paste(sprintf("%s=%.2e", cl, exp(F_$par[seq_len(k)])), collapse = " "),
      "b", round(F_$par[k + 1:4], 2), "s", round(exp(F_$par[k + 12 + 1:4]), 2), "\n") }

# ---- notebook cell 103: Tobit cross-validation
outT <- list(); QT <- list()
for (w in WIND) {
  tag <- wind_tag(w); D <- DES[[tag]]; fold <- day_folds(D); res <- list()
  for (name in names(CONF2)) { cl <- CONF2[[name]]; cols <- colsof(cl); ll <- numeric(length(fold))
    for (f in 0:4) { th <- fitL(prepL(D, fold != f, cols, f))$par; te <- fold == f; ll[te] <- perobs_tobit(D, te, cols, th) }
    res[[name]] <- tapply(ll, D$day, sum)
    th <- fitL(prepL(D, rep(TRUE, length(fold)), cols, 99))$par
    QT[[length(QT) + 1]] <- as.data.table(c(list(wind = tag, config = name), as.list(setNames(exp(th[seq_along(cl)]), cl)))) }
  for (name in setdiff(names(CONF2), "bg_only")) {
    ref <- if (name == "full(rackNE)-rackNE") "full(rackNE)" else "bg_only"
    diff <- as.numeric(res[[name]] - res[[ref]]); bs <- boot_sum(diff)
    outT[[length(outT) + 1]] <- data.table(model = "Tobit", wind = tag, config = name, vs = ref, dLL_heldout = round(sum(diff), 1),
      ci95 = sprintf("%.1f to %.1f", pq(bs, .025), pq(bs, .975)), frac_days_better = round(mean(diff > 0), 3)) }
  cat(tag, format(Sys.time(), "%H:%M:%S"), "\n") }
BT <- rbindlist(outT); print(BT); fwrite(BT, file.path(OUT, "p66_source_config_heldout_tobit.csv"))
QT <- rbindlist(QT, fill = TRUE); setcolorder(QT, c("wind", "config", intersect(SOURCES, names(QT))))
fwrite(QT, file.path(OUT, "p66_source_config_rates_tobit.csv"))
}

# ---- notebook cell 105: inventory rates -> predicted time above the MDL vs observed detection
INV2 <- list(`tanks (TRI 2025)` = list("tanks", 0.003283), `rack leaks (TRI 2025)` = list("rackNE", 0.000167), `VCU (TRI 2025 stack)` = list("VCU", 0.0046),
             `NuStar (NEI 2020)` = list("NuStar", 0.015512), `Suncor (TRI 2025)` = list("Suncor", 1.58e6/365.25/86400))
chk <- list()
for (w in WIND) { tag <- wind_tag(w); D <- DES[[tag]]
  for (lab in names(INV2)) { C <- D$X[, INV2[[lab]][[1]]]*INV2[[lab]][[2]]
    for (p in 1:6) { sel <- D$path == p; hit <- sel & C > D$mdl
      chk[[length(chk) + 1]] <- data.table(wind = tag, source = lab, path = p, pct_time_pred_above_MDL = round(100*sum(hit)/sum(sel), 2),
        obs_det_pct_when_pred_above = if (sum(hit) > 50) round(100*mean(D$det[hit]), 1) else NA_real_,
        obs_det_pct_all = round(100*mean(D$det[sel]), 2), n_pred_above = sum(hit)) } } }
CK <- rbindlist(chk); fwrite(CK, file.path(OUT, "p66_inventory_detection_check.csv"))
print(dcast(CK[wind %in% c("CM8", "CM6+15")], source + path ~ wind, value.var = c("pct_time_pred_above_MDL", "obs_det_pct_when_pred_above")))
