# Step 167: can better background estimation remove the false refinery attribution? (owner's review, 22 Dec 2026)
# Step 165 traced the false confidence to background left after the 6-h rolling 10th percentile that shares the daily cycle of dispersion.
# This step compares six background treatments on the same simulated years, for both specificity (refinery = 0) and sensitivity (known rates).
# FIXED BEFORE ANY RESULT WAS SEEN (this header is committed before the step is run)
#   Treatments (each applied per site to the reported series X, i.e. after the floor at 0, the trailing 1-h mean and the availability mask):
#     q6     X - centred 6-h rolling 10th percentile (72 steps; the method used throughout; baseline)
#     q24    X - centred 24-h rolling 10th percentile (288 steps)
#     hod    q6, then the site x hour-of-day (MST) mean of that enhancement over the year subtracted
#     hodm   q6, then the site x hour-of-day x calendar-month mean subtracted
#     met    q6, then a meteorology-dependent background subtracted: the site's mean enhancement in "clean" steps, by cell of
#            night (19-07 MST) x wind-speed class (<1.5, 1.5-3, >=3 m/s) x calendar month (cells with < 50 clean steps fall back to
#            night x speed class). A step is clean at a site when the sum of the nominal (measured-wind) footprints of all modelled sources
#            (wastewater plant, refinery point, P66, asphalt plants, diffuse) at that site is <= 1% of that sum's 99th percentile over the
#            site's transport steps, or the step is not a transport step.
#     upwind X - the simultaneous median of X over the other monitors that are clean at that step (at least 2 needed; otherwise dropped).
#   Estimators: (1) step 160's unconstrained joint fit (refinery a point; wastewater plant, refinery, asphalt; site intercepts; 10-deg x speed x
#     night bins with >= 12 steps, weights 1/sqrt(steps)) with its day-block bootstrap (200 resamples, percentile 95% interval) -- primary;
#     (2) the joint non-negative fit and (3) the single-facility estimator (network median of per-site ratios), point estimates only.
#   Simulated years: step 141's draws (replicate r = replicate r there), 500 years, refinery a point; wind, speed and dispersion errors as there;
#     asphalt 9.3 t/yr in every truth. Two backgrounds: the modelled background (diurnal cycle peaking 04 MST + slow regional + AR(1) noise,
#     offsets, gain) and the real background (2025 record shifted by 30-335 days, as step 141).
#   Truths (wastewater plant, refinery, t/yr): (21, 0), (0, 0), (21, 2), (21, 5), (21, 7.7), (21, 10), (21, 15), (21, 20), (21, 30), (5, 20).
#     Bootstrap intervals at (21, 0), (0, 0) and (21, 7.7).
#   Measures, per treatment x background x estimator:
#     (i)   false positives: share of 95% intervals above zero at refinery 0 (Hite 21 and Hite 0), median estimate, share positive;
#     (ii)  recovery: median estimate / truth at refinery 5, 7.7 and 20 (Hite 21);
#     (iii) calibrated detection limit: threshold = 95th percentile of the estimate at (21, 0); smallest refinery rate with 80% of years above
#           it (linear interpolation; Inf if not reached by 30);
#     (iv)  ranking: wrong if fitted refinery >= fitted plant at (21, 5) and wrong if fitted plant >= fitted refinery at (5, 20);
#     (v)   coverage: share of 95% intervals containing the truth, refinery at (21, 0), (0, 0), (21, 7.7) and wastewater plant at (21, 0), (21, 7.7).
#   Real 2025 record: each treatment applied to the real panel (step 160's frame), unconstrained fit with bootstrap, plant and refinery rates.
#   Added after the run (descriptive, not part of the verdict): slope_0_20 = (median estimate at refinery 20 - at 0)/20, the estimator's
#   sensitivity with the bias removed, and the median wastewater-plant estimate at (21, 0).
#   Verdict rule: a treatment "fixes" the problem if, under BOTH backgrounds, the interval false-positive rate at (21, 0) is <= 10% and
#   recovery at 7.7 is >= 0.5 and the calibrated detection limit is at most 1.1 x the baseline (q6) limit under that background.
# Env: BT_NREP (500), SD_CORES, BT_PROF=1 (one replicate, printed), BT_REUSE=1 (summarise the saved rows). Output: results/background_treatments/ (rows.csv.gz, summary.csv,
#   real_2025.csv); keys background_treatments.*
Sys.setenv(SD_SETUP_ONLY = "1"); .f167 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f167), "141_suncor_detection_limit.R"))
OUTB <- file.path(RESULTS, "background_treatments"); dir.create(OUTB, showWarnings = FALSE, recursive = TRUE); NREPB <- as.integer(envpath("BT_NREP", "500")); TB <- Sys.time()
SRC <- c("Hite", "Suncor", "Asphalt"); PN <- PRj$point; G3 <- c("Hite", "Asphalt", "SunP"); TRT <- c("q6", "q24", "hod", "hodm", "met", "upwind")
# ---- step 160's unconstrained fit, returning the plant and refinery rates ----
daytab <- function(E) { out <- list(); for (s in S) { r <- PN[[s]]; x <- E[r$i, s]/r$g; k <- is.finite(x); if (!any(k)) next
  key <- paste(r$b[k], A$day[r$i][k]); M <- rowsum(cbind(c = 1, o = x[k], r$F[k, SRC, drop = FALSE]), key)
  out[[s]] <- list(M = M, b = sub(" .*", "", rownames(M)), d = sub("^[^ ]+ ", "", rownames(M))) }; out }
