# Suncor H2S and benzene from the CCND sites nearest the refinery, used as an upwind/downwind pair (2025, T101 era).
# CM2 is ~1-1.5 km SW of the Suncor perimeter: in NE winds (25-75 deg) it is downwind of Suncor, with Hite (~10 deg)
# and Phillips 66 (~88 deg) on either side. CM8 (~1.4 km N of Suncor) is the contemporaneous background.
# Estimator (zeros retained): Q = sum(dX) / sum(F_suncor) over every 5-min step in which the modelled Suncor footprint
# at CM2 is >= 80% of the summed Suncor + Hite + P66 footprint. dX = CM2 - CM8. Week-block bootstrap.
# Fictitious-source test: the same estimator for point sources at the same distance from CM2 in bearings with no
# known source. Run from the sources_emissionsrates repo (read-only use of its R/ code).
suppressMessages(library(data.table))
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(.repo, "R", "mobile_osse.R"))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); set.seed(5)
ARGS <- commandArgs(TRUE); H_SUN <- if (length(ARGS)) as.numeric(ARGS[1]) else 3
P <- fread(file.path(PROCESSED, "ccnd_5min_h2s.csv.gz"), select = c("t_mst", "h2s_CM2", "h2s_CM8"))
G <- fread(file.path(PROCESSED, "ccnd_5min_gases.csv.gz"), select = c("t_mst", paste0(rep(c("benz", "tol", "ebz", "xyl", "so2", "co", "no2", "tvoc"), each = 2), c("_CM2", "_CM8"))))
G[, `:=`(co_CM2 = co_CM2*1000, co_CM8 = co_CM8*1000)]   # CO ppm -> ppb
Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "u_CM2", "v_CM2", "ws_CM2"))
D <- Reduce(function(a, b) merge(a, b, by = "t_mst"), list(P, G, Wd))[t_mst >= as.POSIXct("2025-01-01", tz = "UTC")]
D[, hr := as.POSIXlt(t_mst, tz = "UTC")$hour][, wk := format(as.Date(t_mst), "%G-%V")]
D[, wd := wind_from(u_CM2, v_CM2)]
D[, period := fifelse(hr >= 9 & hr < 17, "day (09-17 MST)", fifelse(hr >= 20 | hr < 6, "night (20-06 MST)", "transition"))]
D <- D[CJ(t_mst = seq(min(t_mst), max(t_mst), by = 300)), on = "t_mst"]   # regular 5-min grid for the rolling baseline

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
# species: column stem, molecular weight (footprint is ppb H2S per g/s -> scale by MW/34.08)
SP <- list(h2s = 34.08, benz = 78.11, tol = 92.14, ebz = 106.17, xyl = 106.17, so2 = 64.07, no2 = 46.01, co = 28.01)
# background: CM2's own centred 6-h rolling 10th percentile (repo baseline); BG = "cm8" uses CM2 - CM8 instead
BG <- if (length(ARGS) > 1) ARGS[2] else "roll"
setorder(D, t_mst)
for (s in c(names(SP), "tvoc")) { x <- get(paste0(s, "_CM2"), D)
  D[, (paste0("d_", s)) := if (BG == "cm8") x - get(paste0(s, "_CM8")) else x - roll_q10_centered(x)] }

