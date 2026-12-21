# Step 160: an estimator that can return negative rates (owner's pre-submission review, 21 Dec 2026: "Is the inversion fundamentally flawed because
# the estimator cannot return negative values?").
# FIXED BEFORE ANY RESULT WAS SEEN
#   Estimator "ols": the joint fit of step 141 (same footprints, same transport steps, same per-site bins of wind direction 10 deg x speed class x
#     night, bins with >= 12 steps, weights 1/sqrt(steps)), but ordinary weighted least squares instead of non-negative least squares and with a free
#     intercept per site (so a site offset is not read as a source). Sources Hite, Suncor, asphalt (primary); Hite, Suncor, P66, asphalt, diffuse
#     (sensitivity). Suncor as a point (20 m) or as the fence area (3 m). Interval: day-block bootstrap (same days for every site), 200 resamples,
#     2.5-97.5%. The non-negative joint fit of step 141 on the same data is reported beside it.
#   Data: the real 2025 record (step 141's frame: q10 72-step enhancement, gain-corrected) and the step 141 simulations with the refinery at 0 (Hite 0
#     or 21), 7.7 and 20 t/yr (modelled background, refinery a point, same replicate draws as steps 141/147/150/151), ZU_NREP replicates.
#   Reported: estimate, interval, share of intervals excluding zero, share of estimates > 0, and the false-positive rate of a threshold set at the 95th
#     percentile of the zero-refinery years (calibrated on odd replicates, evaluated on even, and the reverse).
# Env: ZU_NREP (500), SD_CORES (8), ZU_PROF. Output: results/unconstrained_joint/ (real_2025.csv, sim_rows.csv.gz, sim_summary.csv); keys unconstrained_joint.*
Sys.setenv(SD_SETUP_ONLY = "1"); .f160 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f160), "141_suncor_detection_limit.R"))
OUT7 <- file.path(RESULTS, "unconstrained_joint"); dir.create(OUT7, showWarnings = FALSE, recursive = TRUE); NREP7 <- as.integer(envpath("ZU_NREP", "500")); T7 <- Sys.time()
SETS <- list(three = c("Hite", "Suncor", "Asphalt"), five = c("Hite", "Suncor", "P66", "Asphalt", "Diffuse"))
# per site: rows = (bin, day) sums of steps, observation and footprints; the bootstrap reweights days
daytab <- function(E, PN) { out <- list(); for (s in S) { r <- PN[[s]]; x <- E[r$i, s]/r$g; k <- is.finite(x); if (!any(k)) next
  key <- paste(r$b[k], A$day[r$i][k]); M <- rowsum(cbind(c = 1, o = x[k], r$F[k, , drop = FALSE]), key)
  out[[s]] <- list(M = M, b = sub(" .*", "", rownames(M)), d = sub("^[^ ]+ ", "", rownames(M))) }; out }
fit_ols <- function(DT, src, w_day = NULL) { G <- list(); for (s in names(DT)) { z <- DT[[s]]; M <- z$M; if (!is.null(w_day)) { w <- w_day[z$d]; w[is.na(w)] <- 0; M <- M*w }
    B <- rowsum(M, z$b); B <- B[B[, "c"] >= 12, , drop = FALSE]; if (!nrow(B)) next; G[[s]] <- cbind(site = match(s, S), B) }
  G <- do.call(rbind, G); w <- 1/sqrt(G[, "c"]); sites <- sort(unique(G[, "site"])); I <- sapply(sites, function(j) (G[, "site"] == j)*G[, "c"])
  X <- cbind(I, G[, src, drop = FALSE]); f <- lm.fit(X*w, G[, "o"]*w); setNames(f$coefficients[ncol(I) + seq_along(src)]*TPY_PER_GS, src) }
fit_nnls <- function(DT, src) { G <- do.call(rbind, lapply(names(DT), function(s) { B <- rowsum(DT[[s]]$M, DT[[s]]$b); B[B[, "c"] >= 12, , drop = FALSE] })); w <- 1/sqrt(G[, "c"])
  setNames(nnls::nnls(G[, src, drop = FALSE]*w, G[, "o"]*w)$x*TPY_PER_GS, src) }
