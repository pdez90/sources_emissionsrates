# Step 172: conceptual framework figure for the manuscript (results/paper_figs/ms_fig_framework.png, 300 dpi, base graphics and
# the sans font family of the other paper figures). No data: the text is the study design (measurements, methods and question
# for each pollutant) as worded in the manuscript. Sized for 1.5-column width (14 cm); text is 7 pt or larger at that size.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
FIG <- file.path(RESULTS, "paper_figs")
TOP <- "What can monitoring establish about industrial pollution?"
COLS <- list(
  list(head = "Hydrogen sulfide", sub = "primary analysis", fill = "#dbe9f6", line = "#3b6ea8",
       box = c("CCND community monitors and Birch Street reference station; CDPHE mobile laboratories; meteorological observations",
               "Atmospheric dispersion modelling; known-emission simulations; network optimization",
               "Can neighbouring facilities be distinguished and their emissions quantified?"), cap = "Attribution and quantification"),
  list(head = "Benzene", sub = "complementary", fill = "#fde4c8", line = "#c2671b",
       box = c("Suncor passive samplers; Suncor FTIR and Phillips 66 UV-DOAS open-path monitors; CDPHE mobile laboratories",
               "Spatial comparisons; temporal validation; candidate source modelling",
               "Can persistent hotspots and their sources be identified?"), cap = "Spatial detection and localization"),
  list(head = "Methane", sub = "complementary", fill = "#dcefd5", line = "#3f8f3a",
       box = c("CDPHE mobile laboratories and DMML transects; wastewater treatment records; EMIT and Tanager-1 satellite observations",
               "Ground-based emission estimates; bottom-up calculations; satellite detection simulations",
               "Can distributed emissions be detected from space?"), cap = "Detection and representativeness"))
ROW <- c("Measurements", "Methods", "Question")
W_IN <- 5.6; H_IN <- 4.2; CEX <- 0.62; WRAP <- 28
png(file.path(FIG, "ms_fig_framework.png"), width = W_IN*300, height = H_IN*300, res = 300, family = "sans")
par(mar = c(0, 0, 0, 0)); plot.new(); plot.window(c(0, 3), c(0.85, 10), xaxs = "i", yaxs = "i")
# top box
rect(0.25, 9.15, 2.75, 9.85, col = "grey95", border = "grey30", lwd = 1); text(1.5, 9.5, TOP, font = 2, cex = 0.78)
gap <- 0.04; xl <- c(0, 1, 2) + gap; xr <- c(1, 2, 3) - gap
yt <- c(7.95, 5.75, 3.55); yb <- c(6.05, 4.15, 2.0)          # box tops / bottoms for the three rows
for (j in 1:3) { C <- COLS[[j]]; xm <- (xl[j] + xr[j])/2
  arrows(1.5, 9.15, xm, 8.75, length = 0.05, col = "grey40", lwd = 0.8)
  text(xm, 8.55, C$head, font = 2, cex = 0.74, col = C$line); text(xm, 8.2, paste0("(", C$sub, ")"), cex = CEX, col = C$line)
  for (i in 1:3) { rect(xl[j], yb[i], xr[j], yt[i], col = C$fill, border = C$line, lwd = 1)
    text(xm, yt[i] - 0.25, ROW[i], font = 2, cex = CEX)
    tx <- paste(strwrap(C$box[i], WRAP), collapse = "\n")
    text(xm, (yt[i] - 0.45 + yb[i])/2, tx, cex = CEX, font = if (i == 3) 3 else 1)
    if (i < 3) arrows(xm, yb[i], xm, yt[i + 1], length = 0.05, col = C$line, lwd = 0.9) }
  text(xm, 1.7, "capability tested:", cex = CEX*0.95, col = "grey30"); text(xm, 1.3, C$cap, font = 2, cex = CEX, col = C$line) }
dev.off()
# overlap check: every wrapped block must fit inside its box (string extents in user coordinates of the same device size)
png(tempfile(fileext = ".png"), width = W_IN*300, height = H_IN*300, res = 300, family = "sans"); par(mar = c(0, 0, 0, 0)); plot.new(); plot.window(c(0, 3), c(0.85, 10), xaxs = "i", yaxs = "i")
chk <- rbindlist(lapply(1:3, function(j) rbindlist(lapply(1:3, function(i) { tx <- paste(strwrap(COLS[[j]]$box[i], WRAP), collapse = "\n")
  data.table(col = j, row = i, w = strwidth(tx, cex = CEX), box_w = xr[j] - xl[j], h = strheight(tx, cex = CEX) + 0.45, box_h = yt[i] - yb[i]) }))))
chk[, `:=`(top_w = strwidth(TOP, cex = 0.78, font = 2), cap_w = max(sapply(COLS, function(C) strwidth(C$cap, cex = CEX, font = 2))))]; dev.off(); print(chk)
stopifnot(all(chk$w < chk$box_w - 0.04), all(chk$h < chk$box_h - 0.05), chk$top_w[1] < 2.45, chk$cap_w[1] < 0.9)
