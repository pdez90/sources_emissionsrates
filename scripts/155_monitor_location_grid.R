# Step 155: where would one added monitor help most? A 250 m grid of candidate sites (owner's review, 21 Dec 2026; runtime estimate approved 21 Dec).
# Same truth model and transport-mismatch draws as steps 141, 147, 150 and 151 (replicate r = replicate r there).
# FIXED BEFORE ANY RESULT WAS SEEN
#   Candidates: a 250 m grid (local metres about the midpoint of the main Hite point and the Suncor point) keeping points within 2 km of the segment
#     between those two points, outside the Suncor fence, the Hite process areas (OSM) and the NuStar tank polygon, and more than 150 m from an existing
#     CCND monitor. Each candidate is added ALONE to the existing network (CM1-CM10 as in step 141). It copies the instrument of the nearest existing
#     monitor (gain, availability, mask, noise series and offset; with the real background, that monitor's shifted real record).
#   Conditions: c1 modelled background, refinery a point (20 m); c2 modelled background, refinery the fence area (3 m); c3 real background (step 141's
#     shifted 2025 records), refinery a point. (Added later: c4 real background, refinery the fence area; env GR_CONDS.)
#   Truths: Hite 21 with Suncor 0, 5, 7.7, 10, 15, 20; scenario D, Hite 5 / Suncor 20. Asphalt 9.3.
#   Statistics: med = network median of the per-site Suncor ratio (point assumed); jp, jf = joint non-negative fit (Hite, Suncor, P66, asphalt, diffuse)
#     with Suncor assumed a point (jp) or the fence area (jf).
#   Per candidate x condition x statistic: threshold = 95th percentile at Suncor 0; detection limit = smallest rate with 80% power (linear
#     interpolation; > 20 reported as Inf); wrong ranking (jp, jf) = share of scenario-D years with fitted Hite >= fitted Suncor.
#     The existing network alone is the reference row (candidate 0).
#   Confirmation: the three candidates with the lowest jp detection limit averaged over c1-c3 (Inf counted as 40) are rerun with 500 years (GR_CANDIDATES).
# Env: GR_NREP (100), GR_CANDIDATES (comma-separated ids; default all), SD_CORES (8), GR_PROF (one candidate, one replicate).
# Output: results/monitor_grid/ (candidates.csv, rows_<tag>.csv.gz, summary_<tag>.csv, map_<tag>.png).
Sys.setenv(SD_SETUP_ONLY = "1"); .f155 <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]); source(file.path(dirname(.f155), "141_suncor_detection_limit.R"))
OUT6 <- file.path(RESULTS, "monitor_grid"); dir.create(OUT6, showWarnings = FALSE, recursive = TRUE); NREP6 <- as.integer(envpath("GR_NREP", "100")); T6 <- Sys.time()
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n; for (i in seq_len(n)) { xi <- P[i, 1]; yi <- P[i, 2]; xj <- P[j, 1]; yj <- P[j, 2]
  ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
POLY <- c(list(suncor = as.matrix(P66_REF("suncor_fence_polygon.csv")[, .(lon, lat)]), nustar = as.matrix(P66_REF("nustar_tank_polygon.csv")[, .(lon, lat)])),
  lapply(split(fread(file.path(REPO, "data", "reference", "hite_process_areas_osm.csv"))[order(osm_way_id, vertex)], by = "osm_way_id"), function(d) as.matrix(d[, .(lon, lat)])))
lat0 <- (SOURCES$HiteMain[1] + SOURCES$Suncor[1])/2; lon0 <- (SOURCES$HiteMain[2] + SOURCES$Suncor[2])/2; kx <- 111320*cos(lat0*pi/180); ky <- 110540
xy <- function(lat, lon) cbind((lon - lon0)*kx, (lat - lat0)*ky); P1 <- xy(SOURCES$HiteMain[1], SOURCES$HiteMain[2]); P2 <- xy(SOURCES$Suncor[1], SOURCES$Suncor[2])
dseg <- function(X) { v <- P2 - P1; t <- pmin(1, pmax(0, ((X[, 1] - P1[1])*v[1] + (X[, 2] - P1[2])*v[2])/sum(v^2))); sqrt((X[, 1] - P1[1] - t*v[1])^2 + (X[, 2] - P1[2] - t*v[2])^2) }
G0 <- CJ(x = seq(-6000, 6000, by = 250), y = seq(-6000, 6000, by = 250)); G0[, `:=`(lat = lat0 + y/ky, lon = lon0 + x/kx)]; G0[, dseg := dseg(cbind(x, y))]; G0 <- G0[dseg <= 2000]
G0[, inside := Reduce(`|`, lapply(POLY, function(P) inpoly(lon, lat, P)))]; EX <- do.call(rbind, SITES[S]); EXY <- xy(EX[, 1], EX[, 2])
G0[, `:=`(near = S[apply(cbind(x, y), 1, function(p) which.min((EXY[, 1] - p[1])^2 + (EXY[, 2] - p[2])^2))], dnear = apply(cbind(x, y), 1, function(p) min(sqrt((EXY[, 1] - p[1])^2 + (EXY[, 2] - p[2])^2))))]
CAND <- G0[inside == FALSE & dnear > 150][, id := .I]; fwrite(CAND[, .(id, lat, lon, x_m = x, y_m = y, d_segment_m = dseg, copies = near, d_copied_monitor_m = dnear)], file.path(OUT6, "candidates.csv")); cat(nrow(CAND), "candidate sites\n")
ids <- envpath("GR_CANDIDATES", ""); ids <- if (nzchar(ids)) as.integer(strsplit(ids, ",")[[1]]) else CAND$id; TAG <- if (nzchar(envpath("GR_CANDIDATES", ""))) "confirm" else "grid"
TRU <- rbind(data.table(h = 21, s = c(0, 5, 7.7, 10, 15, 20)), data.table(h = 5, s = 20)); CONDS <- data.table(cond = c("c1", "c2", "c3", "c4"), bg = c("model", "model", "real", "real"), shape = c("SunP", "SunF", "SunP", "SunF"))
# c4 (real background, refinery the fence area) was added after the grid run (21 Dec 2026, owner/coordinator request); GR_CONDS picks the conditions (default c1-c3, as designed)
CONDS <- CONDS[cond %in% strsplit(envpath("GR_CONDS", "c1,c2,c3"), ",")[[1]]]; if (!identical(CONDS$cond, c("c1", "c2", "c3"))) TAG <- paste0(TAG, "_", paste(CONDS$cond, collapse = ""))
G5 <- c("Hite", "Asphalt", "SunP", "SunF"); FN <- c("Hite", "Suncor", "P66", "Asphalt", "Diffuse")
nnls_fit <- function(G) { G <- G[G[, 1] >= 12, , drop = FALSE]; w <- 1/sqrt(G[, 1]); f <- nnls::nnls(G[, -(1:2), drop = FALSE]*w, G[, 2]*w); setNames(f$x*TPY_PER_GS, colnames(G)[-(1:2)]) }
site_G <- function(x, r) { k <- is.finite(x); if (!any(k)) return(NULL); rowsum(cbind(c = 1, o = x[k], r$F[k, , drop = FALSE]), r$b[k]) }
site_q <- function(x, r) { k <- is.finite(x); if (sum(k) < 20) NA_real_ else sum(x[k])/sum(r$p[k])*TPY_PER_GS }
draws <- function(rep) { rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5; dsh <- sample(30:335, 1)
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); list(rnd = rnd, sy = sy, sz = sz, ne = ne, dsh = dsh, W = W, B0 = background(A$t, rnd$slowA)) }
column <- function(C, s_copy, d, bg) { g <- GA[, s_copy]; ii <- ((seq_len(NT) - 1L + d$dsh*288L) %% NT) + 1L
  x <- if (bg == "model") pmax(g*(C + d$B0) + d$rnd$noiseA[, s_copy] + d$rnd$off[[s_copy]], 0) else g*C; x <- roll_mean(x, 12, 9); if (bg == "real") x <- x + REALX[ii, s_copy]; x[!A$avail[, s_copy]] <- NA; x - roll_q10_centered(x, 72) }
