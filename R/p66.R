# Phillips 66 and Suncor source geometries for scripts 100-103 (not sourced by src_files(); scripts source it explicitly).
# Inputs: data/reference/p66_sources_for_simulation.csv, p66_tanks.csv, suncor_fence_polygon.csv (each with a source header).
# Kernel: the repo Gaussian (R/gaussian.R: Briggs urban sigmas, Pasquill class from speed and hour, ground reflection,
# receptor 3 m), extended here only to allow a time-varying release height for the vapour combustion unit (VCU) stack:
# effective height = stack height + Briggs (1975) final buoyant rise, with buoyancy flux F = g v d^2/4 (Ts - Ta)/Ts, Ta = 288 K;
# neutral/unstable (classes A-D): dh = 21.425 F^0.75/u (F < 55) or 38.71 F^0.6/u; stable (E-F): dh = 2.6 (F/(u s))^(1/3),
# s = g/Ta x 0.02 K/m; u = the regional wind speed (floored at 1 m/s); the smaller of the two in stable hours. No downwash.
P66_REF <- function(f) fread(file.path(REPO, "data", "reference", f), skip = 1)
# Suncor's Method 325 temporal fit (suncor/scripts/08: two-way fixed effects, uniform fence area at 3 m, WebFIRE record June 2022 - September 2026, EIP otherwise):
# read from SUNCOR_RESULTS if set, else from the pushed suncor-import-fixes branch. Returns the fS row (Q_suncor_tpy, Q_lo, Q_hi).
suncor_m325_fit <- function(f = "method325_suncor_benzene_rate_H3_fence_twoway_combined_webfire2026.csv", model = "fS") {
  p <- file.path(Sys.getenv("SUNCOR_RESULTS", "/nonexistent"), f); d <- if (file.exists(p)) fread(p) else fread(text = paste(system2("git", c("-C", REPO, "show", paste0("origin/suncor-import-fixes:suncor/results/", f)), stdout = TRUE), collapse = "\n"))
  mm <- model; d[which(d[["model"]] == mm)] }
