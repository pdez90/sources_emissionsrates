# Shared functions for the plume pipeline.

# ---------------------------------------------------------------- general ----
say <- function(...) cat(sprintf(...), "\n", sep = "")

work_path <- function(name) file.path(work_dir, name)
need <- function(name, script) {
  f <- work_path(name)
  if (!file.exists(f)) stop(name, " not found. Run ", script, " first.", call. = FALSE)
  readRDS(f)
}

haversine_m <- function(la1, lo1, la2, lo2) {
  r <- pi / 180
  a <- sin((la2 - la1) * r / 2)^2 + cos(la1 * r) * cos(la2 * r) * sin((lo2 - lo1) * r / 2)^2
  12742000 * asin(pmin(1, sqrt(a)))
}

# Keep one row per second, averaging within the second.
per_second <- function(dt, vars, by = NULL) {
  out <- dt[, lapply(.SD, function(x) mean(x, na.rm = TRUE)), by = c("sec", by), .SDcols = vars]
  out[, (vars) := lapply(.SD, function(x) fifelse(is.nan(x), NA_real_, x)), .SDcols = vars][]
}

run_ids <- function(flag) {
  flag[is.na(flag)] <- FALSE
  r <- rle(flag)
  rep(ifelse(r$values, cumsum(r$values), NA_integer_), r$lengths)
}

# ---------------------------------------------------------------- readers ----
read_licor <- function(path) {
  lic <- fread(path, skip = "DATAH", fill = TRUE, colClasses = "character",
               select = c("DATAH", "SECONDS", "NANOSECONDS", "DIAG", "H2O", "CO2", "CH4"))
  lic <- lic[DATAH == "DATA"]
  lic[, `:=`(sec = floor(as.numeric(SECONDS) + as.numeric(NANOSECONDS) / 1e9),
             diag = as.integer(DIAG), h2o = as.numeric(H2O),
             co2 = as.numeric(CO2), ch4_licor = as.numeric(CH4))]
  lic[diag != 0 | ch4_licor < 1500 | co2 < 300, c("h2o", "co2", "ch4_licor") := NA]
  lic <- per_second(lic[!is.na(sec)], c("ch4_licor", "co2", "h2o"))
  setkey(lic, sec)
  lic
}

# Aeris MIRA Ultra: the main file (not Eng/spectralite) has dry CH4 (ppm) and C2H6 (ppb), UTC.
read_aeris <- function(files) {
  ae <- rbindlist(lapply(files, function(f) {
    d <- fread(f, colClasses = "character", select = c("Time Stamp", "CH4 (ppm)", "C2H6 (ppb)"))
    setnames(d, c("ts", "ch4", "c2h6"))
    d[, `:=`(drive_file = basename(f), folder = basename(dirname(f)))]
  }))
  ae[, t := as.numeric(as.POSIXct(ts, format = "%m/%d/%Y %H:%M:%OS", tz = "UTC"))]
  ae[, `:=`(sec = floor(t), ch4_aeris = as.numeric(ch4) * 1000, c2h6 = as.numeric(c2h6))]
  ae[ch4_aeris < 1500 | ch4_aeris > 2e5, ch4_aeris := NA]
  ae[c2h6 < -100 | c2h6 > 2e4, c2h6 := NA]
  ae <- per_second(ae[!is.na(sec)], c("ch4_aeris", "c2h6"), by = c("drive_file", "folder"))
  ae[!duplicated(sec)]
}

