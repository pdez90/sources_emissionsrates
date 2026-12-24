# Step 175: main-text Figure 2 "representativeness" (owner's review, 24 Dec 2026: fewer main figures), results/paper_figs/ms_fig2_representativeness.png.
# One figure from the two figures it replaces, with the same data and styling and no new numbers:
#  A, B  = ms_fig2_stagnation A, B (step 152: H2S share by wind regime; daily cycle of observed H2S with HRRR boundary-layer height)
#  C, D, E = ms_fig3_sampling A, B, C (step 168: campaign length vs agreement; ten-day weekday-daytime campaigns; peak-selection inflation)
# Reads only the panel CSVs those steps write (ms_fig2_stagnation_panel_a/b.csv, ms_fig3_panel_a/b/c.csv), so it must run after 152 and 168.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs"); rf <- function(f) fread(file.path(FIG, f))
F2a <- rf("ms_fig2_stagnation_panel_a.csv"); HB <- rf("ms_fig2_stagnation_panel_b.csv"); A <- rf("ms_fig3_panel_a.csv"); B <- rf("ms_fig3_panel_b.csv"); C <- rf("ms_fig3_panel_c.csv")
COL <- c(stagnation = "#b2182b", transport = "#2166ac", `missing wind` = "grey60", variable = "grey85")
DES <- c(daytime = "weekday daytime", night = "night only", random = "random hours", seasonal = "one block per season", triggered = "triggered (>= 5 ppb)")
COLS <- c(daytime = "#a6761d", night = "#2166ac", random = "grey30", seasonal = "#e7298a", triggered = "#7570b3")
BS <- B[is.finite(ratio) & ratio > 0, .(n = .N, median = median(ratio), p05 = quantile(ratio, .05), p95 = quantile(ratio, .95))]
stopifnot(abs(round(BS$median, 2) - load_keys()$virtual_campaigns$day10_zr_median) < 0.006)
ttl <- function(l, t, q = NULL) { mtext(paste0(l, "  ", t), adj = 0, font = 2, cex = 0.7, line = if (is.null(q)) 0.6 else 1.4); if (!is.null(q)) mtext(q, adj = 0, font = 3, cex = 0.6, line = 0.4) }
png(file.path(FIG, "ms_fig2_representativeness.png"), width = 3300, height = 2500, res = 300, family = "sans")
layout(matrix(c(1, 1, 1, 2, 2, 2, 3, 3, 4, 4, 5, 5), 2, byrow = TRUE), heights = c(1.15, 1)); par(mgp = c(2.3, 0.6, 0), las = 1, cex = 0.75)
# A
par(mar = c(4, 4.2, 3, 1)); rg <- c("stagnation", "transport", "missing wind", "variable"); M <- dcast(F2a, regime ~ measure, value.var = "share"); M <- M[match(rg, regime)]
M <- M[, c("regime", "hours", "cumulative enhancement", "top 5% hours", "top 1% hours"), with = FALSE]
barplot(as.matrix(M[, -1])*100, col = COL[rg], border = NA, ylab = "share (%)", ylim = c(0, 100), xlim = c(0, 6.6), names.arg = c("hours", "cumulative\nenhancement", "top 5%\nhours", "top 1%\nhours"), cex.names = 0.85, padj = 0.5)
legend("right", rg, fill = COL[rg], border = NA, bty = "n", cex = 0.85); ttl("A", "Where the H2S enhancement falls, by wind regime", "measured, Apr-Dec 2025, 8 primary sites")
# B
par(mar = c(4, 4.2, 3, 4.2)); plot(HB$hr, HB$observed*100, type = "l", lwd = 2, ylim = c(min(HB$observed*100), max(HB$observed*100)*1.3), xlab = "hour (MST)", ylab = "observed H2S, share of the day's total (%)", xaxt = "n"); axis(1, seq(0, 23, 3)); abline(h = 100/24, lty = 3, col = "grey50")
par(new = TRUE); plot(HB$hr, HB$hpbl_median_m, type = "n", axes = FALSE, xlab = "", ylab = "", ylim = c(0, max(HB$hpbl_q75_m)*1.3))
polygon(c(HB$hr, rev(HB$hr)), c(HB$hpbl_q25_m, rev(HB$hpbl_q75_m)), col = adjustcolor("#2166ac", 0.15), border = NA); lines(HB$hr, HB$hpbl_median_m, lwd = 2, col = "#2166ac")
axis(4, col.axis = "#2166ac"); mtext("boundary-layer height (m, HRRR)", 4, 2.6, col = "#2166ac", las = 0, cex = 0.75)
legend("top", c("observed H2S (8 primary sites)", "boundary-layer height (HRRR model analysis), median and IQR"), col = c("black", "#2166ac"), lwd = 2, bty = "n", cex = 0.8)
ttl("B", "Daily cycle of H2S and boundary-layer height", "measured H2S, 2025; HRRR analysis")
# C
par(mar = c(4, 4.2, 3, 1)); DD <- sort(unique(A$D)); plot(NA, xlim = range(DD), ylim = c(0, 100), log = "x", xaxt = "n", xlab = "campaign length (days, log scale)", ylab = "% of campaigns within 50% of full-year estimate"); axis(1, DD)
for (d in names(DES)) { z <- A[design == d]; lines(z$D, 100*z$within_50pct, type = "b", pch = 16, col = COLS[d], lwd = 2) }
legend("bottomright", DES, col = COLS, lwd = 2, pch = 16, bty = "n", cex = 0.75); ttl("C", "Agreement with the full-year estimate", "campaigns drawn from measured 2025 data")
# D
br <- 10^seq(-2, 2.5, by = 0.125); x <- pmin(pmax(B$ratio[is.finite(B$ratio) & B$ratio > 0], min(br)), max(br))
h <- hist(log10(x), breaks = log10(br), plot = FALSE); plot(h, col = "grey80", border = "white", main = "", xaxt = "n", xlab = "estimate / full-year estimate (log scale)", ylab = "campaigns", ylim = c(0, max(h$counts)*1.3))
axis(1, log10(c(0.01, 0.1, 0.5, 1, 2, 10, 100)), c("0.01", "0.1", "0.5", "1", "2", "10", "100")); abline(v = 0, lwd = 1.5)
abline(v = log10(c(BS$median, BS$p05, BS$p95)), lty = c(2, 3, 3), col = "#a6761d", lwd = 1.5)
legend("topright", c(sprintf("median %.2f", BS$median), sprintf("5th-95th %.2f-%.2f", BS$p05, BS$p95), sprintf("%d campaigns", BS$n)), col = c("#a6761d", "#a6761d", NA), lty = c(2, 3, NA), lwd = 1.5, bg = "white", box.col = "white", cex = 0.7)
ttl("D", "Ten-day weekday-daytime campaigns", "measured data")
# E
xp <- seq_len(nrow(C)); plot(NA, xlim = c(0.5, nrow(C) + 0.5), ylim = c(1, 400), log = "y", xaxt = "n", xlab = "", ylab = "peak-based estimate / true rate (log scale)"); axis(1, xp, labels = FALSE)
abline(h = 1, lwd = 1.5); FC <- c("#d95f02", "#1b9e77", "#1b9e77"); segments(xp, C$p05, xp, C$p95, lwd = 3, col = adjustcolor(FC, 0.6)); points(xp, C$inflation_median, pch = 19, cex = 1.4, col = FC)
mtext(C$label, 1, line = 0.9, at = xp, col = FC, cex = 0.64, padj = 0.5)
text(xp + 0.12, C$inflation_median, sprintf("%.0f", C$inflation_median), adj = 0, cex = 0.85); legend("topleft", c("median", "5th-95th percentile", "no bias"), pch = c(19, NA, NA), lty = c(NA, 1, 1), lwd = c(NA, 3, 1.5), col = c("black", "grey40", "black"), bty = "n", cex = 0.75)
ttl("E", "Peak selection inflates mobile estimates", "simulated, known rate"); dev.off()
cat("wrote ms_fig2_representativeness.png\n")
