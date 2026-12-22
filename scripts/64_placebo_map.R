# Step 64: placebo-source map. A fictitious ground-level point source (3 m) at every node of a ~500 m grid over the CCND
# domain, estimated exactly as Hite's primary number is (30_invert.R Part B, 2025, transport): real 2025 H2S, CM8-scaled
# regional wind, sites CM1-5, CM7, CM8, CM10 (CM6, CM9 out; CM8 masked Q1 2025), instrument gain, the zeros-retained ratio
# with the same dominance filter (the placebo must carry >= 1/0.3 of the modelled Hite + Suncor + asphalt footprint), the
# median over sites and a 300-draw day-block bootstrap. Nodes within 1 km of Hite (either part), Suncor, Phillips 66 or the
# asphalt plants are flagged (their placebo estimate contains the real source), as are nodes within 300 m of a monitor.
# What a placebo "emission" measures: enhancement at the monitors that the known sources (as modelled) and the background
# method leave unexplained, attributed to that node. Hite's own 20.7 t/yr is compared with the distribution over clean nodes.
# Outputs: results/placebo/placebo_grid.csv, placebo_summary.csv; results/paper_figs/placebo_map.{png,csv}. Env: PLACEBO_CORES (10).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files(); source(file.path(REPO, "R", "basemap.R"))
OUT <- file.path(RESULTS, "placebo"); FIG <- file.path(RESULTS, "paper_figs"); for (d in c(OUT, FIG)) dir.create(d, showWarnings = FALSE, recursive = TRUE)
CORES <- as.integer(envpath("PLACEBO_CORES", "10")); T0 <- Sys.time()
P <- load_panel(gases = FALSE)
# frame exactly as 30_invert.R Part B (wind built over 2024-2025), then the 2025 rows
t2 <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
W2 <- regional_wind(P, t2); k25 <- which(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST))
tt <- t2[k25]; U <- W2$U[k25]; V <- W2$V[k25]; sp <- sqrt(U^2 + V^2); hr <- mst_hour(tt); day <- day_of(tt)
enh <- enhancement(P$h2s[match(as.numeric(t2), as.numeric(P$t)), ])[k25, , drop = FALSE]
sites <- setdiff(SITE_LIST, c("CM6", "CM9")); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
cm8q1 <- list(CM8 = !(tt >= as.POSIXct("2025-01-01", tz = TZ_MST) & tt < as.POSIXct("2025-04-01", tz = TZ_MST)))
FPK <- footprints(sites, U, V, hr)                                              # known sources (Hite split, Suncor, asphalt)
hite <- ratio_by_site(enh, FPK, "Hite", base, day, tt, site_mask = cm8q1); hite_ci <- boot_site_median(hite$daily, nb = 300)
HQ <- median(hite$q); cat(sprintf("Hite (check vs 20.68): %.2f t/yr, 95%% %.1f-%.1f, %d sites\n", HQ, hite_ci[1], hite_ci[3], length(hite$q)))

# ---- grid ------------------------------------------------------------------------------------------------------------
DLAT <- 500/110540; DLON <- 500/(111320*cos(39.81*pi/180))
G <- CJ(lat = seq(39.765, 39.850, by = DLAT), lon = seq(-105.005, -104.875, by = DLON)); G[, node := .I]
dmin <- function(lat, lon, pts) min(sapply(pts, function(p) bearing(c(lat, lon), p[1:2])["dist"]))
known <- SOURCES[c("HiteMain", "HiteNorth", "Suncor", "P66", "Trumbull", "DenverRoofing")]
G[, d_known_m := mapply(dmin, lat, lon, MoreArgs = list(pts = known))]
G[, d_hite_m := mapply(dmin, lat, lon, MoreArgs = list(pts = SOURCES[c("HiteMain", "HiteNorth")]))]
G[, d_site_m := mapply(dmin, lat, lon, MoreArgs = list(pts = SITES[sites]))]
dmed <- function(lat, lon) median(sapply(SITES[sites], function(p) bearing(c(lat, lon), p[1:2])["dist"]))
G[, d_med_site_m := mapply(dmed, lat, lon)]
HD <- sum(unlist(HITE_SPLIT)*sapply(c("HiteMain", "HiteNorth"), function(k) dmed(SOURCES[[k]][1], SOURCES[[k]][2])))   # Hite's median distance to the sites
G[, flag := fifelse(d_known_m < 1000, "within 1 km of a known source", fifelse(d_site_m < 300, "within 300 m of a monitor", ""))]
cat("grid nodes:", nrow(G), "clean:", sum(G$flag == ""), "\n")