# ---- pass 1: existing network, per replicate (per-site ratio and per-site rowsums, small) ----
pass1 <- function(rep) { d <- draws(rep); FT <- all_fp(d$W$U, d$W$V, TPTS[G5], sy = d$sy, sz = d$sz, neutral = d$ne); out <- list()
  for (ci in seq_len(nrow(CONDS))) for (k in seq_len(nrow(TRU))) { cd <- CONDS[ci]; q <- setNames(c(TRU$h[k], 9.3, TRU$s[k]), c("Hite", "Asphalt", cd$shape)); C <- 0
    for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") d$rnd$ln else 1)*FT[[g]]/TPY_PER_GS
    E <- sapply(S, function(s) column(C[, s], s, d, cd$bg)); colnames(E) <- S
    out[[paste(cd$cond, k)]] <- list(q = sapply(S, function(s) site_q(E[PRr$point$Suncor[[s]]$i, s]/PRr$point$Suncor[[s]]$g, PRr$point$Suncor[[s]])),
      Gp = do.call(rbind, lapply(S, function(s) site_G(E[PRj$point[[s]]$i, s]/PRj$point[[s]]$g, PRj$point[[s]]))), Gf = do.call(rbind, lapply(S, function(s) site_G(E[PRj$fence[[s]]$i, s]/PRj$fence[[s]]$g, PRj$fence[[s]])))) }
  out }
