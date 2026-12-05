# Step 44: search for H2S sources not in the model (the NNW signal at CM9 and the NNW null point).
#  (1) Residual roses: 2025 transport, per site, H2S enhancement (gain-corrected) minus the modelled contribution of
#      Hite (20.7 t/yr, area split), Suncor (6.2) and P66 (1.8), by 10-deg wind sector.
#  (2) Grid scan: a ground-level point source at every node of a ~550 m grid; for each node the least-squares rate
#      fitted to the residuals of all sites (Q = sum r f / sum f^2, kept if > 0) and the improvement in fit it buys
#      (dSSE = (sum r f)^2 / sum f^2).  The dSSE maximum marks where an extra source best explains what the known
#      sources do not.  Run with all sites, without CM9, and without CM6 and CM9 (a source seen by one site cannot be
#      located).  Output: results/unknown_source_*.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
P <- load_panel(gases = FALSE); K <- load_keys()
tt <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); i <- match(as.numeric(tt), as.numeric(P$t))
W <- regional_wind(P, tt); U <- W$U; V <- W$V; sp <- sqrt(U^2 + V^2); hr <- mst_hour(tt); wf <- wind_from(U, V)
sites <- SITE_LIST; base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
EH <- enhancement(P$h2s[i, sites]); for (s in sites) EH[, s] <- EH[, s]/site_gain(s, tt)
EH[tt < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA
qH <- K$invert_2024_2025$hite_2025_transport; est <- fread(file.path(RESULTS, "estimates.csv"))
qS <- est[part == "B_cm8wind" & target == "Suncor" & regime == "transport" & period == "2025"]$site_median
qR <- K$invert_2024_2025$refinery_2025_transport; qP <- max(qR - qS, 0); qA <- K$invert_2024_2025$asphalt_2025_transport
R <- EH; for (s in sites) { pred <- (footprint(s, U, V, hr, HITE_SPLIT)*qH + footprint(s, U, V, hr, list(Suncor = 1))*qS + footprint(s, U, V, hr, list(P66 = 1))*qP + footprint(s, U, V, hr, ASPHALT_SPLIT)*qA)/TPY_PER_GS
  R[, s] <- EH[, s] - pred; R[!base, s] <- NA }
cat(sprintf("known sources: Hite %.1f, Suncor %.1f, P66 %.1f, asphalt plants %.1f t/yr\n", qH, qS, qP, qA))
rose <- rbindlist(lapply(sites, function(s) data.table(site = s, sector = (wf %/% 10)*10, obs = EH[, s], resid = R[, s])[is.finite(resid), .(n = .N, obs = mean(obs), resid = mean(resid)), keyby = .(site, sector)]))
wcsv(rose, file.path(RESULTS, "unknown_source_residual_roses_2025.csv"))
top <- rose[n >= 200][order(-resid)][, head(.SD, 3), by = site]; print(top[order(site)], digits = 2)
# grid scan
glat <- seq(39.760, 39.900, by = 0.005); glon <- seq(-105.040, -104.860, by = 0.0065); G <- CJ(lat = glat, lon = glon)
near <- sapply(seq_len(nrow(G)), function(k) min(sapply(sites, function(s) bearing(SITES[[s]], c(G$lat[k], G$lon[k]))["dist"]))); G <- G[near > 400]
cat("grid nodes:", nrow(G), "\n")
num <- matrix(0, nrow(G), length(sites), dimnames = list(NULL, sites)); den <- num
for (k in seq_len(nrow(G))) { SOURCES$Scan <- c(G$lat[k], G$lon[k], 3)
  for (s in sites) { f <- footprint(s, U, V, hr, list(Scan = 1)); ok <- is.finite(R[, s]) & is.finite(f) & f > 0
    num[k, s] <- sum(R[ok, s]*f[ok]); den[k, s] <- sum(f[ok]^2) } }
scan <- function(use) { n <- rowSums(num[, use, drop = FALSE]); d <- rowSums(den[, use, drop = FALSE])
  data.table(G, Q_tpy = pmax(n/d, 0)*TPY_PER_GS, dSSE = ifelse(n > 0, n^2/d, 0), n_sites_pos = rowSums(num[, use, drop = FALSE] > 0)) }
sets <- list(all = sites, no_cm9 = setdiff(sites, "CM9"), no_cm6_cm9 = setdiff(sites, c("CM6", "CM9")))
S <- rbindlist(lapply(names(sets), function(nm) scan(sets[[nm]])[, set := nm])); S[, dSSE_rel := dSSE/max(dSSE), by = set]
wcsv(S, file.path(RESULTS, "unknown_source_grid_scan_2025.csv"))
for (nm in names(sets)) { cat("\n--", nm, "-- top nodes\n"); print(S[set == nm][order(-dSSE)][1:8, .(lat, lon, Q_tpy, dSSE_rel, n_sites_pos)], digits = 4) }
pk <- S[set == "no_cm6_cm9"][which.max(dSSE)]
record("unknown_source_2025", peak_lat_all = S[set == "all"][which.max(dSSE)]$lat, peak_lon_all = S[set == "all"][which.max(dSSE)]$lon,
  peak_lat_no_cm6_cm9 = pk$lat, peak_lon_no_cm6_cm9 = pk$lon, peak_q_no_cm6_cm9 = pk$Q_tpy)
