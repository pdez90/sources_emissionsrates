# Methane at Hite (steps 70-73): Hite geometry, neighbouring facilities, the Oct 2025 car survey file and the valley wind.
# Ported from the satellite cross-checks (Methane_AMMBEC/satellite, scripts 06-10) into this repo's conventions.
#
# Hite geometry. "split" (default) is the repo's area split: main 39.8069, -104.9549 (52 ha, weight 52/66) and north 39.8140,
# -104.9561 (14 ha, 14/66), OSM ways 851439381 / 1482663200 (SOURCES, HITE_SPLIT in config.R). Each part's footprint radius is
# its area-equivalent radius. "point" is the single point the satellite scripts used (EPA RMP 100000057715, 6450 York St),
# kept only to compare with their results; its footprint radius (0.45 km) is the equivalent radius of the whole 66 ha.
hite_geometry <- function(which = c("split", "point")) {
  which <- match.arg(which)
  if (which == "split") data.table(part = c("HiteMain", "HiteNorth"), lat = c(SOURCES$HiteMain[1], SOURCES$HiteNorth[1]),
                                   lon = c(SOURCES$HiteMain[2], SOURCES$HiteNorth[2]), w = c(HITE_SPLIT$HiteMain, HITE_SPLIT$HiteNorth),
                                   radius_km = sqrt(c(52, 14)/100/pi))
  else data.table(part = "HitePointRMP", lat = 39.8111, lon = -104.9536, w = 1, radius_km = 0.45)
}
# Other facilities near the car routes, as footprint circles (satellite config and step 08). Suncor: the approximate centre of its
# three plants, 39.800, -104.940, radius 0.8 km (they span ~1.6 km). Not SOURCES$Suncor (the H2S release point, 0.9 km from the Hite
# main centre), around which a 0.8 km circle would swallow Hite. Cherokee Generating Station: Carbon Mapper CO2 source, 0.4 km.
METHANE_OTHERS <- data.table(facility = c("Suncor", "Cherokee"), lat = c(39.800, 39.8074), lon = c(-104.940, -104.9639), radius_km = c(0.8, 0.4))

km_between <- function(lat1, lon1, lat2, lon2) {                      # great-circle distance, km (vectorised)
  r <- pi/180; a <- sin((lat2 - lat1)*r/2)^2 + cos(lat1*r)*cos(lat2*r)*sin((lon2 - lon1)*r/2)^2
  6371 * 2 * asin(pmin(1, sqrt(a)))
}
dist_to_geom <- function(G, lat, lon, edge = FALSE) {                 # km to the nearest part (centre, or footprint edge)
  d <- sapply(seq_len(nrow(G)), function(k) km_between(G$lat[k], G$lon[k], lat, lon) - if (edge) G$radius_km[k] else 0)
  d <- if (is.matrix(d)) apply(d, 1, min) else min(d); if (edge) pmax(d, 0) else d
}

# ---------------- the car survey (Oct 2025, 1 Hz; LI-COR CH4, Aeris C2H6) ----------------
# The file stays outside git (CAR_1HZ_FILE). Columns used: drive, time_utc, lat, lon, ch4_licor, c2h6, d_ch4, d_c2h6.
CAR_1HZ_FILE <- envpath("CAR_1HZ_FILE", path.expand("~/Downloads/Methane_Raw_Data/plume_outputs/merged_1hz.csv"))
car_available <- function() file.exists(CAR_1HZ_FILE)
car_load <- function(cols = c("drive", "time_utc", "lat", "lon", "ch4_licor", "c2h6", "d_ch4", "d_c2h6")) {
  m <- fread(CAR_1HZ_FILE, select = cols, colClasses = list(character = "time_utc"))   # "2025-10-11T04:07:31Z"
  m[, sec := as.numeric(as.POSIXct(time_utc, format = "%Y-%m-%dT%H:%M:%OSZ", tz = "UTC"))]
  m[!is.na(lat) & !is.na(sec)][order(drive, sec)]
}

# ---------------- valley wind from the repo's processed files ----------------
# Birch (MT GOAT 1-min, u/v towards, scalar ws): WIN_MIN-minute vector means re-stamped at the window centre (each 1-min stamp is
# the minute's end). CM8: the repo's regional wind (trailing 1-h vector mean of CM8 x CM8_SPEED_SCALE, stamped at the end of the
# hour) re-stamped at the centre of its hour (t - 27.5 min). Speeds: Birch scalar mean, CM8 vector mean, as in satellite step 10.
# Returns station, sec (UTC epoch), u, v (towards, m/s), lat, lon.
valley_wind <- function(t0, t1, win_min = 10) {
  b <- birch_load_1min()[t >= t0 - 3600 & t <= t1 + 3600 & is.finite(u) & is.finite(v) & is.finite(ws)]
  b[, sc := as.numeric(t) - 30][, bin := floor(sc/(60*win_min))*60*win_min + 30*win_min]
  B <- b[, .(u = mean(u), v = mean(v), ws = mean(ws), n = .N), by = bin][n >= win_min/2]
  B[, wd := wind_from(u, v)][, `:=`(u = -ws*sin(wd*pi/180), v = -ws*cos(wd*pi/180))]
  B <- B[, .(station = "BIRCH", sec = bin, u, v, lat = BIRCH[1], lon = BIRCH[2])]
  P <- load_panel(); k <- P$t >= t0 - 7200 & P$t <= t1 + 7200; W <- regional_wind(P, P$t[k])
  C <- data.table(station = "CM8R", sec = as.numeric(P$t[k]) - 27.5*60, u = W$U, v = W$V, lat = SITES$CM8[1], lon = SITES$CM8[2])
  rbind(B, C[is.finite(u) & is.finite(v)])[order(station, sec)]
}
# wind at time t (UTC epoch): first station in `order` with an observation within 1 h; u, v interpolated linearly in time
wind_at <- function(W, t, order = c("BIRCH", "CM8R")) {
  for (s in intersect(order, unique(W$station))) {
    ws <- W[station == s]
    if (nrow(ws) > 1 && min(abs(ws$sec - t)) <= 3600) {
      u <- approx(ws$sec, ws$u, t, rule = 2)$y; v <- approx(ws$sec, ws$v, t, rule = 2)$y
      return(list(station = s, U = sqrt(u^2 + v^2), wind_from_deg = wind_from(u, v), u = u, v = v))
    }
  }
  list(station = NA_character_, U = NA_real_, wind_from_deg = NA_real_, u = NA_real_, v = NA_real_)
}