pip <- function(x, y, P) { n <- nrow(P); ins <- logical(length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i, 1]; yi <- P[i, 2]; xj <- P[j, 1]; yj <- P[j, 2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
suncor_fence_points <- function(H = 3) { F <- P66_REF("suncor_fence_polygon.csv")
  G <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); G <- G[pip(lon, lat, as.matrix(F[, .(lon, lat)]))]
  data.table(lat = G$lat, lon = G$lon, H = H, w = 1/nrow(G)) }
briggs_dh <- function(u, cls, d, Ts, vs, Ta = 288) { g <- 9.81; F <- g*vs*d^2/4*(Ts - Ta)/Ts; u <- pmax(u, 1)
  dn <- if (F < 55) 21.425*F^0.75/u else 38.71*F^0.6/u; s <- g/Ta*0.02; ds <- 2.6*(F/(u*s))^(1/3); ifelse(cls >= 4, pmin(dn, ds), dn) }
# P66 groups as point tables (lat, lon, H, w; H = NA for the VCU -> time-varying effective height)
# opts: tank_geom "individual" | "area"; tank_H; vcu = list(H, d, Ts, vs); shift_m = c(dN, dE) for rack/VCU; inventory "TRI" | "NEI"
p66_points <- function(group, opts = list()) { o <- modifyList(list(tank_geom = "individual", tank_H = 9.1, vcu = list(H = 37.5, d = 1.66, Ts = 807, vs = 7.25), shift_m = c(0, 0), inventory = "TRI"), opts)
  S <- P66_REF("p66_sources_for_simulation.csv"); rk <- S[source == "P66_VCU"]
  la <- rk$lat + o$shift_m[1]/110540; lo <- rk$lon + o$shift_m[2]/(111320*cos(39.8*pi/180))
  switch(group,
    tanks = if (o$tank_geom == "individual") { T <- P66_REF("p66_tanks.csv"); wt <- if (o$inventory == "NEI") T$benzene_NEI2020_t_yr else T$benzene_TRI2025_t_yr
      data.table(lat = T$lat, lon = T$lon, H = o$tank_H, w = wt/sum(wt))[w > 0] } else {
      a <- S[source == "P66_TANKS_AREA"]; G <- CJ(lat = seq(a$lat_min, a$lat_max, length.out = 3), lon = seq(a$lon_min, a$lon_max, length.out = 5)); data.table(lat = G$lat, lon = G$lon, H = o$tank_H, w = 1/nrow(G)) },
    rack_fug = data.table(lat = la, lon = lo, H = S[source == "P66_RACK_FUG"]$release_height_m, w = 1),
    vcu = data.table(lat = la, lon = lo, H = NA_real_, w = 1, hs = o$vcu$H, d = o$vcu$d, Ts = o$vcu$Ts, vs = o$vcu$vs)) }
# benzene inventory (t/yr) per P66 group
p66_benzene <- function(inventory = "TRI") { S <- P66_REF("p66_sources_for_simulation.csv")
  if (inventory == "TRI") c(tanks = S[source == "P66_TANKS_AREA"]$benzene_TRI2025_t_yr, rack_fug = S[source == "P66_RACK_FUG"]$benzene_TRI2025_t_yr, vcu = S[source == "P66_VCU"]$benzene_TRI2025_t_yr)
  else c(tanks = S[source == "P66_TANKS_AREA"]$benzene_NEI2020_t_yr, rack_fug = S[source == "P66_RACK_FUG"]$benzene_NEI2020_t_yr, vcu = S[source == "P66_VCU"]$benzene_NEI2020_t_yr) }
# footprint (ppb per g/s, H2S scale as R/gaussian.R; x 1.19 for ug/m3) at receptor `rec` (lat, lon) from a point table
fp_table <- function(rec, U, V, hr, pts, zr = 3, umin = 0.5) {
  n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); out <- numeric(length(U))
  for (k in seq_len(nrow(pts))) {
    bd <- bearing(rec, c(pts$lat[k], pts$lon[k])); H <- if (is.na(pts$H[k])) pts$hs[k] + briggs_dh(n, cls, pts$d[k], pts$Ts[k], pts$vs[k]) else pts$H[k]
    dth <- angdiff(wf, bd["bearing"])*pi/180; xd <- bd["dist"]*cos(dth); yd <- bd["dist"]*sin(dth); xd[xd <= 10] <- NA
    g <- sig(xd, cls); cc <- pts$w[k]/(2*pi*sp*g$sy*g$sz)*exp(-yd^2/(2*g$sy^2))*(exp(-(zr - H)^2/(2*g$sz^2)) + exp(-(zr + H)^2/(2*g$sz^2)))
    cc[!is.finite(cc)] <- 0; out <- out + cc*1e6*PPB_PER_UGM3 }
  out[!is.finite(U) | !is.finite(V)] <- NA; out }
# NuStar (Sunoco LP) terminal: tank-area grid (about 60 m) inside its polygon at tank_H; VCU placeholder stack at the centroid
nustar_points <- function(group, opts = list()) { o <- modifyList(list(tank_H = 9.1, vcu = list(H = 37.5, d = 1.66, Ts = 807, vs = 7.25), shift_m = c(0, 0)), opts)
  S <- P66_REF("nustar_sources_for_simulation.csv"); P <- P66_REF("nustar_tank_polygon.csv")
  switch(group, tanks = { G <- CJ(lat = seq(min(P$lat) + 0.00025, max(P$lat), by = 0.00055), lon = seq(min(P$lon) + 0.00035, max(P$lon), by = 0.0007))
      G <- G[pip(lon, lat, as.matrix(P[, .(lon, lat)]))]; data.table(lat = G$lat, lon = G$lon, H = o$tank_H, w = 1/nrow(G)) },
    vcu = { v <- S[source == "NUSTAR_VCU"]; data.table(lat = v$lat + o$shift_m[1]/110540, lon = v$lon + o$shift_m[2]/(111320*cos(39.8*pi/180)), H = NA_real_, w = 1, hs = o$vcu$H, d = o$vcu$d, Ts = o$vcu$Ts, vs = o$vcu$vs) }) }
# convex hull area grid (clusters in south_tank_clusters_osm.csv)
cluster_points <- function(k, H) { C <- P66_REF("south_tank_clusters_osm.csv")[cluster == k]; P <- as.matrix(C[, .(lon, lat)])
  G <- CJ(lat = seq(min(P[, 2]) + 0.000275, max(P[, 2]), by = 0.00055), lon = seq(min(P[, 1]) + 0.00035, max(P[, 1]), by = 0.0007)); G <- G[pip(lon, lat, P)]
  data.table(lat = G$lat, lon = G$lon, H = H, w = 1/nrow(G)) }
