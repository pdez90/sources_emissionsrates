# Step 104: data-integrity check of the CCND Q1 2025 quarterly workbook (CCND_Q1_2025_Data_v3) and what changes if Q1 2025
# is dropped.
# 1. Timestamps in the extracted sheets (data/interim/ccnd_sheets, written by R/ccnd_io.R extract_workbook): rows, missing and
#    duplicated stamps, hour-of-day distribution, run structure, per sheet.
# 2. The 5-min panel the pipeline uses (data/processed/ccnd_5min_*.csv.gz, built from the quarterly workbooks by
#    scripts/02_build_ccnd_panel.R; R/ccnd_io.R applies fix12 to the Q1 2025 wind sheets, assuming AM/PM was lost): share of
#    5-min steps with H2S and with wind, by MST hour, Q1 2025 against Q4 2024 and Q2 2025.
# 3. Which time shift of each run of the raw Q1 2025 CM8 wind best matches the DEN ASOS hourly wind (u, v correlations and
#    median absolute direction difference, hours with DEN speed > 3 m/s), with the Q4 2024 panel CM8 vs DEN as the reference.
# 4. Estimates with Q1 2025 dropped at every site (the primary drops CM8 Q1 2025 only): step 30 Part B 2025 transport Hite
#    (site median, day-block CI, T101-site median, original-sensor median, by site), Suncor and Refinery, NNLS; step 52 diurnal
#    ratio by 3-h bin (2025, transport). Both are first reproduced with the primary mask (stopifnot against estimates.csv and
#    results/diurnal/diurnal_ratio_by_bin.csv). Analysis A (step 99) with Q1 dropped: run scripts/99 with Q1_2025_DROP=1.
# Outputs: results/q1_2025_check/ (sheet_timestamps.csv, panel_hour_coverage.csv, den_shift_test.csv, estimates.csv,
#   by_site.csv, diurnal.csv).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "q1_2025_check"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); T0 <- Sys.time()
TAG <- "CCND_Q1_2025_Data_v3"
# ---- 1. sheets ----
SH <- rbindlist(lapply(names(SHEETS), function(k) { d <- load_sheet(TAG, k); if (is.null(d)) return(NULL); h <- as.integer(format(d$t_local, "%H", tz = "UTC"))
  dt <- diff(as.numeric(d$t_local[!is.na(d$t_local)]))
  data.table(sheet = k, rows = nrow(d), missing_stamp = sum(is.na(d$t_local)), duplicated_stamps = sum(duplicated(d$t_local[!is.na(d$t_local)])),
             first = format(min(d$t_local, na.rm = TRUE)), last = format(max(d$t_local, na.rm = TRUE)), hours_present = paste(sort(unique(h[!is.na(h)])), collapse = " "),
             backward_jumps = sum(dt < -3600), forward_jumps_gt_1h = sum(dt > 3600)) }))
fwrite(SH, file.path(OUT, "sheet_timestamps.csv")); print(SH)
# ---- 2. panel coverage by hour ----
P <- load_panel(); hrP <- mst_hour(P$t)
QQ <- list("Q4 2024" = c("2024-10-01", "2025-01-01"), "Q1 2025" = c("2025-01-01", "2025-04-01"), "Q2 2025" = c("2025-04-01", "2025-07-01"))
COV <- rbindlist(lapply(names(QQ), function(q) { m <- P$t >= as.POSIXct(QQ[[q]][1], tz = TZ_MST) & P$t < as.POSIXct(QQ[[q]][2], tz = TZ_MST)
  data.table(quarter = q, hour = hrP[m], h2s = rowMeans(is.finite(P$h2s[m, ])), wind_cm8 = is.finite(P$u[m, "CM8"]), wind_any = rowSums(is.finite(P$u[m, ])) > 0)[, .(h2s_share = mean(h2s), cm8_wind_share = mean(wind_cm8), any_wind_share = mean(wind_any)), keyby = .(quarter, hour)] }))
fwrite(COV[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "panel_hour_coverage.csv"))
print(dcast(COV, hour ~ quarter, value.var = "cm8_wind_share"))
# ---- 3. DEN shift test ----
ws <- load_sheet(TAG, "ws"); wd <- load_sheet(TAG, "wd"); ws <- ws[!is.na(t_local)]; stopifnot(nrow(ws) == nrow(wd), all(ws$t_local == wd$t_local))
d <- data.table(t = ws$t_local, s = ws$CM8*0.44704, w = wd$CM8); dt <- c(0, diff(as.numeric(d$t))); d[, run := cumsum(abs(dt) > 3600)]
RL <- d[, .(n = .N), by = run]; d <- RL[d, on = "run"]; d[, run_type := fifelse(n == 720, "720-min run", fifelse(n == 660, "660-min run", fifelse(n == 60, "60-min run", "other")))]
print(d[, .(runs = uniqueN(run), rows = .N), by = run_type])
d[, `:=`(u = -s*sin(w*pi/180), v = -s*cos(w*pi/180))]
den <- den_load(); den[, h := as.numeric(t)]
cmp <- function(x) { j <- merge(x, den[, .(h, ur = u, vr = v)], by = "h")[is.finite(u) & is.finite(ur) & sqrt(ur^2 + vr^2) > 3]
  list(n_hours = nrow(j), cor_u = cor(j$u, j$ur), cor_v = cor(j$v, j$vr), median_abs_dir_diff = median(abs(angdiff(wind_from(j$u, j$v), wind_from(j$ur, j$vr))))) }
