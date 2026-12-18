# Model-free checks on the fence contrasts: S-wind split (Hite plume can reach the north fence from SSW),
# crosswind placebo contrasts (fence pairs side by side relative to the wind), and wind-speed dependence.
suppressMessages(library(data.table)); set.seed(4); BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor"))
W <- readRDS(file.path(BASE, "processed", "fenceline_5min.rds"))
W[, `:=`(hr = as.POSIXlt(t_mst, tz = "UTC")$hour, day = as.Date(t_mst), ws = ws_mph*0.44704)][, wk := format(day, "%G-%V")]
W[, period := fifelse(hr >= 9 & hr < 17, "day", fifelse(hr >= 20 | hr < 6, "night", "transition"))]
W[, dev := ch4 - median(ch4, na.rm = TRUE), by = t_unix]
O <- W[ws > 4 & hr >= 9 & hr < 17 & is.finite(dev), .(off = median(dev), n = .N), by = .(path, wk)][n >= 24]
W <- merge(W, O[, .(path, wk, off)], by = c("path", "wk"))[, y := ch4 - off][is.finite(y) & ws >= 1]
F <- list(west = c("D1","D2","E1","E2"), east = "B1", north = c("A1","A2"), south = "C2")
pm <- function(v, p, s) { k <- p %in% s & is.finite(v); if (any(k)) mean(v[k]) else NA_real_ }
S <- W[, .(west = pm(y, path, F$west), east = pm(y, path, F$east), north = pm(y, path, F$north), south = pm(y, path, F$south), wd = wd[1], ws = ws[1], period = period[1], wk = wk[1]), by = t_unix]
inwd <- function(wd, lo, hi) if (lo < hi) wd >= lo & wd <= hi else wd >= lo | wd <= hi
C <- list(c("E wind 60-120: west - east (Suncor contrast)", 60, 120, "west", "east"), c("S wind 150-180: north - south", 150, 180, "north", "south"),
          c("S wind 180-210: north - south (Hite can reach A1 start)", 180, 210, "north", "south"),
          c("PLACEBO E wind 60-120: north - south", 60, 120, "north", "south"), c("PLACEBO S wind 150-210: west - east", 150, 210, "west", "east"),
          c("PLACEBO N wind 330-30: west - east", 330, 30, "west", "east"))
R <- rbindlist(lapply(C, function(cc) rbindlist(lapply(c("all", "day", "night"), function(pp) { d <- S[inwd(wd, as.numeric(cc[2]), as.numeric(cc[3])) & (pp == "all" | period == pp)]
  x <- d[[cc[4]]] - d[[cc[5]]]; ok <- is.finite(x); ww <- split(which(ok), d$wk[ok]); b <- replicate(500, mean(x[unlist(ww[sample(length(ww), replace = TRUE)])]))
  data.table(contrast = cc[1], period = pp, n = sum(ok), dCH4_ppb = mean(x[ok]), lo = quantile(b, .025), hi = quantile(b, .975)) }))))
R[, (4:6) := lapply(.SD, round, 1), .SDcols = 4:6]; print(R)
# E-wind contrast by wind-speed bin (a ground-level area source should fall roughly as 1/u)
d <- S[inwd(wd, 60, 120)][, x := west - east][is.finite(x)]; d[, wsb := cut(ws, c(1, 2, 3, 4, 6, 15))]
print(d[, .(n = .N, dCH4 = round(mean(x), 1), dCH4_times_u = round(mean(x*ws), 1)), by = wsb][order(wsb)])
fwrite(R, file.path(BASE, "results", "fence_contrast_checks.csv"))
