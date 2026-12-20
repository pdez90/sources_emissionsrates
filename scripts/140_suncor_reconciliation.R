# Step 140: why did the CM2 fictitious-source test of the Suncor H2S estimate pass and the network placebo test (step 137) not?
# (owner's request, 20 Dec 2026). Original test: suncor/scripts/05_cm2_reference_pair.R on suncor-import-fixes (H = 3 m, "roll").
#   Original: CM2 only; CM2's own wind, >= 0.5 m/s; enhancement over CM2's centred 6-h 10th percentile; Suncor = fence polygon, 3 m;
#     steps where Suncor carries >= 80% of Suncor + Hite + P66 and > 0.001 ppb per g/s; no gain. Placebos: single points at 3 m at the
#     Suncor distance from CM2, on 10-degree bearings > 30 degrees from a known source and outside 0-95 degrees.
#   Step 137: median over eight monitors; CM8-scaled regional wind >= 0.8 m/s; the same enhancement; Suncor = point at 20 m (and the fence);
#     others < 0.3 x target, target > 0.05 ppb per g/s, others = Hite + asphalt (+ Suncor for a placebo); instrument gain. Placebos: clean
#     nodes of a 500 m grid, same shape as Suncor.
#   The original also used an earlier position of CM2 (39.7963, -104.9573; R/config.R before the analyser histories were added).
# Part 1 (walk.csv): from the first to the second one change at a time, cumulatively, and each change alone from the original.
#   The background method is the same in both, so it appears only as an extra row (CM2 minus CM8).
#   For each row: Suncor's estimate, the placebo distribution and Suncor's percentile (share of placebos below it).
# Part 2 (matched_placebo.csv): placebos matched to Suncor more closely than by distance:
#   (a) CM2 alone, clean nodes with CM2 distance within 30% and the number of usable steps and the summed footprint within a factor 2;
#   (b) network, clean nodes whose two most exposed monitors have distances within 30% and summed footprints within a factor 2 of Suncor's;
#   (c) exact geometry: Suncor itself, with the H2S record moved against the wind by whole days (7 to 358, all monitors together). Location, monitors,
#       gaps in the wind and hour of day stay as they are; only the link between wind and H2S is broken.
# Rules above were fixed before any result was seen. Env: REC_CORES (6). Outputs: results/suncor_detection/{walk,placebo_rows,matched_placebo}.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); OUT <- file.path(RESULTS, "suncor_detection"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); CORES <- as.integer(envpath("REC_CORES", "6")); T0 <- Sys.time()
P <- load_panel(); t2 <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); k <- which(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST))
W <- regional_wind(P, t2); tt <- t2[k]; i <- match(as.numeric(tt), as.numeric(P$t)); hr <- mst_hour(tt); day <- day_of(tt); hr0 <- as.POSIXlt(tt)$hour   # hr0: the original's hour (no half-hour shift)
S <- setdiff(SITE_LIST, c("CM6", "CM9")); E <- enhancement(P$h2s[match(as.numeric(t2), as.numeric(P$t)), S])[k, ]; Eg <- E; for (s in S) Eg[, s] <- E[, s]/site_gain(s, tt, GAIN_SCHEME)
Eg[tt < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA; E[tt < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA; Ediff <- P$h2s[i, "CM2"] - P$h2s[i, "CM8"]
WD <- list(reg = list(U = W$U[k], V = W$V[k], hr = hr, min = TRANSPORT_MIN_WS), cm2 = list(U = P$u[i, "CM2"], V = P$v[i, "CM2"], hr = hr0, min = 0.5))
for (w in names(WD)) { sp <- sqrt(WD[[w]]$U^2 + WD[[w]]$V^2); WD[[w]]$ok <- is.finite(sp) & sp >= WD[[w]]$min }
sp2 <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "ws_CM2")); sp2 <- sp2$ws_CM2[match(format(tt, "%Y-%m-%d %H:%M:%S"), if (is.character(sp2$t_mst)) sp2$t_mst else format(sp2$t_mst, "%Y-%m-%d %H:%M:%S"))]; stopifnot(mean(is.finite(sp2)) > 0.8)
WD$cm2$ok <- is.finite(WD$cm2$U) & is.finite(sp2) & sp2 >= 0.5   # the original screens on the scalar speed
SITES$CM2old <- c(39.7963, -104.9573); E <- cbind(E, CM2old = E[, "CM2"]); Eg <- cbind(Eg, CM2old = Eg[, "CM2"]); KS <- c(S, "CM2old")
ft <- function(s, w, pts) { o <- WD[[w]]$ok; f <- rep(NA_real_, length(o)); f[o] <- fp_table(SITES[[s]], WD[[w]]$U[o], WD[[w]]$V[o], WD[[w]]$hr[o], pts); f }   # only the usable wind steps
pt <- function(lat, lon, H) data.table(lat = lat, lon = lon, H = H, w = 1); SUN <- suncor_fence_points(3); SC <- c(mean(SUN$lat), mean(SUN$lon)); SP <- pt(SOURCES$Suncor[1], SOURCES$Suncor[2], 20)
src_pts <- function(split) rbindlist(lapply(names(split), function(n) data.table(lat = SOURCES[[n]][1], lon = SOURCES[[n]][2], H = SOURCES[[n]][3], w = split[[n]])))
KN <- parallel::mclapply(c(paste0("reg_", KS), paste0("cm2_", KS)), function(n) { w <- sub("_.*", "", n); s <- sub(".*_", "", n)
  list(Hite = ft(s, w, src_pts(HITE_SPLIT)), Asph = ft(s, w, src_pts(ASPHALT_SPLIT)), P66 = ft(s, w, pt(SOURCES$P66[1], SOURCES$P66[2], SOURCES$P66[3])), SunF = ft(s, w, SUN), SunP = ft(s, w, SP)) }, mc.cores = CORES)
