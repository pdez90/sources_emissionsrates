# Step 153: central Figure 4 of the manuscript (detection, quantification and attribution), results/paper_figs/ms_fig4_attribution.png, with the plotted values
# as ms_fig4_panel_<a-f>.csv. Reads results only.
#  A  Hite estimate (2025, transport, rolling 10th-percentile background) against fictitious sources at Hite's distances (step 65, 98 nodes)
#  B  Suncor estimate (point, 20 m) against fictitious sources matched on the two nearest sites' distances (step 137, 25 nodes)
#  C  Simulated years with Suncor at zero (Hite 21): estimate and day-block bootstrap interval, sorted, with the calibrated threshold (step 150)
#  D  Power to detect Suncor against its true rate, one curve per Hite rate (primary statistic, threshold from each Hite rate's own null; step 148)
#  E  Share of simulated years in which the primary single-facility ratio estimates rank the larger facility correctly (step 148)
#  F  Observed mean transport enhancement by site against the six scenarios (5-95% of simulated years; step 148)
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs"); rd <- function(...) fread(file.path(RESULTS, ...)); K <- load_keys(); w <- function(d, k) fwrite(d, file.path(FIG, sprintf("ms_fig4_panel_%s.csv", k)))
A1 <- rd("background", "background_real_placebos.csv")[dm == TRUE & method == "q10_6h" & is.finite(Q), .(node, Q)]; hite_real <- K$background_methods$real_q10_6h
B1 <- rd("placebo", "suncor_placebo_grid.csv")[shape == "point" & clean == TRUE & m_nearest2 == TRUE & n_sites >= 3 & is.finite(Q_tpy), .(node, Q = Q_tpy)]; sun_real <- K$suncor_placebo$suncor_point_tpy
C1 <- rd("zero_interval", "rows.csv.gz")[(is.na(test) | test == "") & h == 21 & s == 0 & enh == "q10" & est == "ratio" & how == "median", .(rep, value, lo, hi)][order(value)][, k := .I]
th141 <- rd("scenario_test", "detection_limits.csv")[h == 21 & variant == "grid" & stat == "sun"]$threshold_own
D1 <- rd("scenario_test", "detection_curves.csv")[variant == "grid" & stat == "sun", .(h, s, power = power_own)]
E1 <- rd("ranking", "ranking_both_directions.csv")[estimator == "single-facility (network median ratio)" & truth == "point", .(bg, assumed, hite_tpy, suncor_tpy, years, refinery_named_larger, share = refinery_named_larger/years)][order(bg, assumed, suncor_tpy/hite_tpy)]   # step 162
FT <- rd("scenario_test", "scenario_feature_table.csv")[geom == "point" & grepl("^mean_", feature)][, site := sub("mean_", "", feature)]
w(cbind(A1, hite_estimate = hite_real), "a"); w(cbind(B1, suncor_estimate = sun_real), "b"); w(cbind(C1, threshold = th141), "c"); w(D1, "d"); w(E1, "e"); w(FT, "f")
png(file.path(FIG, "ms_fig4_attribution.png"), width = 3300, height = 2200, res = 300, family = "sans"); par(mfrow = c(2, 3), mar = c(4, 4.2, 2.2, 1), mgp = c(2.3, 0.6, 0), las = 1, cex = 0.75)
hp <- function(x, real, lab, xl, col) { br <- pretty(c(0, max(x, real)*1.05), 20); hist(x, breaks = br, col = "grey80", border = "white", main = "", xlab = xl, ylab = "fictitious sources")
  abline(v = real, col = col, lwd = 2.5); abline(v = quantile(x, c(.5, .95)), lty = c(2, 3), col = "grey30"); legend("topright", c(lab, "median", "95th percentile"), col = c(col, "grey30", "grey30"), lty = c(1, 2, 3), lwd = c(2.5, 1, 1), bty = "n", cex = 0.8) }
