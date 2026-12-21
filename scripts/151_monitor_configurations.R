# Step 151: does a different monitoring set-up make the refinery detectable and the facility ranking reliable? (owner's second review, 21 Dec 2026)
# Same truth model and transport-mismatch draws as steps 141, 147 and 150 (replicate r = replicate r there).
# FIXED BEFORE ANY RESULT WAS SEEN
#   Added monitors (hypothetical, instrument as CM2 for the south site and as CM8 for the middle site: gain, availability, noise and offset copied):
#     SOUTH  600 m from the Suncor point on the bearing chosen in step 147 (most usable transport steps for Suncor)
#     MID    on the straight line from the main Hite point to the Suncor point, the point nearest the midpoint outside the Suncor fence,
#            the Hite process areas and the NuStar tank polygon (steps of 1% of the line)
#   Configurations: existing network; + SOUTH; + MID; + SOUTH + MID; each with the winds as now (direction error AR(1) SD 15 deg + bias SD 5 deg,
#     speed and plume-spread errors) and with accurate local winds (no direction error or bias; speed and spread errors kept).
#   Truths: Hite 21 with Suncor 0, 2, 5, 7.7, 10, 15, 20, 25, 30, 35, 40, 50, 60 (point, 20 m); scenario D (Hite 5, Suncor 20). Asphalt 9.3.
#   Detection: (a) network median of the per-site Suncor ratio estimates over the configuration's monitors, (b) the joint fit's Suncor rate; threshold = 95th percentile at Suncor 0;
#     detection limit = smallest rate with 80% power (linear interpolation; ">60" if never). Ranking in scenario D: joint non-negative fit over the
#     configuration's monitors; wrong if the fitted Hite rate >= the fitted Suncor rate.
# Env: MC_NREP (500), SD_CORES (8). Output: results/monitor_configs/ (sites.csv, rows.csv.gz, summary.csv).
Sys.setenv(SD_SETUP_ONLY = "1"); .f151 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f151), "141_suncor_detection_limit.R"))
OUT4 <- file.path(RESULTS, "monitor_configs"); dir.create(OUT4, showWarnings = FALSE, recursive = TRUE); NREP4 <- as.integer(envpath("MC_NREP", "500")); T4 <- Sys.time()
SUNR <- c(0, 2, 5, 7.7, 10, 15, 20, 25, 30, 35, 40, 50, 60); G5 <- c("Hite", "SunP", "Asphalt", "P66", "Diffuse"); G3 <- c("Hite", "Asphalt", "SunP")
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n; for (i in seq_len(n)) { xi <- P[i, 1]; yi <- P[i, 2]; xj <- P[j, 1]; yj <- P[j, 2]
  ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
POLY <- c(list(suncor = as.matrix(P66_REF("suncor_fence_polygon.csv")[, .(lon, lat)]), nustar = as.matrix(P66_REF("nustar_tank_polygon.csv")[, .(lon, lat)])),
  lapply(split(fread(file.path(REPO, "data", "reference", "hite_process_areas_osm.csv"))[order(osm_way_id, vertex)], by = "osm_way_id"), function(d) as.matrix(d[, .(lon, lat)])))
inside_any <- function(lat, lon) Reduce(`|`, lapply(POLY, function(P) inpoly(lon, lat, P)))
HYPS <- fread(file.path(RESULTS, "scenario_test", "hyp_site.csv"))[which.max(usable)]
fr_ <- seq(0, 1, by = 0.01); Lm <- data.table(f = fr_, lat = SOURCES$HiteMain[1] + fr_*(SOURCES$Suncor[1] - SOURCES$HiteMain[1]), lon = SOURCES$HiteMain[2] + fr_*(SOURCES$Suncor[2] - SOURCES$HiteMain[2]))
Lm[, inside := inside_any(lat, lon)]; MID <- Lm[inside == FALSE][which.min(abs(f - 0.5))]
EXT <- list(SOUTH = c(HYPS$lat, HYPS$lon), MID = c(MID$lat, MID$lon)); COPY <- c(SOUTH = "CM2", MID = "CM8")
fwrite(data.table(site = names(EXT), lat = sapply(EXT, `[`, 1), lon = sapply(EXT, `[`, 2), copies = COPY, line_fraction = c(NA, MID$f)), file.path(OUT4, "sites.csv")); print(EXT)
S2 <- c(S, names(EXT)); GA2 <- cbind(GA, GA[, COPY]); colnames(GA2) <- S2; AV2 <- cbind(A$avail, A$avail[, COPY]); colnames(AV2) <- S2; MASK2 <- c(A$site_mask, setNames(A$site_mask[COPY], names(EXT)))
FEx <- lapply(EXT, function(r) setNames(lapply(G5, function(g) fpm(r, A$U, A$V, A$hr, PTS[[g]])), G5))
FPall <- c(lapply(setNames(S, S), function(s) list(Hite = FE$Hite[, s], Suncor = FE$SunP[, s], P66 = FE$P66[, s], Asphalt = FE$Asphalt[, s], Diffuse = FE$Diffuse[, s])),
  lapply(FEx, function(f) list(Hite = f$Hite, Suncor = f$SunP, P66 = f$P66, Asphalt = f$Asphalt, Diffuse = f$Diffuse)))
PRR <- setNames(lapply(S2, function(s) { q <- target_split(FPall[[s]][c("Hite", "Suncor", "Asphalt")], "Suncor"); m <- TRANS & q$oth < 0.3*q$pt & q$pt > 0.05; if (!is.null(MASK2[[s]])) m <- m & MASK2[[s]]; i <- which(m); list(i = i, p = q$pt[i], g = GA2[i, s]) }), S2)
PNN <- setNames(lapply(S2, function(s) { m <- TRANS & is.finite(FPall[[s]]$Hite); if (!is.null(MASK2[[s]])) m <- m & MASK2[[s]]; i <- which(m); list(i = i, b = NB_[i], g = GA2[i, s], F = do.call(cbind, lapply(FPall[[s]], `[`, i))) }), S2)
stopifnot(isTRUE(all.equal(sapply(S, function(s) length(PRR[[s]]$i)), sapply(S, function(s) length(PRr$point$Suncor[[s]]$i)))))
ratio_med <- function(E, st) { q <- sapply(st, function(s) { r <- PRR[[s]]; x <- E[r$i, s]/r$g; k <- is.finite(x); if (sum(k) < 20) NA_real_ else sum(x[k])/sum(r$p[k])*TPY_PER_GS }); median(q, na.rm = TRUE) }
nnls_st <- function(E, st) { G <- do.call(rbind, lapply(st, function(s) { r <- PNN[[s]]; x <- E[r$i, s]/r$g; k <- is.finite(x); if (!any(k)) return(NULL); rowsum(cbind(c = 1, o = x[k], r$F[k, , drop = FALSE]), r$b[k]) }))
  G <- G[G[, 1] >= 12, , drop = FALSE]; w <- 1/sqrt(G[, 1]); f <- nnls::nnls(G[, -(1:2), drop = FALSE]*w, G[, 2]*w); setNames(f$x*TPY_PER_GS, colnames(G)[-(1:2)]) }
CONF <- list(existing = S, plus_south = c(S, "SOUTH"), plus_mid = c(S, "MID"), plus_both = S2)
TRU <- rbind(data.table(h = 21, s = SUNR), data.table(h = 5, s = 20))
run4 <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5
  B0 <- background(A$t, rnd$slowA); NZ <- cbind(rnd$noiseA, rnd$noiseA[, COPY]) + matrix(c(rnd$off[S], rnd$off[COPY]), NT, length(S2), byrow = TRUE); o <- list()
  for (wv in c("as_now", "accurate_wind")) { W <- if (wv == "as_now") rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)) else rotate_wind(A$U, A$V, 0, exp(OSSE_SPEED_SD*rnd$spdA))
    FT <- all_fp(W$U, W$V, TPTS[G3], sy = sy, sz = sz, neutral = ne); FTx <- lapply(EXT, function(r) setNames(lapply(G3, function(g) fpm(r, W$U, W$V, A$hr, TPTS[[g]], sy = sy, sz = sz, neutral = ne)), G3))
    FTa <- setNames(lapply(G3, function(g) cbind(FT[[g]], sapply(names(EXT), function(e) FTx[[e]][[g]]))), G3)
    for (k in seq_len(nrow(TRU))) { q <- c(Hite = TRU$h[k], Asphalt = 9.3, SunP = TRU$s[k]); C <- 0; for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*FTa[[g]]/TPY_PER_GS
      X <- pmax(GA2*(C + B0) + NZ, 0); for (j in seq_len(ncol(X))) X[, j] <- roll_mean(X[, j], 12, 9); X[!AV2] <- NA; colnames(X) <- S2; E <- enhancement(X)
      for (cf in names(CONF)) { st <- CONF[[cf]]; j <- nnls_st(E, st)
        o[[length(o) + 1]] <- data.table(wind = wv, config = cf, h = TRU$h[k], s = TRU$s[k], stat = ratio_med(E, st), j_hite = j[["Hite"]], j_sun = j[["Suncor"]]) } } }
  rbindlist(o)[, `:=`(rep = rep, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (nzchar(Sys.getenv("MC_PROF"))) { X <- run4(1); print(X[, .(wind, config, h, s, stat, j_hite, j_sun)], nrows = 200); print(X$seconds[1]); quit() }
Z <- rbindlist(parallel::mclapply(seq_len(NREP4), function(r) tryCatch(run4(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
fwrite(Z, file.path(OUT4, "rows.csv.gz"))
dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
summ <- function(D) rbind(summ1(D, "stat"), summ1(D, "j_sun"))
summ1 <- function(D, v) D[, { y <- get(v); th <- quantile(y[h == 21 & s == 0], .95, na.rm = TRUE); pw <- sapply(SUNR, function(x) mean(y[h == 21 & s == x] > th, na.rm = TRUE))
  .(statistic = v, threshold = th, power_7.7 = pw[SUNR == 7.7], power_20 = pw[SUNR == 20], detection_limit_80 = dl_of(pw, SUNR), wrong_rank_D = mean(j_hite[h == 5] >= j_sun[h == 5], na.rm = TRUE)) }, by = .(wind, config)]
SM <- summ(Z); reps <- unique(Z$rep); set.seed(151)
BO <- rbindlist(lapply(1:500, function(b) summ(Z[data.table(rep = sample(reps, replace = TRUE)), on = "rep", allow.cartesian = TRUE])))
SM <- merge(SM, BO[, .(dl_lo = quantile(detection_limit_80, .025), dl_hi = quantile(detection_limit_80, .975), wrong_lo = quantile(wrong_rank_D, .025), wrong_hi = quantile(wrong_rank_D, .975)), by = .(wind, config, statistic)], by = c("wind", "config", "statistic"))
fwrite(SM, file.path(OUT4, "summary.csv"))
do.call(record, c(list("monitor_configs"), as.list(setNames(SM$detection_limit_80, paste0("dl_", SM$statistic, "_", SM$wind, "_", SM$config))), as.list(setNames(SM[statistic == "stat"]$wrong_rank_D, paste0("wrongD_", SM[statistic == "stat"]$wind, "_", SM[statistic == "stat"]$config)))))
options(width = 250); print(SM); cat(sprintf("%d replicates; runtime %.1f min\n", uniqueN(Z$rep), as.numeric(Sys.time() - T4, units = "mins")))
