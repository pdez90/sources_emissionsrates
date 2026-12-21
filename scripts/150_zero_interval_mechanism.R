# Step 150: why the day-block bootstrap interval of the Suncor estimate excludes zero when Suncor emits nothing, and which tests stay calibrated
# (owner's second review, 21 Dec 2026). Same truth model and transport-mismatch draws as steps 141 and 147 (replicate r = replicate r there).
# FIXED BEFORE ANY RESULT WAS SEEN
#   Truths (t/yr; asphalt 9.3; Suncor a point at 20 m; modelled background): Hite 21 / Suncor 0 (null), Hite 0 / Suncor 0 (no cross-attribution),
#     Hite 21 / Suncor 7.7 and 20 (power).
#   One mechanism switched at a time, null truth:
#     enhancement  q10 (base: minus the centred 6-h rolling 10th percentile, so most enhancements are >= 0), q50 (rolling median instead: signed),
#                  true (the estimator is given the true enhancement, signed noise, no background step), no_floor (instrument floor at 0 removed),
#                  no_noise (no instrument noise or offsets)
#     estimator    ratio (base: sum of enhancement / sum of footprint at the selected steps; positive whenever enhancements are), regression (per-site
#                  least-squares slope of enhancement on footprint with an intercept: an offset no longer counts as signal)
#     aggregation  median over sites (base), mean over sites, CM2 alone
#   Interval: day-block bootstrap (same days drawn for every site), 200 resamples, 2.5-97.5%. "Excludes zero" = lower end > 0.
#   Calibrated tests on the base statistic: (1) the step 141 threshold (95th percentile of the null simulations), false-positive rate 5% by
#     construction; (2) day-shift null inside each replicate: the enhancement record moved by 7, 14, ..., 350 days against the footprints (50 shifts),
#     p = share of shifted estimates >= the unshifted one, test at p < 0.05.
# Env: ZI_NREP (500), SD_CORES (8). Output: results/zero_interval/ (rows.csv.gz, mechanism_table.csv, calibrated_tests.csv).
Sys.setenv(SD_SETUP_ONLY = "1"); .f150 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f150), "141_suncor_detection_limit.R"))
OUT3 <- file.path(RESULTS, "zero_interval"); dir.create(OUT3, showWarnings = FALSE, recursive = TRUE); NREP3 <- as.integer(envpath("ZI_NREP", "500")); T2 <- Sys.time(); G3 <- c("Hite", "Asphalt", "SunP")
PRs <- PRr$point$Suncor; SHIFTS <- seq(7, 350, by = 7)
dstats <- function(E, shift = 0L) { out <- list(); for (s in S) { r <- PRs[[s]]; if (is.null(r) || !length(r$i)) next; ii <- if (shift) ((r$i - 1L + shift*288L) %% NT) + 1L else r$i
    x <- E[ii, s]/r$g; k <- is.finite(x); if (sum(k) < 20) next
    out[[s]] <- data.table(d = r$d[k], n = 1, p = r$p[k], x = x[k])[, .(n = sum(n), sp = sum(p), sx = sum(x), spp = sum(p^2), spx = sum(p*x)), by = d] }; out }
site_q <- function(n, sp, sx, spp, spx, est) if (est == "ratio") ifelse(sp > 0, sx/sp*TPY_PER_GS, NA) else { den <- n*spp - sp^2; ifelse(n > 2 & den > 0, (n*spx - sp*sx)/den*TPY_PER_GS, NA) }
agg <- function(q, how) { q <- q[is.finite(q)]; if (!length(q)) return(NA_real_); switch(how, median = median(q), mean = mean(q), CM2 = if ("CM2" %in% names(q)) q[["CM2"]] else NA_real_) }
point_boot <- function(D, est, how, nb = 200, seed = 1) { st <- names(D); days <- sort(unique(unlist(lapply(D, `[[`, "d")))); M <- lapply(c("n", "sp", "sx", "spp", "spx"), function(v) { A <- matrix(0, length(days), length(st)); for (j in seq_along(st)) A[match(D[[j]]$d, days), j] <- D[[j]][[v]]; A })
  q0 <- setNames(site_q(colSums(M[[1]]), colSums(M[[2]]), colSums(M[[3]]), colSums(M[[4]]), colSums(M[[5]]), est), st); set.seed(seed)
  b <- replicate(nb, { k <- sample.int(length(days), length(days), TRUE); agg(setNames(site_q(colSums(M[[1]][k, , drop = FALSE]), colSums(M[[2]][k, , drop = FALSE]), colSums(M[[3]][k, , drop = FALSE]), colSums(M[[4]][k, , drop = FALSE]), colSums(M[[5]][k, , drop = FALSE]), est), st), how) })
  c(value = agg(q0, how), lo = unname(quantile(b, .025, na.rm = TRUE)), hi = unname(quantile(b, .975, na.rm = TRUE))) }
