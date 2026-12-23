# Step 169: main-text Figure 5 (why attribution can be confidently wrong), results/paper_figs/ms_fig5_attribution.png, with the plotted values as
# ms_fig5_panel_<a-d>.csv. Reads results only (no new simulation). Intervals are 95% day-block bootstrap intervals throughout.
#  A  Zero-emission ladder (step 165, 500 simulated years per stage, no refinery emission): share of intervals for the refinery lying wholly above zero, and
#     share excluding zero on either side, at each stage R0-R8.
#  B  True versus median recovered refinery H2S (unconstrained joint fit, wastewater plant at 21 t/yr) for the six background treatments, modelled and
#     observed (shifted 2025) backgrounds, with the 1:1 line (step 167, 500 years per point).
#  C  Achieved coverage of the true rates by the nominal 95% intervals at refinery 7.7 / plant 21 t/yr, by treatment and background (step 167).
#  D  Share of simulated years naming the wrong facility as larger (refinery truly a point source), by estimator, background and assumed refinery
#     geometry, for three cases with the plant larger and one with the refinery larger (step 162, 500 years per point).
# Also records the step-160 check behind the wording "wholly above zero": with the plant at 21 and the refinery at 0, the number of the 500 years
# per geometry variant whose interval lies wholly above zero and wholly below zero.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs"); rd <- function(...) fread(file.path(RESULTS, ...)); w <- function(d, k) fwrite(d, file.path(FIG, sprintf("ms_fig5_panel_%s.csv", k)))
TR <- c(q6 = "6-h rolling 10th percentile", q24 = "24-h rolling 10th percentile", hod = "hour-of-day adjustment", hodm = "hour-of-day x month adjustment",
  met = "meteorology-dependent", upwind = "simultaneous upwind monitors")
TC <- c(q6 = "grey30", q24 = "grey65", hod = "#e6ab02", hodm = "#e7298a", met = "#66a61e", upwind = "#7570b3")
RUNG <- c(R0 = "constant background,\nindependent noise", R1 = "+ 6-h background\nremoval", R2 = "+ correlated noise,\nsite offsets", R3 = "+ reporting\n(floor, 1-h mean)",
  R4 = "+ daily background\ncycle", R5 = "+ asphalt plants", R6 = "+ transport and\ndispersion error", R7 = "+ wastewater plant\n21 t/yr", R8 = "observed\nbackground")
A <- rd("zero_emission_ladder", "ladder_summary.csv")[, .(rung, what, n, pct_excl0_above, pct_excl0)][match(names(RUNG), rung)]
BT <- rd("background_treatments", "rows.csv.gz")
B <- BT[h == 21, .(median_refinery = median(ols_sun), n = .N), by = .(bg, treatment, s)][order(bg, treatment, s)]
SU <- rd("background_treatments", "summary.csv")[estimator == "ols"]
C <- SU[, .(bg, treatment, cover_refinery = cover_sun_h21s7.7, cover_plant = cover_hite_h21s7.7)]
D <- rd("ranking", "ranking_both_directions.csv")[truth == "point"][, `:=`(case = sprintf("%g : %g", hite_tpy, suncor_tpy), share_wrong = wrong/years)][order(estimator, bg, assumed, refinery_truly_larger, suncor_tpy)]
w(A, "a"); w(B, "b"); w(C, "c"); w(D, "d")
# step-160 wording check
U <- rd("unconstrained_joint", "sim_rows.csv.gz")[h == 21 & s == 0, .(years = .N, wholly_above = sum(ols_lo > 0), wholly_below = sum(ols_hi < 0)), by = .(geom, sources)]
print(U)
record("ms_fig5_attribution", step160_h21s0_years = sum(U$years), step160_h21s0_wholly_above = sum(U$wholly_above), step160_h21s0_wholly_below = sum(U$wholly_below),
  ladder_R0_excl0 = A[rung == "R0"]$pct_excl0, ladder_R0_above = A[rung == "R0"]$pct_excl0_above, ladder_R4_above = A[rung == "R4"]$pct_excl0_above,
  cover_refinery_min = min(C$cover_refinery), cover_refinery_max = max(C$cover_refinery), cover_plant_min = min(C$cover_plant), cover_plant_max = max(C$cover_plant))