DS <- rbindlist(lapply(c("720-min run", "660-min run"), function(rt) rbindlist(lapply(c(-12, 0, 12, 24), function(sh) {
  # stamps are local wall clock; Q1 2025 is MST until 9 Mar, so stamp + shift is taken as MST (the MDT weeks add 1 h of error)
  x <- d[run_type == rt, .(h = ceiling((as.numeric(t) + sh*3600)/3600)*3600, u, v)][, .(u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE)), by = h]
  c(list(series = paste("raw Q1 2025 CM8,", rt), shift_h = sh), cmp(x)) }))))
hourly <- function(m) data.table(h = ceiling(as.numeric(P$t[m])/3600)*3600, u = P$u[m, "CM8"], v = P$v[m, "CM8"])[, .(u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE)), by = h]
for (q in names(QQ)) { m <- P$t >= as.POSIXct(QQ[[q]][1], tz = TZ_MST) & P$t < as.POSIXct(QQ[[q]][2], tz = TZ_MST); DS <- rbind(DS, c(list(series = paste("panel CM8 as used,", q), shift_h = 0), cmp(hourly(m)))) }
fwrite(DS[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "den_shift_test.csv")); print(DS)
# ---- 4. estimates with Q1 2025 dropped ----
t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
W2 <- regional_wind(P, t2); U2 <- W2$U; V2 <- W2$V; sp2 <- sqrt(U2^2 + V2^2); hr2 <- mst_hour(t2); day2 <- day_of(t2)
s2 <- setdiff(SITE_LIST, c("CM6", "CM9")); enh2 <- enhancement(P$h2s[match(as.numeric(t2), as.numeric(P$t)), s2]); FP2 <- footprints(s2, U2, V2, hr2)
q1 <- t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST)
MASKS <- list(primary_CM8_Q1_masked = list(CM8 = !q1), Q1_2025_dropped_all_sites = setNames(rep(list(!q1), length(s2)), s2))
tr2 <- !is.na(sp2) & sp2 >= TRANSPORT_MIN_WS
cat(sprintf("transport 5-min steps in Q1 2025: %d of %d in 2025 (%.1f%%)\n", sum(tr2 & q1), sum(tr2), 100*sum(tr2 & q1)/sum(tr2)))
EST <- list(); BYS <- list()
for (mn in names(MASKS)) { mk <- MASKS[[mn]]
  for (tg in c("Hite", "Suncor", "Refinery")) { r <- ratio_by_site(enh2, FP2, tg, tr2, day2, t2, site_mask = mk); ci <- boot_site_median(r$daily, nb = 300)
    EST[[length(EST) + 1]] <- data.table(mask = mn, target = tg, site_median = median(r$q), ci_lo = ci[1], ci_hi = ci[3], t101_median = median(r$q[intersect(names(r$q), T101_SITES)]),
      orig_sensor_median = median(r$q[setdiff(names(r$q), T101_SITES)]), n_sites = length(r$q))
    BYS[[length(BYS) + 1]] <- data.table(mask = mn, target = tg, site = names(r$q), Q_tpy = r$q) }
  nn <- binned_nnls(enh2, FP2, tr2, wind_from(U2, V2), sp2, hr2, t2, site_mask = mk)
  EST[[length(EST) + 1]] <- data.table(mask = mn, target = c("NNLS Hite", "NNLS Suncor", "NNLS Asphalt"), site_median = c(nn[["Hite"]], nn[["Suncor"]], nn[["Asphalt"]])) }
EST <- rbindlist(EST, fill = TRUE); BYS <- rbindlist(BYS)
pub <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & regime == "transport" & period == "2025"]
for (tg in c("Hite", "Suncor", "Refinery")) stopifnot(abs(EST[mask == "primary_CM8_Q1_masked" & target == tg]$site_median - pub[target == tg]$site_median) < 1e-6*pub[target == tg]$site_median + 1e-9)
cat("primary 2025 transport estimates reproduced (Hite, Suncor, Refinery)\n")
fwrite(EST[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "estimates.csv"))
fwrite(dcast(BYS, target + site ~ mask, value.var = "Q_tpy")[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "by_site.csv"))
BINS <- sprintf("%02d-%02d", seq(0, 21, 3), seq(3, 24, 3)); b2 <- factor(BINS[hr2 %/% 3 + 1], BINS)
DI <- rbindlist(lapply(names(MASKS), function(mn) rbindlist(lapply(BINS, function(b) { r <- ratio_by_site(enh2, FP2, "Hite", tr2 & b2 == b, day2, t2, site_mask = MASKS[[mn]])
  ci <- boot_site_median(r$daily, nb = 300); data.table(mask = mn, bin = b, Q = median(r$q), lo = ci[1], hi = ci[3], n_sites = length(r$q), n_steps = sum(tr2 & b2 == b & (if (mn == "primary_CM8_Q1_masked") TRUE else !q1))) }))))
d52 <- fread(file.path(RESULTS, "diurnal", "diurnal_ratio_by_bin.csv"))[frame == "2025 CM8 wind, transport"]
stopifnot(all(abs(DI[mask == "primary_CM8_Q1_masked"]$Q - d52$Q) < 1e-3*d52$Q)); cat("step 52 diurnal (2025 transport) reproduced\n")
fwrite(DI[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "diurnal.csv"))
options(width = 220); print(EST); print(dcast(BYS[target == "Hite"], site ~ mask, value.var = "Q_tpy")); print(dcast(DI, bin ~ mask, value.var = "Q"))
record("q1_2025_check", hite_q1_dropped = EST[mask == "Q1_2025_dropped_all_sites" & target == "Hite"]$site_median, t101_q1_dropped = EST[mask == "Q1_2025_dropped_all_sites" & target == "Hite"]$t101_median)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
