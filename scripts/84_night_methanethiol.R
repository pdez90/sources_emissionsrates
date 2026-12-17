# Step 84: methanethiol on the four CDPHE night surveys, from the PTR/Vocus unit-mass-resolution files (combined_csv_files,
# already in ppb; CDPHE, shared Dec 2026). Unit-mass data: CH5S+ (m/z 49) can carry interfering ions, so every ratio is
# provisional; the raw h5 high-resolution fit is not used (decision 17 Dec 2026).
# Input (not in git): <project>/cdphe_evening_deployments/ptr_raw/<yyyymmdd>/combined_csv_files/*.csv. Each file: one header line
# "# name,name,...", numeric rows; header sets differ between files; files whose rows do not have the header's column count
# are skipped. Columns (first occurrence when a name repeats): time = "UNIX timestamp of the measure time (s)"; methanethiol =
# "MethaneThiol_CH5S+" or "Methane thiol CH5S+"; DMS/ethanethiol = "DMS_Ethanethiol C2H7S+" or "DMS"; "H2S (ppb)", "CH4 (ppm)",
# "GPS Latitude (°N)", "GPS Longitude (°E)" (latin-1).
# Clock: rows are timed by the met station's UTC Date/Time (see below). A residual offset is found per night by maximising the
# correlation of 10-s mean
# PTR-file H2S with the night workbook's Hydrogen_Sulfide_ppbV (coarse search -10 h..+10 h in 60-s steps, then +/-5 min in
# 10-s steps around the best). Nights whose best correlation is < 0.5 are kept but flagged "unverified".
# Garage: rows before the workbook's first GPS fix or after its last row, and rows within 39.770-39.790 N, 105.155-105.085 W
# (the start-of-night garage, methanethiol 12-30 ppb), are dropped. Position comes from the workbook (PTR GPS is mostly 0).
# Episodes (MST, from the 8 Jun and 24 Aug stationary episodes): Jun 21:23-21:37, 21:44-22:01, 22:04-22:44; Aug 21:01-22:03
# (south of the plant) and 22:13-22:43 (beside the Delgany interceptor odour-control site). Per episode: methanethiol median,
# 1-s and 1-min maxima, H2S maximum (workbook), correlation and OLS slope of methanethiol on H2S over 10-s means.
# Outputs: aligned table (outside git) <project>/cdphe_evening_deployments/hite_night_ptr/night_ptr_aligned_R.csv;
# results/night_mobile/night_ptr_clock.csv, night_methanethiol_episodes.csv, night_methanethiol_by_night.csv (aggregates).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "night_mobile")
PTR <- envpath("NIGHT_PTR_DIR", file.path(PROJECT, "cdphe_evening_deployments", "ptr_raw")); ALN <- file.path(PROJECT, "cdphe_evening_deployments", "hite_night_ptr")
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
if (!dir.exists(PTR)) { cat("SKIP step 84: PTR folder not found\n"); quit(save = "no") }
dir.create(ALN, showWarnings = FALSE, recursive = TRUE)
pick <- function(nm, cands) { i <- which(nm %in% cands); if (length(i)) i[1] else NA_integer_ }
read_one <- function(f) { con <- file(f, encoding = "latin1"); h <- readLines(con, n = 1, warn = FALSE); close(con)
  nm <- trimws(strsplit(sub("^#\\s*", "", h), ",")[[1]])
  x <- tryCatch(fread(f, skip = 1, header = FALSE, sep = ",", fill = FALSE, showProgress = FALSE), error = function(e) NULL)
  if (is.null(x) || !nrow(x) || ncol(x) != length(nm)) return(NULL)
  j <- c(ts = pick(nm, "UNIX timestamp of the measure time (s)"), mt = pick(nm, c("MethaneThiol_CH5S+", "Methane thiol CH5S+")), dms = pick(nm, c("DMS_Ethanethiol C2H7S+", "DMS")),
         h2s = pick(nm, "H2S (ppb)"), ch4 = pick(nm, "CH4 (ppm)"), lat = pick(nm, "GPS Latitude (°N)"), lon = pick(nm, "GPS Longitude (°E)"),
         udate = pick(nm, "UTC Date"), utime = pick(nm, "UTC Time"))
  if (is.na(j["mt"]) || (is.na(j["ts"]) && is.na(j["utime"]))) return(NULL)
  o <- data.table(row = seq_len(nrow(x))); for (k in names(j)) o[[k]] <- if (is.na(j[k])) NA_real_ else suppressWarnings(as.numeric(x[[j[k]]])); o[, file := basename(f)] }
nights <- list.dirs(PTR, recursive = FALSE, full.names = TRUE); nights <- nights[grepl("^20[0-9]{6}$", basename(nights))]
RAW <- rbindlist(lapply(nights, function(d) { fs <- list.files(file.path(d, "combined_csv_files"), pattern = "\\.csv$", full.names = TRUE)
  r <- lapply(fs, read_one); cat(sprintf("%s: %d files, %d read\n", basename(d), length(fs), sum(!vapply(r, is.null, TRUE)))); x <- rbindlist(r); if (nrow(x)) x[, night := basename(d)]; x }))
