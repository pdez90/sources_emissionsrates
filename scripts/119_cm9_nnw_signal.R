# Step 119: CM9's north-northwest H2S signal on its own (owner's review, 18 Dec 2026). CM9 stays out of every primary inversion.
# Data: step-106 hourly frame (2025 CCND hourly mean enhancement / gain, CM8-scaled regional wind, regimes), Apr-Dec 2025
# (the T101 era used throughout; January 2025 is suspect at CM3/CM5, step 116).
# (1) Polar summary: 10-degree wind-from sectors x speed bins (0.8-1.5, 1.5-3, >3 m/s), transport hours: mean enhancement,
#     hours, and the conditional probability function CPF = share of the sector's hours above CM9's own 90th percentile of
#     enhancement (all hours). Stagnant hours (< 0.8 m/s) reported separately (no direction).
# (2) Bearing: the sector with the largest mean enhancement (>= 30 hours), refined by the enhancement-weighted circular mean
#     of wind-from directions over hours above the 90th percentile within +-30 deg of it.
# (3) Distance: candidate point sources at 3 m along that bearing every 250 m from 250 m to 6 km; for each, the steady-plume
#     footprint (R/gaussian.R, same wind and stability as every estimate) is fitted to CM9's transport-hour enhancement by
#     non-negative least squares on hourly values (with a constant); report SSE reduction vs constant-only and the implied rate,
#     with a day-block bootstrap (200) of the best distance.
# (4) Time of day: mean enhancement by MST hour for hours with wind from within +-30 deg of the bearing vs all other hours.
# (5) What lies on that bearing: every modelled source and Metro sewer device (data/reference/metro_gis) within +-15 deg of
#     the bearing and 6 km, with distance.
# Outputs: results/cm9_signal/{polar.csv, stagnant.csv, distance_scan.csv, diurnal.csv, on_bearing.csv, summary.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "cm9_signal"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
H <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025" & site == "CM9" & t >= as.POSIXct("2025-04-01 01:00:00", tz = TZ_MST)]
H <- H[is.finite(enh)]; H[, `:=`(wf = wind_from(u, v), e = pmax(enh, 0))]; p90 <- quantile(H$e, 0.9)
TR <- H[regime != "stagnation" & is.finite(wf)]; TR[, `:=`(sec = (floor(wf/10)*10) %% 360, sp = cut(ws, c(0.8, 1.5, 3, Inf), right = FALSE))]
POL <- TR[, .(hours = .N, mean_enh = mean(e), cpf = mean(e > p90)), by = .(sector = sec, speed = sp)][order(speed, sector)]
SEC <- TR[, .(hours = .N, mean_enh = mean(e), cpf = mean(e > p90)), by = .(sector = sec)][order(sector)]
fwrite(rbind(POL[, speed := as.character(speed)], SEC[, speed := "all transport"])[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "polar.csv"))
ST <- H[, .(hours = .N, mean_enh = mean(e), cpf = mean(e > p90)), by = regime]; fwrite(ST[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "stagnant.csv"))
b0 <- SEC[hours >= 30][which.max(mean_enh)]$sector + 5
hi <- TR[e > p90 & abs(angdiff(wf, b0)) <= 30]; BRG <- (atan2(sum(hi$e*sin(hi$wf*pi/180)), sum(hi$e*cos(hi$wf*pi/180)))*180/pi) %% 360
cat(sprintf("peak sector %g, refined bearing %.0f deg (from %d hours)\n", b0, BRG, nrow(hi)))
# distance scan
site <- ALL_SITES$CM9; D <- seq(250, 6000, by = 250); dd <- day_of(TR$t)
cand <- function(dist) { dx <- dist*sin(BRG*pi/180); dy <- dist*cos(BRG*pi/180)
  c(site[1] + dy/110540, site[2] + dx/(111320*cos(39.81*pi/180)), 3) }
FPC <- sapply(D, function(dist) { SOURCES$cand_ <<- cand(dist); footprint("CM9", TR$u, TR$v, TR$hr, list(cand_ = 1)) }); SOURCES$cand_ <- NULL
fitd <- function(k) { y <- TR$e[k]; s0 <- sum((y - mean(y))^2)
  sapply(seq_along(D), function(j) { X <- cbind(1, FPC[k, j]); f <- nnls::nnls(X, y); c(1 - sum((y - X %*% f$x)^2)/s0, f$x[2]*TPY_PER_GS) }) }