D <- D[is.finite(u_CM2) & ws_CM2 >= 0.5]; cat("background:", BG, " steps:", nrow(D), "\n")
est <- function(d, s, fcol = "fS") { ok <- is.finite(d[[paste0("d_", s)]]); sum(d[[paste0("d_", s)]][ok])/sum(d[[fcol]][ok]*SP[[s]]/34.08)*TPY_PER_GS }
boot <- function(d, s, fcol = "fS", B = 400) { ww <- split(seq_len(nrow(d)), d$wk); quantile(replicate(B, est(d[unlist(ww[sample(length(ww), replace = TRUE)])], s, fcol)), c(.025, .975), na.rm = TRUE) }
R <- list(); NR <- list()
for (pp in c("all hours", "day (09-17 MST)", "night (20-06 MST)")) {
  d <- D[dom >= 0.8 & fS > 1e-3 & (pp == "all hours" | period == pp)]
  for (s in names(SP)) { ok <- is.finite(d[[paste0("d_", s)]]); if (sum(ok) < 200) next
    q <- est(d, s); ci <- boot(d, s)
    R[[length(R) + 1]] <- data.table(species = s, period = pp, H_sun_m = H_SUN, n_steps = sum(ok), weeks = uniqueN(d$wk[ok]), mean_excess_ppb = mean(d[[paste0("d_", s)]][ok]),
                                      Q_tpy = q, Q_lo = ci[1], Q_hi = ci[2]) }
  # fictitious sources, same rule (dominance vs the real sources), same species
  for (b in nb) { fc <- sprintf("fN%03d", b); dn <- D[get(fc)/(get(fc) + fS + fH + fP) >= 0.8 & get(fc) > 1e-3 & (pp == "all hours" | period == pp)]
    for (s in names(SP)) { ok <- is.finite(dn[[paste0("d_", s)]]); if (sum(ok) < 200) next
      NR[[length(NR) + 1]] <- data.table(species = s, period = pp, bearing = b, n_steps = sum(ok), Q_tpy = est(dn, s, fc)) } } }
R <- rbindlist(R); NR <- rbindlist(NR)
NS <- NR[, .(n_null = .N, null_median = median(Q_tpy), null_p90 = quantile(Q_tpy, .9), null_max = max(Q_tpy)), by = .(species, period)]
R <- merge(R, NS, by = c("species", "period"), all.x = TRUE)
R[, clears_null := Q_lo > null_p90]
print(R[, .(species, period, n_steps, weeks, exc = signif(mean_excess_ppb, 2), Q = round(Q_tpy, 2), Q_lo = round(Q_lo, 2), Q_hi = round(Q_hi, 2),
            null_med = round(null_median, 2), null_p90 = round(null_p90, 2), null_max = round(null_max, 2), clears_null)])
fwrite(R, file.path(OUT, sprintf("cm2_suncor_rates_H%g_%s.csv", H_SUN, BG))); fwrite(NR, file.path(OUT, sprintf("cm2_null_sources_H%g_%s.csv", H_SUN, BG)))

# wind rose of the CM2 - CM8 excess (10-deg bins), with source bearings, and Suncor-sector composition ratios
RO <- D[, .(n = .N, h2s = mean(d_h2s, na.rm = TRUE), benz = mean(d_benz, na.rm = TRUE), tol = mean(d_tol, na.rm = TRUE), so2 = mean(d_so2, na.rm = TRUE),
            co = mean(d_co, na.rm = TRUE), no2 = mean(d_no2, na.rm = TRUE), tvoc = mean(d_tvoc, na.rm = TRUE), dom_suncor = mean(dom, na.rm = TRUE)), by = .(wd_bin = floor(wd/10)*10)][order(wd_bin)]
print(RO[, lapply(.SD, function(x) signif(x, 2))]); fwrite(RO, file.path(OUT, sprintf("cm2_excess_rose_%s.csv", BG)))
sl <- function(y, x, d) { k <- is.finite(d[[y]]) & is.finite(d[[x]]); if (sum(k) < 200) NA_real_ else unname(coef(lm(d[[y]][k] ~ d[[x]][k]))[2]) }
for (nm in list(c("Suncor sector (dom>=0.8)", "dom >= 0.8 & fS > 1e-3"), c("Hite sector (fH dominant)", "fH/(fS+fH+fP) >= 0.8 & fH > 1e-3"))) {
  d <- D[eval(parse(text = nm[2]))]
  cat(sprintf("%s: n=%d  benzene/H2S %.3f  SO2/H2S %.3f  CO(ppm)/H2S %.4f  toluene/benzene %.2f\n", nm[1], nrow(d), sl("d_benz", "d_h2s", d), sl("d_so2", "d_h2s", d), sl("d_co", "d_h2s", d), sl("d_tol", "d_benz", d))) }
