# Step 147: simulations for the competing-scenario test, the extended Suncor detection curves, the factor-by-factor decomposition of the detection limit
# and the dominant-facility grid (owner's review of the submission draft, 21 Dec 2026). Tables and decisions: scripts/148. Reuses the set-up of step 141
# (same truth model, same transport-mismatch draws: replicate r here has the wind error, plume spread and stability draws of replicate r in step 141).
# FIXED BEFORE ANY RESULT WAS SEEN (also printed to the run log)
#   Truths (t/yr; asphalt 9.3 in all, Phillips 66 zero; Suncor a point at 20 m unless "fence"):
#     grid  Hite 0, 5, 10, 15, 21, 30 x Suncor 0, 2, 5, 7.7, 10, 15, 20, 25, 30, 35, 40, 50, 60, plus Hite 0 / Suncor 21 (scenario E), modelled background
#     real  Hite 21 x the Suncor rates, real shifted background (as step 141)
#     factors, Hite 21 x the Suncor rates, one factor switched off at a time: transport (truth made with the estimator's own footprints: no wind error,
#       no plume-spread error, no neutral nights), noise (no instrument noise or offsets), background (the estimator is given the true enhancement instead of
#       the rolling-10th-percentile difference), ideal (all three off). Interference from Hite = the Hite 0 row of the grid.
#     geometry: a hypothetical monitor HYP 600 m from the Suncor point, on the bearing (every 15 deg) with the most transport hours the ratio estimator can use
#       for Suncor with the real 2025 wind; it copies CM2's availability, gain, noise and offset. Computed in every truth above.
#     fence: scenarios B, C, D and E with Suncor as the fence area (3 m).
#   Statistics per truth: network median ratio for Suncor (primary, as step 141) and for Hite; CM2 alone; joint non-negative fit (Hite, Suncor, P66,
#     asphalt, diffuse), Suncor and Hite; HYP alone; network median with HYP.
#   Diagnostics of the observations (same function on the real data and every simulated truth with modelled background), transport hours only, each site:
#     mean enhancement; mean enhancement with the wind from Hite (+-22.5 deg of the bearing to the main Hite point) and from Suncor; log ratio of the site
#     mean to the median site mean; mean correlation of its hourly enhancement with the other sites.
# Env: SC_NREP (500), SC_FIRST (1), SD_CORES (8). Output: results/scenario_test/sim_<first>.csv.gz, hyp_site.csv, observed_features.csv.
Sys.setenv(SD_SETUP_ONLY = "1"); .f147 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f147), "141_suncor_detection_limit.R"))
OUT2 <- file.path(RESULTS, "scenario_test"); dir.create(OUT2, showWarnings = FALSE, recursive = TRUE); NREP2 <- as.integer(envpath("SC_NREP", "500")); FIRST2 <- as.integer(envpath("SC_FIRST", "1")); T1 <- Sys.time()
SUN <- c(0, 2, 5, 7.7, 10, 15, 20, 25, 30, 35, 40, 50, 60); HITE <- c(0, 5, 10, 15, 21, 30); G4 <- c("Hite", "Asphalt", "SunP", "SunF")
# ---- hypothetical monitor ----
kx <- 111320*cos(SOURCES$Suncor[1]*pi/180); RING <- rbindlist(lapply(seq(0, 345, 15), function(b) data.table(brg = b, lat = SOURCES$Suncor[1] + 600*cos(b*pi/180)/111320, lon = SOURCES$Suncor[2] + 600*sin(b*pi/180)/kx)))
RING[, usable := sapply(seq_len(.N), function(k) { r <- c(lat[k], lon[k]); q <- target_split(list(Hite = fpm(r, A$U, A$V, A$hr, PTS$Hite), Suncor = fpm(r, A$U, A$V, A$hr, PTS$SunP), Asphalt = fpm(r, A$U, A$V, A$hr, PTS$Asphalt)), "Suncor")
  sum(TRANS & A$avail[, "CM2"] & q$oth < 0.3*q$pt & q$pt > 0.05, na.rm = TRUE) })]
HYP <- unlist(RING[which.max(usable), .(lat, lon)]); fwrite(RING, file.path(OUT2, "hyp_site.csv")); cat(sprintf("HYP: bearing %d deg from the Suncor point, %d usable 5-min steps\n", RING[which.max(usable)]$brg, max(RING$usable)))
FEh <- sapply(G4, function(g) fpm(HYP, A$U, A$V, A$hr, PTS[[g]]))
HM <- local({ q <- target_split(list(Hite = FEh[, "Hite"], Suncor = FEh[, "SunP"], Asphalt = FEh[, "Asphalt"]), "Suncor"); m <- TRANS & A$avail[, "CM2"] & q$oth < 0.3*q$pt & q$pt > 0.05
  if (!is.null(A$site_mask$CM2)) m <- m & A$site_mask$CM2; i <- which(m); list(i = i, p = q$pt[i], g = GA[i, "CM2"]) })