quick <- function(D) { q <- sapply(D, function(z) sum(z$sx)/sum(z$sp)*TPY_PER_GS); median(q) }
run3 <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS[G3], sy = sy, sz = sz, neutral = ne)
  B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE); roll <- function(X) { for (j in seq_len(ncol(X))) X[, j] <- roll_mean(X[, j], 12, 9); X }
  syn3 <- function(h, s, enh) { q <- c(Hite = h, Asphalt = 9.3, SunP = s); C <- 0; for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*FT[[g]]/TPY_PER_GS
    NZ <- if (enh == "no_noise") 0 else rnd$noiseA + OFF
    X <- switch(enh, true = roll(GA*C + NZ), no_floor = roll(GA*(C + B0) + NZ), roll(pmax(GA*(C + B0) + NZ, 0))); X[!A$avail] <- NA; colnames(X) <- S
    if (enh == "true") X else if (enh == "q50") { for (j in seq_len(ncol(X))) X[, j] <- X[, j] - roll_q10_centered(X[, j], 72, p = 0.5); X } else enhancement(X) }
  o <- list(); add <- function(...) o[[length(o) + 1]] <<- data.table(...)
  JOB <- rbind(data.table(h = 21, s = 0, enh = c("q10", "q50", "true", "no_floor", "no_noise")), data.table(h = c(0, 21, 21), s = c(0, 7.7, 20), enh = "q10"))
  for (k in seq_len(nrow(JOB))) { j <- JOB[k]; E <- syn3(j$h, j$s, j$enh); D <- dstats(E)
    for (est in c("ratio", "regression")) for (how in c("median", "mean", "CM2")) { b <- point_boot(D, est, how, seed = rep); add(h = j$h, s = j$s, enh = j$enh, est = est, how = how, value = b[["value"]], lo = b[["lo"]], hi = b[["hi"]]) }
    if (j$enh == "q10") { v0 <- quick(D); sh <- sapply(SHIFTS, function(z) quick(dstats(E, z))); add(h = j$h, s = j$s, enh = "q10", est = "ratio", how = "median", test = "day_shift", value = v0, p_shift = mean(sh >= v0), shift_median = median(sh)) } }
  rbindlist(o, fill = TRUE)[, `:=`(rep = rep, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (nzchar(Sys.getenv("ZI_PROF"))) { X <- run3(1); print(X); quit() }
Z <- rbindlist(parallel::mclapply(seq_len(NREP3), function(r) tryCatch(run3(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
fwrite(Z, file.path(OUT3, "rows.csv.gz"))
B <- Z[is.na(test)]; MT <- B[, .(median_estimate = median(value, na.rm = TRUE), share_interval_excludes_zero = mean(lo > 0, na.rm = TRUE), share_estimate_positive = mean(value > 0, na.rm = TRUE), n = .N), by = .(h, s, enh, est, how)]
fwrite(MT, file.path(OUT3, "mechanism_table.csv"))
th <- fread(file.path(RESULTS, "suncor_detection", "detection_limit.csv"))[background == "model" & true_shape == "point" & grepl("primary", statistic)]
CT <- rbind(Z[test == "day_shift", .(test = "day-shift null inside each replicate (p < 0.05)", rejection_rate = mean(p_shift < 0.05), median_shift_estimate = median(shift_median), n = .N), by = .(h, s)],
  B[enh == "q10" & est == "ratio" & how == "median", .(test = "bootstrap interval excludes zero", rejection_rate = mean(lo > 0), median_shift_estimate = NA_real_, n = .N), by = .(h, s)],
  B[enh == "q10" & est == "ratio" & how == "median", .(test = sprintf("threshold from step 141 null simulations (%.2f t/yr)", th$threshold), rejection_rate = mean(value > th$threshold), median_shift_estimate = NA_real_, n = .N), by = .(h, s)])
fwrite(CT, file.path(OUT3, "calibrated_tests.csv"))
do.call(record, c(list("zero_interval"), list(nrep = uniqueN(Z$rep), base_excl0 = MT[h == 21 & s == 0 & enh == "q10" & est == "ratio" & how == "median"]$share_interval_excludes_zero,
  dayshift_fp = CT[h == 21 & s == 0 & grepl("day-shift", test)]$rejection_rate, dayshift_power_7p7 = CT[h == 21 & s == 7.7 & grepl("day-shift", test)]$rejection_rate, threshold_fp = CT[h == 21 & s == 0 & grepl("threshold", test)]$rejection_rate)))
options(width = 250); print(MT[order(h, s, enh, est, how)]); print(CT); cat(sprintf("%d replicates; runtime %.1f min\n", uniqueN(Z$rep), as.numeric(Sys.time() - T2, units = "mins")))