one <- function(k) {
  SOURCES$Placebo <<- c(G$lat[k], G$lon[k], 3)                                  # footprint() reads the global SOURCES (per forked worker)
  FP <- setNames(lapply(sites, function(s) c(list(Placebo = footprint(s, U, V, hr, list(Placebo = 1))), FPK[[s]])), sites)
  r <- ratio_by_site(enh, FP, "Placebo", base, day, tt, site_mask = cm8q1)
  if (!length(r$q)) return(data.table(node = k, Q_tpy = NA_real_, ci_lo = NA_real_, ci_hi = NA_real_, n_sites = 0L, n_steps = 0))
  ci <- boot_site_median(r$daily, nb = 300)
  data.table(node = k, Q_tpy = median(r$q), ci_lo = ci[1], ci_hi = ci[3], n_sites = length(r$q),
             site_min = min(r$q), site_max = max(r$q), n_days = median(sapply(r$daily, nrow)))
}
RL <- parallel::mclapply(seq_len(nrow(G)), one, mc.cores = CORES, mc.preschedule = TRUE)
bad <- !sapply(RL, is.data.table); if (any(bad)) { print(RL[which(bad)[1]]); stop(sum(bad), " nodes failed") }
R <- rbindlist(RL, fill = TRUE)
G <- merge(G, R, by = "node")
num <- c("Q_tpy", "ci_lo", "ci_hi", "site_min", "site_max"); G[, (num) := lapply(.SD, round, 3), .SDcols = num]
fwrite(G, file.path(OUT, "placebo_grid.csv"))

# ---- summary over clean nodes with an estimate from >= 3 sites ---------------------------------------------------------------
cl <- G[flag == "" & is.finite(Q_tpy) & n_sites >= 3]
pct <- function(x, v) round(100*mean(x < v), 1)
dm <- cl[abs(d_med_site_m/HD - 1) <= 0.3]                                       # distance-matched: median site distance within +/-30% of Hite's
SM <- data.table(quantity = c("Hite estimate (same code; t/yr)", "Hite 95% day-bootstrap", "grid nodes", "clean nodes with >= 3 sites",
                              "placebo median (t/yr)", "placebo 95th percentile", "placebo 99th percentile", "placebo maximum",
                              "Hite percentile among clean placebos", "share of clean placebos > 5 t/yr (%)", "share of clean placebos > 10 t/yr (%)",
                              "share of clean placebos >= Hite (%)", "share of clean placebos whose 95% interval excludes 0 (%)",
                              "flagged nodes near Hite: median placebo (t/yr)", "Hite median distance to the sites (m)",
                              "distance-matched clean nodes (median site distance within 30% of Hite's)", "distance-matched placebo median (t/yr)",
                              "distance-matched placebo 95th percentile", "Hite percentile among distance-matched placebos",
                              "distance-matched share > 5 t/yr (%)", "distance-matched share > 10 t/yr (%)"),
                 value = c(round(HQ, 2), sprintf("%.1f-%.1f", hite_ci[1], hite_ci[3]), nrow(G), nrow(cl),
                           round(median(cl$Q_tpy), 2), round(quantile(cl$Q_tpy, 0.95, names = FALSE), 2), round(quantile(cl$Q_tpy, 0.99, names = FALSE), 2), round(max(cl$Q_tpy), 2),
                           pct(cl$Q_tpy, HQ), round(100*mean(cl$Q_tpy > 5), 1), round(100*mean(cl$Q_tpy > 10), 1), round(100*mean(cl$Q_tpy >= HQ), 1),
                           round(100*mean(cl$ci_lo > 0), 1), round(median(G[d_hite_m < 1000]$Q_tpy, na.rm = TRUE), 2), round(HD), nrow(dm), round(median(dm$Q_tpy), 2),
                           round(quantile(dm$Q_tpy, 0.95, names = FALSE), 2), pct(dm$Q_tpy, HQ), round(100*mean(dm$Q_tpy > 5), 1), round(100*mean(dm$Q_tpy > 10), 1)))
fwrite(SM, file.path(OUT, "placebo_summary.csv")); print(SM)
print(cl[order(-Q_tpy)][1:10, .(lat, lon, Q_tpy, ci_lo, ci_hi, n_sites, d_known_m = round(d_known_m))])

# ---- figure: map + histogram ------------------------------------------------------------------------------------------
fwrite(G[, .(lat, lon, Q_tpy, ci_lo, ci_hi, n_sites, flag)], file.path(FIG, "placebo_map.csv"))
png(file.path(FIG, "placebo_map.png"), width = 3300, height = 1600, res = 300, family = "sans"); layout(matrix(1:2, 1), widths = c(1.6, 1))
par(mar = c(4, 4, 1.5, 8.5), mgp = c(2.2, 0.6, 0), cex.axis = 0.75); asp <- 1/cos(39.81*pi/180)
brk <- c(-Inf, 0.5, 2, 5, 10, 20, 50, Inf); pal <- c("#f7fbff", "#c6dbef", "#9ecae1", "#6baed6", "#fdae6b", "#e6550d", "#a63603")
plot(NA, xlim = range(G$lon) + c(-DLON, DLON)/2, ylim = range(G$lat) + c(-DLAT, DLAT)/2, asp = asp, xlab = "Longitude", ylab = "Latitude",
     main = "a  Placebo-source estimates, 2025 (t/yr)", adj = 0, font.main = 1, cex.main = 0.9); basemap("placebo_map", zoom = 14)