# row clock: the met/GPS station's UTC Date (DMMYYYY) and UTC Time (HHMMSS.s), one per row at 1 Hz; it is true UTC. The
# "UNIX timestamp of the measure time" belongs to the H2S/CH4 analyser, repeats over several rows and runs ~7 h ahead; it is
# used only where the UTC fields are missing (shifted by -7 h before the correlation search).
RAW[, tu := { d <- floor(udate/1e6); m <- floor(udate/1e4) %% 100; y <- udate %% 1e4; hh <- floor(utime/1e4); mi <- floor(utime/100) %% 100; ss <- utime %% 100
  ok <- is.finite(udate) & y >= 2025 & m >= 1 & m <= 12 & d >= 1 & d <= 31 & is.finite(utime) & hh < 24
  o <- rep(NA_real_, .N); o[ok] <- as.numeric(as.POSIXct(sprintf("%04d-%02d-%02d", y[ok], m[ok], d[ok]), tz = "UTC")) + hh[ok]*3600 + mi[ok]*60 + ss[ok]; o }]
RAW[, clock := fifelse(is.finite(tu), "UTC fields", "analyser timestamp - 7 h")][, ts := fifelse(is.finite(tu), tu, ts - 7*3600)]
RAW[lat == 0 | lon == 0, `:=`(lat = NA_real_, lon = NA_real_)]
RAW <- unique(RAW[is.finite(ts) & ts > 1.6e9], by = c("night", "ts", "mt", "h2s")); setorder(RAW, night, ts)
print(RAW[, .N, by = .(night, clock)])
cat(sprintf("rows read: %d\n", nrow(RAW)))
# night workbook (MST)
NM <- c("Asset", "time", "hcn", "hcn_f", "h2s", "h2s_f", "benz", "benz_f", "tol", "tol_f", "tmb", "tmb_f", "xyl", "xyl_f", "ch4", "ch4_f",
        "lat", "lon", "gps_f", "ws_mph", "wd", "rh", "p_mb", "t_F", "met_f")
rd <- function(sh) { x <- suppressWarnings(as.data.table(readxl::read_excel(NIGHT_XLSX, sheet = sh, guess_max = 1e5))); setnames(x, NM)
  x[, t := as.POSIXct(substr(time, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST)][] }
SH <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE); V <- setNames(lapply(SH, rd), gsub("\\.", "", SH))
# clock search
bin10 <- function(sec, v) { k <- floor(sec/10); d <- data.table(k, v)[is.finite(v), .(v = mean(v)), by = k]; setNames(d$v, d$k) }
CLK <- rbindlist(lapply(unique(RAW$night), function(n) { w <- V[[n]]; p <- RAW[night == n]; if (is.null(w)) return(NULL)
  wb <- bin10(as.numeric(w$t), w$h2s)
  cc <- function(off) { pb <- bin10(p$ts + off, p$h2s); k <- intersect(names(pb), names(wb)); if (length(k) < 120) return(NA_real_); suppressWarnings(cor(pb[k], wb[k])) }
  c1 <- seq(-3600*10, 3600*10, by = 60); r1 <- vapply(c1, cc, 0); b <- c1[which.max(r1)]
  c2 <- seq(b - 300, b + 300, by = 10); r2 <- vapply(c2, cc, 0); b2 <- c2[which.max(r2)]
  data.table(night = n, offset_s = b2, offset_label = sprintf("%+dh%+ds", round(b2/3600), b2 - 3600*round(b2/3600)), r = max(r2, na.rm = TRUE),
             n_bins = { pb <- bin10(p$ts + b2, p$h2s); length(intersect(names(pb), names(wb))) }, verified = max(r2, na.rm = TRUE) >= 0.5) }))
print(CLK); fwrite(CLK, file.path(OUT, "night_ptr_clock.csv"))
AL <- merge(RAW, CLK[, .(night, offset_s, verified)], by = "night")[, t := as.POSIXct(ts + offset_s, origin = "1970-01-01", tz = TZ_MST)]
# join the workbook H2S and GPS (nearest second within 2 s); the PTR files' own GPS is mostly 0 (no fix)
AL[, `:=`(h2s_wb = NA_real_, in_drive = FALSE)]
for (n in unique(AL$night)) { w <- V[[n]]; if (is.null(w)) next; w <- w[order(t)]; i <- AL$night == n
  j <- findInterval(as.numeric(AL$t[i]), as.numeric(w$t)); j[j < 1] <- 1; d <- abs(as.numeric(AL$t[i]) - as.numeric(w$t[j])); ok <- d <= 2
  v <- w$h2s[j]; v[!ok] <- NA; AL$h2s_wb[i] <- v
  la <- w$lat[j]; lo <- w$lon[j]; la[!ok] <- NA; lo[!ok] <- NA; AL$lat[i] <- fifelse(is.finite(AL$lat[i]), AL$lat[i], la); AL$lon[i] <- fifelse(is.finite(AL$lon[i]), AL$lon[i], lo)
  g0 <- min(w$t[is.finite(w$lat) & w$lat != 0]); AL$in_drive[i] <- AL$t[i] >= g0 & AL$t[i] <= max(w$t) }   # from the first GPS fix