png(file.path(FIG, "ms_fig5_attribution.png"), width = 3300, height = 2700, res = 300, family = "sans")
layout(matrix(c(1, 1, 2, 2, 3, 3, 4, 5), 2, byrow = TRUE)); par(oma = c(1.2, 0, 0, 0), mgp = c(2.3, 0.6, 0), las = 1, cex = 0.75)
# A
par(mar = c(6.8, 4.2, 2.2, 1)); M <- rbind(A$pct_excl0_above, A$pct_excl0 - A$pct_excl0_above)*100
bp <- barplot(M, col = c("#1b9e77", "#a8dcc9"), border = NA, ylim = c(0, 105), ylab = "% of years, refinery truly zero", names.arg = rep("", nrow(A)))
text(bp, -4, A$rung, xpd = TRUE, font = 2, cex = 0.8); text(bp, -9, RUNG, xpd = TRUE, srt = 40, adj = c(1, 1), cex = 0.6); abline(h = 5, lty = 3, col = "grey40")
text(bp, colSums(M) + 3, sprintf("%.1f", colSums(M)), cex = 0.6)
legend("topleft", c("interval wholly above zero", "interval wholly below zero", "nominal 5%"), fill = c("#1b9e77", "#a8dcc9", NA), border = NA, lty = c(NA, NA, 3), col = c(NA, NA, "grey40"), bty = "n", cex = 0.75)
mtext("A  False detection of a refinery that emits nothing", adj = 0, font = 2, cex = 0.75, line = 0.6)
text(mean(bp[1:4]), 45, "simulated years:\ntrue refinery emission = 0 t/yr\nat every stage (R0-R8)", cex = 0.7, font = 3, col = "grey20")
# B
par(mar = c(4, 4.2, 2.2, 1)); SS <- sort(unique(B$s)); plot(NA, xlim = c(0, max(SS)), ylim = c(-3, max(SS)), xlab = "true refinery H2S (t/yr)", ylab = "median recovered refinery H2S (t/yr)")
abline(0, 1, col = "grey40", lty = 3, lwd = 1.5); abline(h = 0, col = "grey80")
for (tr in names(TR)) for (b in c("model", "real")) { z <- B[treatment == tr & bg == b]; lines(z$s, z$median_refinery, type = "b", pch = if (b == "model") 16 else 1, cex = 0.7, col = TC[tr], lty = if (b == "model") 1 else 2, lwd = 1.8) }
legend("topleft", c(TR, "modelled background", "observed 2025 background", "1:1"), col = c(TC, "grey20", "grey20", "grey40"), lty = c(rep(1, 6), 1, 2, 3), pch = c(rep(NA, 6), 16, 1, NA), lwd = 1.8, bty = "n", cex = 0.62)
mtext("B  Recovery of a known refinery rate (simulated; joint fit, plant 21 t/yr)", adj = 0, font = 2, cex = 0.75, line = 0.6)
# C
par(mar = c(4, 12.5, 2.2, 1)); yy <- rev(seq_along(TR)); plot(NA, xlim = c(0, 100), ylim = c(0.5, length(TR) + 0.5), yaxt = "n", xlab = "% of years whose 95% interval covers the true rate", ylab = "")
axis(2, yy, TR, cex.axis = 0.75, tick = FALSE); abline(v = 95, lty = 2, col = "grey30"); off <- c(model = 0.12, real = -0.12)
for (b in c("model", "real")) { z <- C[bg == b][match(names(TR), treatment)]; points(100*z$cover_refinery, yy + off[b], pch = if (b == "model") 19 else 1, col = "#1b9e77", cex = 1.2); points(100*z$cover_plant, yy + off[b], pch = if (b == "model") 17 else 2, col = "#d95f02", cex = 1.2) }
legend(14, length(TR) + 0.45, c("refinery 7.7 t/yr, modelled background", "refinery 7.7 t/yr, observed 2025 background", "plant 21 t/yr, modelled background", "plant 21 t/yr, observed 2025 background", "nominal 95%"), pch = c(19, 1, 17, 2, NA), lty = c(NA, NA, NA, NA, 2),
  col = c("#1b9e77", "#1b9e77", "#d95f02", "#d95f02", "grey30"), bty = "n", cex = 0.65)
mtext("C  Coverage of the true rates (simulated years)", adj = 0, font = 2, cex = 0.75, line = 0.6)
# D
CASES <- c("21 : 5", "21 : 7.7", "21 : 10", "5 : 20"); GC <- c(point = "#2166ac", fence = "#b2182b")
for (est in c("single-facility (network median ratio)", "joint fit")) {
  par(mar = c(7, if (est == "joint fit") 1.5 else 4.2, 2.2, 0.5)); plot(NA, xlim = c(0.7, 4.3), ylim = c(0, 100), xaxt = "n", yaxt = if (est == "joint fit") "n" else "s", xlab = "true plant : refinery H2S (t/yr)", ylab = if (est == "joint fit") "" else "% of years naming the wrong facility as larger")
  axis(1, 1:4, CASES, cex.axis = 0.75); rect(3.5, -5, 4.5, 105, col = "grey92", border = NA); text(4, 97, "refinery\nlarger", cex = 0.6, col = "grey35")
  for (b in c("model", "real")) for (g in c("point", "fence")) { z <- D[estimator == est & bg == b & assumed == g][match(CASES, case)]; lines(1:4, 100*z$share_wrong, type = "b", pch = if (g == "point") 16 else 17, col = GC[g], lty = if (b == "model") 1 else 2, lwd = 1.8) }
  if (est != "joint fit") mtext("D  Wrong facility named larger (simulated years)", adj = 0, font = 2, cex = 0.75, line = 0.6)
  text(0.7, 88, if (est == "joint fit") "joint fit" else "single-facility\n(network median ratio)", adj = c(0, 1), font = 2, cex = 0.7)
  if (est == "joint fit") legend(-0.3, -24, c("refinery assumed a point", "refinery assumed its fence area", "modelled background", "observed 2025 background"), col = c(GC, "grey20", "grey20"), pch = c(16, 17, NA, NA), lty = c(NA, NA, 1, 2), lwd = 1.8, bty = "n", cex = 0.62, ncol = 2, xpd = NA, xjust = 0.5) }
dev.off(); cat("wrote ms_fig5_attribution.png\n")
