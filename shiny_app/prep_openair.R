# Builds the openair figures for the app's "Descriptive statistics" page: shiny_app/www/openair/*.png and an index
# (public_data/openair_index.rds, data/openair_index.rds). Run from the repo root after prep_app_data.R:
#   Rscript shiny_app/prep_openair.R
# Run after prep_site.R. Inputs are the public app data only (CCND published 1-h means, Birch Street 1-min, regional wind), so the figures
# can be committed. Needs the openair package (CRAN), which the deployed app itself does not need.
suppressPackageStartupMessages({ library(openair); library(data.table) })
args <- commandArgs(FALSE); f <- sub("--file=", "", grep("--file=", args, value = TRUE)[1])
APP <- if (is.na(f)) "shiny_app" else normalizePath(dirname(f))
PUB <- file.path(APP, "public_data"); OUT <- file.path(APP, "www", "openair"); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
TZ <- "Etc/GMT+7"
H <- readRDS(file.path(PUB, "ccnd_hourly.rds")); W <- readRDS(file.path(PUB, "wind_regional.rds")); B <- readRDS(file.path(PUB, "birch_1min.rds"))
LAB <- c(h2s = "H2S (ppb)", so2 = "SO2 (ppb)", no2 = "NO2 (ppb)", co = "CO (ppm)", tvoc = "tVOC (ppm)", benz = "Benzene (ppb)", tol = "Toluene (ppb)")
OA <- c(h2s = "H[2]*S", so2 = "SO[2]", no2 = "NO[2]", co = "CO", tvoc = "tVOC", benz = "benzene", tol = "toluene")
META <- readRDS(file.path(PUB, "meta.rds")); T101 <- c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10")
SITE <- readRDS(file.path(PUB, "site.rds"))   # instrument history and exclusions (prep_site.R, from R/config.R)

# regional transport wind (CM8 x 1/0.37), averaged as vectors over each hour ending at the CCND time stamp
hr <- as.POSIXct(ceiling(as.numeric(W$t) / 3600) * 3600, origin = "1970-01-01", tz = TZ)
w <- data.table(t = hr, u = W$u, v = W$v)[, .(u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE)), by = t]
w[, `:=`(ws = sqrt(u^2 + v^2), wd = (atan2(-u, -v) * 180 / pi) %% 360)]
base <- data.table(date = H$t)[w, on = .(date = t), `:=`(ws = i.ws, wd = i.wd)]

site_frame <- function(s) {
  d <- copy(base)
  for (k in names(LAB)) if (!is.null(H[[k]]) && s %in% colnames(H[[k]])) set(d, j = k, value = H[[k]][, s])
  # concentration exclusions from the pipeline (CM3 Jan 2025, CM8 start-up), via site.rds
  if (!is.null(SITE$excl)) for (i in which(SITE$excl$site == s)) { x <- SITE$excl[i]; if (x$species %in% names(d)) d[date > x$from & date <= x$to, (x$species) := NA] }
  # H2S gain correction, as in the app and the paper: original low-cost sensors read about 0.70 of the true enhancement, so
  # they are divided by 0.70; each site's T101 hours (from its own installation date, e.g. CM8 2 Apr 2025) are left as they are.
  # Without this, the switch itself would appear as an upward trend at the T101 sites.
  if ("h2s" %in% names(d)) { h <- SITE$inst[site == s]; ins <- h$instrument[findInterval(as.numeric(d$date) - 1800, as.numeric(h$from_t))]
    d[, h2s := h2s / ifelse(!is.na(ins) & ins == "T101", 1, META$gain)] }
  as.data.frame(d)
}
birch_frame <- function() {          # Birch Street 1-min H2S to hourly means, with Birch's own wind (reference site)
  b <- copy(B)[, hour := as.POSIXct(ceiling(as.numeric(t) / 3600) * 3600, origin = "1970-01-01", tz = TZ)]
  b <- b[, .(h2s = mean(h2s, na.rm = TRUE), u = mean(-ws * sin(wd * pi / 180), na.rm = TRUE), v = mean(-ws * cos(wd * pi / 180), na.rm = TRUE),
             n = sum(is.finite(h2s))), by = .(date = hour)][n >= 45]
  b[, `:=`(ws = sqrt(u^2 + v^2), wd = (atan2(-u, -v) * 180 / pi) %% 360)]
  as.data.frame(b[, .(date, ws, wd, h2s)])
}
png_open <- function(fn, w = 820, h = 640) png(file.path(OUT, fn), width = w, height = h, res = 110, type = "cairo")
idx <- list(); add <- function(...) idx[[length(idx) + 1]] <<- data.table(...)
good <- function(d, k) k %in% names(d) && sum(is.finite(d[[k]]) & is.finite(d$ws)) >= 1000