# NMEA $GNRMC / $GPRMC sentences from the COM logger (UTC).
read_nmea <- function(f) {
  x <- readLines(f, warn = FALSE, skipNul = TRUE)
  x <- x[grepl("^\\$G[NP]RMC,", x)]
  if (!length(x)) return(NULL)
  d <- fread(text = x, sep = ",", header = FALSE, fill = TRUE, colClasses = "character")
  d <- d[V3 == "A" & nchar(V2) >= 6 & nchar(V10) == 6]
  lat <- as.numeric(substr(d$V4, 1, 2)) + as.numeric(substring(d$V4, 3)) / 60
  lon <- as.numeric(substr(d$V6, 1, 3)) + as.numeric(substring(d$V6, 4)) / 60
  lat[d$V5 == "S"] <- -lat[d$V5 == "S"]; lon[d$V7 == "W"] <- -lon[d$V7 == "W"]
  sec <- as.numeric(as.POSIXct(paste(d$V10, substr(d$V2, 1, 6)), format = "%d%m%y %H%M%S", tz = "UTC"))
  out <- data.table(sec, lat, lon, speed_kmh = as.numeric(d$V8) * 1.852)
  out[!is.na(sec) & !is.na(lat)][!duplicated(sec)]
}

read_gpx <- function(f) {
  x <- paste(readLines(f, warn = FALSE), collapse = " ")
  pts <- regmatches(x, gregexpr("<trkpt[^>]*>.*?</trkpt>", x, perl = TRUE))[[1]]
  if (!length(pts)) return(NULL)
  num <- function(p) as.numeric(sub(p, "\\1", pts, perl = TRUE))
  data.table(sec = as.numeric(as.POSIXct(sub(".*<time>([^<]+)</time>.*", "\\1", pts),
                                         format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC")),
             lat = num('.*lat="([-0-9.]+)".*'), lon = num('.*lon="([-0-9.]+)".*'))[!is.na(sec)]
}

# Interpolate to 1 Hz, but only across gaps up to max_gap seconds.
fill_1hz <- function(g, max_gap) {
  g <- g[order(sec)][!duplicated(sec)]
  grid <- data.table(sec = seq(min(g$sec), max(g$sec)))
  i <- findInterval(grid$sec, g$sec)
  nxt <- g$sec[pmin(i + 1, nrow(g))]
  ok <- grid$sec == g$sec[i] | (nxt - g$sec[i] <= max_gap)
  grid[, lat := approx(g$sec, g$lat, sec)$y][, lon := approx(g$sec, g$lon, sec)$y]
  if ("speed_kmh" %in% names(g)) grid[, speed_kmh := approx(g$sec, g$speed_kmh, sec)$y]
  grid[ok]
}

# ------------------------------------------------------------ time series ----
highpass <- function(x, k = 121) {
  ok <- !is.na(x)
  if (sum(ok) < k) return(rep(NA_real_, length(x)))
  xi <- approx(which(ok), x[ok], seq_along(x), rule = 2)$y
  out <- xi - runmed(xi, k, endrule = "median")
  out[!ok] <- NA
  out
}

# shift_vec(y, k)[t] = y[t + k] on a complete 1-s grid
shift_vec <- function(y, k) {
  n <- length(y)
  if (k == 0) return(y)
  if (k > 0) c(y[(k + 1):n], rep(NA, k)) else c(rep(NA, -k), y[1:(n + k)])
}

xcorr_lag <- function(x, y, max_lag) {
  lags <- -max_lag:max_lag
  r <- vapply(lags, function(k) {
    ys <- shift_vec(y, k); ok <- !is.na(x) & !is.na(ys)
    if (sum(ok) < 300) NA_real_ else cor(x[ok], ys[ok])
  }, numeric(1))
  best <- lags[which.max(r)]
  r2 <- r; r2[abs(lags - best) <= 10] <- NA
  list(table = data.table(lag_s = lags, r = r), best = best,
       r_max = max(r, na.rm = TRUE), r_second = max(r2, na.rm = TRUE))
}

# Low quantile in fixed blocks, smoothed and interpolated to every second.
block_bg <- function(sec, x, block_s = 300, q = 0.05) {
  b <- data.table(blk = sec %/% block_s, sec, x)[
    , .(t = mean(sec), bg = if (sum(!is.na(x)) >= 0.3 * block_s)
        quantile(x, q, na.rm = TRUE) else NA_real_), by = blk][!is.na(bg)]
  if (nrow(b) == 0) return(rep(NA_real_, length(x)))
  if (nrow(b) == 1) return(rep(b$bg, length(x)))
  if (nrow(b) >= 3) b[, bg := runmed(bg, 3, endrule = "keep")]
  approx(b$t, b$bg, xout = sec, rule = 2)$y
}

noise_sd <- function(x) mad(diff(x), na.rm = TRUE) / sqrt(2)

find_plumes <- function(d, threshold) {
  flag <- d > threshold; flag[is.na(flag)] <- FALSE
  r <- rle(flag)
  gap <- !r$values & r$lengths <= plume_gap_merge_s &
    c(FALSE, head(r$values, -1)) & c(tail(r$values, -1), FALSE)
  r$values[gap] <- TRUE; flag <- inverse.rle(r)
  r <- rle(flag); r$values[r$values & r$lengths < plume_min_dur_s] <- FALSE
  core <- inverse.rle(r)
  win <- core
  idx <- which(core)
  for (s in -plume_pad_s:plume_pad_s) {
    j <- idx + s; j <- j[j >= 1 & j <= length(core)]; win[j] <- TRUE
  }
  list(core = core, id = run_ids(win))
}

# ------------------------------------------------------------- regression ----
deming <- function(x, y, delta = 1) {
  sxx <- var(x); syy <- var(y); sxy <- cov(x, y)
  if (!is.finite(sxy) || sxy == 0) return(NA_real_)
  (syy - delta * sxx + sqrt((syy - delta * sxx)^2 + 4 * delta * sxy^2)) / (2 * sxy)
}

# Deming slope; jackknife SE inflated for lag-1 autocorrelation of the residuals.
deming_fit <- function(x, y, delta = 1, max_jack = 2000) {
  ok <- is.finite(x) & is.finite(y); x <- x[ok]; y <- y[ok]; n <- length(x)
  empty <- list(slope = NA_real_, lo95 = NA_real_, hi95 = NA_real_, r = NA_real_, n = n)
  if (n < 3 || sd(x) == 0 || sd(y) == 0) return(empty)
  b <- deming(x, y, delta)
  if (!is.finite(b)) return(empty)
  # grouped jackknife for long series
  grp <- if (n > max_jack) cut(seq_len(n), max_jack, labels = FALSE) else seq_len(n)
  g <- max(grp)
  jk  <- vapply(seq_len(g), function(i) deming(x[grp != i], y[grp != i], delta), numeric(1))
  se  <- sqrt((g - 1) / g * sum((jk - mean(jk, na.rm = TRUE))^2, na.rm = TRUE))
  res <- y - (mean(y) + b * (x - mean(x)))
  rho <- suppressWarnings(cor(res[-1], res[-n]))
  rho <- min(max(ifelse(is.finite(rho), rho, 0), 0), 0.95)
  se  <- se * sqrt((1 + rho) / (1 - rho))
  list(slope = b, lo95 = b - 1.96 * se, hi95 = b + 1.96 * se, r = cor(x, y), n = n)
}

# ---------------------------------------------------------- classification ----
# Works on vectors so plumes and sites use the same rules.
classify_sources <- function(c2, c2_lo, c2_hi, c2_n, ch4_co2, co2_r, co2_range) {
  eth <- fcase(
    is.na(c2) | c2_n < plume_min_points, "No ratio",
    c2_hi - c2_lo > c2_max_ci_width,     "Unresolved",
    c2 < c2_bio_max,                     "Ethane-poor",
    c2 > c2_thermo_min,                  "Thermogenic",
    default = "Mixed")
  conf <- fcase(
    eth == "Ethane-poor" & c2_hi < c2_bio_max, "high",
    eth == "Thermogenic" & c2_lo > c2_thermo_min,       "high",
    eth == "Mixed" & c2_lo >= c2_bio_max & c2_hi <= c2_thermo_min, "high",
    eth %in% c("Ethane-poor", "Thermogenic", "Mixed"), "low",
    default = NA_character_)
  co2c <- fcase(
    is.na(co2_r) | is.na(co2_range) | co2_range < co2_min_range | co2_r < co2_min_r, "CH4 only",
    ch4_co2 < ch4co2_combustion_max, "Combustion",
    ch4_co2 > ch4co2_biogas_min,     "Biogas-like",
    default = "Biological CO2")
  # Wording is deliberately descriptive: C2H6 is diagnostic of fossil gas, but an ethane-poor
  # plume is not automatically biogenic (most ethane-poor plumes here carry traffic CO2), and a
  # CO2 association is context, not proof that the methane came from combustion.
  src <- fcase(
    eth == "Thermogenic" & co2c == "Combustion",
      "Fossil gas with combustion CO2 (unburned gas, or a leak beside traffic)",
    eth == "Thermogenic",
      "Fossil gas without CO2 (distribution or oil & gas leak)",
    eth == "Ethane-poor" & co2c == "Combustion",
      "Ethane-poor with traffic/combustion CO2 (exhaust or mixed urban air)",
    eth == "Ethane-poor" & co2c == "Biogas-like",
      "Ethane-poor with biogas-like CO2 (landfill gas / digester candidate)",
    eth == "Ethane-poor" & co2c == "Biological CO2",
      "Ethane-poor with biological CO2 (livestock / wastewater candidate)",
    eth == "Ethane-poor",
      "Ethane-poor without CO2 (biogenic candidate)",
    eth == "Mixed", "Mixed fossil + ethane-poor",
    default = "Undetermined")
  broad <- fcase(
    eth == "Thermogenic", "Fossil (ethane-bearing)",
    eth == "Ethane-poor" & co2c == "Combustion", "Ethane-poor, CO2-associated",
    eth == "Ethane-poor", "Ethane-poor",
    eth == "Mixed", "Mixed",
    default = "Undetermined")
  data.table(ethane_class = eth, ethane_confidence = conf, co2_class = co2c,
             potential_source = src, broad_class = broad,
             fossil_fraction = pmin(pmax(c2 / denver_gas_c2c1, 0), 1))
}

class_palette <- c("Fossil (ethane-bearing)" = "#c8321f", "Ethane-poor" = "#1f8a4c",
                   "Ethane-poor, CO2-associated" = "#6a5fb5", "Mixed" = "#e08a1e",
                   "Undetermined" = "#8a949b")

# ------------------------------------------------------- map projection ----
# Lambert conformal conic on a sphere (WRF / GRA2PES grid).
lcc_fwd <- function(lat, lon, p) {
  r <- pi / 180; f1 <- p$std1 * r; f2 <- p$std2 * r; f0 <- p$lat0 * r
  n <- log(cos(f1) / cos(f2)) / log(tan(pi / 4 + f2 / 2) / tan(pi / 4 + f1 / 2))
  F <- cos(f1) * tan(pi / 4 + f1 / 2)^n / n
  rho <- p$R * F / tan(pi / 4 + lat * r / 2)^n; rho0 <- p$R * F / tan(pi / 4 + f0 / 2)^n
  th <- n * (lon - p$lon0) * r
  list(x = rho * sin(th) + p$fe, y = rho0 - rho * cos(th) + p$fn)
}
lcc_inv <- function(x, y, p) {
  r <- pi / 180; f1 <- p$std1 * r; f2 <- p$std2 * r; f0 <- p$lat0 * r
  n <- log(cos(f1) / cos(f2)) / log(tan(pi / 4 + f2 / 2) / tan(pi / 4 + f1 / 2))
  F <- cos(f1) * tan(pi / 4 + f1 / 2)^n / n; rho0 <- p$R * F / tan(pi / 4 + f0 / 2)^n
  x <- x - p$fe; y <- rho0 - (y - p$fn)
  rho <- sign(n) * sqrt(x^2 + y^2); th <- atan2(sign(n) * x, sign(n) * y)
  list(lat = (2 * atan((p$R * F / rho)^(1 / n)) - pi / 2) / r, lon = p$lon0 + th / n / r)
}

# Stop early with a clear message if a script is run from the wrong folder.
if (!file.exists("config.R")) stop("Run the scripts from the plume_pipeline folder.", call. = FALSE)
