# PM2.5 at CM2 in the Suncor sector (NE winds), 2023-2025, from the CCND quarterly workbooks (hourly PM2.5 sheets,
# raw/ccnd/data). Hourly footprints = mean of the 5-min footprints (CCND 5-min CM2 wind). Background: CM2's own centred
# 24-h rolling 10th percentile. Same zeros-retained ratio estimator, dominance rule and fictitious sources as 05.
# Footprint units are g/s -> ug/m3 (mass), so Q is in t/yr of primary PM2.5 released near the ground.
suppressMessages({ library(data.table); library(readxl) })
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(.repo, "R", "mobile_osse.R"))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); set.seed(6); H_SUN <- 3
FS <- list.files(file.path(BASE, "raw", "ccnd", "data"), "\\.xlsx$", full.names = TRUE)
rdpm <- function(f) { sh <- grep("^PM2\\.5[ -]1[ -]?hr$", excel_sheets(f), value = TRUE)[1]; d <- as.data.table(suppressMessages(read_excel(f, sh)))
  t <- as.POSIXct(format(d[[2]], "%H:%M:%S"), format = "%H:%M:%S", tz = "UTC"); dd <- as.Date(d[[1]])
  data.table(t_mst = as.POSIXct(paste(dd, format(d[[2]], "%H:%M:%S")), tz = "UTC"), pm_CM2 = suppressWarnings(as.numeric(d$CM2)), pm_CM8 = suppressWarnings(as.numeric(d$CM8))) }
PM <- unique(rbindlist(lapply(FS, rdpm)), by = "t_mst")[order(t_mst)]
cat("PM2.5 hours:", nrow(PM), format(range(PM$t_mst)), " CM2 coverage", round(mean(is.finite(PM$pm_CM2)), 2), "\n")
Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "u_CM2", "v_CM2", "ws_CM2"))[t_mst >= as.POSIXct("2023-01-01", tz = "UTC")]
D <- Wd[, hr := as.POSIXlt(t_mst, tz = "UTC")$hour][is.finite(u_CM2)]
# Suncor perimeter -> interior grid (same polygon as 03_suncor_methane.R)
poly <- matrix(c(-104.9504217742732,39.80993596916467,-104.951129855736,39.80888162638696,-104.9497890166989,39.80728905856763,-104.949787635057,39.80537616010483,-104.9520601104563,39.80537869135538,-104.9521797790558,39.8048584345692,-104.9528319158806,39.80420910614856,-104.9535574963524,39.80367134015449,-104.9542093402778,39.80255561620797,-104.9550052492852,39.8020568134741,-104.955489232298,39.80192691282866,-104.9555108562623,39.80127765741008,-104.9545661647464,39.80103693041438,-104.9547120971629,39.80046187729612,-104.9541564579976,39.79983148813272,-104.9536605128155,39.79872547993104,-104.9533115909869,39.79834797226059,-104.9525785066974,39.79829858324175,-104.9517798025105,39.79824601993752,-104.9512006961458,39.79780343926262,-104.952292073385,39.79716666283401,-104.9506529873277,39.79624000864251,-104.9488657994744,39.79567814319133,-104.9468683821988,39.79830216016205,-104.9455193594377,39.80005818470849,-104.9419835493803,39.79993022997353,-104.9418898381865,39.79836031355305,-104.9402272929083,39.79834027471153,-104.9387688764059,39.80033413712174,-104.9404107586066,39.80185279766469,-104.9404055866312,39.80490907856299,-104.9409564080305,39.80528153804573,-104.9504217742732,39.80993596916467), ncol = 2, byrow = TRUE)
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i,1]; yi <- P[i,2]; xj <- P[j,1]; yj <- P[j,2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
GR <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); GR <- GR[inpoly(lon, lat, poly)]
for (i in seq_len(nrow(GR))) SOURCES[[sprintf("SunG%02d", i)]] <- c(GR$lat[i], GR$lon[i], H_SUN)
SUNPARTS <- setNames(as.list(rep(1/nrow(GR), nrow(GR))), sprintf("SunG%02d", seq_len(nrow(GR))))
cm2 <- SITES$CM2; bsun <- bearing(cm2, c(mean(GR$lat), mean(GR$lon)))
cat(sprintf("Suncor centroid from CM2: bearing %.0f deg, %.0f m; Hite main %.0f deg; P66 %.0f deg; release height %g m\n", bsun[1], bsun[2],
            bearing(cm2, SOURCES$HiteMain[1:2])[1], bearing(cm2, SOURCES$P66[1:2])[1], H_SUN))
