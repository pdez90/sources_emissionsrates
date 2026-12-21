# Step 142: is the H2S at CM2 tied to wind from Suncor? (extends step 140; owner's request, 20 Dec 2026)
# The original CM2 test (CM2's own wind, >= 0.5 m/s; Suncor fence area at 3 m; >= 80% of the Suncor + Hite + P66 footprint), corrected CM2 position, 2025.
# 1. cm2_day_shift.csv: the same estimate with CM2's H2S moved against the wind by 7-358 whole days. Monitor, source, wind, gaps in the wind and hour of day are
#    unchanged, so any value above the moved ones needs a real link between H2S and wind from Suncor. Done (a) with all H2S and (b) without the H2S of hours
#    when Hite was upwind of CM2 (Hite share of the Hite + Suncor + P66 footprint >= 20%), because moved Hite plumes would otherwise raise the comparison.
# 2. cm2_by_wind_sector.csv: mean H2S enhancement at CM2 by 20-degree sector of CM2's wind, all hours, night (20-06) and day (09-17), with the
#    95% interval from 500 week-block bootstraps. Suncor's fence centroid is at 43 degrees, Hite at 1, Phillips 66 at 86.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); OUT <- file.path(RESULTS, "suncor_detection"); P <- load_panel(); tt <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); i <- match(as.numeric(tt), as.numeric(P$t))
t2 <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), max(tt), by = 300); x2 <- P$h2s[match(as.numeric(t2), as.numeric(P$t)), "CM2", drop = FALSE]; E <- enhancement(x2)[match(as.numeric(tt), as.numeric(t2)), 1]
U <- P$u[i, "CM2"]; V <- P$v[i, "CM2"]; hr <- as.POSIXlt(tt)$hour; W <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "ws_CM2")); ws <- W$ws_CM2[match(format(tt, "%Y-%m-%d %H:%M:%S"), format(W$t_mst, "%Y-%m-%d %H:%M:%S"))]; ok <- is.finite(U) & is.finite(ws) & ws >= 0.5
src <- function(sp) rbindlist(lapply(names(sp), function(n) data.table(lat = SOURCES[[n]][1], lon = SOURCES[[n]][2], H = SOURCES[[n]][3], w = sp[[n]]))); f <- function(p) fp_table(SITES$CM2, U, V, hr, p)
fS <- f(suncor_fence_points(3)); fH <- f(src(HITE_SPLIT)); fP <- f(src(list(P66 = 1))); sel <- which(ok & fS > 1e-3 & fS/(fS + fH + fP) >= 0.8); hu <- is.finite(fH) & (fH + fS + fP) > 1e-3 & fH/(fH + fS + fP) >= 0.2
Q <- function(x) { k <- is.finite(x[sel]); sum(x[sel][k])/sum(fS[sel][k])*TPY_PER_GS }; NT <- length(tt); mv <- function(x, d) x[((seq_len(NT) - 1L + d*288L) %% NT) + 1L]; Eh <- E; Eh[hu] <- NA
D <- 7:358; R <- rbindlist(lapply(list(`all CM2 H2S` = E, `without hours when Hite was upwind` = Eh), function(x) { q <- sapply(D, function(d) Q(mv(x, d))); data.table(real = Q(x), moved_median = median(q), moved_p05 = quantile(q, .05), moved_p95 = quantile(q, .95), moved_max = max(q), percentile = 100*mean(q < Q(x))) }), idcol = "h2s_used")
sg <- function(d) { d <- copy(d); n <- names(d)[sapply(d, is.double)]; d[, (n) := lapply(.SD, signif, 4), .SDcols = n][] }; fwrite(sg(R), file.path(OUT, "cm2_day_shift.csv")); options(width = 200); print(sg(R))
DT <- data.table(x = E, sec = (round(wind_from(U, V)/20)*20) %% 360, hr, wk = format(tt, "%G-%V"))[ok & is.finite(x)]; set.seed(142)
SEC <- rbindlist(lapply(list(all = 0:23, night = c(20:23, 0:5), day = 9:16), function(h) DT[hr %in% h, { w <- .SD[, .(s = sum(x), n = .N), by = wk]; b <- replicate(500, { j <- sample.int(nrow(w), replace = TRUE); sum(w$s[j])/sum(w$n[j]) }); .(steps = .N, mean_ppb = mean(x), lo = quantile(b, .025), hi = quantile(b, .975)) }, by = sec]), idcol = "period")[order(period, sec)]
fwrite(sg(SEC), file.path(OUT, "cm2_by_wind_sector.csv")); print(dcast(sg(SEC), sec ~ period, value.var = c("mean_ppb", "steps")))
record("suncor_cm2_direction", real_all = R$real[1], moved_p95_all = R$moved_p95[1], percentile_all = R$percentile[1], real_nohite = R$real[2], moved_median_nohite = R$moved_median[2], moved_p95_nohite = R$moved_p95[2], percentile_nohite = R$percentile[2])
# ---- 3. can CM2's own wind direction be trusted in 2025? ----
# cm2_vane_offset.csv: median difference (degrees) between CM2's wind direction and CM8, Denver airport and (from October) Birch Street, by month; hourly vector means, all speeds
#   >= 0.5 m/s (CM2, CM8, Birch) and >= 3 m/s (airport). cm2_vane_test.csv: the estimate and the moved-days comparison of part 1 for January-March and April-December, with CM2's
#   wind as recorded and with CM2's direction corrected by its monthly median offset from CM8 (speed unchanged).
hb <- bin_end(tt, 3600); hv <- function(u, v, b = hb) data.table(b = as.numeric(b), u, v)[, .(u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE)), by = b][is.finite(u)]
a <- hv(U, V); c8 <- hv(P$u[i, "CM8"], P$v[i, "CM8"]); dn <- den_load()[, .(b = as.numeric(t), u, v)]; b5 <- birch_five_min(); bi <- hv(b5$u, b5$v, bin_end(b5$t, 3600))
cmp <- function(r, nm, m) { z <- merge(a, r, by = "b", suffixes = c("", "r"))[sqrt(u^2 + v^2) >= 0.5 & sqrt(ur^2 + vr^2) >= m]; z[, .(against = nm, hours = .N, offset = median(angdiff(wind_from(u, v), wind_from(ur, vr))), p25 = quantile(angdiff(wind_from(u, v), wind_from(ur, vr)), .25), p75 = quantile(angdiff(wind_from(u, v), wind_from(ur, vr)), .75)), by = .(month = as.integer(format(as.POSIXct(b - 1800, origin = "1970-01-01", tz = TZ_MST), "%m")))] }
VO <- rbind(cmp(c8, "CM8", 0.5), cmp(dn, "Denver airport", 3), cmp(bi, "Birch Street", 0.5))[order(against, month)]; fwrite(sg(VO), file.path(OUT, "cm2_vane_offset.csv")); print(dcast(VO, month ~ against, value.var = c("offset", "hours")))
mo <- as.integer(format(tt - 150, "%m", tz = TZ_MST)); off <- VO[against == "CM8"]$offset[match(mo, VO[against == "CM8"]$month)]; th <- off*pi/180; ang <- (wind_from(U, V) - off)*pi/180; sp <- sqrt(U^2 + V^2); UC <- -sp*sin(ang); VC <- -sp*cos(ang)
one <- function(U, V, keep, lab) { f <- function(p) fp_table(SITES$CM2, U, V, hr, p); fS <- f(suncor_fence_points(3)); fH <- f(src(HITE_SPLIT)); fP <- f(src(list(P66 = 1))); s <- which(ok & keep & fS > 1e-3 & fS/(fS + fH + fP) >= 0.8)
  q1 <- function(x) { k <- is.finite(x[s]); sum(x[s][k])/sum(fS[s][k])*TPY_PER_GS }; q <- sapply(D, function(d) q1(mv(E, d))); data.table(case = lab, steps = length(s), real = q1(E), moved_median = median(q), moved_p95 = quantile(q, .95), moved_max = max(q), percentile = 100*mean(q < q1(E))) }