SITES <- c(colnames(H$h2s), "BIRCH"); if (nzchar(Sys.getenv("OA_SITES"))) SITES <- strsplit(Sys.getenv("OA_SITES"), ",")[[1]]
PERIODS <- list(`2025` = c("2025-01-01", "2025-12-31"), `full record` = c("2021-08-16", "2025-12-31"), `Oct 2025 - Jun 2026` = c("2025-10-01", "2026-06-30"))
for (s in SITES) {
  d0 <- if (s == "BIRCH") birch_frame() else site_frame(s)
  sps <- if (s == "BIRCH") "h2s" else names(LAB)
  for (k in sps) {
    pers <- if (s == "BIRCH") "Oct 2025 - Jun 2026" else c("2025", "full record")
    for (pn in pers) {
      d <- selectByDate(d0, start = PERIODS[[pn]][1], end = PERIODS[[pn]][2]); if (!good(d, k)) next
      tag <- gsub(" ", "", tolower(pn))
      # polar plot: mean concentration by wind speed and direction (GAM-smoothed surface)
      fn <- sprintf("polar_%s_%s_%s.png", s, k, gsub("[^a-z0-9]", "", tag))
      ok <- tryCatch({ png_open(fn); polarPlot(d, pollutant = k, main = sprintf("%s, %s (%s)", s, LAB[k], pn), key.footer = LAB[k],
        ws_spread = 15, upper = 8, cols = "inferno", min.bin = 3); dev.off(); TRUE }, error = function(e) { try(dev.off(), TRUE); FALSE })
      if (ok) add(site = s, sp = k, period = pn, type = "polar", file = fn)
      if (pn != "full record") {
      fn <- sprintf("cpf_%s_%s_%s.png", s, k, gsub("[^a-z0-9]", "", tag))
      ok <- tryCatch({ png_open(fn); polarPlot(d, pollutant = k, statistic = "cpf", percentile = 90, main = sprintf("%s, %s (%s): chance of exceeding the 90th percentile", s, LAB[k], pn),
        upper = 8, cols = "inferno", min.bin = 3); dev.off(); TRUE }, error = function(e) { try(dev.off(), TRUE); FALSE })
      if (ok) add(site = s, sp = k, period = pn, type = "cpf", file = fn)
      # time variation: hour of day, weekday, month, with 95% confidence intervals
      fn <- sprintf("timevar_%s_%s_%s.png", s, k, gsub("[^a-z0-9]", "", tag))
      ok <- tryCatch({ png_open(fn, 950, 720); timeVariation(d, pollutant = k, ylab = LAB[k], main = sprintf("%s, %s (%s)", s, LAB[k], pn), cols = "firebrick"); dev.off(); TRUE },
        error = function(e) { try(dev.off(), TRUE); FALSE })
      if (ok) add(site = s, sp = k, period = pn, type = "timevar", file = fn)
      # trend level: hour of day x month
      fn <- sprintf("trendlevel_%s_%s_%s.png", s, k, gsub("[^a-z0-9]", "", tag))
      ok <- tryCatch({ png_open(fn, 1000, 600); trendLevel(d, pollutant = k, x = "month", y = "hour", main = sprintf("%s, %s (%s): mean by month and hour", s, LAB[k], pn), cols = "inferno"); dev.off(); TRUE },
        error = function(e) { try(dev.off(), TRUE); FALSE })
      if (ok) add(site = s, sp = k, period = pn, type = "trendlevel", file = fn)
      }
    }
    # calendar of daily means, 2025 (Birch: 2025 Oct-Dec and 2026)
    yrs <- if (s == "BIRCH") c(2025, 2026) else 2025
    for (yy in yrs) {
      d <- selectByDate(d0, year = yy); if (sum(is.finite(d[[k]])) < 500) next
      fn <- sprintf("calendar_%s_%s_%d.png", s, k, yy)
      ok <- tryCatch({ png_open(fn, 900, 680); calendarPlot(d, pollutant = k, year = yy, main = sprintf("%s, %s: daily mean, %d", s, LAB[k], yy), cols = "inferno"); dev.off(); TRUE },
        error = function(e) { try(dev.off(), TRUE); FALSE })
      if (ok) add(site = s, sp = k, period = as.character(yy), type = "calendar", file = fn)
    }
    # long-term trend: Theil-Sen slope of deseasonalised monthly means over the full record
    if (s != "BIRCH") {
      d <- selectByDate(d0, start = PERIODS[["full record"]][1], end = PERIODS[["full record"]][2])
      if (sum(is.finite(d[[k]])) > 24 * 365 * 2) {
        fn <- sprintf("theilsen_%s_%s.png", s, k); res <- NULL
        ok <- tryCatch({ png_open(fn, 1000, 560); res <- TheilSen(d, pollutant = k, deseason = TRUE, ylab = LAB[k], main = sprintf("%s, %s: deseasonalised monthly means, Theil-Sen trend", s, LAB[k]), silent = TRUE); dev.off(); TRUE },
          error = function(e) { try(dev.off(), TRUE); FALSE })
        if (ok) { r <- as.data.table(res$data$res2)[1]
          add(site = s, sp = k, period = "full record", type = "theilsen", file = fn, slope = r$slope, lower = r$lower, upper = r$upper, p = r$p) }
      }
    }
  }
  cat(s, "done\n")
}
I <- rbindlist(idx, fill = TRUE)
if (nzchar(Sys.getenv("OA_SITES"))) { old <- file.path(PUB, "openair_index.rds"); if (file.exists(old)) I <- unique(rbind(readRDS(old)[!site %in% SITES], I, fill = TRUE)) }
for (d in c("public_data", "data")) { o <- file.path(APP, d); if (dir.exists(o) || d == "public_data") saveRDS(I, file.path(o, "openair_index.rds")) }
# shrink the PNGs (about 45 MB -> 17 MB) by reducing each to 128 colours; skipped if magick is not installed
# (only this run's figures; a figure that cannot be rewritten is left as drawn)
if (requireNamespace("magick", quietly = TRUE)) for (f in file.path(OUT, I[site %in% SITES]$file))
  tryCatch(magick::image_write(magick::image_quantize(magick::image_read(f), max = 128, dither = FALSE), f, format = "png"),
    error = function(e) message("left unquantized: ", basename(f)))
cat(nrow(I), "figures;", round(sum(file.size(file.path(OUT, I$file))) / 1e6, 1), "MB\n")