fit_ols <- function(DT, w_day = NULL) { G <- list(); for (s in names(DT)) { z <- DT[[s]]; M <- z$M; if (!is.null(w_day)) { w <- w_day[z$d]; w[is.na(w)] <- 0; M <- M*w }
    B <- rowsum(M, z$b); B <- B[B[, "c"] >= 12, , drop = FALSE]; if (!nrow(B)) next; G[[s]] <- cbind(site = match(s, S), B) }
  G <- do.call(rbind, G); w <- 1/sqrt(G[, "c"]); sites <- sort(unique(G[, "site"])); I <- sapply(sites, function(j) (G[, "site"] == j)*G[, "c"])
  f <- lm.fit(cbind(I, G[, SRC])*w, G[, "o"]*w); setNames(f$coefficients[ncol(I) + 1:2]*TPY_PER_GS, c("Hite", "Suncor")) }
# fast version of the same bootstrap (same resample draws, identical results; checked below): the bin sums for all resamples at once
ols_boot <- function(E, seed, nb = 200) { DT <- daytab(E); days <- sort(unique(unlist(lapply(DT, `[[`, "d")))); p <- fit_ols(DT); set.seed(seed)
  K <- sapply(seq_len(nb), function(i) { k <- table(sample(days, length(days), TRUE)); w <- numeric(length(days)); w[match(names(k), days)] <- as.numeric(k); w })
  per <- lapply(names(DT), function(s) { z <- DT[[s]]; Wd <- K[match(z$d, days), , drop = FALSE]; bf <- factor(z$b); Ag <- Matrix::sparseMatrix(as.integer(bf), seq_along(bf), x = 1)
    list(site = match(s, S), M = lapply(colnames(z$M), function(cn) as.matrix(Ag %*% (z$M[, cn]*Wd)))) })
  cn <- colnames(DT[[1]]$M); b <- sapply(seq_len(nb), function(r) { G <- do.call(rbind, lapply(per, function(q) { B <- sapply(q$M, function(m) m[, r]); if (is.null(dim(B))) B <- t(B); colnames(B) <- cn; B <- B[B[, "c"] >= 12, , drop = FALSE]; if (!nrow(B)) NULL else cbind(site = q$site, B) }))
    w <- 1/sqrt(G[, "c"]); sites <- sort(unique(G[, "site"])); I <- sapply(sites, function(j) (G[, "site"] == j)*G[, "c"]); f <- lm.fit(cbind(I, G[, SRC])*w, G[, "o"]*w); f$coefficients[ncol(I) + 1:2]*TPY_PER_GS })
  list(p = p, h = quantile(b[1, ], c(.025, .975), na.rm = TRUE, names = FALSE), s = quantile(b[2, ], c(.025, .975), na.rm = TRUE, names = FALSE)) }
