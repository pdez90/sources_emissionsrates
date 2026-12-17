# Step 79: characterisation of the night high-H2S episodes (extends step 69; planned Figure 5).
# Episodes: the stationary episodes of step 69 with H2S max >= 100 ppb (8 Jun and 24 Aug 2026) and, for comparison, the
# 30 minutes centred on the H2S maximum of 8 Dec 2025 and 9 Mar 2026. For each:
#   rolling-mean H2S maxima over 1, 5, 15, 30 and 60 min (time-based windows on a 1-s grid, >= 50% of the window present);
#   minutes >= 10, 30, 100 and 300 ppb; share of readings with each CDPHE H2S flag (HI, EH, MD, ...);
#   van wind (median speed, vector-mean direction, circular SD of direction, share QW) and Birch wind (same, 1-min);
#   concurrent CH4 (ppm), benzene, toluene, HCN (ppb): median and maximum; flags of the CH4 maxima;
#   fixed monitors: Birch 1-min H2S during the episode against its median over the 24 h before; CCND sites (Dec/Mar only):
#   5-min H2S maximum during the episode against each site's 24-h median.
# Figure: results/paper_figs/fig5_night_episodes.png, one column per episode: H2S (flagged points marked), CH4, wind speed
# (van and Birch) and wind direction. Outputs: results/night_mobile/night_episodes*.csv (aggregates only).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "night_mobile"); FIG <- file.path(RESULTS, "paper_figs")
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
if (!file.exists(NIGHT_XLSX)) { cat("SKIP step 79: night workbook not found\n"); quit(save = "no") }
NM <- c("Asset", "time", "hcn", "hcn_f", "h2s", "h2s_f", "benz", "benz_f", "tol", "tol_f", "tmb", "tmb_f", "xyl", "xyl_f", "ch4", "ch4_f",
        "lat", "lon", "gps_f", "ws_mph", "wd", "rh", "p_mb", "t_F", "met_f")
rd <- function(sh) { x <- suppressWarnings(as.data.table(readxl::read_excel(NIGHT_XLSX, sheet = sh, guess_max = 1e5))); setnames(x, NM)
  x[, t := as.POSIXct(substr(time, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST)][, night := sh][] }
SH <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE); V <- setNames(lapply(SH, rd), SH)
b1 <- birch_load_1min(); b1 <- b1[t >= as.POSIXct("2025-12-01", tz = TZ_MST)]; P <- load_panel()
q1 <- local({ f <- file.path(RAW_CCND, "CCND Q1 2026 Data.xlsx"); if (!file.exists(f)) return(NULL); Q <- quarter_frames(extract_workbook(f)); d <- Q$gases$h2s
  d <- as.data.table(d)[t_mst >= as.POSIXct("2026-03-07", tz = TZ_MST) & t_mst < as.POSIXct("2026-03-12", tz = TZ_MST)]; d })
ccnd_long <- function(nt) { if (nt == "2025.12.08") { i <- P$t >= as.POSIXct("2025-12-07", tz = TZ_MST) & P$t < as.POSIXct("2025-12-10", tz = TZ_MST)
    melt(data.table(t = P$t[i], P$h2s[i, SITE_LIST, drop = FALSE]), id.vars = "t", variable.name = "site", value.name = "h2s") }
  else if (nt == "2026.03.09" && !is.null(q1)) melt(q1[, c("t_mst", intersect(SITE_LIST, names(q1))), with = FALSE], id.vars = "t_mst", variable.name = "site", value.name = "h2s")[, .(t = t_mst, site, h2s)]
  else NULL }

EPS <- fread(file.path(OUT, "night_stationary_episodes.csv"), colClasses = list(character = c("night", "start_mst", "end_mst")))[h2s_max >= 100, .(night = as.character(night), start = as.POSIXct(start_mst, tz = TZ_MST), end = as.POSIXct(end_mst, tz = TZ_MST), kind = "stationary", lat, lon)]
for (nt in SH[1:2]) { x <- V[[nt]]; a <- which.max(x$h2s); EPS <- rbind(EPS, data.table(night = nt, start = x$t[a] - 1800, end = x$t[a] + 1800, kind = "60 min around night maximum", lat = x$lat[a], lon = x$lon[a])) }
EPS[, id := sprintf("%s %s", night, format(start, "%H:%M"))]; setorder(EPS, night, start); print(EPS)

circ <- function(d, w = NULL) { ok <- is.finite(d); if (!any(ok)) return(c(NA, NA)); d <- d[ok]*pi/180; s <- mean(sin(d)); c <- mean(cos(d)); R <- sqrt(s^2 + c^2)
  c(dir = (atan2(s, c)*180/pi) %% 360, sd = sqrt(-2*log(max(R, 1e-9)))*180/pi) }
