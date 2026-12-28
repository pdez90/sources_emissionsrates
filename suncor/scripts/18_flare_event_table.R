# Sulfur event table (flares, SRU, fuel gas) and test against CM2 H2S/SO2 excess and the fence.
# Sources: (a) Suncor's excess-emission reports filed with the state, raw/excess_emissions/suncor_excess_emission_events_2018_2023.csv
#   (2Q2018-4Q2023 plus rows from three state compliance advisories; compiled by a third party, reported fields only),
# (b) event dates from Suncor monthly reports listed by the user (2024-2025, full days),
# (c) CEMS hourly 3-h flare/fuel-gas H2S > 162 ppmv (Apr 2025 - Oct 2026).
suppressMessages(library(data.table))
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); set.seed(11)
read_events <- function(f) as.data.table(readr::read_csv(f, col_types = readr::cols(.default = "c"), na = "", progress = FALSE))   # all fields as text, exactly as filed
X <- read_events(file.path(BASE, "raw/excess_emissions/suncor_excess_emission_events_2018_2023.csv"))
X <- X[grepl("Flare|SRU|Sulfur|Fuel", emissions_unit) & pollutant %in% c("H2S", "SO2", "H2S/SO2", "Flow", "NHVcz", "Visible", "VOC")]
X[, sd := as.Date(start_date)][, ed := as.Date(end_date, format = "%Y-%m-%d")]
X[, st := substr(start_time, 1, 5)][, et := substr(end_time, 1, 5)]
X[is.na(et), et := "23:59"][is.na(st), st := "00:00"][is.na(ed), ed := sd]
X[, start := as.POSIXct(paste(sd, st), tz = "America/Denver")][, end := as.POSIXct(paste(ed, et), tz = "America/Denver")]
X <- X[is.finite(start) & is.finite(end) & end >= start & end - start < 20*86400]
E1 <- X[, .(source = "quarterly excess-emission reports", unit = emissions_unit, pollutant, start, end,
            magnitude = reported_magnitude, note = substr(explanation, 1, 120))]
U <- data.table(unit = c("Plant 1 Flare", "Plant 1 Flare", "Plant 2 Flare", "Plant 1 Flare", "Plant 1 Flare", "Plant 1 Flare (C-3910 trip)", "Plant 2 Flare"),
  s = c("2024-03-05", "2024-03-08", "2024-11-17", "2025-02-19", "2025-03-08", "2025-06-14 16:00", "2025-06-15"),
  e = c("2024-03-05 23:59", "2024-03-10 23:59", "2024-11-17 23:59", "2025-02-19 23:59", "2025-03-08 23:59", "2025-06-14 19:00", "2025-06-25 23:59"),
  magnitude = c(308, 319, 260, 169, 166, 259, 330))
E2 <- U[, .(source = "Suncor monthly reports (user list)", unit, pollutant = "H2S", start = as.POSIXct(fifelse(nchar(s) == 10, paste(s, "00:00"), s), tz = "America/Denver"),
            end = as.POSIXct(e, tz = "America/Denver"), magnitude = as.character(magnitude), note = "max flare gas H2S, ppmv")]
