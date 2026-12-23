# Step 153: SI Figure S2, tests of the refinery signal, results/paper_figs/figS2_refinery_tests.png, with the plotted values as figS2_panel_<a-c>.csv.
# Reads results only. (The placebo panels are in main-text Figure 4, step 152; the ranking panel is in Figure 5, step 169.)
#  A  Simulated years with the refinery at zero (Hite 21): estimate and 95% day-block bootstrap interval, sorted, with the calibrated threshold (step 150)
#  B  Power to detect the refinery against its true rate, one curve per Hite rate (primary statistic, threshold from each Hite rate's own null; step 148)
#  C  Observed mean transport enhancement by site against the six scenarios (5-95% of simulated years; step 148)
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs"); rd <- function(...) fread(file.path(RESULTS, ...)); K <- load_keys(); w <- function(d, k) fwrite(d, file.path(FIG, sprintf("figS2_panel_%s.csv", k)))
C1 <- rd("zero_interval", "rows.csv.gz")[(is.na(test) | test == "") & h == 21 & s == 0 & enh == "q10" & est == "ratio" & how == "median", .(rep, value, lo, hi)][order(value)][, k := .I]
th141 <- rd("scenario_test", "detection_limits.csv")[h == 21 & variant == "grid" & stat == "sun"]$threshold_own
D1 <- rd("scenario_test", "detection_curves.csv")[variant == "grid" & stat == "sun", .(h, s, power = power_own)]
FT <- rd("scenario_test", "scenario_feature_table.csv")[geom == "point" & grepl("^mean_", feature)][, site := sub("mean_", "", feature)]
w(cbind(C1, threshold = th141), "a"); w(D1, "b"); w(FT, "c")
png(file.path(FIG, "figS2_refinery_tests.png"), width = 3300, height = 1150, res = 300, family = "sans"); par(mfrow = c(1, 3), mar = c(4, 4.2, 2.2, 1), mgp = c(2.3, 0.6, 0), las = 1, cex = 0.75)
plot(C1$k, C1$value, ylim = c(0, max(C1$hi, th141)*1.05), pch = 16, cex = 0.25, xlab = "simulated years with no refinery emission (sorted)", ylab = "refinery estimate (t/yr)")
segments(C1$k, C1$lo, C1$k, C1$hi, col = adjustcolor("#1b9e77", 0.25)); points(C1$k, C1$value, pch = 16, cex = 0.25); abline(h = 0, lwd = 1.5); abline(h = th141, lty = 2, col = "#b2182b")
legend("topleft", c("estimate and 95% day-block bootstrap interval", sprintf("calibrated threshold %.1f (5%% false positives)", th141)), col = c("#1b9e77", "#b2182b"), lty = c(1, 2), bty = "n", cex = 0.8); mtext("A  True refinery rate zero (simulated years)", adj = 0, font = 2, cex = 0.7, line = 0.6)
HH <- sort(unique(D1$h)); pal <- colorRampPalette(c("#fdae61", "#d7191c", "#2c7bb6"))(length(HH))
plot(NA, xlim = c(0, 60), ylim = c(0, 1), xlab = "true refinery H2S (t/yr)", ylab = "probability of detection"); abline(h = 0.8, lty = 3, col = "grey50")
for (i in seq_along(HH)) { z <- D1[h == HH[i]][order(s)]; lines(z$s, z$power, col = pal[i], lwd = 2) }; legend("bottomright", paste("wastewater plant", HH, "t/yr"), col = pal, lwd = 2, bty = "n", cex = 0.75); mtext("B  Detection depends on the plant's emissions (simulated)", adj = 0, font = 2, cex = 0.7, line = 0.6)
st <- unique(FT$site); SC <- c("A", "B", "C", "D", "E", "F"); x0 <- seq_along(st); off <- seq(-0.3, 0.3, length.out = 6); cl <- c("#a6761d", "#e6ab02", "#66a61e", "#e7298a", "#7570b3", "grey45")
plot(NA, xlim = c(0.5, length(st) + 0.5), ylim = c(0, max(FT$observed, FT$sim_p95)*1.05), xaxt = "n", xlab = "", ylab = "mean transport-hour enhancement (ppb)"); axis(1, x0, st, cex.axis = 0.8)
for (k in seq_along(SC)) { z <- FT[scen == SC[k]][match(st, site)]; segments(x0 + off[k], z$sim_p05, x0 + off[k], z$sim_p95, col = cl[k], lwd = 2) }
points(x0, FT[scen == "A"][match(st, site)]$observed, pch = 18, cex = 1.6); legend("topleft", c("observed (measured 2025)", "simulated, plant/refinery t/yr:", "A 21/0", "B 21/7.7", "C 15/15", "D 5/20", "E 0/21", "F 0/0"), pch = c(18, rep(NA, 7)), lty = c(NA, NA, rep(1, 6)), lwd = 2, col = c("black", NA, cl), bty = "n", cex = 0.62, ncol = 2)
mtext("C  No scenario reproduces the observations", adj = 0, font = 2, cex = 0.7, line = 0.6); dev.off(); cat("wrote figS2_refinery_tests.png\n")
