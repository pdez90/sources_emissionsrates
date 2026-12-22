# Step 165: why does the joint fit that can return negative rates (step 160) exclude zero for the refinery in nearly every simulated year when the
# refinery emits nothing? (owner's review, 22 Dec 2026: start from ideal conditions, then add one complication at a time.)
# FIXED BEFORE ANY RESULT WAS SEEN
#   Estimator: step 160's "ols" joint fit (refinery a point, sources Hite, Suncor, asphalt; site intercepts; bins of 10-deg direction x speed class
#     x night with >= 12 steps, weights 1/sqrt(steps)) and its day-block bootstrap (200 resamples). Both intervals reported: the percentile
#     interval used in step 160 (2.5-97.5% of the resamples) and the basic (null-centred, pivotal) interval 2*est - (97.5%, 2.5%).
#   Rungs (500 simulated years each, step 141's replicate draws; the refinery emits nothing in every rung):
#     R0 constant background 2 ppb + independent Gaussian noise (each site's OSSE_SIG), no instrument gain error, no reporting, no
#        enhancement step: the raw concentration is fitted (the site intercepts take the background);
#     R1 R0 + the enhancement step (value minus the centred 6-h rolling 10th percentile);
#     R2 R1 with the noise autocorrelated (step 141's AR(1) per site) and the per-site offsets;
#     R3 R2 + reporting as in the CCND series (values floored at 0, trailing 1-h mean, the real availability mask);
#     R4 R3 with the modelled background (diurnal cycle peaking at 04 MST + slow regional variation) instead of the constant: no source at all;
#     R5 R4 + the asphalt plants at 9.3 t/yr (true wind) -- step 160's "neither facility" case had them, with transport error;
#     R6 R5 with transport and dispersion error (= step 160, Hite 0, Suncor 0);
#     R7 R6 + Hite 21 t/yr (= step 160's primary zero-refinery case);
#     R8 real background (the 2025 record shifted by 30-335 days, as step 141) + Hite 21 and asphalt 9.3 with transport error.
#   Reported per rung: median estimate, share positive / negative, share of intervals excluding zero split by sign, median interval width, and
#   the correlation across bins (site means removed) between the refinery footprint and the observed value (a positive correlation with no
#   refinery source is what a positive estimate needs).
# Env: ZL_NREP (500), SD_CORES, ZL_REUSE=1 (summarise the saved rows without simulating). Output: results/zero_emission_ladder/{ladder_rows.csv.gz, ladder_summary.csv, table_S3.csv (manuscript form)}; keys zero_emission_ladder.*
Sys.setenv(SD_SETUP_ONLY = "1"); .f165 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f165), "141_suncor_detection_limit.R"))
OUT8 <- file.path(RESULTS, "zero_emission_ladder"); dir.create(OUT8, showWarnings = FALSE, recursive = TRUE); NREP8 <- as.integer(envpath("ZL_NREP", "500")); T8 <- Sys.time()
SRC <- c("Hite", "Suncor", "Asphalt"); PN <- PRj$point
# step 160's estimator (same code)
daytab <- function(E) { out <- list(); for (s in S) { r <- PN[[s]]; x <- E[r$i, s]/r$g; k <- is.finite(x); if (!any(k)) next
  key <- paste(r$b[k], A$day[r$i][k]); M <- rowsum(cbind(c = 1, o = x[k], r$F[k, SRC, drop = FALSE]), key)
  out[[s]] <- list(M = M, b = sub(" .*", "", rownames(M)), d = sub("^[^ ]+ ", "", rownames(M))) }; out }
fit_ols <- function(DT, w_day = NULL, corr = FALSE) { G <- list(); for (s in names(DT)) { z <- DT[[s]]; M <- z$M; if (!is.null(w_day)) { w <- w_day[z$d]; w[is.na(w)] <- 0; M <- M*w }
    B <- rowsum(M, z$b); B <- B[B[, "c"] >= 12, , drop = FALSE]; if (!nrow(B)) next; G[[s]] <- cbind(site = match(s, S), B) }
  G <- do.call(rbind, G); w <- 1/sqrt(G[, "c"]); sites <- sort(unique(G[, "site"])); I <- sapply(sites, function(j) (G[, "site"] == j)*G[, "c"])
  f <- lm.fit(cbind(I, G[, SRC])*w, G[, "o"]*w); b <- f$coefficients[ncol(I) + 2]*TPY_PER_GS
  if (!corr) return(b); dm <- function(v) v - ave(v, G[, "site"]); c(b, cor(dm(G[, "Suncor"]/G[, "c"]), dm(G[, "o"]/G[, "c"]))) }
one <- function(E, seed) { DT <- daytab(E); days <- sort(unique(unlist(lapply(DT, `[[`, "d")))); p <- fit_ols(DT, corr = TRUE); set.seed(seed)
  b <- replicate(200, { k <- table(sample(days, length(days), TRUE)); fit_ols(DT, setNames(as.numeric(k), names(k))) })
  q <- quantile(b, c(.025, .975), na.rm = TRUE, names = FALSE); data.table(est = p[1], fp_obs_cor = p[2], pct_lo = q[1], pct_hi = q[2], basic_lo = 2*p[1] - q[2], basic_hi = 2*p[1] - q[1]) }