j1 <- mo <= 3; VT <- rbind(one(U, V, j1, "January-March, as recorded"), one(U, V, !j1, "April-December, as recorded"), one(UC, VC, j1, "January-March, direction corrected to CM8"), one(UC, VC, !j1, "April-December, direction corrected to CM8"), one(UC, VC, rep(TRUE, NT), "all 2025, direction corrected to CM8"))
fwrite(sg(VT), file.path(OUT, "cm2_vane_test.csv")); print(sg(VT))
S3 <- rbindlist(lapply(list(`Jan-Mar recorded` = list(U, V, j1), `Apr-Dec recorded` = list(U, V, !j1), `Jan-Mar corrected` = list(UC, VC, j1), `Apr-Dec corrected` = list(UC, VC, !j1)), function(z) { k <- ok & z[[3]] & is.finite(E); data.table(sec = (round(wind_from(z[[1]][k], z[[2]][k])/20)*20) %% 360, x = E[k])[, .(mean_ppb = mean(x), steps = .N), by = sec] }), idcol = "case")[order(case, sec)]
fwrite(sg(S3), file.path(OUT, "cm2_by_wind_sector_vane.csv")); print(dcast(sg(S3), sec ~ case, value.var = "mean_ppb"))
vk <- function(lab, col) VT[case == lab][[col]]
record("suncor_cm2_vane", corrected_all_real = vk("all 2025, direction corrected to CM8", "real"), corrected_all_percentile = vk("all 2025, direction corrected to CM8", "percentile"),
  corrected_all_moved_median = vk("all 2025, direction corrected to CM8", "moved_median"), corrected_all_moved_p95 = vk("all 2025, direction corrected to CM8", "moved_p95"),
  aprdec_recorded_real = vk("April-December, as recorded", "real"), aprdec_recorded_percentile = vk("April-December, as recorded", "percentile"),
  aprdec_corrected_real = vk("April-December, direction corrected to CM8", "real"), aprdec_corrected_percentile = vk("April-December, direction corrected to CM8", "percentile"),
  janmar_recorded_real = vk("January-March, as recorded", "real"), janmar_corrected_real = vk("January-March, direction corrected to CM8", "real"))