# fictitious point sources at the Suncor-centroid distance, bearings with no known source within +-30 deg
known <- sapply(list(SOURCES$HiteMain, SOURCES$HiteNorth, SOURCES$P66, c(mean(GR$lat), mean(GR$lon))), function(s) bearing(cm2, s[1:2])[1])
nb <- seq(0, 350, 10); nb <- nb[sapply(nb, function(b) min(abs(angdiff(b, known))) > 30 & !(b > 0 & b < 95))]
dlat <- function(b) bsun[2]*cos(b*pi/180)/110540; dlon <- function(b) bsun[2]*sin(b*pi/180)/(111320*cos(39.81*pi/180))
for (b in nb) SOURCES[[sprintf("Null%03d", b)]] <- c(cm2[1] + dlat(b), cm2[2] + dlon(b), H_SUN)

fp <- function(parts) fp_points(rep(cm2[1], nrow(D)), rep(cm2[2], nrow(D)), D$u_CM2, D$v_CM2, D$hr, parts = parts, zr = 3)
D[, fS := fp(SUNPARTS)][, fH := fp(HITE_SPLIT)][, fP := fp(list(P66 = 1))]
for (b in nb) D[, (sprintf("fN%03d", b)) := fp(setNames(list(1), sprintf("Null%03d", b)))]
D[, dom := fS/(fS + fH + fP)]
D[, h := as.POSIXct(trunc(t_mst - 1, "hours"))]   # 5-min stamps ending in the hour -> hour start
for (b in nb) NULL
FC <- c("fS", "fH", "fP", sprintf("fN%03d", nb))
Hh <- D[, c(list(u = mean(u_CM2), v = mean(v_CM2), n = .N), lapply(.SD, mean)), by = h, .SDcols = FC][n >= 6]
Hh <- merge(Hh, PM[, .(h = t_mst, pm = pm_CM2)], by = "h")[order(h)]
Hh <- Hh[CJ(h = seq(min(h), max(h), by = 3600)), on = "h"]
Hh[, d_pm := pm - roll_q10_centered(pm, n = 24)][, wk := format(as.Date(h), "%G-%V")][, hr := as.POSIXlt(h, tz = "UTC")$hour]
Hh[, period := fifelse(hr >= 9 & hr < 17, "day (09-17 MST)", fifelse(hr >= 20 | hr < 6, "night (20-06 MST)", "transition"))]
Hh <- Hh[is.finite(fS) & is.finite(d_pm)]; Hh[, dom := fS/(fS + fH + fP)]
UG <- 1/PPB_PER_UGM3
est <- function(d, fcol) sum(d$d_pm)/sum(d[[fcol]]*UG)*TPY_PER_GS
R <- rbindlist(lapply(c("all hours", "day (09-17 MST)", "night (20-06 MST)"), function(pp) { d <- Hh[dom >= 0.8 & fS > 1e-3 & (pp == "all hours" | period == pp)]
  ww <- split(seq_len(nrow(d)), d$wk); bt <- replicate(400, est(d[unlist(ww[sample(length(ww), replace = TRUE)])], "fS"))
  nq <- sapply(nb, function(b) { fc <- sprintf("fN%03d", b); dn <- Hh[get(fc)/(get(fc) + fS + fH + fP) >= 0.8 & get(fc) > 1e-3 & (pp == "all hours" | period == pp)]; if (nrow(dn) < 50) NA else est(dn, fc) })
  data.table(period = pp, hours = nrow(d), mean_excess_ugm3 = mean(d$d_pm), Q_tpy = est(d, "fS"), Q_lo = quantile(bt, .025), Q_hi = quantile(bt, .975),
             null_median = median(nq, na.rm = TRUE), null_p90 = quantile(nq, .9, na.rm = TRUE), null_max = max(nq, na.rm = TRUE)) }))
R[, clears_null := Q_lo > null_p90]; print(R[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)])
RO <- Hh[, .(hours = .N, pm_excess = mean(d_pm)), by = .(wd_bin = floor(wind_from(u, v)/20)*20)][order(wd_bin)]; print(RO[, lapply(.SD, signif, 3)])
fwrite(R, file.path(OUT, "cm2_suncor_pm25.csv")); fwrite(RO, file.path(OUT, "cm2_pm25_rose.csv"))
