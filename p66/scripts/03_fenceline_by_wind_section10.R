# R port of 03_fenceline_by_wind_section10.py (notebook cells 57, 59, 65, 75, 77): fenceline benzene detection by wind
# direction (README section 10). Point estimates and counts follow the Python exactly; the day-bootstrap intervals use R's
# random stream (seed 20261218, as the Python seed) and so match the Python ones only to within bootstrap noise.
# In: data/p66_benzene_with_wind.csv.gz (script 02), data/ccnd_wind5_cm6_cm8_cm10.csv.gz, data/p66_fenceline_paths.csv,
#     data/p66_path_source_bearings.csv, data/p66_tanks_individual.csv
# Out: results/p66_onsite_vs_offsite_sector_detection.csv (cell 77; cell 65 wrote an earlier table to the same name, which
#      cell 77 overwrote, so cell 65's table is printed only)
suppressPackageStartupMessages(library(data.table))
.here <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))
DATA <- file.path(dirname(.here), "data"); OUT <- file.path(dirname(.here), "results"); dir.create(OUT, showWarnings = FALSE)
options(width = 200)
m <- fread(file.path(DATA, "p66_benzene_with_wind.csv.gz"), colClasses = list(character = "datetime_local"))
m[, det := as.logical(det)]
w5 <- fread(file.path(DATA, "ccnd_wind5_cm6_cm8_cm10.csv.gz"), colClasses = list(character = 1)); setnames(w5, 1, "datetime_local")
pct <- function(v, p) unname(quantile(v, p, type = 7))   # numpy percentile / pandas quantile default (linear)
f1 <- function(x) sprintf("%.1f", x)

# ---- notebook cell 57
paths <- fread(file.path(DATA, "p66_fenceline_paths.csv"))
paths[, `:=`(mlat = (analyzer_lat + reflector_lat_est)/2, mlon = (analyzer_lon + reflector_lon_est)/2)]
SRC <- list("P66 tanks" = c(39.7964, -104.9431), "P66 rack/VCU" = c(39.797649, -104.938393), "NuStar" = c(39.799177, -104.942325),
            "Suncor (model pt)" = c(39.803333, -104.945556), "Colorado Asphalt" = c(39.7979, -104.9408))
brg <- function(lat0, lon0, lat1, lon1) { dx <- (lon1 - lon0)*85400; dy <- (lat1 - lat0)*111000
  list(bearing = (atan2(dx, dy)*180/pi + 360) %% 360, dist = sqrt(dx^2 + dy^2)) }
G <- rbindlist(lapply(seq_len(nrow(paths)), function(i) rbindlist(lapply(names(SRC), function(k) {
  b <- brg(paths$mlat[i], paths$mlon[i], SRC[[k]][1], SRC[[k]][2])
  data.table(path = paths$path[i], source = k, bearing_deg = round(b$bearing), dist_m = round(b$dist)) }))))
print(dcast(G, path ~ source, value.var = "bearing_deg")); print(dcast(G, path ~ source, value.var = "dist_m"))
sector_of <- function(wd) as.integer(((wd + 15) %% 360) %/% 30 * 30)
mm <- m[!is.na(CM8_wd) & CM8_ws >= 0.5][, sector := sector_of(CM8_wd)]
tab <- mm[, .(n = .N, det_pct = round(100*mean(det), 1)), by = .(path, sector)]
print(dcast(tab, sector ~ path, value.var = "det_pct"))
cat("calm (<0.5 m/s) share:", round(m[!is.na(CM8_wd), mean(CM8_ws < 0.5)], 3), "\n")
cat("calm det%:", m[!is.na(CM8_wd) & CM8_ws < 0.5, .(d = round(100*mean(det), 1)), keyby = path][, paste(path, d, sep = ": ", collapse = ", ")], "\n")
cat("all-wind det% by path:", mm[, .(d = round(100*mean(det), 1)), keyby = path][, paste(path, d, sep = ": ", collapse = ", ")], "\n")
cat("sector freq %:", mm[path == 6, .(f = round(100*.N/nrow(mm[path == 6]), 1)), keyby = sector][, paste(sector, f, sep = ": ", collapse = ", ")], "\n")

# ---- notebook cell 59
sect_table <- function(df, site, wsmin = 0.5) {
  wd <- df[[paste0(site, "_wd")]]; ws <- df[[paste0(site, "_ws")]]; ok <- !is.na(wd) & ws >= wsmin & !is.na(ws)
  d <- data.table(path = df$path[ok], det = df$det[ok], sector = sector_of(wd[ok]))
  d[, .(size = .N, det_pct = 100*mean(det)), by = .(path, sector)] }
