# Step 178: SI wind figure (owner's review, 24 Dec 2026), results/si/figS_wind_sites.png, with the plotted values as figS_wind_*.csv.
# Data: 2025 (MST), hourly vector means (u, v averaged; an hour needs >= 6 of its 12 five-minute values): the CCND vanes and anemometers as in
#   the processed panel (step 02, ccnd_5min_wind.csv.gz; no correction applied), Birch St (birch_1min.csv.gz via birch_five_min()) and Denver
#   International Airport (den_hourly.csv.gz, hourly reports).
#  A  Wind roses, 2025, for each CCND site, Birch St and DEN: share of valid hours from each of 16 sectors, stacked by speed (0-1, 1-2, 2-4, >4 m/s).
#  B  Monthly direction difference of each CCND site from Birch St: median of the signed difference site - Birch (degrees, -180..180) over hours
#     with Birch speed >= 2 m/s and site speed >= 0.1 m/s; a month needs >= 100 such hours.
#  C  CCND / Birch speed ratio by site: median of the hourly ratio over the same hours (all of 2025), with the 25th-75th percentiles.
# FIXED BEFORE THE RESULTS WERE SEEN: the hour rule, the 2 m/s / 0.1 m/s gates, the 100-hour month minimum and the median statistics above.
#  D  (added after the first run showed that the Birch St wind record starts in October 2025, so B and C cover Oct-Dec 2025 only):
#     the same monthly statistic as B against DEN for all of 2025, hours with DEN speed >= 3 m/s (the reference gate of wind_qa() in R/wind.R)
#     and site speed >= 0.1 m/s, >= 100 hours per month. DEN is 20 km NE of the sites, so D shows vane changes over the year, not local turning alone.
# Descriptive; no decision attached. Key numbers: section si_wind_sites.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "si"); dir.create(OUT, showWarnings = FALSE)
Y0 <- as.POSIXct("2025-01-01 00:00", tz = TZ_MST); Y1 <- as.POSIXct("2026-01-01 00:00", tz = TZ_MST)
hourly <- function(t, u, v) { d <- data.table(h = bin_end(t, 3600), u, v)[is.finite(u) & is.finite(v)]
  d[, .(u = mean(u), v = mean(v), n = .N), by = h][n >= 6][h > Y0 & h <= Y1][, n := NULL][] }