cc <- adjustcolor(pal, 0.75)[findInterval(G$Q_tpy, brk)]; cc[!is.finite(G$Q_tpy)] <- adjustcolor("grey92", 0.6)   # semi-transparent over the base map
rect(G$lon - DLON/2, G$lat - DLAT/2, G$lon + DLON/2, G$lat + DLAT/2, col = cc, border = NA)
fl <- G[flag != ""]; rect(fl$lon - DLON/2, fl$lat - DLAT/2, fl$lon + DLON/2, fl$lat + DLAT/2, col = NA, border = "grey55", lwd = 0.4, density = 12, angle = 45)
for (s in sites) points(SITES[[s]][2], SITES[[s]][1], pch = 21, bg = "#1b6ca8", cex = 0.9)
text(sapply(SITES[sites], `[`, 2), sapply(SITES[sites], `[`, 1), sites, pos = 3, cex = 0.5, offset = 0.3)
for (k in c("HiteMain", "HiteNorth")) points(SOURCES[[k]][2], SOURCES[[k]][1], pch = 23, bg = "#c0392b", cex = 1.4)
points(c(SOURCES$Suncor[2], SOURCES$P66[2], SOURCES$Trumbull[2], SOURCES$DenverRoofing[2]), c(SOURCES$Suncor[1], SOURCES$P66[1], SOURCES$Trumbull[1], SOURCES$DenverRoofing[1]), pch = 22, bg = "grey40", cex = 1)
text(SOURCES$HiteMain[2], SOURCES$HiteMain[1], sprintf("Hite %.1f", HQ), pos = 2, cex = 0.65, col = "#922b21", font = 2)
lb <- c("< 0.5", "0.5-2", "2-5", "5-10", "10-20", "20-50", "> 50")
legend("topright", c(lb, "no estimate", "flagged (near source / monitor)"), fill = c(adjustcolor(pal, 0.75), adjustcolor("grey92", 0.6), NA), density = c(rep(NA, 8), 25), border = "grey40", cex = 0.5, bg = "white", inset = c(-0.33, 0), xpd = TRUE)
par(mar = c(4, 4, 1.5, 1)); lx <- log10(pmax(cl$Q_tpy, 0.05)); hb <- seq(-1.35, 2.25, by = 0.15)
hist(pmin(pmax(lx, min(hb)), max(hb)), breaks = hb, col = "#9ecae1", border = "white", main = "b  Clean placebo nodes vs Hite", adj = 0, font.main = 1, cex.main = 0.9,
     xlab = "Estimated emission (t/yr)", ylab = "Grid nodes", xaxt = "n")
hist(pmin(pmax(log10(pmax(dm$Q_tpy, 0.05)), min(hb)), max(hb)), breaks = hb, col = "#2171b5", border = "white", add = TRUE)
at <- c(0.1, 0.5, 1, 2, 5, 10, 20, 50, 100); axis(1, at = log10(at), labels = at)
abline(v = log10(quantile(cl$Q_tpy, c(0.95, 0.99))), lty = c(2, 3), col = "grey30")
abline(v = log10(HQ), col = "#c0392b", lwd = 2.5); text(log10(HQ), par("usr")[4]*0.93, sprintf("Hite %.1f: %s pct of all,\n%s pct of distance-matched", HQ, SM[quantity == "Hite percentile among clean placebos"]$value,
     SM[quantity == "Hite percentile among distance-matched placebos"]$value), pos = 2, cex = 0.55, col = "#922b21")
legend("left", c("all clean nodes", "distance-matched to Hite", "95th / 99th pct (all)"), fill = c("#9ecae1", "#2171b5", NA), border = c("white", "white", NA),
       lty = c(NA, NA, 2), col = c(NA, NA, "grey30"), cex = 0.5, bty = "n"); dev.off()
record("placebo_map", hite_q = round(HQ, 2), n_clean = nrow(cl), placebo_median = round(median(cl$Q_tpy), 2), placebo_p95 = round(quantile(cl$Q_tpy, 0.95, names = FALSE), 2),
       placebo_p99 = round(quantile(cl$Q_tpy, 0.99, names = FALSE), 2), hite_percentile = pct(cl$Q_tpy, HQ),
       dm_n = nrow(dm), dm_median = round(median(dm$Q_tpy), 2), dm_p95 = round(quantile(dm$Q_tpy, 0.95, names = FALSE), 2), dm_hite_percentile = pct(dm$Q_tpy, HQ),
       dm_fp_gt5 = round(100*mean(dm$Q_tpy > 5), 1), dm_fp_gt10 = round(100*mean(dm$Q_tpy > 10), 1),
       fp_rate_gt5 = round(100*mean(cl$Q_tpy > 5), 1), fp_rate_gt10 = round(100*mean(cl$Q_tpy > 10), 1), share_ge_hite = round(100*mean(cl$Q_tpy >= HQ), 1))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