# ---- pass 2: one candidate, all replicates ----
pass2 <- function(id, P1L) { ix <- match(id, CAND$id); cr <- CAND[ix]; rec <- c(cr$lat, cr$lon); sc <- cr$near; msk <- if (sc %in% names(A$site_mask)) A$site_mask[[sc]] else NULL
  FEc <- setNames(lapply(c("Hite", "SunP", "SunF", "P66", "Asphalt", "Diffuse"), function(g) fpm(rec, A$U, A$V, A$hr, PTS[[g]])), c("Hite", "SunP", "SunF", "P66", "Asphalt", "Diffuse"))
  ts <- target_split(list(Hite = FEc$Hite, Suncor = FEc$SunP, Asphalt = FEc$Asphalt), "Suncor"); m <- TRANS & ts$oth < 0.3*ts$pt & ts$pt > 0.05; if (!is.null(msk)) m <- m & msk; i <- which(m); RRc <- list(i = i, p = ts$pt[i], g = GA[i, sc])
  mj <- TRANS & is.finite(FEc$Hite); if (!is.null(msk)) mj <- mj & msk; ij <- which(mj)
  PNc <- lapply(list(p = "SunP", f = "SunF"), function(sh) list(i = ij, b = NB_[ij], g = GA[ij, sc], F = `colnames<-`(cbind(FEc$Hite[ij], FEc[[sh]][ij], FEc$P66[ij], FEc$Asphalt[ij], FEc$Diffuse[ij]), FN)))
  o <- list()
  for (r in seq_along(P1L)) { rep <- names(P1L)[r]; d <- draws(as.integer(rep)); ft <- setNames(lapply(G5, function(g) fpm(rec, d$W$U, d$W$V, A$hr, TPTS[[g]], sy = d$sy, sz = d$sz, neutral = d$ne)), G5)
    for (ci in seq_len(nrow(CONDS))) for (k in seq_len(nrow(TRU))) { cd <- CONDS[ci]; q <- setNames(c(TRU$h[k], 9.3, TRU$s[k]), c("Hite", "Asphalt", cd$shape)); C <- 0
      for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") d$rnd$ln else 1)*ft[[g]]/TPY_PER_GS
      e <- column(C, sc, d, cd$bg); ex <- P1L[[r]][[paste(cd$cond, k)]]
      qc <- site_q(e[RRc$i]/RRc$g, RRc); jp <- nnls_fit(rbind(ex$Gp, site_G(e[PNc$p$i]/PNc$p$g, PNc$p))); jf <- nnls_fit(rbind(ex$Gf, site_G(e[PNc$f$i]/PNc$f$g, PNc$f)))
      j0p <- nnls_fit(ex$Gp); j0f <- nnls_fit(ex$Gf)
      o[[length(o) + 1]] <- data.table(id = id, rep = as.integer(rep), cond = cd$cond, h = TRU$h[k], s = TRU$s[k], med = median(c(ex$q, qc), na.rm = TRUE), jp_sun = jp[["Suncor"]], jp_hite = jp[["Hite"]], jf_sun = jf[["Suncor"]], jf_hite = jf[["Hite"]],
        med0 = median(ex$q, na.rm = TRUE), jp0_sun = j0p[["Suncor"]], jp0_hite = j0p[["Hite"]], jf0_sun = j0f[["Suncor"]], jf0_hite = j0f[["Hite"]]) } }
  rbindlist(o) }
