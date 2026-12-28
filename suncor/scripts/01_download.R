# Download the Suncor Commerce City fenceline (HB21-1189) open-path data from the public API behind
# https://suncor.data.spectrumenvsoln.com/data and keep the 5-min 'Filtered' values. R port of 01_download.py.
# Out: <OUTDIR>/<path>/<YYYY-MM-DD>.csv.gz with columns t_unix,instrument,compound,value,flags (one row per value).
# Usage: ALLOW_DOWNLOAD=1 Rscript 01_download.R OUTDIR START END   (dates YYYY-MM-DD, MST days). Days already on disk are skipped.
suppressPackageStartupMessages({ library(jsonlite); library(curl) })
A <- commandArgs(TRUE)
if (length(A) != 3) stop("usage: Rscript 01_download.R OUTDIR START END")
OUT <- A[1]; START <- as.Date(A[2]); END <- as.Date(A[3])
PATHS <- c("A1", "A2", "B1", "B2", "C1", "C2", "D1", "D2", "E1", "E2", "Met1")
API <- "https://api.fenceline.info/v2/public?sdate=%d&edate=%d&pathway=%s&customerid=suncor"

fetch <- function(url, tries = 4) {
  err <- NULL
  for (k in seq_len(tries)) {
    r <- tryCatch({
      h <- new_handle(timeout = 120, accept_encoding = "gzip", useragent = "research-download (academic air-quality study)")
      res <- curl_fetch_memory(url, handle = h)
      if (res$status_code != 200) stop("HTTP ", res$status_code)
      fromJSON(rawToChar(res$content), simplifyVector = FALSE) }, error = function(e) e)
    if (!inherits(r, "error")) return(r)
    err <- r; Sys.sleep(2 * k) }
  stop(conditionMessage(err)) }

# Walk the JSON: every object with "times" and "display-data" is one instrument's series; keep display-data[[i]]$"300"$Filtered.
rows <- function(j) {
  out <- list()
  walk <- function(x) {
    if (is.list(x) && !is.null(names(x)) && all(c("times", "display-data") %in% names(x))) {
      inst <- if (is.null(x$instrument)) "" else x$instrument
      tt <- x$times; dd <- x[["display-data"]]
      for (i in seq_len(min(length(tt), length(dd)))) {
        f <- dd[[i]][["300"]][["Filtered"]]
        for (comp in names(f)) {
          v <- f[[comp]]
          out[[length(out) + 1]] <<- list(t = tt[[i]], inst = inst, comp = comp,
                                          value = if (is.null(v$value)) "" else v$value,
                                          flags = paste(unlist(v$flags), collapse = "|")) } }
    } else if (is.list(x)) for (v in x) walk(v) }
  walk(j); out }

fmt_value <- function(v) if (is.character(v)) v else if (is.logical(v)) (if (v) "True" else "False") else as.character(v)
job <- function(p, day) {
  fn <- file.path(OUT, p, paste0(format(day), ".csv.gz"))
  if (file.exists(fn)) return(0L)
  s <- as.integer(as.POSIXct(paste(format(day), "07:00:00"), tz = "UTC"))   # 00:00 MST
  R <- rows(fetch(sprintf(API, s, s + 86400L, p)))
  dir.create(dirname(fn), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(fn, ".tmp"); g <- gzfile(tmp, "w")
  writeLines("t_unix,instrument,compound,value,flags", g)
  if (length(R)) writeLines(vapply(R, function(r) sprintf('%d,%s,"%s",%s,%s', as.integer(r$t), r$inst, r$comp, fmt_value(r$value), r$flags), ""), g)
  close(g); file.rename(tmp, fn); length(R) }

if (sys.nframe() == 0L) {
  if (Sys.getenv("ALLOW_DOWNLOAD") != "1") stop("set ALLOW_DOWNLOAD=1 to download from the public fenceline API")
  days <- seq(START, END, by = "day")
  tasks <- expand.grid(p = PATHS, d = seq_along(days), stringsAsFactors = FALSE)[, c("d", "p")]
  t0 <- Sys.time(); fails <- character(0)
  res <- parallel::mclapply(seq_len(nrow(tasks)), function(i) tryCatch(job(tasks$p[i], days[tasks$d[i]]),
                            error = function(e) paste(tasks$p[i], format(days[tasks$d[i]]), conditionMessage(e))), mc.cores = 6)
  fails <- unlist(Filter(is.character, res))
  cat("done", nrow(tasks), "fails", length(fails), round(as.numeric(Sys.time() - t0, units = "secs")), "s\n")
  if (length(fails)) writeLines(head(fails, 50)) }
