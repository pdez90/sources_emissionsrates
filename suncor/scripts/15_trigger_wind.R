# Sensor-triggered canisters (2025, parsed by 14): wind at the triggering site over the sampled hour (trigger time,
# local clock -> MST: minus 1 h in daylight time), and Suncor / Hite / P66 footprints there.
suppressMessages(library(data.table))
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(.repo, "R", "mobile_osse.R"))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); H_SUN <- 3
poly <- matrix(c(-104.9504217742732,39.80993596916467,-104.951129855736,39.80888162638696,-104.9497890166989,39.80728905856763,-104.949787635057,39.80537616010483,-104.9520601104563,39.80537869135538,-104.9521797790558,39.8048584345692,-104.9528319158806,39.80420910614856,-104.9535574963524,39.80367134015449,-104.9542093402778,39.80255561620797,-104.9550052492852,39.8020568134741,-104.955489232298,39.80192691282866,-104.9555108562623,39.80127765741008,-104.9545661647464,39.80103693041438,-104.9547120971629,39.80046187729612,-104.9541564579976,39.79983148813272,-104.9536605128155,39.79872547993104,-104.9533115909869,39.79834797226059,-104.9525785066974,39.79829858324175,-104.9517798025105,39.79824601993752,-104.9512006961458,39.79780343926262,-104.952292073385,39.79716666283401,-104.9506529873277,39.79624000864251,-104.9488657994744,39.79567814319133,-104.9468683821988,39.79830216016205,-104.9455193594377,39.80005818470849,-104.9419835493803,39.79993022997353,-104.9418898381865,39.79836031355305,-104.9402272929083,39.79834027471153,-104.9387688764059,39.80033413712174,-104.9404107586066,39.80185279766469,-104.9404055866312,39.80490907856299,-104.9409564080305,39.80528153804573,-104.9504217742732,39.80993596916467), ncol = 2, byrow = TRUE)
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i,1]; yi <- P[i,2]; xj <- P[j,1]; yj <- P[j,2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
GR <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); GR <- GR[inpoly(lon, lat, poly)]
for (i in seq_len(nrow(GR))) SOURCES[[sprintf("SunG%02d", i)]] <- c(GR$lat[i], GR$lon[i], H_SUN)
SUNPARTS <- setNames(as.list(rep(1/nrow(GR), nrow(GR))), sprintf("SunG%02d", seq_len(nrow(GR))))
T <- fread(file.path(BASE, "processed", "ccnd_canister_triggered_2025.csv"))
E <- unique(T[, .(site, date = as.Date(date), trigger_time)])
E[, loc := as.POSIXct(paste(date, sub("([ap])$", " \\1m", trigger_time)), format = "%Y-%m-%d %I:%M %p", tz = "UTC")]
E[, dst := as.POSIXlt(as.POSIXct(paste(date, "12:00"), tz = "America/Denver"))$isdst == 1][, t0 := loc - dst*3600]
Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"))[, t := as.POSIXct(t_mst, tz = "UTC")]
R <- rbindlist(lapply(seq_len(nrow(E)), function(i) { e <- E[i]; w <- Wd[t >= e$t0 & t < e$t0 + 3600]
  u <- w[[paste0("u_", e$site)]]; v <- w[[paste0("v_", e$site)]]; k <- is.finite(u) & is.finite(v); n <- sum(k)
  if (n == 0) return(data.table(site = e$site, date = e$date, t_mst = e$t0, wind_from = NA_real_, ws = NA_real_, fS = NA_real_, fH = NA_real_, fP = NA_real_))
  hr <- as.POSIXlt(w$t[k], tz = "UTC")$hour; s <- SITES[[e$site]]
  data.table(site = e$site, date = e$date, t_mst = e$t0, wind_from = round(median(wind_from(u[k], v[k]))), ws = round(mean(sqrt(u[k]^2 + v[k]^2)), 1),
    fS = mean(fp_points(rep(s[1], n), rep(s[2], n), u[k], v[k], hr, parts = SUNPARTS, zr = 3)),
    fH = mean(fp_points(rep(s[1], n), rep(s[2], n), u[k], v[k], hr, parts = HITE_SPLIT, zr = 3)),
    fP = mean(fp_points(rep(s[1], n), rep(s[2], n), u[k], v[k], hr, parts = list(P66 = 1), zr = 3))) }))
R[, bearing_to_suncor := sapply(site, function(s) round(bearing(SITES[[s]], c(mean(GR$lat), mean(GR$lon)))[1]))]
R[, dominant := fifelse(pmax(fS, fH, fP) < 0.05, "none (upwind of all three)", c("Suncor", "Hite", "P66")[max.col(cbind(fS, fH, fP), ties.method = "first")])]
W <- dcast(T, site + date ~ compound, value.var = "ppb")[, date := as.Date(date)]
R <- merge(R, W, by = c("site", "date"))[order(date)]
print(R[, .(date, site, t_mst = format(t_mst, "%H:%M"), wind_from, ws, bearing_to_suncor, fS = signif(fS, 2), fH = signif(fH, 2), dominant, butane, propane, `n-pentane`, benzene, toluene)])
fwrite(R, file.path(OUT, "canister_triggered_2025_wind.csv"))