names(KN) <- c(paste0("reg_", KS), paste0("cm2_", KS))
# one estimate: f = target footprint at the sites, placebo = does Suncor count as another source
est1 <- function(F, w, sites, rules, placebo, obs = NULL) { q <- sapply(sites, function(s) { f <- F[[s]]; K <- KN[[paste0(w, "_", s)]]
    if (rules == "old") { o <- K$Hite + K$P66 + if (placebo) K$SunF else 0; m <- f/(f + o) >= 0.8 & f > 1e-3; x <- if (is.null(obs)) E[, s] else obs; nmin <- 200 } else { o <- K$Hite + K$Asph + if (placebo) K$SunP else 0; m <- o < 0.3*f & f > 0.05; x <- if (is.null(obs)) Eg[, s] else obs; nmin <- 20 }
    m <- m & WD[[w]]$ok & is.finite(x); m[is.na(m)] <- FALSE; if (sum(m) < nmin) return(c(NA, sum(m), 0)); c(sum(x[m])/sum(f[m])*TPY_PER_GS, sum(m), sum(f[m])) })
  if (length(sites) == 1) c(Q = q[1], n = q[2], sumf = q[3], ns = 1*is.finite(q[1])) else if (sum(is.finite(q[1, ])) < 3) c(Q = NA, n = NA, sumf = NA, ns = sum(is.finite(q[1, ]))) else c(Q = median(q[1, ], na.rm = TRUE), n = sum(q[2, ]), sumf = sum(q[3, ]), ns = sum(is.finite(q[1, ]))) }
shape <- function(sh, lat, lon) switch(sh, pt3 = pt(lat, lon, 3), pt20 = pt(lat, lon, 20), fence3 = data.table(lat = SUN$lat + lat - SC[1], lon = SUN$lon + lon - SC[2], H = 3, w = SUN$w))
# configurations: wind, rules, shape of Suncor, shape of the placebo, monitors, background
CF <- list(list("0 original, as published (earlier CM2 position)", "cm2", "old", "fence3", "pt3", "CM2old", "roll"), list("0b original with the corrected CM2 position", "cm2", "old", "fence3", "pt3", "CM2", "roll"), list("1 + regional wind, at least 0.8 m/s", "reg", "old", "fence3", "pt3", "CM2", "roll"),
  list("2 + step 137 rules (dominance, floor, gain, other sources)", "reg", "new", "fence3", "pt3", "CM2", "roll"), list("3 + placebos shaped like Suncor (fence area, 3 m)", "reg", "new", "fence3", "fence3", "CM2", "roll"),
  list("4 + both as a point at 20 m", "reg", "new", "pt20", "pt20", "CM2", "roll"), list("5 + median of eight monitors", "reg", "new", "pt20", "pt20", "ALL", "roll"), list("5b as 5, fence area", "reg", "new", "fence3", "fence3", "ALL", "roll"),
  list("only step 137 rules", "cm2", "new", "fence3", "pt3", "CM2", "roll"), list("only placebos shaped like Suncor", "cm2", "old", "fence3", "fence3", "CM2", "roll"), list("only both as a point at 20 m", "cm2", "old", "pt20", "pt20", "CM2", "roll"),
  list("only eight monitors (CM2 wind)", "cm2", "old", "fence3", "pt3", "ALL", "roll"), list("only background CM2 minus CM8", "cm2", "old", "fence3", "pt3", "CM2", "cm8"))
