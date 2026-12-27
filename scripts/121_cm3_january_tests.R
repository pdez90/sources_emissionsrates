# Step 121: is CM3's January 2025 H2S (daily medians 6-23 ppb, 30 Dec 2024 - 31 Jan 2025, then 1-3 ppb) an instrument artifact or
# a real local source? (owner, 18 Dec 2026: "How do you know it was an artifact and not a potential source?"). Six tests:
# (1) Wind dependence: CM3 hourly H2S by wind-from sector (CM3's own vane, and the CM8-scaled regional wind) and speed bin,
#     January window (30 Dec - 31 Jan) vs Feb-Mar 2025: sector means, max/min sector ratio, conditional probability above the
#     window's 75th percentile, and the slope of log(H2S) on log(speed) (a ground-level local source dilutes ~ 1/u; an offset
#     does not). The CCND Q1 2025 wind has the 12-h clock fix applied (R/ccnd_io.R).
# (2) Temperature and humidity: Denver airport (ISD 725650-03017) hourly temperature and dew point, parsed from the raw ISD
#     files (fixed columns 88-98); CM3 excess = CM3 minus the median of CM1, CM2, CM4, CM5, CM7 (hourly). Correlation of the
#     excess with temperature across hours within days (both de-meaned by day) and across daily means; same for Feb-Mar.
# (3) Co-pollutants at CM3 (tVOC, SO2, NO2, CO, PM2.5 not in the panel): hourly correlation with CM3 H2S in each window, and
#     CM3 H2S against CM4 and CM5 H2S.
# (4) CDPHE mobile labs (RAW_MOBILE, 1 Hz, private; aggregates only): every pass within 500 m of CM3 between 30 Dec 2024 and
#     31 Mar 2025: H2S (delivered _ppb_raw) median, 95th percentile and max per pass day, with CM3's hourly value then.
# (5) Workbook: blank/flag cells in CM3 columns of CCND_Q1_2025_Data_v3 and CCND_Q4_2024 around the transition, and the exact
#     transition time in the 1-h rolling series.
# (6) Exact 7.00 ppb readings by site and month in 2025 (5-min panel values).
# (7) CM3 history Jun 2024 - May 2025 and the restart days; (8) weekday vs weekend daytime excess and daily excess vs max temperature.
# Outputs: results/cm3_january/{history_monthly.csv, restart_days.csv, weekday_weekend.csv, daily_excess.csv, diurnal.csv, transition.csv, wind_sectors.csv, wind_speed.csv, temperature.csv, copollutants.csv, van_passes.csv,
#   workbook.csv, exact7_by_site_month.csv, summary.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "cm3_january"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
r3 <- function(D) D[, lapply(.SD, function(x) if (is.double(x) && !inherits(x, c("Date", "POSIXct"))) signif(x, 3) else x)]
P <- load_panel(gases = TRUE)
W1 <- c(as.POSIXct("2024-12-30 00:00:00", tz = TZ_MST), as.POSIXct("2025-01-31 22:00:00", tz = TZ_MST))
W2 <- c(as.POSIXct("2025-02-01 00:00:00", tz = TZ_MST), as.POSIXct("2025-03-31 23:59:00", tz = TZ_MST))
k <- P$t > W1[1] - 86400 & P$t <= W2[2]; tt <- P$t[k]; hb <- bin_end(tt, 3600)
win <- function(t) fifelse(t > W1[1] & t <= W1[2], "Jan (30 Dec-31 Jan)", fifelse(t > W2[1] & t <= W2[2], "Feb-Mar", NA_character_))
REF <- c("CM1", "CM2", "CM4", "CM5", "CM7")
B <- data.table(h = hb, cm3 = P$h2s[k, "CM3"], cm4 = P$h2s[k, "CM4"], cm5 = P$h2s[k, "CM5"], refmed = apply(P$h2s[k, REF], 1, median, na.rm = TRUE),
  u3 = P$u[k, "CM3"], v3 = P$v[k, "CM3"], tvoc = P$tvoc[k, "CM3"], so2 = P$so2[k, "CM3"], no2 = P$no2[k, "CM3"], co = P$co[k, "CM3"])