hyp_q <- function(h) { x <- h[HM$i]/HM$g; k <- is.finite(x); if (sum(k) < 20) NA_real_ else sum(x[k])/sum(HM$p[k])*TPY_PER_GS }
# ---- statistics and diagnostics ----
est2 <- function(E, h) { rs <- fast_ratio(E, PRr$point$Suncor); rh <- fast_ratio(E, PRr$point$Hite); j <- fast_nnls(E, PRj$point); hy <- hyp_q(h)
  data.table(sun = median(rs$q), hite = median(rh$q), cm2 = if ("CM2" %in% names(rs$q)) rs$q[["CM2"]] else NA_real_, j_sun = j[["Suncor"]], j_hite = j[["Hite"]], hyp = hy, net_hyp = median(c(rs$q, hy), na.rm = TRUE)) }
BRG <- sapply(c(Hite = "HiteMain", Suncor = "Suncor"), function(n) sapply(S, function(s) bearing(SITES[[s]], SOURCES[[n]])[["bearing"]]))
feat <- function(E) { Em <- E[TRANS, , drop = FALSE]; wf <- WFA[TRANS]; mn <- colMeans(Em, na.rm = TRUE)
  sec <- function(src) sapply(S, function(s) { d <- abs(((wf - BRG[s, src] + 180) %% 360) - 180); mean(Em[which(d <= 22.5), s], na.rm = TRUE) })
  C <- suppressWarnings(cor(Em, use = "pairwise.complete.obs")); diag(C) <- NA
  as.data.table(as.list(c(setNames(mn, paste0("mean_", S)), setNames(sec("Hite"), paste0("hsec_", S)), setNames(sec("Suncor"), paste0("ssec_", S)),
    setNames(log(pmax(mn, 0.01)/median(pmax(mn, 0.01))), paste0("lrat_", S)), setNames(colMeans(C, na.rm = TRUE), paste0("cor_", S))))) }
obs <- feat(enhancement(A$real)); fwrite(obs, file.path(OUT2, "observed_features.csv"))
TR <- rbind(CJ(h = HITE, s = SUN)[, `:=`(variant = "grid", geom = "point")], data.table(h = 0, s = 21, variant = "grid", geom = "point"),
  CJ(h = 21, s = SUN, variant = c("real", "no_transport", "no_noise", "true_background", "ideal"))[, geom := "point"],
  data.table(h = c(21, 15, 5, 0), s = c(7.7, 15, 20, 21), variant = "grid", geom = "fence"))
cat(sprintf("%d truths per replicate\n", nrow(TR)))
run2 <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5; dsh <- sample(30:335, 1)
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS[G4], sy = sy, sz = sz, neutral = ne); FTh <- sapply(G4, function(g) fpm(HYP, W$U, W$V, A$hr, TPTS[[g]], sy = sy, sz = sz, neutral = ne))
  B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE); RS <- REALX[((seq_len(NT) - 1L + dsh*288L) %% NT) + 1L, ]; av2 <- A$avail[, "CM2"]; g2 <- GA[, "CM2"]
  roll <- function(X) { for (j in seq_len(ncol(X))) X[, j] <- roll_mean(X[, j], 12, 9); X }
  syn2 <- function(h, s, geom, variant) { tr <- !(variant %in% c("no_transport", "ideal")); nz <- !(variant %in% c("no_noise", "ideal")); tb <- variant %in% c("true_background", "ideal")
    q <- c(Hite = h, Asphalt = 9.3, SunP = if (geom == "point") s else 0, SunF = if (geom == "fence") s else 0); C <- 0; Ch <- 0
    for (g in names(q)) if (q[[g]] != 0) { m <- q[[g]]*(if (g == "Hite") rnd$ln else 1)/TPY_PER_GS; C <- C + m*(if (tr) FT[[g]] else FE[[g]]); Ch <- Ch + m*(if (tr) FTh[, g] else FEh[, g]) }
    X <- cbind(GA*C, g2*Ch); NZ <- if (nz) cbind(rnd$noiseA + OFF, rnd$noiseA[, "CM2"] + rnd$off[["CM2"]]) else 0
    if (variant == "real") X <- roll(X) + cbind(RS, RS[, "CM2"]) else if (tb) X <- roll(X + NZ) else X <- roll(pmax(X + cbind(GA, g2)*B0 + NZ, 0))
    X[!cbind(A$avail, av2)] <- NA; colnames(X) <- c(S, "HYP"); if (!tb) X <- enhancement(X); list(E = X[, S], h = X[, "HYP"]) }
  o <- vector("list", nrow(TR)); for (k in seq_len(nrow(TR))) { z <- TR[k]; y <- syn2(z$h, z$s, z$geom, z$variant); o[[k]] <- cbind(z, est2(y$E, y$h), if (z$variant == "grid") feat(y$E)) }
  rbindlist(o, fill = TRUE)[, `:=`(rep = rep, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (nzchar(Sys.getenv("SC_PROF"))) { X <- run2(1); print(X[1:3, 1:12]); cat("seconds per replicate:", X$seconds[1], "\n"); quit() }
R2 <- rbindlist(parallel::mclapply(seq(FIRST2, length.out = NREP2), function(r) tryCatch(run2(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
num <- names(R2)[sapply(R2, is.double)]; R2[, (num) := lapply(.SD, signif, 5), .SDcols = num]; fwrite(R2, file.path(OUT2, sprintf("sim_%d.csv.gz", FIRST2)))
cat(sprintf("%d replicates, median %.0f s each on one core; runtime %.1f min\n", uniqueN(R2$rep), median(R2[, seconds[1], by = rep]$V1), as.numeric(Sys.time() - T1, units = "mins")))