CF <- rbindlist(lapply(CF, function(x) setNames(as.list(unlist(x)), c("config", "wind", "rules", "sun_shape", "plc_shape", "monitors", "bg")))); CF[, id := .I]
run_at <- function(lat, lon, placebo) { C <- new.env(); get1 <- function(s, w, sh) { key <- paste(s, w, sh); if (is.null(C[[key]])) C[[key]] <- ft(s, w, shape(sh, lat, lon)); C[[key]] }
  rbindlist(lapply(seq_len(nrow(CF)), function(j) { c <- CF[j]; sh <- if (placebo) c$plc_shape else c$sun_shape; st <- if (c$monitors == "ALL") S else c$monitors
    F <- setNames(lapply(st, function(s) if (!placebo && sh == "fence3") KN[[paste0(c$wind, "_", s)]]$SunF else if (!placebo) KN[[paste0(c$wind, "_", s)]]$SunP else get1(s, c$wind, sh)), st)
    r <- est1(F, c$wind, st, c$rules, placebo, if (c$bg == "cm8") Ediff else NULL); data.table(id = c$id, Q = r[[1]], n = r[[2]], sumf = r[[3]], ns = r[[4]]) })) }
SUNR <- run_at(NA, NA, FALSE)
# placebo places: the original ring and the step-137 grid
cm2 <- SITES$CM2; b0 <- bearing(cm2, SC); 
ring <- function(cm2, set) { b0 <- bearing(cm2, SC); known <- sapply(list(SOURCES$HiteMain, SOURCES$HiteNorth, SOURCES$P66, SC), function(s) bearing(cm2, s[1:2])[1]); nb <- seq(0, 350, 10)
  nb <- nb[sapply(nb, function(b) min(abs(angdiff(b, known))) > 30 & !(b > 0 & b < 95))]; data.table(set = set, node = nb, lat = cm2[1] + b0[2]*cos(nb*pi/180)/110540, lon = cm2[2] + b0[2]*sin(nb*pi/180)/(111320*cos(39.81*pi/180)), clean = TRUE) }
RG <- rbind(ring(cm2, "ring"), ring(SITES$CM2old, "ring_old"))
GR <- fread(file.path(RESULTS, "placebo", "suncor_placebo_grid.csv")); G1 <- unique(GR[, .(set = "grid", node, lat, lon, clean = d_known_m >= 1000 & d_site_m >= 300)])[clean == TRUE]; PL <- rbind(RG, G1); if (nzchar(Sys.getenv("REC_TEST"))) PL <- PL[seq(1, .N, length.out = 12)]
cat(sprintf("Suncor from CM2: %.0f deg, %.0f m; ring placebos %d; clean grid nodes %d\n", b0[1], b0[2], nrow(RG), nrow(G1)))
R <- rbindlist(parallel::mclapply(seq_len(nrow(PL)), function(j) cbind(PL[j], run_at(PL$lat[j], PL$lon[j], TRUE)), mc.cores = CORES, mc.preschedule = FALSE))
dd <- function(la, lo, s) mapply(function(a, b) bearing(SITES[[s]], c(a, b))[["dist"]], la, lo); R[, d_cm2 := dd(lat, lon, "CM2")]
sg <- function(d) { d <- copy(d); n <- names(d)[sapply(d, is.double)]; d[, (n) := lapply(.SD, signif, 4), .SDcols = n][] }
fwrite(sg(merge(R, CF[, .(id, config)], by = "id")), file.path(OUT, "placebo_rows.csv"))
summ <- function(x, q) list(placebos = sum(is.finite(x)), placebo_median = median(x, na.rm = TRUE), placebo_p90 = quantile(x, .9, na.rm = TRUE, names = FALSE), placebo_p95 = quantile(x, .95, na.rm = TRUE, names = FALSE), placebo_max = if (any(is.finite(x))) max(x, na.rm = TRUE) else NA_real_, suncor = q, suncor_percentile = 100*mean(x[is.finite(x)] < q))
WK <- rbindlist(lapply(seq_len(nrow(CF)), function(j) { q <- SUNR[id == j]$Q; r <- R[id == j]; rbind(data.table(config = CF$config[j], places = "original ring around CM2", as.data.table(summ(r[set == if (CF$monitors[j] == "CM2old") "ring_old" else "ring"]$Q, q))),
  data.table(config = CF$config[j], places = "grid, all clean", as.data.table(summ(r[set == "grid"]$Q, q))), data.table(config = CF$config[j], places = "grid, clean, CM2 distance within 30%", as.data.table(summ(r[set == "grid" & abs(d_cm2/b0[2] - 1) <= 0.3]$Q, q)))) }))