P <- load_panel(); S <- rbindlist(lapply(SITE_LIST, function(s) hourly(P$t, P$u[, s], P$v[, s])[, site := s])); rm(P); gc()
B <- birch_five_min(); B <- hourly(B$t, B$u, B$v)[, site := "Birch St"]
D <- den_load()[t > Y0 & t <= Y1, .(h = t, u, v, site = "DEN")]
W <- rbind(S, B, D)[, `:=`(ws = sqrt(u^2 + v^2), wd = (atan2(-u, -v)*180/pi) %% 360)]
LV <- c(SITE_LIST, "Birch St", "DEN"); W[, site := factor(site, LV)]
# A: roses
SB <- c(0, 1, 2, 4, Inf); SL <- c("0-1", "1-2", "2-4", "> 4 m/s")
R <- W[, .(sector = round(wd/22.5) %% 16, spd = cut(ws, SB, SL, right = FALSE))][, site := W$site]
R <- R[, .N, by = .(site, sector, spd)][, freq := N/sum(N), by = site][order(site, sector, spd)]
NH <- W[, .(hours = .N), by = site]; fwrite(R, file.path(OUT, "figS_wind_roses.csv"))
# B, C: against Birch
J <- merge(W[site %in% SITE_LIST], W[site == "Birch St", .(h, wd_b = wd, ws_b = ws)], by = "h")[ws_b >= 2 & ws >= 0.1]
J[, dd := ((wd - wd_b + 180) %% 360) - 180][, month := as.integer(format(h - 1, "%m", tz = TZ_MST))]
JD <- merge(W[site %in% SITE_LIST], W[site == "DEN", .(h, wd_b = wd, ws_b = ws)], by = "h")[ws_b >= 3 & ws >= 0.1]
JD[, dd := ((wd - wd_b + 180) %% 360) - 180][, month := as.integer(format(h - 1, "%m", tz = TZ_MST))]
MDD <- JD[, .(hours = .N, median_diff_deg = median(dd)), by = .(site, month)][hours >= 100][order(site, month)]
fwrite(MDD[, .(site, month, hours, median_diff_deg = round(median_diff_deg, 1))], file.path(OUT, "figS_wind_monthly_direction_vs_den.csv")); print(dcast(MDD, site ~ month, value.var = "median_diff_deg"))
BM <- range(J$month)
MD <- J[, .(hours = .N, median_diff_deg = median(dd)), by = .(site, month)][hours >= 100][order(site, month)]
SR <- J[, .(hours = .N, ratio_median = median(ws/ws_b), ratio_q25 = quantile(ws/ws_b, .25), ratio_q75 = quantile(ws/ws_b, .75), median_diff_deg = median(dd)), by = site][order(site)]
fwrite(MD[, median_diff_deg := round(median_diff_deg, 1)], file.path(OUT, "figS_wind_monthly_direction_vs_birch.csv")); fwrite(SR[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "figS_wind_speed_ratio_vs_birch.csv"))
options(width = 200); print(NH); print(SR); print(dcast(MD, site ~ month, value.var = "median_diff_deg"))
SCOL <- setNames(c("#e41a1c", "#377eb8", "#4daf4a", "#984ea3", "#ff7f00", "#a65628", "#f781bf", "#999999", "#66c2a5", "#000000")[seq_along(SITE_LIST)], SITE_LIST)
png(file.path(OUT, "figS_wind_sites.png"), width = 3300, height = 4300, res = 300, family = "sans")
layout(rbind(matrix(1:12, 3, byrow = TRUE), c(13, 13, 14, 14), c(15, 15, 15, 15)), heights = c(1, 1, 1, 1.5, 1.4))
RC <- c("#d6eaf8", "#85c1e9", "#2e86c1", "#1b4f72"); mx <- max(R[, .(f = sum(freq)), by = .(site, sector)]$f)
for (s in LV) { par(mar = c(0.5, 0.5, 1.6, 0.5)); plot(NA, xlim = c(-1.1, 1.1), ylim = c(-1.1, 1.1), asp = 1, axes = FALSE, xlab = "", ylab = "")
  for (r in c(0.05, 0.1, 0.15)) if (r <= mx*1.05) { th <- seq(0, 2*pi, length.out = 100); lines(r/mx*sin(th), r/mx*cos(th), col = "grey85") }
  z <- R[site == s]
  for (k in 0:15) { cum <- 0; for (j in seq_along(SL)) { f <- z[sector == k & spd == SL[j]]$freq; if (!length(f)) next
    a <- (k*22.5 + c(-10, 10))*pi/180; r0 <- cum/mx; r1 <- (cum + f)/mx; th <- seq(a[1], a[2], length.out = 8)
    polygon(c(r0*sin(th), rev(r1*sin(th))), c(r0*cos(th), rev(r1*cos(th))), col = RC[j], border = "white", lwd = 0.3); cum <- cum + f } }
  text(0, 1.05, "N", cex = 0.6, col = "grey40"); mtext(sprintf("%s%s  (%s h)", if (s == LV[1]) "A  " else "", s, format(NH[site == s]$hours, big.mark = ",")), adj = 0, cex = 0.6, font = 2, line = 0.2) }