F0 <- fitd(seq_len(nrow(TR))); DS <- data.table(distance_m = D, sse_reduction = F0[1, ], rate_t_per_yr = F0[2, ])
ud <- unique(dd); set.seed(119); idx <- split(seq_along(dd), dd)
BD <- replicate(200, { k <- unlist(idx[as.character(sample(ud, length(ud), TRUE))], use.names = FALSE); D[which.max(fitd(k)[1, ])] })
fwrite(DS[, lapply(.SD, signif, 3)], file.path(OUT, "distance_scan.csv"))
# diurnal
H[, on := is.finite(wf) & regime != "stagnation" & abs(angdiff(wf, BRG)) <= 30]
DI <- H[, .(hours = .N, mean_enh = mean(e)), by = .(hour_mst = hr, wind = fifelse(on, "from bearing +-30", fifelse(regime == "stagnation", "stagnant", "other directions")))][order(wind, hour_mst)]
fwrite(DI[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "diurnal.csv"))
# what lies on the bearing
ob <- rbindlist(lapply(names(SOURCES), function(s) data.table(type = "modelled source", name = s, lat = SOURCES[[s]][1], lon = SOURCES[[s]][2])))
dv <- jsonlite::fromJSON(file.path(REPO, "data", "reference", "metro_gis", "metro_sewer_devices.geojson"), simplifyVector = FALSE)$features
dv <- rbindlist(lapply(dv, function(f) data.table(type = paste("Metro", f$properties$ASSETTYPE_name), name = paste(f$properties$INTERCEPTOR_name, if (is.null(f$properties$FACILITYNAME)) "" else f$properties$FACILITYNAME), lat = f$geometry$coordinates[[2]], lon = f$geometry$coordinates[[1]])))
OB <- rbind(ob, dv); bd <- t(sapply(seq_len(nrow(OB)), function(i) bearing(site, c(OB$lat[i], OB$lon[i])))); OB[, `:=`(bearing = bd[, 1], distance_m = bd[, 2])]
OB <- OB[abs(angdiff(bearing, BRG)) <= 15 & distance_m <= 6000][order(distance_m)]
fwrite(OB[, lapply(.SD, function(x) if (is.double(x)) signif(x, 6) else x)], file.path(OUT, "on_bearing.csv"))
SM <- data.table(item = c("hours (Apr-Dec 2025, finite enhancement)", "90th percentile enhancement (ppb)", "peak 10-deg sector (centre, deg)", "refined bearing (deg from N)",
  "best-fit distance (m)", "best-fit distance, bootstrap 2.5%", "best-fit distance, bootstrap 97.5%", "SSE reduction at best distance", "implied rate at best distance (t/yr, 3 m point)",
  "mean enhancement, wind from bearing +-30 (ppb)", "mean enhancement, other transport directions (ppb)", "mean enhancement, stagnant (ppb)", "share of enhancement-sum from bearing +-30", "share of hours from bearing +-30"),
  value = c(nrow(H), p90, b0, BRG, D[which.max(F0[1, ])], quantile(BD, 0.025), quantile(BD, 0.975), max(F0[1, ]), F0[2, which.max(F0[1, ])],
  H[on == TRUE, mean(e)], H[on == FALSE & regime != "stagnation", mean(e)], H[regime == "stagnation", mean(e)], H[on == TRUE, sum(e)]/sum(H$e), mean(H$on)))
fwrite(SM[, value := signif(value, 3)], file.path(OUT, "summary.csv"))
options(width = 200); print(SM); print(SEC[order(-mean_enh)][1:8]); print(DS[order(-sse_reduction)][1:6]); print(table(BD)); print(OB[, .N, by = type]); print(OB[type == "modelled source" | !grepl("MANHOLE|STOP LOG|TEST", type)][1:20])
print(dcast(DI, hour_mst ~ wind, value.var = "mean_enh"))
