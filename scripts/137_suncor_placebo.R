# Step 137: placebo-source test for the Suncor estimate (extends step 64, which did it for Hite). The Suncor primary estimator
# (zeros-retained ratio, 2025, transport hours, dominance 0.3, median over the eight estimate sites) is applied to fictitious
# sources on the step-64 grid (~500 m), in two shapes:
#   point : one point at 20 m (the primary Suncor geometry; compare with the real estimate, 7.70 t/yr)
#   fence : the Suncor fence polygon moved to the node, uniform, 3 m (compare with the real fence-area estimate)
# The known sources (Hite, Suncor as a point, asphalt) stay in the "other sources" footprint, so the placebo must dominate them.
# Clean nodes: >= 1 km from every known source, >= 300 m from a monitor, estimate from >= 3 sites (step 64).
# Distance matching (tolerance 30%, as step 64):
#   cm2_cm8 : distances to CM2 and to CM8 both within 30% of Suncor's
#   nearest2: distances to the two nearest estimate sites (whichever they are) within 30% of Suncor's two nearest
#   median  : median distance to the estimate sites within 30% of Suncor's
# CM2 and CM8 are 2.4 km apart with Suncor between them, so every cm2_cm8 match lies near Suncor or Hite; the script reports how
# many are clean instead of relaxing the rule. Env: PLACEBO_CORES (10). Outputs: results/placebo/suncor_placebo.csv (summary),
# suncor_placebo_grid.csv, suncor_placebo.png.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); suppressPackageStartupMessages(library(ggplot2))
OUT <- file.path(RESULTS, "placebo"); CORES <- as.integer(envpath("PLACEBO_CORES", "10")); T0 <- Sys.time(); P <- load_panel(gases = FALSE)
t2 <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)          # frame as steps 30 and 64
W2 <- regional_wind(P, t2); k25 <- which(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST)); tt <- t2[k25]; U <- W2$U[k25]; V <- W2$V[k25]; sp <- sqrt(U^2 + V^2); hr <- mst_hour(tt); day <- day_of(tt)
enh <- enhancement(P$h2s[match(as.numeric(t2), as.numeric(P$t)), ])[k25, , drop = FALSE]; sites <- setdiff(SITE_LIST, c("CM6", "CM9")); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
cm8q1 <- list(CM8 = !(tt < as.POSIXct("2025-04-01", tz = TZ_MST)))
FPK <- footprints(sites, U, V, hr); SUN <- suncor_fence_points(3); SCEN <- c(mean(SUN$lat), mean(SUN$lon))
est <- function(FP, target) { r <- ratio_by_site(enh, FP, target, base, day, tt, site_mask = cm8q1); if (!length(r$q)) return(data.table(Q_tpy = NA_real_, ci_lo = NA_real_, ci_hi = NA_real_, n_sites = 0L))
  ci <- boot_site_median(r$daily, nb = 300); data.table(Q_tpy = median(r$q), ci_lo = ci[1], ci_hi = ci[3], n_sites = length(r$q)) }
REAL <- rbind(cbind(shape = "point", est(FPK, "Suncor")),
  cbind(shape = "fence", est(setNames(lapply(sites, function(s) { f <- FPK[[s]]; f$Suncor <- fp_table(SITES[[s]], U, V, hr, SUN); f }), sites), "Suncor"))); print(REAL)
DLAT <- 500/110540; DLON <- 500/(111320*cos(39.81*pi/180)); G <- CJ(lat = seq(39.765, 39.850, by = DLAT), lon = seq(-105.005, -104.875, by = DLON)); G[, node := .I]
known <- SOURCES[c("HiteMain", "HiteNorth", "Suncor", "P66", "Trumbull", "DenverRoofing")]
ds <- function(lat, lon) sapply(SITES[sites], function(p) bearing(c(lat, lon), p[1:2])[["dist"]]); D <- t(mapply(ds, G$lat, G$lon)); D0 <- ds(SOURCES$Suncor[1], SOURCES$Suncor[2])
G[, `:=`(d_known_m = mapply(function(a, b) min(sapply(known, function(p) bearing(c(a, b), p[1:2])[["dist"]])), lat, lon), d_site_m = apply(D, 1, min))]
near <- function(x, y) abs(x/y - 1) <= 0.3; D2 <- t(apply(D, 1, function(x) sort(x)[1:2])); S2 <- sort(D0)[1:2]
G[, `:=`(clean = d_known_m >= 1000 & d_site_m >= 300, m_cm2_cm8 = near(D[, "CM2"], D0[["CM2"]]) & near(D[, "CM8"], D0[["CM8"]]), m_nearest2 = near(D2[, 1], S2[1]) & near(D2[, 2], S2[2]), m_median = near(apply(D, 1, median), median(D0)))]
cat("Suncor distances (m):\n"); print(round(D0)); print(G[, .(nodes = .N, cm2_cm8 = sum(m_cm2_cm8), nearest2 = sum(m_nearest2), median = sum(m_median)), by = clean])
one <- function(k) { pts <- list(point = data.table(lat = G$lat[k], lon = G$lon[k], H = 20, w = 1), fence = copy(SUN)[, `:=`(lat = lat - SCEN[1] + G$lat[k], lon = lon - SCEN[2] + G$lon[k])])
  rbindlist(lapply(names(pts), function(sh) cbind(node = k, shape = sh, est(setNames(lapply(sites, function(s) c(list(Placebo = fp_table(SITES[[s]], U, V, hr, pts[[sh]])), FPK[[s]])), sites), "Placebo")))) }