legend("bottomright", c(SL, "rings: 5, 10, 15% of hours"), fill = c(RC, NA), border = NA, cex = 0.7, bty = "n", title = "speed")
par(mar = c(4, 4.2, 2.5, 1), mgp = c(2.3, 0.6, 0), las = 1)
plot(NA, xlim = BM + c(-0.3, 0.3), ylim = range(c(-120, 120, MD$median_diff_deg)), xaxt = "n", xlab = "month of 2025 (Birch St record starts in October)", ylab = "site - Birch St wind direction (deg, median)"); axis(1, 1:12, month.abb, cex.axis = 0.8)
abline(h = 0, lwd = 1.5); abline(h = c(-30, 30), lty = 3, col = "grey50")
for (s in SITE_LIST) { z <- MD[site == s]; if (nrow(z)) lines(z$month, z$median_diff_deg, type = "b", pch = 16, cex = 0.8, col = SCOL[s], lwd = 1.6) }
legend("topleft", SITE_LIST, col = SCOL, lwd = 1.6, pch = 16, ncol = 5, cex = 0.6, bty = "n"); mtext("B  Direction difference from Birch St, by month", adj = 0, font = 2, cex = 0.7, line = 0.6)
mtext("hours with Birch >= 2 m/s; dotted: +/-30 deg", adj = 1, font = 3, cex = 0.55, line = 0.6)
xp <- seq_len(nrow(SR)); plot(NA, xlim = c(0.5, nrow(SR) + 0.5), ylim = c(0, max(1.1, SR$ratio_q75)*1.05), xaxt = "n", xlab = "", ylab = "site / Birch St wind speed (median, IQR)")
axis(1, xp, as.character(SR$site), cex.axis = 0.8); abline(h = 1, lwd = 1.5); segments(xp, SR$ratio_q25, xp, SR$ratio_q75, lwd = 3, col = adjustcolor(SCOL[as.character(SR$site)], 0.6))
points(xp, SR$ratio_median, pch = 19, col = SCOL[as.character(SR$site)], cex = 1.3); text(xp, SR$ratio_q75, sprintf("%.2f", SR$ratio_median), pos = 3, cex = 0.6)
mtext(sprintf("C  Wind speed relative to Birch St, %s-%s 2025", month.abb[BM[1]], month.abb[BM[2]]), adj = 0, font = 2, cex = 0.7, line = 0.6)
plot(NA, xlim = c(1, 12), ylim = range(c(-120, 120, MDD$median_diff_deg)), xaxt = "n", xlab = "month of 2025", ylab = "site - DEN wind direction (deg, median)"); axis(1, 1:12, month.abb, cex.axis = 0.8)
abline(h = 0, lwd = 1.5); abline(h = c(-30, 30), lty = 3, col = "grey50")
for (s in SITE_LIST) { z <- MDD[site == s]; if (nrow(z)) lines(z$month, z$median_diff_deg, type = "b", pch = 16, cex = 0.8, col = SCOL[s], lwd = 1.6) }
legend("topleft", SITE_LIST, col = SCOL, lwd = 1.6, pch = 16, ncol = 10, cex = 0.6, bty = "n"); mtext("D  Direction difference from Denver airport (DEN), by month, 2025", adj = 0, font = 2, cex = 0.7, line = 0.6)
mtext("hours with DEN >= 3 m/s; dotted: +/-30 deg", adj = 1, font = 3, cex = 0.55, line = 0.6); dev.off()
record("si_wind_sites", hours_birch = NH[site == "Birch St"]$hours, hours_den = NH[site == "DEN"]$hours,
  cm2_monthly_diff_min = if (nrow(MD[site == "CM2"])) min(MD[site == "CM2"]$median_diff_deg) else NA, cm2_monthly_diff_max = if (nrow(MD[site == "CM2"])) max(MD[site == "CM2"]$median_diff_deg) else NA,
  speed_ratio_min = round(min(SR$ratio_median), 3), speed_ratio_max = round(max(SR$ratio_median), 3), cm8_speed_ratio = round(SR[site == "CM8"]$ratio_median, 3))
cat("wrote figS_wind_sites.png\n")
