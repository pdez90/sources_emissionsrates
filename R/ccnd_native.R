# Native 5-min CCND data supplied by Onterris (Nov 2026): one workbook per year, one sheet per quarter; columns
# Date/Time (local wall clock, end of the 5-min interval), then CO (ppm), NO2, H2S, SO2 (ppb) for CM1-CM10.
# Negative values were invalidated by Onterris (removed), zeros and positives are reported. The published CCND values are
# the trailing 12-point (1-h) mean of these, stamped at the end of the hour (checked in native_check()).
NATIVE_SPECIES <- c(CO = "co", NO2 = "no2", H2S = "h2s", SO2 = "so2")
native_parse_file <- function(fp) {
  out <- list()
  for (sh in readxl::excel_sheets(fp)) {
    hdr <- suppressMessages(readxl::read_excel(fp, sh, col_names = FALSE, n_max = 2, col_types = "text"))
    d   <- suppressMessages(readxl::read_excel(fp, sh, col_names = FALSE, skip = 2, col_types = "text"))
    sp <- unlist(hdr[1, ]); for (i in seq_along(sp)) if (is.na(sp[i]) && i > 1) sp[i] <- sp[i - 1]
    site <- unlist(hdr[2, ]); tx <- d[[1]]; num <- suppressWarnings(as.numeric(tx))
    tl <- if (mean(!is.na(num)) > 0.9) as.POSIXct(round((num - 25569)*86400), origin = "1970-01-01", tz = "UTC") else parse_dt(tx)
    tm <- local_to_mst(tl)
    for (j in 2:ncol(d)) if (!is.na(site[j]) && site[j] %in% SITE_LIST) {
      key <- NATIVE_SPECIES[sub(" .*", "", sp[j])]; if (is.na(key)) next
      out[[length(out) + 1]] <- data.table(t = tm, sp = key, site = site[j], value = suppressWarnings(as.numeric(d[[j]])))
    }
  }
  rbindlist(out)[!is.na(t)]
}
native_build <- function() {
  files <- sort(list.files(RAW_NATIVE, "Historical Data.*\\.xlsx$", full.names = TRUE))
  if (!length(files)) stop("No native CCND workbooks in ", RAW_NATIVE, " (set EMIS_RAW_NATIVE)")
  L <- rbindlist(lapply(files, native_parse_file)); L <- L[!duplicated(L[, .(t, sp, site)])]
  W <- dcast(L, t ~ sp + site, value.var = "value")
  cols <- unlist(lapply(NATIVE_SPECIES, function(k) paste0(k, "_", SITE_LIST))); cols <- intersect(cols, names(W))
  W <- W[order(t), c("t", cols), with = FALSE]
  out <- copy(W); out[, t := fmt_t(t)]; setnames(out, "t", "t_mst")
  fwrite(out, file.path(PROCESSED, "ccnd_native_5min.csv.gz")); invisible(W)
}
load_native <- function() {
  d <- fread(file.path(PROCESSED, "ccnd_native_5min.csv.gz"), colClasses = list(character = "t_mst"))
  N <- list(t = as.POSIXct(d$t_mst, tz = TZ_MST))
  for (k in NATIVE_SPECIES) { cols <- paste0(k, "_", SITE_LIST); M <- matrix(NA_real_, nrow(d), 10, dimnames = list(NULL, SITE_LIST))
    for (s in SITE_LIST) if (paste0(k, "_", s) %in% names(d)) M[, s] <- as.numeric(d[[paste0(k, "_", s)]]); N[[k]] <- M }
  N$h2s <- h2s_sensitivity(N$h2s, N$t)
  N
}
# trailing 12-point mean of native H2S vs the published panel (should be identical)
native_check <- function(P, N) {
  i <- match(as.numeric(N$t), as.numeric(P$t)); rows <- list()
  for (s in SITE_LIST) {
    r12 <- roll_mean(N$h2s[, s], 12, 9); pv <- P$h2s[i, s]; m <- is.finite(r12) & is.finite(pv)
    rows[[s]] <- data.table(site = s, n = sum(m), r = if (sum(m) > 2) cor(r12[m], pv[m]) else NA, frac_within_0.02 = mean(abs(r12[m] - pv[m]) < 0.02),
                            max_abs_diff = max(abs(r12[m] - pv[m])), native_negatives = sum(N$h2s[, s] < 0, na.rm = TRUE))
  }
  rbindlist(rows)
}
# share of exact zeros in the native 5-min H2S, by site and year (censoring diagnostic)
native_zero_share <- function(N) {
  yr <- format(N$t, "%Y", tz = TZ_MST)
  rbindlist(lapply(SITE_LIST, function(s) data.table(site = s, year = sort(unique(yr)),
    zeros = sapply(sort(unique(yr)), function(y) mean(N$h2s[yr == y, s] == 0, na.rm = TRUE)),
    valid = sapply(sort(unique(yr)), function(y) mean(!is.na(N$h2s[yr == y, s]))))))
}
