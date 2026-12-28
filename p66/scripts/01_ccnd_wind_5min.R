# R port of 01_ccnd_wind_5min.py (notebook cells 47 and 49): CCND CM6/CM8/CM10 1-min wind from the public quarterly
# workbooks, vector-averaged to 5 min (bins labelled by their start, local time, at least 3 valid minutes per bin).
# In: the CCND quarterly workbooks (CCND Qn YYYY Data*.xlsx, sheets WS and WD) in data/ccnd_xlsx/ or in the folder given
#     by P66_CCND_XLSX. The committed output was made from the seven workbooks Q3 2024 to Q1 2026.
# Out: data/ccnd_wind5_cm6_cm8_cm10.csv.gz (or the file given by P66_WIND5_OUT); input to script 02.
suppressPackageStartupMessages({ library(data.table); library(readxl) })
.here <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))
DATA <- file.path(dirname(.here), "data")
C <- Sys.getenv("P66_CCND_XLSX", file.path(DATA, "ccnd_xlsx"))
OUT <- Sys.getenv("P66_WIND5_OUT", file.path(DATA, "ccnd_wind5_cm6_cm8_cm10.csv.gz"))
SITES <- c("CM6", "CM8", "CM10")

# Local clock time as seconds since 1970 in a UTC frame (no time-zone or DST conversion: the workbooks are in local time).
# Date: the calendar day of the Date cell; Time: the time of day of the Time cell (a time or a date-time), whole seconds
# after rounding to the microsecond (as openpyxl reads the cell and Python then drops the microseconds).
day_secs <- function(x) {
  if (inherits(x, "POSIXct")) return(as.numeric(as.Date(x, tz = "UTC")) * 86400)
  d <- suppressWarnings(as.Date(as.character(x), tryFormats = c("%Y-%m-%d", "%m/%d/%Y"), optional = TRUE))
  as.numeric(d) * 86400 }
tod_secs <- function(x) {
  if (inherits(x, "POSIXct")) { s <- as.numeric(x) %% 86400; return(floor(round(s, 6))) }
  rep(NA_real_, length(x)) }

files <- sort(list.files(C, pattern = "\\.xlsx$", full.names = TRUE), method = "radix")   # byte order, as Python's sorted()
stopifnot(length(files) > 0)
out <- list()
for (f in files) {
  t0 <- Sys.time(); d <- list()
  for (sh in c("WS", "WD")) {
    x <- as.data.table(read_excel(f, sheet = sh, guess_max = 1e6))
    t <- day_secs(x$Date) + tod_secs(x$Time)
    x <- x[!is.na(t)]; t <- t[!is.na(t)]
    keep <- intersect(SITES, names(x))
    y <- data.table(t = t)
    for (s in keep) set(y, j = paste0(s, "_", sh), value = suppressWarnings(as.numeric(x[[s]])))
    d[[sh]] <- y[!duplicated(t)] }
  m <- merge(d$WS, d$WD, by = "t", all = TRUE, sort = TRUE)
  q <- regmatches(basename(f), regexec("Q([1-4])[ _]([0-9]{4})", basename(f)))[[1]]
  m[, own := !is.na(q[1]) & format(as.POSIXct(t, origin = "1970-01-01", tz = "UTC"), "%Y") == q[3] &
        (as.integer(format(as.POSIXct(t, origin = "1970-01-01", tz = "UTC"), "%m")) - 1) %/% 3 + 1 == as.integer(q[2])]
  m[, file_rank := length(out) + 1L]
  out[[length(out) + 1]] <- m
  cat(basename(f), format(as.POSIXct(min(m$t), origin = "1970-01-01", tz = "UTC")), format(as.POSIXct(max(m$t), origin = "1970-01-01", tz = "UTC")),
      nrow(m), round(as.numeric(difftime(Sys.time(), t0, units = "secs"))), "\n") }
w1 <- rbindlist(out, fill = TRUE)
# A minute in two workbooks (the Q1 2025 file also holds 2024-12-31 18:00-23:59 and 2025-04-01 00:00-05:59): the workbook
# of the minute's own quarter wins, then the first file in name order. (The Python version sorts with an unstable sort and
# then keeps the first row, which for these minutes picked the own-quarter workbook.)
setorder(w1, t, -own, file_rank); w1 <- w1[!duplicated(t)][, c("own", "file_rank") := NULL]
cat(nrow(w1), "rows\n"); print(round(sapply(w1[, -"t"], function(v) mean(!is.na(v))), 3))

# Vector average to 5 min: u, v and speed averaged over the minutes with both speed and direction; NA if fewer than 3.
b0 <- floor(min(w1$t) / 300) * 300; b1 <- floor(max(w1$t) / 300) * 300
w5 <- data.table(t = seq(b0, b1, by = 300))
for (s in SITES) {
  ws <- w1[[paste0(s, "_WS")]]; wd <- w1[[paste0(s, "_WD")]] * pi / 180
  ok <- !is.na(ws) & !is.na(wd)
  a <- data.table(bin = floor(w1$t[ok] / 300) * 300, u = -ws[ok] * sin(wd[ok]), v = -ws[ok] * cos(wd[ok]), ws = ws[ok])
  a <- a[, .(u = mean(u), v = mean(v), ws = mean(ws), n = .N), by = bin]
  a[, wdr := (atan2(-u, -v) * 180 / pi + 360) %% 360]
  w5[a[n >= 3], on = c(t = "bin"), c(paste0(s, "_ws"), paste0(s, "_wd")) := .(i.ws, i.wdr)]
  for (v in paste0(s, c("_ws", "_wd"))) if (!v %in% names(w5)) set(w5, j = v, value = NA_real_) }
w5[, datetime_local := format(as.POSIXct(t, origin = "1970-01-01", tz = "UTC"), "%Y-%m-%d %H:%M:%S")]
w5 <- w5[, c("datetime_local", paste0(rep(SITES, each = 2), c("_ws", "_wd"))), with = FALSE]
print(round(sapply(w5[, -1], function(v) mean(!is.na(v))), 3))
for (p in list(c("CM8", "CM10"), c("CM8", "CM6"), c("CM10", "CM6"))) {
  ok <- which(w5[[paste0(p[1], "_ws")]] > 1.5 & w5[[paste0(p[2], "_ws")]] > 1.5)
  dd <- (w5[[paste0(p[1], "_wd")]][ok] - w5[[paste0(p[2], "_wd")]][ok] + 180) %% 360 - 180
  cat(p[1], p[2], "median dWD", round(median(dd), 1), "median|dWD|", round(median(abs(dd)), 1), "n", length(ok), "\n") }
setnames(w5, "datetime_local", "")
fwrite(w5, OUT)
cat("wrote", OUT, "\n")