ols_boot_slow <- function(E, seed, nb = 200) { DT <- daytab(E); days <- sort(unique(unlist(lapply(DT, `[[`, "d")))); p <- fit_ols(DT); set.seed(seed)
  b <- replicate(nb, { k <- table(sample(days, length(days), TRUE)); fit_ols(DT, setNames(as.numeric(k), names(k))) })
  list(p = p, h = quantile(b["Hite", ], c(.025, .975), na.rm = TRUE, names = FALSE), s = quantile(b["Suncor", ], c(.025, .975), na.rm = TRUE, names = FALSE)) }
# ---- treatments ----
MON <- as.integer(format(A$t, "%m", tz = TZ_MST)); NIGHT <- A$hr < 7 | A$hr >= 19; SPC <- findInterval(spA, c(1.5, 3))
FPS <- sapply(S, function(s) Reduce(`+`, lapply(c("Hite", "SunP", "P66", "Asphalt", "Diffuse"), function(g) { v <- FE[[g]][, s]; v[!is.finite(v)] <- 0; v })))
CLEAN <- sapply(S, function(s) { v <- FPS[, s]; q <- quantile(v[TRANS & v > 0], .99, names = FALSE); !TRANS | v <= 0.01*q })
cat("clean share by site:", round(colMeans(CLEAN), 3), "\n")
grp_sub <- function(e, key) { for (j in seq_len(ncol(e))) { m <- ave(e[, j], key, FUN = function(v) mean(v, na.rm = TRUE)); e[, j] <- e[, j] - m }; e }
met_sub <- function(e) { for (j in seq_len(ncol(e))) { x <- e[, j]; ok <- CLEAN[, j] & is.finite(x)
    k1 <- paste(NIGHT, SPC, MON); k2 <- paste(NIGHT, SPC); n1 <- tapply(ok, k1, sum); m1 <- tapply(x[ok], k1[ok], mean); m2 <- tapply(x[ok], k2[ok], mean)
    b <- ifelse(!is.na(n1[k1]) & n1[k1] >= 50, m1[k1], m2[k2]); b[is.na(b)] <- 0; e[, j] <- x - b }; e }
up_sub <- function(X) { Y <- X; Y[!CLEAN] <- NA; e <- X; for (j in seq_len(ncol(X))) { o <- Y[, -j, drop = FALSE]; n <- rowSums(is.finite(o)); b <- matrixStats::rowMedians(o, na.rm = TRUE); b[n < 2] <- NA; e[, j] <- X[, j] - b }; e }
treat <- function(X) { e6 <- enhancement(X); list(q6 = e6, q24 = enhancement(X, 288), hod = grp_sub(e6, A$hr), hodm = grp_sub(e6, A$hr*100 + MON), met = met_sub(e6), upwind = up_sub(X)) }
# ---- real 2025 ----
RT <- treat(A$real); local({ a <- ols_boot(RT$hod, 7, 40); b <- ols_boot_slow(RT$hod, 7, 40); stopifnot(isTRUE(all.equal(a, b, tolerance = 1e-8))); cat("fast bootstrap equals the slow one\n") })
 RR <- rbindlist(lapply(TRT, function(tr) { o <- ols_boot(RT[[tr]], 167); data.table(treatment = tr, hite = o$p[["Hite"]], hite_lo = o$h[1], hite_hi = o$h[2], refinery = o$p[["Suncor"]], refinery_lo = o$s[1], refinery_hi = o$s[2]) }))
