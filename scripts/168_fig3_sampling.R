# Step 168: main-text Figure 3 (sampling design), results/paper_figs/ms_fig3_sampling.png, with the plotted values as ms_fig3_panel_<a-c>.csv.
# Reads results only (no new simulation).
#  A  Share of virtual campaigns whose Hite H2S estimate (zeros-retained ratio) lies within 50% of the full-record 2025 estimate, against campaign
#     length, for each sampling design (step 75, 500 campaigns per design and length, real 2025 record): weekday daytime (08-18 MST, consecutive
#     weekdays), night only (18-06), random hours (D x 24 h drawn across the year), one block per season, triggered (5-min steps with any site >= 5 ppb).
#  B  Distribution of the ten-day weekday-daytime estimate relative to the full-record estimate (step 75), log scale, with the median and 5th-95th percentiles.
#  C  Peak-selection inflation (estimate / true rate) of the peak-based mobile chain: median and 5th-95th percentiles over simulated campaigns
#     (step 85: Hite H2S from step 55 model M3, refinery H2S and refinery benzene, 20 simulated campaigns each).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs"); rd <- function(...) fread(file.path(RESULTS, ...)); w <- function(d, k) fwrite(d, file.path(FIG, sprintf("ms_fig3_panel_%s.csv", k)))
DES <- c(daytime = "weekday daytime", night = "night only", random = "random hours", seasonal = "one block per season", triggered = "triggered (>= 5 ppb)")
COLS <- c(daytime = "#a6761d", night = "#2166ac", random = "grey30", seasonal = "#e7298a", triggered = "#7570b3")   # plant orange / refinery green kept for the facilities
A <- rd("virtual_campaigns", "campaign_summary.csv")[case == "real" & estimator == "zr", .(design, D, n_valid, share_no_estimate, within_50pct, median_ratio, p05, p95)][order(design, D)]
B <- rd("virtual_campaigns", "campaigns_all.csv.gz")[case == "real" & design == "daytime" & D == 10, .(camp, zr, full_record_est)][, ratio := zr/full_record_est]
BS <- B[is.finite(ratio) & ratio > 0, .(n = .N, median = median(ratio), p05 = quantile(ratio, .05), p95 = quantile(ratio, .95))]
C <- rd("suncor_peak", "suncor_peak_inflation.csv")[estimator == "peak"][, label := c(`H2S (Hite, step 55 M3)` = "wastewater plant\nH2S", H2S = "refinery\nH2S", benzene = "refinery\nbenzene")[pollutant]]
C <- C[match(c("wastewater plant\nH2S", "refinery\nH2S", "refinery\nbenzene"), label)]
w(A, "a"); w(B, "b"); w(C, "c")
# the plotted 10-day summary must match the step-75 table and keys (stop rather than plot something different)
S10 <- A[design == "daytime" & D == 10]; K <- load_keys()$virtual_campaigns
stopifnot(abs(BS$median - S10$median_ratio) < 0.01, abs(BS$p05 - S10$p05) < 0.01, abs(BS$p95 - S10$p95) < 0.01, abs(round(BS$median, 2) - K$day10_zr_median) < 0.006)
png(file.path(FIG, "ms_fig3_sampling.png"), width = 3300, height = 1150, res = 300, family = "sans"); par(mfrow = c(1, 3), mar = c(4, 4.2, 3, 1), mgp = c(2.3, 0.6, 0), las = 1, cex = 0.75)
DD <- sort(unique(A$D)); plot(NA, xlim = range(DD), ylim = c(0, 100), log = "x", xaxt = "n", xlab = "campaign length (days, log scale)", ylab = "% of campaigns within 50% of full-year estimate"); axis(1, DD)
for (d in names(DES)) { z <- A[design == d]; lines(z$D, 100*z$within_50pct, type = "b", pch = 16, col = COLS[d], lwd = 2) }
legend("bottomright", DES, col = COLS, lwd = 2, pch = 16, bty = "n", cex = 0.75); mtext("A  Agreement with the full-year estimate", adj = 0, font = 2, cex = 0.7, line = 1.4); mtext("campaigns drawn from measured 2025 data", adj = 0, font = 3, cex = 0.6, line = 0.4)
br <- 10^seq(-2, 2.5, by = 0.125); x <- pmin(pmax(B$ratio[is.finite(B$ratio) & B$ratio > 0], min(br)), max(br))
h <- hist(log10(x), breaks = log10(br), plot = FALSE); plot(h, col = "grey80", border = "white", main = "", xaxt = "n", xlab = "estimate / full-year estimate (log scale)", ylab = "campaigns", ylim = c(0, max(h$counts)*1.3))
axis(1, log10(c(0.01, 0.1, 0.5, 1, 2, 10, 100)), c("0.01", "0.1", "0.5", "1", "2", "10", "100")); abline(v = 0, lwd = 1.5)
abline(v = log10(c(BS$median, BS$p05, BS$p95)), lty = c(2, 3, 3), col = "#a6761d", lwd = 1.5)
legend("topright", c(sprintf("median %.2f", BS$median), sprintf("5th-95th %.2f-%.2f", BS$p05, BS$p95), sprintf("%d campaigns", BS$n)), col = c("#a6761d", "#a6761d", NA), lty = c(2, 3, NA), lwd = 1.5, bg = "white", box.col = "white", cex = 0.7)
mtext("B  Ten-day weekday-daytime campaigns", adj = 0, font = 2, cex = 0.7, line = 1.4); mtext("measured data", adj = 0, font = 3, cex = 0.6, line = 0.4)
xp <- seq_len(nrow(C)); plot(NA, xlim = c(0.5, nrow(C) + 0.5), ylim = c(1, 400), log = "y", xaxt = "n", xlab = "", ylab = "peak-based estimate / true rate (log scale)"); axis(1, xp, labels = FALSE)
abline(h = 1, lwd = 1.5); FC <- c("#d95f02", "#1b9e77", "#1b9e77"); segments(xp, C$p05, xp, C$p95, lwd = 3, col = adjustcolor(FC, 0.6)); points(xp, C$inflation_median, pch = 19, cex = 1.4, col = FC)
axis(1, xp, rep("", length(xp)), col.ticks = NA); mtext(C$label, 1, line = 0.9, at = xp, col = FC, cex = 0.64, padj = 0.5)
text(xp + 0.12, C$inflation_median, sprintf("%.0f", C$inflation_median), adj = 0, cex = 0.85); legend("topleft", c("median", "5th-95th percentile", "no bias"), pch = c(19, NA, NA), lty = c(NA, 1, 1), lwd = c(NA, 3, 1.5), col = c("black", "grey40", "black"), bty = "n", cex = 0.75)
mtext("C  Peak selection inflates mobile estimates", adj = 0, font = 2, cex = 0.7, line = 1.4); mtext("simulated, known rate", adj = 0, font = 3, cex = 0.6, line = 0.4); dev.off()
record("ms_fig3_sampling", day10_daytime_n = BS$n, day10_daytime_median = BS$median, day10_daytime_p05 = BS$p05, day10_daytime_p95 = BS$p95,
  peak_inflation_hite_h2s = C$inflation_median[1], peak_inflation_refinery_h2s = C$inflation_median[2], peak_inflation_refinery_benzene = C$inflation_median[3])
cat("wrote ms_fig3_sampling.png\n")