estimates <- function(E, seed, nb = 200) { o <- list(); for (g in c("point", "fence")) { DT <- daytab(E, PRj[[g]]); days <- sort(unique(unlist(lapply(DT, `[[`, "d")))); set.seed(seed)
    W <- replicate(nb, { k <- table(sample(days, length(days), TRUE)); setNames(as.numeric(k), names(k)) }, simplify = FALSE)
    for (sn in names(SETS)) { src <- SETS[[sn]]; p <- fit_ols(DT, src); b <- sapply(W, function(w) fit_ols(DT, src, w)["Suncor"]); n <- fit_nnls(DT, src)
      o[[length(o) + 1]] <- data.table(geom = g, sources = sn, ols_suncor = p[["Suncor"]], ols_hite = p[["Hite"]], ols_lo = quantile(b, .025, na.rm = TRUE, names = FALSE), ols_hi = quantile(b, .975, na.rm = TRUE, names = FALSE),
        nnls_suncor = n[["Suncor"]], nnls_hite = n[["Hite"]]) } }; rbindlist(o) }
# ---- real 2025 ----
RE <- estimates(enhancement(A$real), seed = 160); fwrite(RE, file.path(OUT7, "real_2025.csv")); print(RE)
# ---- simulations ----
G3 <- c("Hite", "Asphalt", "SunP")
run7 <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS[G3], sy = sy, sz = sz, neutral = ne)
  B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE)
  syn <- function(h, s) { q <- c(Hite = h, Asphalt = 9.3, SunP = s); C <- 0; for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*FT[[g]]/TPY_PER_GS
    X <- pmax(GA*(C + B0) + rnd$noiseA + OFF, 0); for (j in seq_len(ncol(X))) X[, j] <- roll_mean(X[, j], 12, 9); X[!A$avail] <- NA; colnames(X) <- S; enhancement(X) }
  JOB <- data.table(h = c(21, 0, 21, 21), s = c(0, 0, 7.7, 20))
  rbindlist(lapply(seq_len(nrow(JOB)), function(k) cbind(JOB[k], estimates(syn(JOB$h[k], JOB$s[k]), seed = rep))))[, `:=`(rep = rep, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (nzchar(Sys.getenv("ZU_PROF"))) { print(run7(1)); quit() }
Z <- rbindlist(parallel::mclapply(seq_len(NREP7), function(r) tryCatch(run7(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
fwrite(Z, file.path(OUT7, "sim_rows.csv.gz"))
thr <- function(D, v) { odd <- D$rep %% 2 == 1; z <- D[h == 21 & s == 0]; t_o <- quantile(z[rep %% 2 == 1][[v]], .95, na.rm = TRUE); t_e <- quantile(z[rep %% 2 == 0][[v]], .95, na.rm = TRUE)
  D[, .(rate = mean(c(get(v)[rep %% 2 == 0] > t_o, get(v)[rep %% 2 == 1] > t_e), na.rm = TRUE)), by = .(h, s)] }
SM <- Z[, .(n = .N, ols_median = median(ols_suncor), ols_p05 = quantile(ols_suncor, .05), ols_p95 = quantile(ols_suncor, .95), ols_share_positive = mean(ols_suncor > 0), ols_interval_excludes_zero = mean(ols_lo > 0),
  ols_interval_covers_truth = mean(ols_lo <= s & ols_hi >= s), nnls_median = median(nnls_suncor), nnls_share_positive = mean(nnls_suncor > 0)), by = .(geom, sources, h, s)]
TH <- rbindlist(lapply(split(Z, by = c("geom", "sources")), function(D) merge(thr(D, "ols_suncor")[, .(h, s, ols_threshold_rate = rate)], thr(D, "nnls_suncor")[, .(h, s, nnls_threshold_rate = rate)], by = c("h", "s"))[, `:=`(geom = D$geom[1], sources = D$sources[1])]))
SM <- merge(SM, TH, by = c("geom", "sources", "h", "s")); fwrite(SM, file.path(OUT7, "sim_summary.csv")); options(width = 250); print(SM)
r0 <- RE[geom == "point" & sources == "three"]; z0 <- SM[geom == "point" & sources == "three" & h == 21 & s == 0]; z7 <- SM[geom == "point" & sources == "three" & h == 21 & s == 7.7]
do.call(record, c(list("unconstrained_joint"), list(real_ols_suncor = r0$ols_suncor, real_ols_lo = r0$ols_lo, real_ols_hi = r0$ols_hi, real_nnls_suncor = r0$nnls_suncor, nrep = uniqueN(Z$rep),
  zero_ols_median = z0$ols_median, zero_ols_excl0 = z0$ols_interval_excludes_zero, zero_ols_positive = z0$ols_share_positive, zero_ols_fp_threshold = z0$ols_threshold_rate, power7p7_ols_threshold = z7$ols_threshold_rate)))
cat(sprintf("%d replicates; runtime %.1f min\n", uniqueN(Z$rep), as.numeric(Sys.time() - T7, units = "mins")))