WR <- regional_wind(P, tt, smooth = 1); B[, `:=`(ur = WR$U, vr = WR$V)]
# CCND gases: the hour-end published value (a clock-hour mean; R/hourly.R, code audit 27 Dec 2026); winds: means of their 5-min values
GC <- c("cm3", "cm4", "cm5", "refmed", "tvoc", "so2", "no2", "co")
H <- B[, lapply(.SD, mean, na.rm = TRUE), by = h]; H <- merge(H[, !GC, with = FALSE], B[hour_end(tt), c("h", GC), with = FALSE], by = "h", all.x = TRUE)
for (j in names(H)) set(H, which(is.nan(H[[j]])), j, NA)
H[, t := as.POSIXct(h, tz = TZ_MST)][, w := win(t)][, hr := as.integer(format(t - 1800, "%H", tz = TZ_MST))][, excess := cm3 - refmed]
H <- H[!is.na(w) & is.finite(cm3)]
# (1) wind
wrows <- list(); srows <- list()
for (src in c("CM3 vane", "regional (CM8-scaled)")) {
  uu <- if (src == "CM3 vane") H$u3 else H$ur; vv <- if (src == "CM3 vane") H$v3 else H$vr
  d <- data.table(w = H$w, y = H$cm3, wf = wind_from(uu, vv), sp = sqrt(uu^2 + vv^2))[is.finite(wf) & is.finite(y)]
  d[, p75 := quantile(y, .75), by = w][, sec := (floor(wf/30)*30) %% 360]
  S <- d[sp > 0.1, .(hours = .N, mean_ppb = mean(y), median_ppb = median(y), cpf_above_p75 = mean(y > p75)), by = .(w, sector = sec)][order(w, sector)]
  wrows[[src]] <- S[, wind := src]
  spb <- c(0, 0.5, 1, 2, 3, 5, Inf); d[, spbin := cut(sp, spb, right = FALSE)]
  SP <- d[, .(hours = .N, mean_ppb = mean(y), median_ppb = median(y)), by = .(w, spbin)][order(w, spbin)]
  sl <- d[sp > 0.3 & y > 0, .(slope_log_conc_on_log_speed = coef(lm(log(y) ~ log(sp)))[2], hours = .N), by = w]
  srows[[src]] <- merge(SP, sl[, .(w, slope_log_conc_on_log_speed)], by = "w")[, wind := src] }
WS <- rbindlist(wrows); fwrite(r3(WS), file.path(OUT, "wind_sectors.csv")); SPD <- rbindlist(srows); fwrite(r3(SPD), file.path(OUT, "wind_speed.csv"))
dirn <- WS[hours >= 15, .(max_min_sector_ratio = max(mean_ppb)/max(min(mean_ppb), 0.05), max_sector = sector[which.max(mean_ppb)], min_sector_mean = min(mean_ppb), max_sector_mean = max(mean_ppb)), by = .(wind, w)]
# (2) temperature
isd <- unlist(lapply(file.path(RAW_DEN, c("725650-03017-2024", "725650-03017-2025")), readLines))
isd <- isd[substr(isd, 42, 46) == "FM-15"]
T <- data.table(tu = as.POSIXct(paste(substr(isd, 16, 23), substr(isd, 24, 27)), format = "%Y%m%d %H%M", tz = "UTC"), ta = as.integer(substr(isd, 88, 92)), td = as.integer(substr(isd, 94, 98)))
T <- T[ta != 9999 & td != 9999][, `:=`(temp_c = ta/10, dew_c = td/10)][, h := ceiling(as.numeric(tu)/3600)*3600][!duplicated(h)]
T[, rh := 100*exp(17.625*dew_c/(243.04 + dew_c))/exp(17.625*temp_c/(243.04 + temp_c))]
H <- merge(H, T[, .(h, temp_c, rh)], by = "h", all.x = TRUE); H[, day := as.Date(format(t - 1, "%Y-%m-%d", tz = TZ_MST))]
TM <- rbindlist(lapply(c("Jan (30 Dec-31 Jan)", "Feb-Mar"), function(ww) { d <- H[w == ww & is.finite(excess) & is.finite(temp_c)]
  d[, `:=`(ex_dm = excess - mean(excess), t_dm = temp_c - mean(temp_c), rh_dm = rh - mean(rh)), by = day]; dd <- d[, .(ex = mean(excess), tc = mean(temp_c), rh = mean(rh)), by = day]
  data.table(w = ww, hours = nrow(d), days = nrow(dd), mean_excess_ppb = mean(d$excess),
    r_within_day_excess_temp = cor(d$ex_dm, d$t_dm), r_within_day_excess_rh = cor(d$ex_dm, d$rh_dm),
    r_daily_excess_temp = cor(dd$ex, dd$tc), r_daily_excess_rh = cor(dd$ex, dd$rh),
    r_within_day_excess_hour_profile_vs_temp_profile = cor(d[, mean(excess), by = hr][order(hr)]$V1, d[, mean(temp_c), by = hr][order(hr)]$V1)) }))