roll_max <- function(X, w_s, t0, t1) { t <- X$t; g <- seq(min(t), max(t), by = 1); v <- rep(NA_real_, length(g)); v[match(as.numeric(t), as.numeric(g))] <- X$h2s
  m <- frollmean(v, w_s, align = "center", na.rm = TRUE); n <- frollsum(as.numeric(is.finite(v)), w_s, align = "center"); m[is.na(n) | n < 0.5*w_s/median(diff(as.numeric(t)))] <- NA
  m <- m[g >= t0 & g <= t1]; if (all(is.na(m))) NA_real_ else max(m, na.rm = TRUE) }   # windows centred inside the episode, using the whole night
mins_above <- function(t, x, thr) { dt <- c(diff(as.numeric(t)), median(diff(as.numeric(t)))); dt[dt > 10] <- median(dt); sum(dt[is.finite(x) & x >= thr])/60 }

ST <- list(); FL <- list(); FX <- list()
for (k in seq_len(nrow(EPS))) { e <- EPS[k]; x <- V[[e$night]][t >= e$start & t <= e$end]; if (!nrow(x)) next
  bw <- b1[t >= e$start - 60 & t <= e$end]; bpre <- b1[t >= e$start - 86400 & t < e$start]
  vd <- circ(x$wd[is.finite(x$ws_mph)]); bd <- circ(wind_from(bw$u, bw$v))
  ST[[k]] <- data.table(episode = e$id, night = e$night, kind = e$kind, start_mst = format(e$start), end_mst = format(e$end), duration_min = round(as.numeric(e$end - e$start, units = "mins"), 1),
    lat = round(e$lat, 4), lon = round(e$lon, 4), n_readings = sum(is.finite(x$h2s)), h2s_max_1s = max(x$h2s, na.rm = TRUE),
    max_1min = roll_max(V[[e$night]], 60, e$start, e$end), max_5min = roll_max(V[[e$night]], 300, e$start, e$end), max_15min = roll_max(V[[e$night]], 900, e$start, e$end), max_30min = roll_max(V[[e$night]], 1800, e$start, e$end), max_60min = roll_max(V[[e$night]], 3600, e$start, e$end),
    min_ge10 = mins_above(x$t, x$h2s, 10), min_ge30 = mins_above(x$t, x$h2s, 30), min_ge100 = mins_above(x$t, x$h2s, 100), min_ge300 = mins_above(x$t, x$h2s, 300),
    share_HI = mean(grepl("HI", x$h2s_f)), share_EH = mean(grepl("EH", x$h2s_f)), share_MD = mean(grepl("MD", x$h2s_f)), share_unflagged = mean(is.na(x$h2s_f) | x$h2s_f == ""),
    van_ws_ms = median(x$ws_mph, na.rm = TRUE)*0.44704, van_wd = vd[1], van_wd_circsd = vd[2], van_QW = mean(x$met_f %in% "QW"),
    birch_ws_ms = if (nrow(bw)) median(sqrt(bw$u^2 + bw$v^2), na.rm = TRUE) else NA_real_, birch_wd = bd[1], birch_wd_circsd = bd[2],
    ch4_median_ppm = median(x$ch4, na.rm = TRUE), ch4_max_ppm = max(x$ch4, na.rm = TRUE), ch4_max_flag = x$ch4_f[which.max(x$ch4)],
    benz_median = median(x$benz, na.rm = TRUE), benz_max = suppressWarnings(max(x$benz, na.rm = TRUE)), tol_max = suppressWarnings(max(x$tol, na.rm = TRUE)), hcn_max = suppressWarnings(max(x$hcn, na.rm = TRUE)),
    cor_h2s_ch4 = suppressWarnings(cor(x$h2s, x$ch4, use = "complete.obs")),
    birch_h2s_max = if (nrow(bw)) max(bw$h2s, na.rm = TRUE) else NA_real_, birch_h2s_mean = if (nrow(bw)) mean(bw$h2s, na.rm = TRUE) else NA_real_,
    birch_24h_median = if (nrow(bpre)) median(bpre$h2s, na.rm = TRUE) else NA_real_, birch_24h_p95 = if (nrow(bpre)) quantile(bpre$h2s, .95, na.rm = TRUE, names = FALSE) else NA_real_)
  FL[[k]] <- x[, .N, by = .(flag = fifelse(is.na(h2s_f) | h2s_f == "", "none", h2s_f))][, .(episode = e$id, flag, n = N, share = N/sum(N))]
  cl <- ccnd_long(e$night); if (!is.null(cl)) FX[[k]] <- cl[, .(episode = e$id, ep_max = suppressWarnings(max(h2s[t > e$start & t <= e$end + 300], na.rm = TRUE)), med24 = median(h2s[t > e$start - 86400 & t <= e$start], na.rm = TRUE),
    p95_24 = quantile(h2s[t > e$start - 86400 & t <= e$start], .95, na.rm = TRUE, names = FALSE)), by = site] }
ST <- rbindlist(ST); FL <- rbindlist(FL); FX <- rbindlist(FX)[is.finite(ep_max)]
num <- function(d) { d <- copy(d); n <- names(d)[sapply(d, is.numeric)]; d[, (n) := lapply(.SD, signif, 4), .SDcols = n]; d }
fwrite(num(ST), file.path(OUT, "night_episodes.csv")); fwrite(num(FL), file.path(OUT, "night_episodes_flags.csv")); fwrite(num(FX), file.path(OUT, "night_episodes_ccnd.csv"))
print(num(ST)); print(num(FX))