C <- rbindlist(lapply(list.files(file.path(BASE, "raw/cems"), full.names = TRUE), fread, encoding = "UTF-8")); setnames(C, 1, "PVName")
C <- C[PVName %in% c("F1_CEMS_H2SVDF", "F2_CEMS_H2SVDF", "C005_CEMS_H2SVDF", "P1FG_CEMS_H2SVDF", "P2FG_CEMS_H2SVDF") & AggName == "3 Hour Rolling Average" & Quality == "Good" & Value > 162]
C[, tl := as.POSIXct(substr(Timestamp, 1, 16), tz = "America/Denver")]
E3 <- C[, .(source = "CEMS 3-h H2S > 162 ppmv", unit = PVName, pollutant = "H2S", start = tl - 3600, end = tl, magnitude = as.character(Value), note = "")]
E <- rbind(E1, E2, E3)[order(start)]
E[, start_mst := format(start, tz = "Etc/GMT+7", "%Y-%m-%d %H:%M")][, end_mst := format(end, tz = "Etc/GMT+7", "%Y-%m-%d %H:%M")]
fwrite(E[, .(source, unit, pollutant, start_mst, end_mst, magnitude, note)], file.path(BASE, "processed", "suncor_sulfur_event_table.csv"))
cat("events:", nrow(E), "\n"); print(E[, .N, by = .(source, yr = year(start))][order(source, yr)])
# hourly event flag (MST hour beginning)
hrs <- function(s, e) seq(as.POSIXct(format(s, tz = "Etc/GMT+7", "%Y-%m-%d %H:00"), tz = "UTC"), as.POSIXct(format(e, tz = "Etc/GMT+7", "%Y-%m-%d %H:00"), tz = "UTC"), by = 3600)
EH <- unique(rbindlist(lapply(seq_len(nrow(E)), function(i) data.table(t_mst = hrs(E$start[i], E$end[i]), src = E$source[i], flare = grepl("Flare|F1|F2|C005", E$unit[i])))))
EH <- EH[, .(src = src[1], flare = any(flare)), by = t_mst]
# CM2 excess
P <- fread(file.path(PROCESSED, "ccnd_5min_h2s.csv.gz"), select = c("t_mst", "h2s_CM2", "h2s_CM8"))
G <- fread(file.path(PROCESSED, "ccnd_5min_gases.csv.gz"), select = c("t_mst", "so2_CM2", "so2_CM8"))
Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "u_CM2", "v_CM2"))
D <- Reduce(function(a, b) merge(a, b, by = "t_mst", all.x = TRUE), list(P, G, Wd))
D[, t_mst := as.POSIXct(format(t_mst, "%Y-%m-%d %H:00"), tz = "UTC")]
D <- D[, .(dH2S = mean(h2s_CM2 - h2s_CM8, na.rm = TRUE), dSO2 = mean(so2_CM2 - so2_CM8, na.rm = TRUE), u = mean(u_CM2, na.rm = TRUE), v = mean(v_CM2, na.rm = TRUE), n = .N), by = t_mst][n >= 9]
D[, wd := wind_from(u, v)][, sector := fcase(wd >= 25 & wd <= 75, "Suncor NE", wd > 75 & wd <= 110, "P66 E", default = "other")]
D <- merge(D, EH, by = "t_mst", all.x = TRUE)[, event := !is.na(src)]
D[, hod := hour(t_mst)][, ym := format(t_mst, "%Y-%m")][, day := as.Date(t_mst)]
D <- D[ym %in% unique(D[event == TRUE, ym])]          # months that have events
cmp <- function(Y, vv) { Y <- copy(Y); set(Y, j = "y", value = Y[[vv]]); Y <- Y[is.finite(y)]
  Y[, res := y - mean(y), by = .(hod, ym)]           # remove hour-of-day x month means
  obs <- Y[event == TRUE, mean(res)] - Y[event == FALSE, mean(res)]; days <- unique(Y$day)
  bs <- replicate(500, { dd <- sample(days, replace = TRUE); Z <- Y[data.table(day = dd), on = "day", nomatch = 0]; Z[event == TRUE, mean(res)] - Z[event == FALSE, mean(res)] })
  data.table(var = vv, event_h = Y[event == TRUE, .N], event_days = uniqueN(Y[event == TRUE, day]), mean_event = round(Y[event == TRUE, mean(y)], 2),
             mean_other = round(Y[event == FALSE, mean(y)], 2), diff_adj = round(obs, 2),
             lo = round(quantile(bs, .025, na.rm = TRUE), 2), hi = round(quantile(bs, .975, na.rm = TRUE), 2)) }
R <- rbindlist(lapply(c("Suncor NE", "P66 E", "other"), function(s) rbindlist(lapply(c("dH2S", "dSO2"), function(v) cbind(sector = s, cmp(D[sector == s], v))))))
cat("\nCM2 minus CM8 (ppb) in event hours vs other hours of the same months, adjusted for hour of day x month:\n"); print(R)
fwrite(R, file.path(BASE, "results", "sulfur_events_vs_cm2.csv"))
# flare-only events
R2 <- rbindlist(lapply(c("dH2S", "dSO2"), function(v) cbind(sector = "Suncor NE, flare events only", cmp(D[sector == "Suncor NE" & (event == FALSE | flare == TRUE)], v))))
print(R2); fwrite(rbind(R, R2), file.path(BASE, "results", "sulfur_events_vs_cm2.csv"))
# top individual event-days in the Suncor sector
TD <- D[sector == "Suncor NE" & event == TRUE, .(h = .N, dH2S = round(mean(dH2S, na.rm = TRUE), 2), max_dH2S = round(max(dH2S, na.rm = TRUE), 1), dSO2 = round(mean(dSO2, na.rm = TRUE), 2)), by = .(day, src)][order(-dH2S)]
cat("\nEvent days with Suncor-sector wind at CM2 (top 12 by H2S excess):\n"); print(head(TD, 12)); cat("event days with NE wind:", nrow(TD), "\n")
fwrite(TD, file.path(BASE, "results", "sulfur_event_days_cm2.csv"))