fwrite(r3(TM), file.path(OUT, "temperature.csv"))
DIU <- H[, .(cm3 = mean(cm3, na.rm = TRUE), excess = mean(excess, na.rm = TRUE), ref_median = mean(refmed, na.rm = TRUE), temp_c = mean(temp_c, na.rm = TRUE), regional_ws = mean(sqrt(ur^2 + vr^2), na.rm = TRUE)), by = .(w, hr)][order(w, hr)]
fwrite(r3(DIU), file.path(OUT, "diurnal.csv"))
# (3) co-pollutants
CP <- rbindlist(lapply(c("tvoc", "so2", "no2", "co", "cm4", "cm5", "refmed"), function(v) H[is.finite(get(v)), .(variable = v, hours = .N, mean = mean(get(v)), spearman_with_cm3 = cor(cm3, get(v), method = "spearman")), by = w]))
fwrite(r3(CP), file.path(OUT, "copollutants.csv"))
# (4) van passes
e <- new.env(); load(RAW_MOBILE, e); M <- as.data.table(e[[ls(e)[1]]]); rm(e)
M[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)]       # MST wall clock stored as UTC (as scripts/54)
M <- M[t > W1[1] & t <= W2[2] & is.finite(Latitude)]
c3 <- xy(SITES$CM3[1], SITES$CM3[2]); pxy <- xy(M$Latitude, M$Longitude); M[, d_cm3 := sqrt((pxy[, 1] - c3[1])^2 + (pxy[, 2] - c3[2])^2)]
V <- M[d_cm3 <= 500 & is.finite(Hydrogen_Sulfide_ppb_raw)]
VP <- V[, .(asset = Asset[1], seconds = .N, min_dist_m = min(d_cm3), van_h2s_median = median(Hydrogen_Sulfide_ppb_raw), van_h2s_p95 = quantile(Hydrogen_Sulfide_ppb_raw, .95),
  van_h2s_max = max(Hydrogen_Sulfide_ppb_raw), t_first = min(t), t_last = max(t)), by = .(day = as.Date(format(t, "%Y-%m-%d", tz = TZ_MST)))]
VP[, cm3_hourly_ppb := sapply(seq_len(.N), function(i) { hh <- H[h > as.numeric(t_first[i]) & h <= as.numeric(t_last[i]) + 3600]; if (nrow(hh)) mean(hh$cm3) else NA_real_ })]
VP[, ref_median_ppb := sapply(seq_len(.N), function(i) { hh <- H[h > as.numeric(t_first[i]) & h <= as.numeric(t_last[i]) + 3600]; if (nrow(hh)) mean(hh$refmed) else NA_real_ })]
VP[, w := win(t_first)][, `:=`(t_first = format(t_first, "%H:%M"), t_last = format(t_last, "%H:%M"))]
fwrite(r3(VP), file.path(OUT, "van_passes.csv"))
# (5) workbook
# Excel serial dates in the workbooks are local wall clock
wb <- function(f, sheet) { d <- as.data.table(suppressMessages(readxl::read_excel(f, sheet, col_types = "text")))
  t <- as.POSIXct(format(as.POSIXct(round(as.numeric(d$Date)*86400), origin = "1899-12-30", tz = "UTC"), "%Y-%m-%d %H:%M:%S"), tz = TZ_MST); x <- d$CM3; num <- suppressWarnings(as.numeric(x))
  data.table(file = basename(f), sheet = sheet, first = min(t, na.rm = TRUE), last = max(t, na.rm = TRUE), rows = nrow(d), cm3_blank_or_flag = sum(is.na(num)),
    cm3_flag_values = paste(unique(x[is.na(num) & !is.na(x)]), collapse = " "), cm3_minus1 = sum(num == -1, na.rm = TRUE),
    cm3_blank_in_jan_window = sum(is.na(num) & t > W1[1] & t <= W1[2] + 7200), cm3_blank_first = format(min(t[is.na(num)])), cm3_blank_last = format(max(t[is.na(num)]))) }