hp(A1$Q, hite_real, sprintf("Hite estimate %.1f", hite_real), "estimate (t/yr), 98 nodes at Hite's distances", "#d95f02"); mtext("A  Wastewater plant vs fictitious sources", adj = 0, font = 2, cex = 0.7, line = 0.6)
hp(B1$Q, sun_real, sprintf("Suncor estimate %.1f", sun_real), "estimate (t/yr), 25 nodes at Suncor's distances", "#1b9e77"); mtext("B  Refinery vs fictitious sources", adj = 0, font = 2, cex = 0.7, line = 0.6)
plot(C1$k, C1$value, ylim = c(0, max(C1$hi, th141)*1.05), pch = 16, cex = 0.25, xlab = "simulated years with no refinery emission (sorted)", ylab = "Suncor estimate (t/yr)")
segments(C1$k, C1$lo, C1$k, C1$hi, col = adjustcolor("#1b9e77", 0.25)); points(C1$k, C1$value, pch = 16, cex = 0.25); abline(h = 0, lwd = 1.5); abline(h = th141, lty = 2, col = "#b2182b")
legend("topleft", c("estimate and 95% bootstrap interval", sprintf("calibrated threshold %.1f (5%% false positives)", th141)), col = c("#1b9e77", "#b2182b"), lty = c(1, 2), bty = "n", cex = 0.8); mtext("C  True refinery rate zero", adj = 0, font = 2, cex = 0.7, line = 0.6)
HH <- sort(unique(D1$h)); pal <- colorRampPalette(c("#fdae61", "#d7191c", "#2c7bb6"))(length(HH))
plot(NA, xlim = c(0, 60), ylim = c(0, 1), xlab = "true refinery H2S (t/yr)", ylab = "probability of detection"); abline(h = 0.8, lty = 3, col = "grey50")
for (i in seq_along(HH)) { z <- D1[h == HH[i]][order(s)]; lines(z$s, z$power, col = pal[i], lwd = 2) }; legend("bottomright", paste("Hite", HH, "t/yr"), col = pal, lwd = 2, bty = "n", cex = 0.75); mtext("D  Detection depends on the plant's emissions", adj = 0, font = 2, cex = 0.7, line = 0.6)
E1[, ratio := suncor_tpy/hite_tpy]; RX <- sort(unique(E1$ratio)); xp <- seq_along(RX)
plot(NA, xlim = c(0.7, length(RX) + 0.3), ylim = c(0, 100), xaxt = "n", xlab = "true refinery : Hite H2S (t/yr)", ylab = "% of years refinery named larger"); axis(1, xp, sprintf("%g : %g", E1[match(RX, ratio)]$suncor_tpy, E1[match(RX, ratio)]$hite_tpy), cex.axis = 0.75)
rect(length(RX) - 0.5, -5, length(RX) + 0.5, 105, col = "grey92", border = NA); lines(xp, ifelse(RX > 1, 100, 0), col = "grey40", lty = 3, lwd = 1.5, type = "s")
for (b in c("model", "real")) for (g in c("point", "fence")) { z <- E1[bg == b & assumed == g][order(ratio)]; lines(match(z$ratio, RX), 100*z$share, type = "b", pch = if (g == "point") 16 else 17, col = if (g == "point") "#2166ac" else "#b2182b", lty = if (b == "model") 1 else 2, lwd = 2) }
legend("topleft", c("refinery assumed a point", "refinery assumed its fence area", "modelled background", "real background", "always correct"), col = c("#2166ac", "#b2182b", "grey20", "grey20", "grey40"), pch = c(16, 17, NA, NA, NA), lty = c(NA, NA, 1, 2, 3), lwd = 2, bty = "n", cex = 0.6)
text(length(RX), 50, "refinery\nlarger", cex = 0.6, col = "grey35")
mtext("E  Ranking, single-facility estimator (n = 500 years per point)", adj = 0, font = 2, cex = 0.7, line = 0.6)
st <- unique(FT$site); SC <- c("A", "B", "C", "D", "E", "F"); x0 <- seq_along(st); off <- seq(-0.3, 0.3, length.out = 6); cl <- c("#d95f02", "#e6ab02", "#66a61e", "#1b9e77", "#7570b3", "grey50")
plot(NA, xlim = c(0.5, length(st) + 0.5), ylim = c(0, max(FT$observed, FT$sim_p95)*1.05), xaxt = "n", xlab = "", ylab = "mean transport-hour enhancement (ppb)"); axis(1, x0, st, cex.axis = 0.8)
for (k in seq_along(SC)) { z <- FT[scen == SC[k]][match(st, site)]; segments(x0 + off[k], z$sim_p05, x0 + off[k], z$sim_p95, col = cl[k], lwd = 2) }
points(x0, FT[scen == "A"][match(st, site)]$observed, pch = 18, cex = 1.6); legend("topleft", c("observed", "A 21/0", "B 21/7.7", "C 15/15", "D 5/20", "E 0/21", "F 0/0"), pch = c(18, rep(NA, 6)), lty = c(NA, rep(1, 6)), lwd = 2, col = c("black", cl), bty = "n", cex = 0.65, ncol = 2)
mtext("F  No scenario reproduces the observations", adj = 0, font = 2, cex = 0.7, line = 0.6); dev.off(); cat("wrote ms_fig4_attribution.png\n")
