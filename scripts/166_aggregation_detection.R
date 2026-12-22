# Step 166: refinery detection limit and facility ranking when the simulated observations are averaged over 10, 20 or 60 min (owner's review,
# 22 Dec 2026, T101 held values; companion of step 163, which does the same for the real data).
# FIXED BEFORE ANY RESULT WAS SEEN: step 141's truth model and replicate draws (modelled background, refinery a point, Hite 21 with Suncor 0, 2, 5,
# 7.7, 10, 15, 20, 30 t/yr; scenario D = Hite 5, Suncor 20; asphalt 9.3), the simulated CCND-style series replaced by clock-aligned block means of
# 10, 20 and 60 min (R/config.R h2s_sensitivity, as for the real data in step 163) before the enhancement step. Statistics: the network median
# of the per-site Suncor ratio estimates (single-facility, refinery a point) and the joint fit's Suncor rate (refinery a point); threshold =
# 95th percentile at Suncor 0, detection limit = smallest rate with 80% power (linear interpolation, Inf if not reached by 30). Ranking in
# scenario D: wrong if fitted Hite >= fitted Suncor, for the single-facility estimates and for the joint fit. The simulation does not model the
# T101's alternating H2S/SO2 cycle itself; it tests whether coarser time resolution changes the detection and ranking results.
# Env: AD_NREP (500), SD_CORES. Output: results/t101_aggregation/sim_detection_by_resolution.csv, sim_rows.csv.gz; keys t101_aggregation_sim.*
Sys.setenv(SD_SETUP_ONLY = "1"); .f166 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f166), "141_suncor_detection_limit.R"))
OUT9 <- file.path(RESULTS, "t101_aggregation"); dir.create(OUT9, showWarnings = FALSE, recursive = TRUE); NREP9 <- as.integer(envpath("AD_NREP", "500")); T9 <- Sys.time()
SUN9 <- c(0, 2, 5, 7.7, 10, 15, 20, 30); AGG <- c(5L, 10L, 20L, 60L); G3 <- c("Hite", "Asphalt", "SunP")
run9 <- function(rep) { rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS[G3], sy = sy, sz = sz, neutral = ne)
  B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE)
  X5 <- function(h, s) { q <- c(Hite = h, Asphalt = 9.3, SunP = s); C <- 0; for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*FT[[g]]/TPY_PER_GS
    X <- pmax(GA*(C + B0) + rnd$noiseA + OFF, 0); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X[!A$avail] <- NA; colnames(X) <- S; X }
  JOB <- rbind(data.table(h = 21, s = SUN9), data.table(h = 5, s = 20))
  rbindlist(lapply(seq_len(nrow(JOB)), function(k) { X <- X5(JOB$h[k], JOB$s[k]); rbindlist(lapply(AGG, function(a) { e <- enhancement(h2s_sensitivity(X, A$t, agg = a, excl = FALSE))
    rs <- fast_ratio(e, PRr$point$Suncor)$q; rh <- fast_ratio(e, PRr$point$Hite)$q; f <- fast_nnls(e, PRj$point)
    data.table(h = JOB$h[k], s = JOB$s[k], agg = a, single_sun = if (length(rs)) median(rs) else NA_real_, single_hite = if (length(rh)) median(rh) else NA_real_, j_sun = f[["Suncor"]], j_hite = f[["Hite"]]) })) }))[, rep := rep] }
Z <- rbindlist(parallel::mclapply(seq_len(NREP9), function(r) tryCatch(run9(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
fwrite(Z, file.path(OUT9, "sim_rows.csv.gz"))
dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
SM <- rbindlist(lapply(AGG, function(a) { D <- Z[agg == a]; rbindlist(lapply(c("single_sun", "j_sun"), function(v) { th <- quantile(D[h == 21 & s == 0][[v]], .95, na.rm = TRUE, names = FALSE)
  pw <- sapply(SUN9[-1], function(x) mean(D[h == 21 & s == x][[v]] > th, na.rm = TRUE)); dd <- D[h == 5 & s == 20]
  wr <- if (v == "j_sun") mean(dd$j_hite >= dd$j_sun, na.rm = TRUE) else mean(dd$single_hite >= dd$single_sun, na.rm = TRUE)
  data.table(resolution_min = a, statistic = if (v == "j_sun") "joint fit" else "single-facility", years = uniqueN(D$rep), threshold = th, power_7.7 = pw[SUN9[-1] == 7.7], power_20 = pw[SUN9[-1] == 20],
    detection_limit = dl_of(pw, SUN9[-1]), wrong_rank_D = wr, wrong_rank_D_years = round(wr*nrow(dd))) })) }))
fwrite(SM, file.path(OUT9, "sim_detection_by_resolution.csv")); options(width = 220); print(SM)
L <- list(nrep = uniqueN(Z$rep)); for (i in seq_len(nrow(SM))) { k <- sprintf("%s_%dmin", if (SM$statistic[i] == "joint fit") "joint" else "single", SM$resolution_min[i]); L[[paste0("dl_", k)]] <- SM$detection_limit[i]; L[[paste0("wrongD_", k)]] <- SM$wrong_rank_D[i] }
do.call(record, c(list("t101_aggregation_sim"), L)); cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T9, units = "mins")))