AL[, garage := is.finite(lat) & lat >= 39.770 & lat <= 39.790 & lon >= -105.155 & lon <= -105.085]
cat(sprintf("rows outside the workbook's drive period: %d; garage rows: %d (both dropped)\n", sum(!AL$in_drive), sum(AL$garage & AL$in_drive)))
GAR <- AL[garage == TRUE | !in_drive, .(n = .N, mt_median = median(mt, na.rm = TRUE), mt_max = max(mt, na.rm = TRUE)), by = .(night, where = fifelse(garage, "garage box", "before first GPS fix / after drive"))]; print(GAR)
AL <- AL[garage == FALSE & in_drive == TRUE]
fwrite(AL[, .(night, t_mst = format(t, "%Y-%m-%d %H:%M:%S"), verified, lat, lon, methanethiol_ppb_umr = mt, dms_ethanethiol_ppb_umr = dms, h2s_ptr_ppb = h2s, h2s_workbook_ppb = h2s_wb, ch4_ppm = ch4, file)],
       file.path(ALN, "night_ptr_aligned_R.csv"))
BYN <- AL[, .(n = .N, verified = verified[1], mt_median = median(mt, na.rm = TRUE), mt_p95 = quantile(mt, .95, na.rm = TRUE, names = FALSE), mt_max = max(mt, na.rm = TRUE),
              r_mt_h2s = suppressWarnings(cor(mt, h2s_wb, use = "complete.obs"))), by = night]
# episodes
EP <- data.table(night = c(rep("20260608", 3), "20260824", "20260824"), start = c("21:23", "21:44", "22:04", "21:01", "22:13"), end = c("21:37", "22:01", "22:44", "22:03", "22:43"),
                 label = c("Jun ep1 (parked WSW of Hite)", "Jun ep2", "Jun ep3", "Aug south of plant", "Aug Delgany interceptor"))
day <- function(n) sprintf("%s-%s-%s", substr(n, 1, 4), substr(n, 5, 6), substr(n, 7, 8))
ES <- rbindlist(lapply(seq_len(nrow(EP)), function(k) { e <- EP[k]; t0 <- as.POSIXct(paste(day(e$night), e$start), tz = TZ_MST); t1 <- as.POSIXct(paste(day(e$night), e$end), tz = TZ_MST)
  x <- AL[night == e$night & t >= t0 & t <= t1]; if (!nrow(x)) return(data.table(label = e$label, n = 0L))
  g <- seq(t0, t1, by = 1); v <- rep(NA_real_, length(g)); v[match(round(as.numeric(x$t)), as.numeric(g))] <- x$mt; v <- v[seq_along(g)]; m1 <- frollmean(v, 60, align = "center", na.rm = TRUE)
  b <- x[, .(mt = mean(mt, na.rm = TRUE), h2s = mean(h2s_wb, na.rm = TRUE), h2s_ptr = mean(h2s, na.rm = TRUE)), by = .(k = floor(as.numeric(t)/10))][is.finite(mt) & is.finite(h2s)]
  bp <- x[, .(mt = mean(mt, na.rm = TRUE), h2s = mean(h2s, na.rm = TRUE)), by = .(k = floor(as.numeric(t)/10))][is.finite(mt) & is.finite(h2s)]
  data.table(label = e$label, night = e$night, start = e$start, end = e$end, n = nrow(x), lat = median(x$lat, na.rm = TRUE), lon = median(x$lon, na.rm = TRUE),
    mt_median = median(x$mt, na.rm = TRUE), mt_max_1s = max(x$mt, na.rm = TRUE), mt_max_1min = max(m1, na.rm = TRUE), h2s_max_workbook = max(x$h2s_wb, na.rm = TRUE), h2s_max_ptrfile = max(x$h2s, na.rm = TRUE),
    r10 = cor(b$mt, b$h2s), slope10 = coef(lm(mt ~ h2s, b))[2], intercept10 = coef(lm(mt ~ h2s, b))[1], n10 = nrow(b),
    r10_ptrH2S = if (nrow(bp) > 5) cor(bp$mt, bp$h2s) else NA_real_, slope10_ptrH2S = if (nrow(bp) > 5) coef(lm(mt ~ h2s, bp))[2] else NA_real_) }), fill = TRUE)
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(BYN), file.path(OUT, "night_methanethiol_by_night.csv")); fwrite(num(ES), file.path(OUT, "night_methanethiol_episodes.csv")); print(num(BYN)); print(num(ES))
record("night_methanethiol", rows = nrow(AL), clock = paste(CLK$night, CLK$offset_label, round(CLK$r, 3), collapse = "; "),
       slopes = paste(ES$label, round(ES$slope10, 3), collapse = "; "), delgany_slope = ES[grepl("Delgany", label)]$slope10, delgany_r = ES[grepl("Delgany", label)]$r10)