# ---- Figure 5 ----------------------------------------------------------------------------------------------------------
# methanethiol (step 84 aligned PTR unit-mass table, outside git) when present: an extra row per episode
PTRF <- file.path(PROJECT, "cdphe_evening_deployments", "hite_night_ptr", "night_ptr_aligned_R.csv")
MT <- if (file.exists(PTRF)) fread(PTRF, colClasses = list(character = c("night", "t_mst")))[, t := as.POSIXct(t_mst, tz = TZ_MST)][, night := sprintf("%s.%s.%s", substr(night, 1, 4), substr(night, 5, 6), substr(night, 7, 8))] else NULL
nr <- if (is.null(MT)) 4 else 5
ne <- nrow(EPS); png(file.path(FIG, "fig5_night_episodes.png"), width = 950*ne, height = 650*nr, res = 210)
par(mfcol = c(nr, ne), mar = c(2.5, 4.2, 2, 0.8), oma = c(1, 0, 0, 0), mgp = c(2.2, 0.6, 0))
for (k in seq_len(ne)) { e <- EPS[k]; x <- V[[e$night]][t >= e$start - 300 & t <= e$end + 300]; bw <- b1[t >= e$start - 300 & t <= e$end + 300]
  fl <- !is.na(x$h2s_f) & x$h2s_f != ""; hi <- grepl("HI|EH", x$h2s_f)
  plot(x$t, pmax(x$h2s, 0.5), log = "y", type = "l", col = "grey40", xlab = "", ylab = "H2S (ppb)", main = sprintf("%s (%s)", e$id, if (e$kind == "stationary") "parked" else "night max"), cex.main = 0.9)
  points(x$t[hi], pmax(x$h2s[hi], 0.5), pch = 16, cex = 0.3, col = "#c0392b"); points(x$t[fl & !hi], pmax(x$h2s[fl & !hi], 0.5), pch = 16, cex = 0.3, col = "#2c7fb8")
  if (nrow(bw)) lines(bw$t, pmax(bw$h2s, 0.5), col = "#e67e22", lwd = 1.5)
  abline(v = c(e$start, e$end), lty = 3); if (k == 1) legend("topleft", c("van", "HI/EH flag", "other flag", "Birch 1-min"), col = c("grey40", "#c0392b", "#2c7fb8", "#e67e22"), lty = c(1, NA, NA, 1), pch = c(NA, 16, 16, NA), cex = 0.6, bg = "white")
  plot(x$t, x$ch4, type = "l", col = "#2e8b57", xlab = "", ylab = "CH4 (ppm)")
  if (!is.null(MT)) { m <- MT[night == e$night & t >= e$start - 300 & t <= e$end + 300]
    if (nrow(m)) { plot(m$t, m$methanethiol_ppb_umr, type = "l", col = "#8e44ad", xlab = "", ylab = "CH3SH (ppb, unit mass)", xlim = range(x$t))
      if (k == 1) legend("topleft", "PTR unit-mass CH5S+ (provisional)", col = "#8e44ad", lty = 1, cex = 0.6, bg = "white") }
    else { plot.new(); text(0.5, 0.5, "no PTR data", cex = 0.8) } }
  wsv <- x$ws_mph*0.44704; yl <- range(c(0, wsv, sqrt(bw$u^2 + bw$v^2)), na.rm = TRUE); if (!all(is.finite(yl))) yl <- c(0, 1)
  plot(x$t, wsv, type = "l", col = "grey30", ylim = yl, xlab = "", ylab = "wind speed (m/s)"); if (nrow(bw)) lines(bw$t, sqrt(bw$u^2 + bw$v^2), col = "#e67e22", lwd = 1.5)
  if (k == 1) legend("topleft", c("van (QW in part)", "Birch"), col = c("grey30", "#e67e22"), lty = 1, cex = 0.6, bg = "white")
  plot(x$t, x$wd, pch = 16, cex = 0.2, col = ifelse(x$met_f %in% "QW", "grey70", "grey20"), ylim = c(0, 360), yaxt = "n", xlab = "", ylab = "wind from (deg)")
  axis(2, at = seq(0, 360, 90)); if (nrow(bw)) points(bw$t, wind_from(bw$u, bw$v), pch = 16, cex = 0.4, col = "#e67e22") }
mtext("time (MST)", side = 1, outer = TRUE, cex = 0.8); dev.off()
record("night_episodes", n_episodes = nrow(ST), jun_max_60min = max(ST[night == "2026.06.08"]$max_60min, na.rm = TRUE), aug_max_60min = max(ST[night == "2026.08.24"]$max_60min, na.rm = TRUE),
       jun_min_ge100 = sum(ST[night == "2026.06.08"]$min_ge100), aug_min_ge100 = sum(ST[night == "2026.08.24"]$min_ge100))
