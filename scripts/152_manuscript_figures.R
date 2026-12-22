# Step 152: draft main-text Figures 2, 3 and 5 of the submission manuscript (Figure 4 is step 153, Figure 6 the monitor map of step 161) and the SI methane figure. PNG at 300 dpi with the plotted values as CSV,
# in results/paper_figs/ms_fig*. Reads results only.
#  ms_fig2_stagnation  A: share of hours, of cumulative H2S enhancement and of each site's top 5% and top 1% hours, by wind regime (Apr-Dec 2025,
#                      the 8 primary CCND sites pooled; step 68). B: daily cycle of observed H2S (share of the day, median over the 8 primary sites, 2025; step 68) with the
#                      median HRRR boundary-layer height by hour (step 110). The modelled Hite line of the first draft was dropped: step 68 sets the
#                      model to zero outside transport hours, so its night dip reflects that rule, not dispersion.
#  ms_fig3_estimates   Hite H2S by method (step 56 table) beside the distance-matched fictitious-source distribution (step 65, rolling background)
#                      and the reported (1.93 t/yr, CDPHE TAC CY2024) and permitted (4.8 t/yr) values
#  ms_fig5_benzene     A: Method 325 mean benzene by sampler, 2018-2026 (hotspot group highlighted). B: hotspot/low-group ratio in every two-week period,
#                      with the 2018-2020 training years marked (step 149)
#  figS_methane (SI; main-text Figure 6 until 21 Dec 2026)  A: Hite CH4 by approach with other plants and emission-factor predictions (step 74 table). B: chance that no satellite scene detects
#                      Hite against its total rate, one or ten equal sources, always on or on a quarter of the time (step 83)
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs"); png_open <- function(f, w, h) png(file.path(FIG, f), width = w, height = h, res = 300, family = "sans")
COL <- c(stagnation = "#b2182b", transport = "#2166ac", `missing wind` = "grey60", variable = "grey85"); rd <- function(...) fread(file.path(RESULTS, ...))
# ---- Figure 2 ----
SN <- rd("community_burden", "stagnation_network.csv")[grepl("^pooled", summary) & period == "Apr-Dec 2025" & window == "all hours"]
F2a <- melt(SN[, .(regime, hours = share_of_hours, `cumulative enhancement` = share_of_enh, `top 5% hours` = share_of_top5, `top 1% hours` = share_of_top1)], id.vars = "regime", variable.name = "measure", value.name = "share")
HB <- rd("community_burden", "burden_hite_by_hour.csv")[!site %in% c("CM6", "CM9", "BIRCH"), .(observed = median(obs_share_of_day)), by = hr][order(hr)]
HB <- merge(HB, rd("boundary_layer", "hpbl_by_hour.csv")[, .(hr = hour_mst, hpbl_median_m = median_m, hpbl_q25_m = q25, hpbl_q75_m = q75)], by = "hr")
fwrite(F2a, file.path(FIG, "ms_fig2_stagnation_panel_a.csv")); fwrite(HB, file.path(FIG, "ms_fig2_stagnation_panel_b.csv"))
png_open("ms_fig2_stagnation.png", 3300, 1400); par(mfrow = c(1, 2), mar = c(4, 4.2, 2, 1), mgp = c(2.4, 0.6, 0), las = 1)
M <- dcast(F2a, regime ~ measure, value.var = "share"); rg <- c("stagnation", "transport", "missing wind", "variable"); M <- M[match(rg, regime)]
barplot(as.matrix(M[, -1])*100, col = COL[rg], border = NA, ylab = "share (%)", ylim = c(0, 100), xlim = c(0, 6.6), names.arg = c("hours", "cumulative\nenhancement", "top 5%\nhours", "top 1%\nhours"), cex.names = 0.75, padj = 0.5); legend("right", rg, fill = COL[rg], border = NA, bty = "n", cex = 0.75); mtext("A", adj = 0, font = 2)
par(mar = c(4, 4.2, 4, 4.2)); plot(HB$hr, HB$observed*100, type = "l", lwd = 2, xlab = "hour (MST)", ylab = "observed H2S, share of the day's total (%)", xaxt = "n"); axis(1, seq(0, 23, 3)); abline(h = 100/24, lty = 3, col = "grey50")
par(new = TRUE); plot(HB$hr, HB$hpbl_median_m, type = "n", axes = FALSE, xlab = "", ylab = "", ylim = c(0, max(HB$hpbl_q75_m)))
polygon(c(HB$hr, rev(HB$hr)), c(HB$hpbl_q25_m, rev(HB$hpbl_q75_m)), col = adjustcolor("#2166ac", 0.15), border = NA); lines(HB$hr, HB$hpbl_median_m, lwd = 2, col = "#2166ac")
axis(4, col.axis = "#2166ac"); mtext("boundary-layer height (m, HRRR)", 4, 2.4, col = "#2166ac", las = 0)
legend("topright", c("observed H2S (8 primary sites)", "boundary-layer height, median and IQR"), col = c("black", "#2166ac"), lwd = 2, bty = "n", cex = 0.7, inset = c(0, -0.2), xpd = TRUE); mtext("B", adj = 0, font = 2); dev.off()
# ---- Figure 3 ---- (jitter of the fictitious-source dots is seeded so the PNG is reproducible)
set.seed(152)
E3 <- rd("paper_figs", "fig2_estimates.csv"); PL <- rd("background", "background_real_placebos.csv")[dm == TRUE & method == "q10_6h" & is.finite(Q)]
fwrite(E3, file.path(FIG, "ms_fig3_estimates.csv")); fwrite(PL[, .(node, Q)], file.path(FIG, "ms_fig3_placebos.csv"))
png_open("ms_fig3_estimates.png", 2800, 2300); par(mar = c(4, 19, 1, 1), mgp = c(2.2, 0.6, 0)); n <- nrow(E3); gi <- as.integer(factor(E3$group, unique(E3$group))); yy <- -(seq_len(n) + 0.8*(gi - 1)); ytop <- 2.5
plot(NA, xlim = c(0.8, 3000), ylim = c(min(yy) - 0.5, ytop), log = "x", yaxt = "n", xlab = "Hite H2S (t/yr, log scale)", ylab = "")
rect(quantile(PL$Q, .05), -100, quantile(PL$Q, .95), 100, col = adjustcolor("grey70", 0.35), border = NA); abline(v = median(PL$Q), col = "grey40", lty = 2)
abline(v = c(1.93, 4.8), col = c("#1b9e77", "#7570b3"), lwd = 1.5)
segments(E3$lo, yy, E3$hi, yy, lwd = 2); points(E3$est, yy, pch = 19); axis(2, yy, E3$method, las = 1, cex.axis = 0.7, tick = FALSE)
text(10^par("usr")[1], -(tapply(seq_len(n), gi, min) + 0.8*(unique(gi) - 1)) + 0.65, unique(E3$group), adj = c(0, 0.5), font = 2, cex = 0.7, xpd = TRUE)
points(PL$Q, rep(1.6, nrow(PL)) + runif(nrow(PL), -0.3, 0.3), pch = 16, cex = 0.4, col = "grey40"); text(0.85, 1.6, "fictitious sources\nat Hite's distance", adj = c(0, 0.5), cex = 0.6)
legend("topright", c("reported 1.93 (CY2024)", "permitted 4.8", "fictitious sources, 5-95% and median"), col = c("#1b9e77", "#7570b3", "grey50"), lwd = c(1.5, 1.5, 6), lty = c(1, 1, 1), bty = "n", cex = 0.65); dev.off()
# ---- Figure 5 ----
M325 <- fread(envpath("SUNCOR_M325_CSV", ""))[SamplerType == "Regular Monitor" & skipped == "no" & is.finite(benz)]; HOT <- c("FL6", "FL7", "FL8", "FL10")
SM <- M325[, .(mean_ugm3 = mean(benz), periods = .N), by = SamplerName][order(-mean_ugm3)][, hotspot := SamplerName %in% HOT]; PE <- rd("benzene_hotspot", "period_excess.csv")[, ratio := hot/low]
fwrite(SM, file.path(FIG, "ms_fig5_benzene_panel_a.csv")); fwrite(PE, file.path(FIG, "ms_fig5_benzene_panel_b.csv"))
png_open("ms_fig5_benzene.png", 3300, 1400); par(mfrow = c(1, 2), mar = c(4, 4.2, 2, 1), mgp = c(2.4, 0.6, 0), las = 1)
barplot(SM$mean_ugm3, names.arg = SM$SamplerName, col = ifelse(SM$hotspot, "#b2182b", "grey70"), border = NA, las = 2, cex.names = 0.7, ylab = "mean benzene 2018-2026 (ug/m3)"); mtext("A", adj = 0, font = 2)
plot(as.Date(PE$start), PE$ratio, pch = 16, cex = 0.6, ylim = c(0, max(PE$ratio)*1.05), xlab = "", ylab = "FL6, FL7, FL8, FL10 / low group"); abline(h = 1, lty = 2)
rect(as.Date("2018-01-01"), -1, as.Date("2021-01-01"), 99, col = adjustcolor("grey80", 0.4), border = NA); text(as.Date("2019-07-01"), 0.3, "group chosen\nfrom these years", cex = 0.65); points(as.Date(PE$start), PE$ratio, pch = 16, cex = 0.6); mtext("B", adj = 0, font = 2); dev.off()
# ---- Figure 6 ----
B6 <- rd("paper_figs", "fig6_wwtp_benchmark.csv"); SV <- rd("methane", "satellite_nondetection_surface.csv")[convention == "mean" & n_sources %in% c(1, 10) & duty %in% c(0.25, 1)]
fwrite(B6, file.path(FIG, "figS_methane_panel_a.csv")); fwrite(SV, file.path(FIG, "figS_methane_panel_b.csv"))
png_open("figS_methane.png", 3300, 1600); layout(matrix(1:2, 1), widths = c(1.4, 1)); par(mar = c(4, 17, 2, 1), mgp = c(2.2, 0.6, 0))
n <- nrow(B6); y <- rev(seq_len(n)); cl <- c(`other plant` = "grey50", Hite = "#d95f02", `factor prediction for Hite` = "#1b9e77")[B6$series]
plot(NA, xlim = c(5, 3000), ylim = c(0.5, n + 0.5), log = "x", yaxt = "n", xlab = "CH4 (kg/h, log scale)", ylab = ""); segments(pmax(B6$lo, 5, na.rm = TRUE), y, B6$hi, y, col = cl, lwd = 2)
points(ifelse(is.finite(B6$mid), B6$mid, NA), y, pch = 19, col = cl); axis(2, y, B6$label, las = 1, cex.axis = 0.5, tick = FALSE, padj = 0.3); mtext("A", adj = 0, font = 2)
par(mar = c(4, 4.2, 2, 1)); plot(NA, xlim = range(SV$total_kg_hr), ylim = c(0, 1), xlab = "Hite total CH4 (kg/h)", ylab = "P(no satellite detection in 12 scenes)", las = 1)
k <- 0; for (nn in c(1, 10)) for (dd in c(1, 0.25)) { k <- k + 1; z <- SV[n_sources == nn & duty == dd][order(total_kg_hr)]; lines(z$total_kg_hr, z$p_no_detection, lwd = 2, lty = if (dd == 1) 1 else 2, col = if (nn == 1) "black" else "#d95f02") }
abline(v = 435, col = "grey50", lty = 3); legend("topright", c("1 source, always on", "1 source, on 25% of scenes", "10 sources, always on", "10 sources, on 25%"), col = c("black", "black", "#d95f02", "#d95f02"), lty = c(1, 2, 1, 2), lwd = 2, bty = "n", cex = 0.6); mtext("B", adj = 0, font = 2); dev.off()
# keys: Method 325 mean benzene per sampler for the figure's record (combined EIP + WebFIRE, valid regular-monitor samples, whole record)
do.call(record, c(list("ms_fig5_benzene"), list(first_period_start = as.character(min(as.IDate(M325$start))), last_period_start = as.character(max(as.IDate(M325$start))), samples = nrow(M325),
  periods = uniqueN(M325$PeriodId)), as.list(setNames(SM$mean_ugm3, paste0("mean_ugm3_", SM$SamplerName)))))
cat("wrote ms_fig2, ms_fig3, ms_fig5, ms_fig6\n")