RL <- parallel::mclapply(which(G$clean | G$m_cm2_cm8), one, mc.cores = CORES, mc.preschedule = FALSE); bad <- !sapply(RL, is.data.table); if (any(bad)) { print(RL[which(bad)[1]]); stop(sum(bad), " nodes failed") }
R <- merge(rbindlist(RL), G, by = "node"); fwrite(R[, lapply(.SD, function(x) if (is.double(x)) signif(x, 6) else x)], file.path(OUT, "suncor_placebo_grid.csv"))
SETS <- list("all clean nodes" = quote(clean), "clean, CM2 and CM8 distances matched" = quote(clean & m_cm2_cm8), "CM2 and CM8 distances matched, near a known source (not a placebo)" = quote(!clean & m_cm2_cm8),
  "clean, two nearest sites at matched distances" = quote(clean & m_nearest2), "clean, median site distance matched" = quote(clean & m_median))
qn <- function(x, p) if (length(x)) quantile(x, p, names = FALSE) else NA_real_
SM <- rbindlist(lapply(names(SETS), function(n) rbindlist(lapply(c("point", "fence"), function(sh) { x <- R[shape == sh & eval(SETS[[n]]) & is.finite(Q_tpy) & n_sites >= 3]$Q_tpy; q0 <- REAL[shape == sh]$Q_tpy
  data.table(shape = sh, node_set = n, nodes = length(x), placebo_median = qn(x, .5), placebo_p95 = qn(x, .95), placebo_max = if (length(x)) max(x) else NA_real_, suncor_estimate = q0, suncor_percentile = if (length(x)) 100*mean(x < q0) else NA_real_) }))))
nk <- names(SM)[sapply(SM, is.double)]; fwrite(copy(SM)[, (nk) := lapply(.SD, signif, 3), .SDcols = nk], file.path(OUT, "suncor_placebo.csv"))   # table rounded to 3 digits; key_numbers keep full precision (21 Dec 2026: 6.846 was stored as 6.85 and rounded again to 6.9); options(width = 220); print(SM)
X <- R[clean == TRUE & is.finite(Q_tpy) & n_sites >= 3]; X[, set := fifelse(m_nearest2, "two nearest sites at Suncor's distances", "other clean nodes")][, shape := factor(shape, c("point", "fence"), c("Point, 20 m", "Fence area, 3 m"))]
RV <- copy(REAL)[, shape := factor(shape, c("point", "fence"), levels(X$shape))]
g <- ggplot(X, aes(Q_tpy, fill = set)) + geom_histogram(bins = 30, colour = "white", linewidth = .2) + geom_vline(data = RV, aes(xintercept = Q_tpy), colour = "#b2182b", linewidth = 1) + facet_wrap(~ shape, scales = "free_x") + scale_x_log10() +
  scale_fill_manual(values = c("two nearest sites at Suncor's distances" = "#2171b5", "other clean nodes" = "#9ecae1"), name = NULL) + labs(x = expression("Estimate at a fictitious source (t " * H[2]*S ~ yr^-1 * ")"), y = "Grid nodes", caption = "Red: the real Suncor estimate with the same geometry.") + theme_bw(base_size = 12) + theme(legend.position = "bottom")
ggsave(file.path(OUT, "suncor_placebo.png"), g, width = 9, height = 4.6, dpi = 300)
z <- function(sh, n, k) SM[shape == sh & node_set == n][[k]]; KV <- list(suncor_point_tpy = REAL$Q_tpy[1], suncor_fence_tpy = REAL$Q_tpy[2])
for (sh in c("point", "fence")) for (n in c("all clean nodes", "clean, CM2 and CM8 distances matched", "clean, two nearest sites at matched distances", "clean, median site distance matched")) { a <- paste(sh, c("all", "cm2cm8", "nearest2", "median")[match(n, names(SETS)[c(1, 2, 4, 5)])], sep = "_")
  KV[[paste0(a, "_n")]] <- z(sh, n, "nodes"); if (z(sh, n, "nodes") > 0) for (k in c("placebo_median", "placebo_p95", "suncor_percentile")) KV[[paste(a, k, sep = "_")]] <- z(sh, n, k) }
do.call(record, c(list("suncor_placebo"), KV)); cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