fq1 <- file.path(RAW_CCND, "CCND Q1 2025 Data_v3.xlsx"); fq4 <- file.path(RAW_CCND, "CCND Q4 2024 Data.xlsx")
WB <- rbind(wb(fq4, "H2S-1hr"), wb(fq1, "H2S-1hr"), wb(fq1, "WS"), wb(fq1, "WD"), fill = TRUE)
z <- P$t > as.POSIXct("2025-01-31 18:00:00", tz = TZ_MST) & P$t <= as.POSIXct("2025-02-01 03:00:00", tz = TZ_MST)
TR <- data.table(t = format(P$t[z], "%Y-%m-%d %H:%M"), cm3 = P$h2s[z, "CM3"], cm4 = P$h2s[z, "CM4"], cm5 = P$h2s[z, "CM5"], cm1 = P$h2s[z, "CM1"])
z0 <- P$t > as.POSIXct("2024-12-20", tz = TZ_MST) & P$t <= as.POSIXct("2024-12-31", tz = TZ_MST); gap <- P$t[z0][range(which(is.finite(P$h2s[z0, "CM3"])))]
fwrite(WB[, `:=`(first = format(first), last = format(last))], file.path(OUT, "workbook.csv")); fwrite(r3(TR), file.path(OUT, "transition.csv"))
# (7) history: CM3 monthly statistics Jun 2024 - May 2025 (share of exact zeros, median, mean, p95) against the reference median
hk <- P$t > as.POSIXct("2024-06-01", tz = TZ_MST) & P$t <= as.POSIXct("2025-06-01", tz = TZ_MST)
HI <- data.table(m = format(P$t[hk] - 1, "%Y-%m", tz = TZ_MST), x = P$h2s[hk, "CM3"], r = apply(P$h2s[hk, REF], 1, median, na.rm = TRUE))[,
  .(valid_5min = sum(is.finite(x)), share_exact_zero = mean(x == 0, na.rm = TRUE), median = median(x, na.rm = TRUE), mean = mean(x, na.rm = TRUE), p95 = quantile(x, .95, na.rm = TRUE, names = FALSE), ref_median_mean = mean(r, na.rm = TRUE)), by = .(month = m)]
dk <- P$t > as.POSIXct("2024-12-15", tz = TZ_MST) & P$t <= as.POSIXct("2025-01-05", tz = TZ_MST)
DH <- data.table(day = format(P$t[dk] - 1, "%Y-%m-%d", tz = TZ_MST), x = P$h2s[dk, "CM3"])[, .(valid_5min = sum(is.finite(x)), median = median(x, na.rm = TRUE)), by = day]
fwrite(r3(HI), file.path(OUT, "history_monthly.csv")); fwrite(r3(DH), file.path(OUT, "restart_days.csv"))
# (8) weekday vs weekend (an activity source would differ; a temperature artifact should not), January window
H[, weekend := format(t - 1, "%u", tz = TZ_MST) %in% c("6", "7")]
WK <- H[w == "Jan (30 Dec-31 Jan)" & is.finite(excess), .(days = uniqueN(day), excess_09_14 = mean(excess[hr %in% 9:14]), excess_night_20_05 = mean(excess[hr %in% c(20:23, 0:5)]), temp_09_14 = mean(temp_c[hr %in% 9:14], na.rm = TRUE)), by = weekend]
DD <- H[w == "Jan (30 Dec-31 Jan)" & is.finite(excess), .(excess_09_14 = mean(excess[hr %in% 9:14]), excess_night = mean(excess[hr %in% c(20:23, 0:5)]), tmax = max(temp_c, na.rm = TRUE), weekend = weekend[1]), by = day]
WK[, r_daily_day_excess_vs_tmax := DD[is.finite(tmax), cor(excess_09_14, tmax, use = "complete.obs")]]
fwrite(r3(WK), file.path(OUT, "weekday_weekend.csv")); fwrite(r3(DD), file.path(OUT, "daily_excess.csv"))
# (6) exact 7.00
yk <- P$t > as.POSIXct("2025-01-01", tz = TZ_MST) & P$t <= as.POSIXct("2026-01-01", tz = TZ_MST); mo <- format(P$t[yk] - 1, "%Y-%m", tz = TZ_MST)
E7 <- rbindlist(lapply(SITE_LIST, function(s) { x <- P$h2s[yk, s]; data.table(site = s, month = mo, x = x)[is.finite(x), .(valid = .N, exactly_7 = sum(abs(x - 7) < 1e-9), share_exactly_7 = mean(abs(x - 7) < 1e-9),
  most_common_value = as.numeric(names(which.max(table(round(x, 4))))), share_most_common = max(table(round(x, 4)))/.N), by = .(site, month)] }))
fwrite(r3(E7), file.path(OUT, "exact7_by_site_month.csv"))
options(width = 220); print(dirn); print(SPD[, .(w, wind, spbin, hours, mean_ppb, slope_log_conc_on_log_speed)]); print(TM); print(DIU[, .(w, hr, cm3, excess, temp_c)][, dcast(.SD, hr ~ w, value.var = c("excess", "temp_c"))])
print(dcast(CP, variable ~ w, value.var = "spearman_with_cm3")); print(VP); print(WB); print(TR[seq(1, .N, 3)]); cat("CM3 data before the window: last finite", format(gap[2]), "\n")
print(HI); print(DH); print(WK)
print(dcast(E7, site ~ month, value.var = "exactly_7")); print(E7[share_most_common > 0.2])