G3 <- c("Hite", "Asphalt", "SunP")
run8 <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5; dsh <- sample(30:335, 1)
  set.seed(165000 + rep); WN <- sapply(S, function(s) rnorm(NT, 0, OSSE_SIG[[s]]))
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS[G3], sy = sy, sz = sz, neutral = ne)
  B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE); RS <- REALX[((seq_len(NT) - 1L + dsh*288L) %% NT) + 1L, ]
  rep_ <- function(X) { X <- pmax(X, 0); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X[!A$avail] <- NA; colnames(X) <- S; X }
  plume <- function(q, F) { C <- 0; for (g in names(q)) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*F[[g]]/TPY_PER_GS; C }
  X0 <- GA*(2 + WN); X0[!A$avail] <- NA; colnames(X0) <- S
  R <- list(R0 = X0, R1 = enhancement(X0), R2 = enhancement({ X <- GA*2 + rnd$noiseA + OFF; X[!A$avail] <- NA; colnames(X) <- S; X }),
    R3 = enhancement(rep_(GA*2 + rnd$noiseA + OFF)), R4 = enhancement(rep_(GA*B0 + rnd$noiseA + OFF)),
    R5 = enhancement(rep_(GA*(plume(list(Asphalt = 9.3), list(Asphalt = FE$Asphalt)) + B0) + rnd$noiseA + OFF)),
    R6 = enhancement(rep_(GA*(plume(list(Asphalt = 9.3), FT) + B0) + rnd$noiseA + OFF)),
    R7 = enhancement(rep_(GA*(plume(list(Hite = 21, Asphalt = 9.3), FT) + B0) + rnd$noiseA + OFF)),
    R8 = { X <- GA*plume(list(Hite = 21, Asphalt = 9.3), FT); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X <- X + RS; X[!A$avail] <- NA; colnames(X) <- S; enhancement(X) })
  rbindlist(lapply(names(R), function(n) cbind(rung = n, one(R[[n]], rep))))[, `:=`(rep = rep, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (nzchar(Sys.getenv("ZL_PROF"))) { print(run8(1)); quit() }
Z <- if (envpath("ZL_REUSE", "0") == "1") fread(file.path(OUT8, "ladder_rows.csv.gz")) else rbindlist(parallel::mclapply(seq_len(NREP8), function(r) tryCatch(run8(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
if (envpath("ZL_REUSE", "0") != "1") fwrite(Z, file.path(OUT8, "ladder_rows.csv.gz"))
LAB <- c(R0 = "constant background, independent noise, raw concentration", R1 = "+ enhancement step (6-h rolling 10th percentile)", R2 = "+ autocorrelated noise and site offsets",
  R3 = "+ reporting (floor at 0, trailing 1-h mean, availability)", R4 = "+ modelled background (diurnal, slow regional)", R5 = "+ asphalt plants 9.3 t/yr (true wind)",
  R6 = "+ transport and dispersion error (= step 160, neither facility)", R7 = "+ Hite 21 t/yr (= step 160 primary zero-refinery case)", R8 = "real background, Hite 21, asphalt, transport error")
SM <- Z[, .(n = .N, median_est = median(est), share_positive = mean(est > 0), share_negative = mean(est < 0),
  pct_excl0 = mean(pct_lo > 0 | pct_hi < 0), pct_excl0_above = mean(pct_lo > 0), pct_excl0_below = mean(pct_hi < 0), median_pct_width = median(pct_hi - pct_lo),
  basic_excl0 = mean(basic_lo > 0 | basic_hi < 0), basic_excl0_above = mean(basic_lo > 0), basic_excl0_below = mean(basic_hi < 0),
  median_fp_obs_cor = median(fp_obs_cor), share_fp_obs_cor_positive = mean(fp_obs_cor > 0)), by = rung][, what := LAB[rung]]
setcolorder(SM, c("rung", "what")); fwrite(SM, file.path(OUT8, "ladder_summary.csv"))
pc <- function(x) sprintf("%.1f", 100*x); f3 <- function(x) sub("^-(0\\.0+)$", "\\1", sprintf("%.3f", x))
LAB3 <- c(R0 = "Constant background, independent Gaussian noise, raw concentration fitted", R1 = "+ background removal (6-h rolling 10th percentile)", R2 = "+ autocorrelated noise and site offsets",
  R3 = "+ reporting (floor at zero, trailing 1-h mean, data gaps)", R4 = "+ background with a daily cycle peaking at 04:00 and slow regional variation", R5 = "+ asphalt plants (9.3 t/yr)",
  R6 = "+ wind and dispersion errors", R7 = "+ wastewater plant (21 t/yr)", R8 = "Real monitor background (2025 record, shifted), wastewater plant, asphalt plants, wind and dispersion errors")
S3 <- SM[, .(Step = rung, `Simulation conditions` = LAB3[rung], `Simulated years` = n, `Median refinery estimate (t/yr)` = f3(median_est),
  `Estimates positive (%)` = pc(share_positive), `95% intervals excluding zero (%)` = pc(pct_excl0), `of which above zero (%)` = pc(pct_excl0_above), `of which below zero (%)` = pc(pct_excl0_below),
  `Null-centred intervals excluding zero (%)` = pc(basic_excl0), `Median interval width (t/yr)` = f3(median_pct_width), `Footprint-observation correlation (median)` = f3(median_fp_obs_cor))]
fwrite(S3, file.path(OUT8, "table_S3.csv")); options(width = 250); print(SM)
L <- list(nrep = uniqueN(Z$rep)); for (i in seq_len(nrow(SM))) for (v in c("median_est", "share_positive", "pct_excl0", "pct_excl0_above", "basic_excl0", "median_pct_width", "median_fp_obs_cor")) L[[paste0(SM$rung[i], "_", v)]] <- SM[[v]][i]
do.call(record, c(list("zero_emission_ladder"), L)); cat(sprintf("%d replicates; runtime %.1f min\n", uniqueN(Z$rep), as.numeric(Sys.time() - T8, units = "mins")))