REPS <- seq_len(NREP6)
if (nzchar(Sys.getenv("GR_PROF"))) { t1 <- Sys.time(); p1 <- setNames(list(pass1(1)), "1"); cat("pass1:", format(Sys.time() - t1), "\n"); t1 <- Sys.time(); X <- pass2(ids[1], p1); cat("pass2:", format(Sys.time() - t1), "\n"); print(X); quit() }
P1L <- setNames(parallel::mclapply(REPS, pass1, mc.cores = CORES, mc.preschedule = FALSE), REPS); cat(sprintf("pass 1 done, %.1f min\n", as.numeric(Sys.time() - T6, units = "mins")))
Z <- rbindlist(parallel::mclapply(ids, function(id) tryCatch(pass2(id, P1L), error = function(e) { message("candidate ", id, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
fwrite(Z, file.path(OUT6, sprintf("rows_%s.csv.gz", TAG)))
SUNR <- c(0, 5, 7.7, 10, 15, 20); dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
sm <- function(D, v, hv = NULL) D[, { y <- get(v); th <- quantile(y[h == 21 & s == 0], .95, na.rm = TRUE); pw <- sapply(SUNR, function(x) mean(y[h == 21 & s == x] > th, na.rm = TRUE))
  .(threshold = th, power_7.7 = pw[SUNR == 7.7], power_20 = pw[SUNR == 20], detection_limit = dl_of(pw, SUNR), wrong_rank_D = if (is.null(hv)) NA_real_ else mean(get(hv)[h == 5] >= y[h == 5], na.rm = TRUE)) }, by = .(id, cond)]
SMc <- rbind(sm(Z, "med")[, statistic := "med"], sm(Z, "jp_sun", "jp_hite")[, statistic := "jp"], sm(Z, "jf_sun", "jf_hite")[, statistic := "jf"])
Z0 <- Z[id == Z$id[1]][, id := 0L]; SM0 <- rbind(sm(Z0, "med0")[, statistic := "med"], sm(Z0, "jp0_sun", "jp0_hite")[, statistic := "jp"], sm(Z0, "jf0_sun", "jf0_hite")[, statistic := "jf"])
SM <- merge(rbind(SM0, SMc), rbind(data.table(id = 0L, lat = NA_real_, lon = NA_real_, copies = "existing network"), CAND[, .(id, lat, lon, copies = near)]), by = "id"); fwrite(SM, file.path(OUT6, sprintf("summary_%s.csv", TAG)))
B <- SM[statistic == "jp" & id > 0, .(score = mean(pmin(detection_limit, 40))), by = id][order(score)]; cat("best three (jp, mean over conditions):", head(B$id, 3), "\n")
if (TAG == "grid") {   # map only for the designed grid run
png(file.path(OUT6, sprintf("map_%s.png", TAG)), width = 3300, height = 1200, res = 300); par(mfrow = c(1, 3), mar = c(3, 3, 2, 1), mgp = c(1.8, 0.5, 0))
for (cc in c("c1", "c2", "c3")) { z <- SM[statistic == "jp" & cond == cc & id > 0]; v <- pmin(z$detection_limit, 25); pal <- colorRampPalette(c("#2166ac", "#f7f7f7", "#b2182b"))(26)
  plot(z$lon, z$lat, pch = 15, cex = 1.1, col = pal[pmax(1, round(v) + 1)], asp = 1/cos(lat0*pi/180), xlab = "lon", ylab = "lat", main = sprintf("%s: joint-fit detection limit (t/yr; existing %.1f)", cc, SM[id == 0 & statistic == "jp" & cond == cc]$detection_limit), cex.main = 0.8)
  for (P in POLY) polygon(P[, 1], P[, 2], border = "grey30"); points(EX[, 2], EX[, 1], pch = 17); text(EX[, 2], EX[, 1], S, pos = 3, cex = 0.6) }
dev.off() }
if (TAG == "grid") do.call(record, c(list("monitor_grid"), list(candidates = nrow(CAND), nrep = NREP6, best1 = B$id[1], best2 = B$id[2], best3 = B$id[3])))
cat(sprintf("%d candidates x %d replicates; runtime %.1f min\n", length(ids), NREP6, as.numeric(Sys.time() - T6, units = "mins")))