fwrite(sg(WK), file.path(OUT, "walk.csv")); options(width = 200); print(sg(WK), nrows = 60); cat(sprintf("walk %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
# ---- part 2 ----
id4 <- 6L; s4 <- SUNR[id == id4]; a <- R[set == "grid" & id == id4 & abs(d_cm2/b0[2] - 1) <= 0.3 & n/s4$n <= 2 & n/s4$n >= 0.5 & sumf/s4$sumf <= 2 & sumf/s4$sumf >= 0.5]
s3 <- SUNR[id == 5L]; a3 <- R[set == "grid" & id == 5L & abs(d_cm2/b0[2] - 1) <= 0.3 & n/s3$n <= 2 & n/s3$n >= 0.5 & sumf/s3$sumf <= 2 & sumf/s3$sumf >= 0.5]
expo <- function(lat, lon, pts) { f <- sapply(S, function(s) { x <- ft(s, "reg", pts); sum(x[WD$reg$ok & is.finite(Eg[, s])], na.rm = TRUE) }); d <- sapply(S, function(s) bearing(SITES[[s]], c(lat, lon))[["dist"]]); o <- order(-f)[1:2]; c(f[o], d[o]) }
x0 <- expo(SP$lat, SP$lon, SP); X <- t(simplify2array(parallel::mclapply(seq_len(nrow(G1)), function(j) unname(expo(G1$lat[j], G1$lon[j], pt(G1$lat[j], G1$lon[j], 20))), mc.cores = CORES)))
okb <- X[, 1]/x0[1] <= 2 & X[, 1]/x0[1] >= .5 & X[, 2]/x0[2] <= 2 & X[, 2]/x0[2] >= .5 & abs(X[, 3]/x0[3] - 1) <= .3 & abs(X[, 4]/x0[4] - 1) <= .3; nb2 <- G1$node[okb]
shift_est <- function(F, st, dsh) { sh <- dsh*288L; j <- ((seq_along(tt) - 1L + sh) %% length(tt)) + 1L; q <- sapply(st, function(s) { f <- F[[s]]; K <- KN[[paste0("reg_", s)]]; x <- Eg[j, s]; m <- (K$Hite + K$Asph) < 0.3*f & f > 0.05 & WD$reg$ok & is.finite(x); m[is.na(m)] <- FALSE; if (sum(m) < 20) NA else sum(x[m])/sum(f[m])*TPY_PER_GS }); median(q, na.rm = TRUE) }
DS <- 7:358; gF <- function(n) setNames(lapply(S, function(s) KN[[paste0("reg_", s)]][[n]]), S); HF <- gF("Hite")
SH <- rbindlist(lapply(c(point = "SunP", fence = "SunF"), function(n) rbindlist(lapply(list(CM2 = "CM2", network = S), function(st) data.table(q = unlist(parallel::mclapply(DS, function(d) shift_est(gF(n), st, d), mc.cores = CORES)))), idcol = "monitors")), idcol = "shape")
nm <- function(i) SUNR[id == i]$Q; MP <- rbind(
  data.table(test = "CM2 only, point: clean nodes, distance 30%, steps and footprint within a factor 2", as.data.table(summ(a$Q, s4$Q))), data.table(test = "CM2 only, fence area: same matching", as.data.table(summ(a3$Q, s3$Q))),
  data.table(test = "network, point: two most exposed monitors matched on distance (30%) and footprint (factor 2)", as.data.table(summ(R[set == "grid" & id == 7L & node %in% nb2]$Q, nm(7)))), data.table(test = "network, fence area: same nodes", as.data.table(summ(R[set == "grid" & id == 8L & node %in% nb2]$Q, nm(8)))),
  data.table(test = "exact geometry, H2S moved by 7-358 days: CM2 only, point", as.data.table(summ(SH[shape == "point" & monitors == "CM2"]$q, nm(6)))), data.table(test = "exact geometry, H2S moved by 7-358 days: CM2 only, fence area", as.data.table(summ(SH[shape == "fence" & monitors == "CM2"]$q, nm(5)))),
  data.table(test = "exact geometry, H2S moved by 7-358 days: network, point", as.data.table(summ(SH[shape == "point" & monitors == "network"]$q, nm(7)))), data.table(test = "exact geometry, H2S moved by 7-358 days: network, fence area", as.data.table(summ(SH[shape == "fence" & monitors == "network"]$q, nm(8)))))
fwrite(sg(MP), file.path(OUT, "matched_placebo.csv")); fwrite(sg(SH[, day_shift := rep(DS, 4)]), file.path(OUT, "day_shift_rows.csv")); print(sg(MP))
w0 <- WK[places == "original ring around CM2"]; record("suncor_reconciliation", original_suncor = w0[1]$suncor, original_p90 = w0[1]$placebo_p90, original_percentile = w0[1]$suncor_percentile)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