r160 <- fread(file.path(RESULTS, "unconstrained_joint", "real_2025.csv")); print(RR)
stopifnot(abs(RR[treatment == "q6"]$refinery - r160$ols_suncor[1]) < 1e-6)                # baseline equals step 160
fwrite(RR, file.path(OUTB, "real_2025.csv"))
# ---- simulations ----
TRU <- data.table(h = c(21, 0, 21, 21, 21, 21, 21, 21, 21, 5), s = c(0, 0, 2, 5, 7.7, 10, 15, 20, 30, 20)); BOOT <- c("21_0", "0_0", "21_7.7")
runB <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5; dsh <- sample(30:335, 1)
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS[G3], sy = sy, sz = sz, neutral = ne)
  B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE); RS <- REALX[((seq_len(NT) - 1L + dsh*288L) %% NT) + 1L, ]
  o <- list()
  for (k in seq_len(nrow(TRU))) { q <- c(Hite = TRU$h[k], Asphalt = 9.3, SunP = TRU$s[k]); C <- 0; for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*FT[[g]]/TPY_PER_GS
    for (bg in c("model", "real")) { if (bg == "model") { X <- pmax(GA*(C + B0) + rnd$noiseA + OFF, 0); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9) } else { X <- GA*C; for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X <- X + RS }
      X[!A$avail] <- NA; colnames(X) <- S; ET <- treat(X); tag <- paste(TRU$h[k], TRU$s[k], sep = "_")
      for (tr in TRT) { e <- ET[[tr]]; rs <- fast_ratio(e, PRr$point$Suncor)$q; rh <- fast_ratio(e, PRr$point$Hite)$q; f <- fast_nnls(e, PRj$point)
        if (tag %in% BOOT) { b <- ols_boot(e, 167000 + rep); p <- b$p; iv <- c(b$h, b$s) } else { p <- fit_ols(daytab(e)); iv <- rep(NA_real_, 4) }
        o[[length(o) + 1]] <- data.table(h = TRU$h[k], s = TRU$s[k], bg = bg, treatment = tr, ols_hite = p[["Hite"]], ols_sun = p[["Suncor"]], hite_lo = iv[1], hite_hi = iv[2], sun_lo = iv[3], sun_hi = iv[4],
          nnls_hite = f[["Hite"]], nnls_sun = f[["Suncor"]], single_hite = if (length(rh)) median(rh) else NA_real_, single_sun = if (length(rs)) median(rs) else NA_real_) } } }
  rbindlist(o)[, `:=`(rep = rep, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (nzchar(Sys.getenv("BT_PROF"))) { options(width = 250); print(runB(1)); quit() }
Z <- if (envpath("BT_REUSE", "0") == "1") fread(file.path(OUTB, "rows.csv.gz")) else rbindlist(parallel::mclapply(seq_len(NREPB), function(r) tryCatch(runB(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
if (envpath("BT_REUSE", "0") != "1") { fwrite(Z, file.path(OUTB, "rows.csv.gz")); Z <- fread(file.path(OUTB, "rows.csv.gz")) }   # summaries always from the rows as written, so BT_REUSE=1 gives the same summary
# ---- summary ----
dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
SG <- c(2, 5, 7.7, 10, 15, 20, 30)
SM <- rbindlist(lapply(split(Z, by = c("bg", "treatment")), function(D) rbindlist(lapply(c("ols", "nnls", "single"), function(est) { sv <- paste0(est, "_sun"); hv <- paste0(est, "_hite")
  z0 <- D[h == 21 & s == 0]; th <- quantile(z0[[sv]], .95, na.rm = TRUE, names = FALSE); pw <- sapply(SG, function(x) mean(D[h == 21 & s == x][[sv]] > th, na.rm = TRUE))
  rec <- function(x) median(D[h == 21 & s == x][[sv]], na.rm = TRUE)/x; a5 <- D[h == 21 & s == 5]; d20 <- D[h == 5 & s == 20]
  r <- data.table(bg = D$bg[1], treatment = D$treatment[1], estimator = est, years = uniqueN(D$rep),
    median_est_h21s0 = median(z0[[sv]], na.rm = TRUE), share_pos_h21s0 = mean(z0[[sv]] > 0, na.rm = TRUE), median_est_h0s0 = median(D[h == 0 & s == 0][[sv]], na.rm = TRUE),
    recovery_5 = rec(5), recovery_7.7 = rec(7.7), recovery_20 = rec(20), slope_0_20 = (median(D[h == 21 & s == 20][[sv]], na.rm = TRUE) - median(z0[[sv]], na.rm = TRUE))/20, median_hite_h21s0 = median(z0[[hv]], na.rm = TRUE), threshold = th, detection_limit = dl_of(pw, SG), power_7.7 = pw[SG == 7.7],
    wrong_rank_h21s5 = mean(a5[[sv]] >= a5[[hv]], na.rm = TRUE), wrong_rank_h5s20 = mean(d20[[hv]] >= d20[[sv]], na.rm = TRUE))
  if (est == "ols") { b <- function(hh, ss) D[h == hh & s == ss]; z00 <- b(0, 0); z77 <- b(21, 7.7)
    r[, `:=`(fp_interval_h21s0 = mean(z0$sun_lo > 0, na.rm = TRUE), fp_interval_h0s0 = mean(z00$sun_lo > 0, na.rm = TRUE), excl0_below_h21s0 = mean(z0$sun_hi < 0, na.rm = TRUE),
      cover_sun_h21s0 = mean(z0$sun_lo <= 0 & z0$sun_hi >= 0, na.rm = TRUE), cover_sun_h0s0 = mean(z00$sun_lo <= 0 & z00$sun_hi >= 0, na.rm = TRUE), cover_sun_h21s7.7 = mean(z77$sun_lo <= 7.7 & z77$sun_hi >= 7.7, na.rm = TRUE),
      cover_hite_h21s0 = mean(z0$hite_lo <= 21 & z0$hite_hi >= 21, na.rm = TRUE), cover_hite_h21s7.7 = mean(z77$hite_lo <= 21 & z77$hite_hi >= 21, na.rm = TRUE), median_width_h21s0 = median(z0$sun_hi - z0$sun_lo, na.rm = TRUE))] }
  r }), fill = TRUE)), fill = TRUE)
SM[, treatment := factor(treatment, TRT)]; setorder(SM, estimator, bg, treatment)
base <- SM[estimator == "ols" & treatment == "q6", .(bg, dl0 = detection_limit)]; V <- merge(SM[estimator == "ols"], base, by = "bg")[, ok := fp_interval_h21s0 <= 0.10 & recovery_7.7 >= 0.5 & detection_limit <= 1.1*dl0]
VD <- V[, .(fixes = all(ok)), by = treatment]; SM <- merge(SM, VD, by = "treatment", all.x = TRUE); setorder(SM, estimator, bg, treatment)
fwrite(SM, file.path(OUTB, "summary.csv")); options(width = 300); print(SM[estimator == "ols"]); print(VD)
L <- list(nrep = uniqueN(Z$rep)); for (i in which(SM$estimator == "ols")) { p <- paste0(SM$bg[i], "_", SM$treatment[i], "_")
  for (v in c("fp_interval_h21s0", "fp_interval_h0s0", "median_est_h21s0", "recovery_7.7", "detection_limit", "wrong_rank_h21s5", "wrong_rank_h5s20", "cover_sun_h21s7.7", "cover_hite_h21s7.7")) L[[paste0(p, v)]] <- SM[[v]][i] }
for (i in seq_len(nrow(RR))) { L[[paste0("real_", RR$treatment[i], "_hite")]] <- RR$hite[i]; L[[paste0("real_", RR$treatment[i], "_refinery")]] <- RR$refinery[i]; L[[paste0("real_", RR$treatment[i], "_refinery_lo")]] <- RR$refinery_lo[i]; L[[paste0("real_", RR$treatment[i], "_refinery_hi")]] <- RR$refinery_hi[i] }
for (i in seq_len(nrow(VD))) L[[paste0("fixes_", VD$treatment[i])]] <- VD$fixes[i]
for (b in c("model", "real")) { m <- SM[estimator == "ols" & bg == b]                  # share of the zero-refinery bias (median estimate at plant 21, refinery 0) removed by the hour-of-day treatment
  L[[paste0(b, "_hod_bias_removed_share")]] <- (m[treatment == "q6"]$median_est_h21s0 - m[treatment == "hod"]$median_est_h21s0)/m[treatment == "q6"]$median_est_h21s0 }
do.call(record, c(list("background_treatments"), L)); cat(sprintf("%d replicates; runtime %.1f min\n", uniqueN(Z$rep), as.numeric(Sys.time() - TB, units = "mins")))