peaks <- function(t) { t <- t[size >= 300]; t[, .(s = { o <- order(-det_pct); sprintf("%d° (%.1f%%) / min %.1f%%", sector[o[1]], det_pct[o[1]], min(det_pct)) }), keyby = path][, paste(path, s, sep = ": ", collapse = "; ")] }
for (site in c("CM8", "CM10", "CM6")) cat(site, peaks(sect_table(m, site)), "\n")
cat("CM8 pre-Aug-2025", peaks(sect_table(m[datetime_local < "2025-08-01"], "CM8")), "\n")
cat("CM8 post-Aug-2025", peaks(sect_table(m[datetime_local >= "2025-08-01"], "CM8")), "\n")
hr <- as.integer(substr(m$datetime_local, 12, 13))
cat("CM8 night 20-06", peaks(sect_table(m[hr >= 20 | hr < 6], "CM8")), "\n")
cat("CM8 day 09-17", peaks(sect_table(m[hr >= 9 & hr < 17], "CM8")), "\n")
cat("CM8 ws>=2", peaks(sect_table(m, "CM8", 2.0)), "\n")
for (site in c("CM10", "CM6")) { cat(site, "\n"); print(dcast(sect_table(m, site)[, det_pct := round(det_pct, 1)], sector ~ path, value.var = "det_pct")) }

# ---- notebook cell 65
geo <- fread(file.path(DATA, "p66_path_source_bearings.csv"))
angdiff <- function(a, b) abs((a - b + 180) %% 360 - 180)
gb <- function(p, s) geo[path == p & source == s, bearing_deg]
set.seed(20261218)
m[, day := substr(datetime_local, 1, 10)]
boot_days <- function(agg, B, st) t(replicate(B, st(agg[sample.int(nrow(agg), nrow(agg), replace = TRUE)])))
res <- list()
for (site in c("CM8", "CM10", "CM6")) {
  d <- m[!is.na(get(paste0(site, "_wd"))) & get(paste0(site, "_ws")) >= 0.5]
  for (p in 4:6) {
    dp <- d[path == p]; wd <- dp[[paste0(site, "_wd")]]
    onsite <- angdiff(wd, gb(p, "P66 rack/VCU")) <= 30
    offsite <- (angdiff(wd, gb(p, "Suncor (model pt)")) <= 30 | angdiff(wd, gb(p, "NuStar")) <= 30) & !onsite
    agg <- data.table(day = dp$day, on_n = onsite, on_d = onsite & dp$det, off_n = offsite, off_d = offsite & dp$det)[, lapply(.SD, sum), keyby = day]
    st <- function(a) c(on = sum(a$on_d)/sum(a$on_n)*100, off = sum(a$off_d)/sum(a$off_n)*100)
    s <- st(agg); bs <- boot_days(agg, 1000, st); ratio <- bs[, "on"]/bs[, "off"]
    res[[length(res) + 1]] <- data.table(wind = site, path = p, n_days = nrow(agg), n_on = sum(agg$on_n), n_off = sum(agg$off_n),
      det_onsite_pct = round(s[["on"]], 1), onsite_ci = paste0(f1(pct(bs[, "on"], .025)), "-", f1(pct(bs[, "on"], .975))),
      det_offsite_pct = round(s[["off"]], 1), offsite_ci = paste0(f1(pct(bs[, "off"], .025)), "-", f1(pct(bs[, "off"], .975))),
      ratio = round(s[["on"]]/s[["off"]], 2), ratio_ci = sprintf("%.2f-%.2f", pct(ratio, .025), pct(ratio, .975))) } }
print(rbindlist(res))

# ---- notebook cell 75
lobe_mean <- function(wd, lo = 135, hi = 270) { x <- wd[wd >= lo & wd <= hi]*pi/180; (atan2(mean(sin(x)), mean(cos(x)))*180/pi + 360) %% 360 }
for (pr in list(c("2024-10-01", "2024-12-31"), c("2025-07-01", "2025-09-30"), c("2025-10-01", "2025-12-31"))) {
  q <- w5[substr(datetime_local, 1, 10) >= pr[1] & substr(datetime_local, 1, 10) <= pr[2]]
  cat(pr[1], paste(sapply(c("CM6", "CM8", "CM10"), function(s) sprintf("%s: %.1f", s, lobe_mean(na.omit(q[[paste0(s, "_wd")]])))), collapse = ", "), "\n") }
