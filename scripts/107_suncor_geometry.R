# Step 107: why does the Suncor H2S rate depend so much on Suncor's geometry? The repo primary (step 30) uses SOURCES$Suncor,
# a point at 39.803333, -104.945556, 20 m; analysis B and the suncor/ import use a uniform area over the fence polygon
# (75 points) at 3 m. Frame copied from step 102 (2025, CM8-scaled regional wind, transport, CM8 Q1 masked, 8 sites).
# Per site and geometry (point 20 m; point 3 m; fence area 20 m; fence area 3 m): zeros-retained ratio Q (ratio_by_site,
# dominance 0.3, competitors Hite + asphalt as step 30), number of dominant steps, and the mean footprint per g/s over
# those steps; the median over sites with the day-block interval. Separates the effect of release height from that of
# spreading the source over the fence.
# Output: results/suncor_geometry/by_site.csv, summary.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time()
OUT <- file.path(RESULTS, "suncor_geometry"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
P <- load_panel(); t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
i2 <- match(as.numeric(t2), as.numeric(P$t)); W <- regional_wind(P, t2); U <- W$U; V <- W$V; hr <- mst_hour(t2); day <- day_of(t2)
S <- setdiff(SITE_LIST, c("CM6", "CM9")); enh <- enhancement(P$h2s[i2, S, drop = FALSE]); sp <- sqrt(U^2 + V^2)
mask <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; cm8 <- !(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST))
SUN <- suncor_fence_points(3); SUNC20 <- data.table(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], H = 20, w = 1)
PT <- p66_points("tanks"); PR <- p66_points("rack_fug")
CEN <- list(Suncor = c(mean(SUN$lat), mean(SUN$lon)), P66 = c(weighted.mean(PT$lat, PT$w), weighted.mean(PT$lon, PT$w)))
FPS <- parallel::mclapply(S, function(s) { f <- footprint(s, U, V, hr, HITE_SPLIT); a <- footprint(s, U, V, hr, ASPHALT_SPLIT)
  list(Hite = f, Asphalt = a, Suncor = fp_table(SITES[[s]], U, V, hr, SUN), Suncor_c20 = fp_table(SITES[[s]], U, V, hr, SUNC20),
       P66_tanks = fp_table(SITES[[s]], U, V, hr, PT), P66_rack = fp_table(SITES[[s]], U, V, hr, PR)) }, mc.cores = 8); names(FPS) <- S

FA20 <- parallel::mclapply(S, function(s) fp_table(SITES[[s]], U, V, hr, suncor_fence_points(20)), mc.cores = 8); names(FA20) <- S
FP3 <- parallel::mclapply(S, function(s) fp_table(SITES[[s]], U, V, hr, data.table(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], H = 3, w = 1)), mc.cores = 8); names(FP3) <- S
G <- list(point_20m = function(s) FPS[[s]]$Suncor_c20, point_3m = function(s) FP3[[s]], fence_20m = function(s) FA20[[s]], fence_3m = function(s) FPS[[s]]$Suncor)
cm8m <- list(CM8 = cm8); R <- list(); SM <- list()
for (g in names(G)) { FP <- setNames(lapply(S, function(s) list(Hite = FPS[[s]]$Hite, Suncor = G[[g]](s), Asphalt = FPS[[s]]$Asphalt)), S)
  r <- ratio_by_site(enh, FP, "Suncor", mask, day, t2, site_mask = cm8m); ci <- boot_site_median(r$daily, nb = 300)
  R[[g]] <- rbindlist(lapply(names(r$q), function(s) data.table(geometry = g, site = s, Q_tpy = r$q[[s]], dominant_days = nrow(r$daily[[s]]), sum_fp_gs = sum(r$daily[[s]]$p), sum_obs = sum(r$daily[[s]]$o),
     mean_fp_all_transport = mean(FP[[s]]$Suncor[mask], na.rm = TRUE))))
  SM[[g]] <- data.table(geometry = g, site_median = median(r$q), ci_lo = ci[1], ci_hi = ci[3]) }
R <- rbindlist(R); SM <- rbindlist(SM)
pub <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & regime == "transport" & period == "2025" & target == "Suncor"]
stopifnot(abs(SM[geometry == "point_20m"]$site_median - pub$site_median) < 1e-6); cat("point 20 m reproduces the primary Suncor\n")
BR <- rbindlist(lapply(S, function(s) data.table(site = s, d_suncor_m = bearing(SITES[[s]], SOURCES$Suncor[1:2])[["dist"]])))
R <- BR[R, on = "site"]
fwrite(R[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "by_site.csv")); fwrite(SM[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "summary.csv"))
options(width = 200); print(SM); print(dcast(R, site + d_suncor_m ~ geometry, value.var = "Q_tpy")); print(dcast(R, site ~ geometry, value.var = "mean_fp_all_transport")); print(dcast(R, site ~ geometry, value.var = "sum_obs"))