res <- list()
for (rot in c(0, 15, 22.5)) {
  d <- m[!is.na(CM6_wd) & CM6_ws >= 0.5][, wd := (CM6_wd + rot) %% 360]
  for (p in c(3, 4, 5, 6, 1)) {
    dp <- d[path == p]
    on <- angdiff(dp$wd, gb(p, "P66 rack/VCU")) <= 30
    off <- (angdiff(dp$wd, gb(p, "Suncor (model pt)")) <= 30 | angdiff(dp$wd, gb(p, "NuStar")) <= 30) & !on
    tank <- angdiff(dp$wd, gb(p, "P66 tanks")) <= 30
    agg <- data.table(day = dp$day, on_n = on, on_d = on & dp$det, off_n = off, off_d = off & dp$det, t_n = tank, t_d = tank & dp$det)[, lapply(.SD, sum), keyby = day]
    st <- function(a) c(sum(a$on_d)/sum(a$on_n)*100, sum(a$off_d)/sum(a$off_n)*100, sum(a$t_d)/sum(a$t_n)*100)
    s <- st(agg); bs <- boot_days(agg, 500, st)
    res[[length(res) + 1]] <- data.table(rot = rot, path = p, rack = round(s[1], 1), rack_ci = paste0(f1(pct(bs[, 1], .025)), "-", f1(pct(bs[, 1], .975))),
      tanks = round(s[3], 1), off_NuStar_Suncor = round(s[2], 1), off_ci = paste0(f1(pct(bs[, 2], .025)), "-", f1(pct(bs[, 2], .975))),
      ratio_rack_off = round(s[1]/s[2], 2), ratio_ci = sprintf("%.2f-%.2f", pct(bs[, 1]/bs[, 2], .025), pct(bs[, 1]/bs[, 2], .975))) } }
print(rbindlist(res))
print(dcast(sect_table(copy(m)[, `:=`(CM6r_wd = (CM6_wd + 15) %% 360, CM6r_ws = CM6_ws)], "CM6r")[, det_pct := round(det_pct, 1)], sector ~ path, value.var = "det_pct"))

# ---- notebook cell 77
tanks <- fread(file.path(DATA, "p66_tanks_individual.csv"))
res <- list()
for (sr in list(list("CM8", 0), list("CM10", 0), list("CM6", 0), list("CM6", 15))) {
  site <- sr[[1]]; rot <- sr[[2]]
  d <- m[!is.na(get(paste0(site, "_wd"))) & get(paste0(site, "_ws")) >= 0.5]; d[, wd := (get(paste0(site, "_wd")) + rot) %% 360]
  for (p in c(1, 3, 4, 5, 6)) {
    dp <- d[path == p]
    off <- angdiff(dp$wd, gb(p, "Suncor (model pt)")) <= 30 | angdiff(dp$wd, gb(p, "NuStar")) <= 30
    pr <- paths[path == p][1]
    tb <- c(brg(pr$mlat, pr$mlon, tanks$lat, tanks$lon)$bearing, gb(p, "P66 rack/VCU"))
    on <- Reduce(`|`, lapply(tb, function(bb) angdiff(dp$wd, bb) <= 15)) & !off
    agg <- data.table(day = dp$day, on_n = on, on_d = on & dp$det, off_n = off, off_d = off & dp$det)[, lapply(.SD, sum), keyby = day]
    st <- function(a) c(sum(a$on_d)/sum(a$on_n)*100, sum(a$off_d)/sum(a$off_n)*100)
    s <- st(agg); bs <- boot_days(agg, 500, st)
    q <- function(v) paste0(f1(pct(v, .025)), "-", f1(pct(v, .975)))
    res[[length(res) + 1]] <- data.table(wind = paste0(site, if (rot == 0) "" else sprintf("+%s°", rot)), path = p,
      det_wind_from_P66_pct = round(s[1], 1), ci_P66 = q(bs[, 1]), det_wind_from_NuStar_Suncor_pct = round(s[2], 1), ci_off = q(bs[, 2]),
      ratio = round(s[1]/s[2], 2), ratio_ci = sprintf("%.2f-%.2f", pct(bs[, 1]/bs[, 2], .025), pct(bs[, 1]/bs[, 2], .975)),
      n_P66 = sum(agg$on_n), n_off = sum(agg$off_n), n_days = nrow(agg)) } }
R <- rbindlist(res); print(R)
fwrite(R, file.path(OUT, "p66_onsite_vs_offsite_sector_detection.csv"))
