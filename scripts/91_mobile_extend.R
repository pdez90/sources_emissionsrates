# Step 91: CDPHE mobile-laboratory record, rebuilt in this repo and extended to 2025 Q3 - 2026 Q2.
#
# A port of the Toxics pipeline's record build (AirToxics_Colorado_new/R_scripts/02_newmobile_data.R and
# 03_checks_flags.R, read only; nothing there is run or changed). Same rules, same order:
#   02: rbind the monthly CSVs (Suncor & P66 route, then HEP terminal route), fixed-MST check on Local_Time_MST (-0700),
#       sort by time, GPS screen (any non-empty GPS_flag -> row removed), drop rows without position, drop duplicate rows
#   03: void a pollutant value if any flag token is a CDPHE null qualifier (unknown code -> stop), BR-with-value check,
#       met values voided where MetData_flag is non-empty, aromatics void 2024-08-13/14, HCN rules (2025-01-02/03,
#       before 2025-01-22, 2025-05-28..30), inlet-contamination window 2023-04-16..2023-09-20 for aromatics + HCN,
#       1-s met grid per Asset-Site-day with na.approx(maxgap = 3), latest row per second, pollutant time shift by the
#       instrument delay, 1-s means, join, rows without position dropped, native cadence (H2S 5 s, HCN 2 s bin means
#       on measured seconds), CDPHE headquarters 300-m exclusion, one value per acquisition bin.
# Methane is not part of this record (as in the Toxics build); the 2026 workbooks' Methane_* columns are kept apart.
#
# Inputs (outside git): ~/Downloads/Suncor/Updated/csv (2023-02 .. 2025-06, the Toxics inputs) and
# ~/Downloads/Suncor/Updated/csv_ext (2025-07 .. 2026-06, exported from the CDPHE workbooks by
# csv_ext/_export_xlsx_to_csv.py; the exporter reproduces CDPHE's own 2025 Q2 CSVs row for row).
# Variants (env MX_VARIANT):
#   orig        original months, Toxics delays (CAT H2S 21 s, EMU 17 s) - must reproduce mobile.RData exactly
#   ext         original + new months, Toxics delays                       (primary extended record)
#   orig_readme original months, read-me delays by quarter                 (delay sensitivity)
#   ext_readme  original + new months, read-me delays by quarter           (delay sensitivity)
#   emu20260116 the separate file EMU_20260116.xlsx alone (16 Jan 2026, EMU), primary delays; not merged into ext
#   ext_xgonly  as ext, but GPS screen drops only rows whose GPS_flag carries a null code (XG/AL/...), keeping SX/QG/CG
# Primary delays (CAT/EMU): H2S 21/17 s, aromatics 4/5 s, HCN 6/3 s, as in the Toxics build: delays supplied by CDPHE for the
# whole period (pers. comm. to P. deSouza); quarterly read-mes list other values, tested as sensitivity (the *_readme variants).
# Read-me delays (s; CAT/EMU): H2S 9/9 through 2025 Q3 (Q3 2025 EMU "n/a" -> 9), 10/9 Q4 2025, 12/12 Q1 2026,
#   21/17 Q2 2026; aromatics 6.5/6.5 through 2025 Q2, 6.5/6 Q3 2025, "<2" (taken as 2) Q4 2025 and Q1 2026, 4/5 Q2 2026;
#   HCN 7.5/7.5 through Q2 2025, 7.5/6 Q3 2025, "<2" (2) Q4 2025, 4/"<2" Q1 2026, 6/3 Q2 2026.
# Output (outside git): ~/Downloads/Suncor/mobile_ext/mobile_<variant>.RData (df_out, same columns as mobile.RData)
# and results/mobile_extend/*.csv (counts only).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
suppressPackageStartupMessages({ library(dplyr); library(lubridate); library(zoo); library(stringr) })
VARIANT <- Sys.getenv("MX_VARIANT", "orig")
SUNCOR_BASE <- path.expand(Sys.getenv("SUNCOR_BASE", "~/Downloads/Suncor"))
OUTD <- file.path(SUNCOR_BASE, "mobile_ext"); dir.create(OUTD, showWarnings = FALSE)
RES <- file.path(RESULTS, "mobile_extend"); dir.create(RES, showWarnings = FALSE, recursive = TRUE)
EXT <- grepl("^ext", VARIANT); README_DELAYS <- grepl("readme", VARIANT); XG_ONLY <- VARIANT == "ext_xgonly"
cat("variant", VARIANT, "\n")

# ---------------- 02: read ----------------
MON <- c("Jan", "Feb", "March", "April", "May", "June", "July", "Aug", "Sep", "Oct", "Nov", "Dec")
months_between <- function(y0, m0, y1, m1) { out <- character(); y <- y0; m <- m0
  repeat { out <- c(out, sprintf("%s_%d", MON[m], y)); if (y == y1 && m == m1) break; m <- m + 1; if (m > 12) { m <- 1; y <- y + 1 } }; out }
COMMON <- c("Asset..CAT.EMU.", "Local_Time_MST", "Hydrogen_Cyanide_ppbV", "Hydrogen_Cyanide_flag", "Hydrogen_Sulfide_ppbV", "Hydrogen_Sulfide_flag",
            "Benzene_ppbV", "Benzene_flag", "Toluene_ppbV", "Toluene_flag", "Trimethylbenzene_ppbV", "Trimethylbenzene_flag", "Xylene_ppbV", "Xylene_flag",
            "Latitude", "Longitude", "GPS_flag", "Wind_Speed_mph", "Wind_Direction_deg", "Relative_Humidity_percent", "Pressure_mb", "Temperature_F", "MetData_flag")
read_route <- function(prefix) {
  f <- file.path(SUNCOR_BASE, "Updated/csv", sprintf("%s_%s.csv", prefix, months_between(2023, 2, 2025, 6)))
  if (EXT) f <- c(f, file.path(SUNCOR_BASE, "Updated/csv_ext", sprintf("%s_%s.csv", prefix, months_between(2025, 7, 2026, 6))))
  L <- lapply(f, function(p) { x <- read.csv(p); if (!nrow(x)) return(NULL); x[, COMMON] })   # Methane_* columns of 2026 left out
  do.call(rbind, L[!vapply(L, is.null, logical(1))])
}
if (VARIANT == "emu20260116") {   # the separate CDPHE file EMU_20260116.xlsx (not in the monthly workbooks), processed on its own
  # (exported by ~/Downloads/Suncor/Updated/csv_emu/_export_emu.py). Its stamps are "YYYY-MM-DDTHH:MM:SS.000000-0700": the
  # fraction must be zero, and the stamp is rewritten to the monthly files' "YYYY-MM-DD HH:MM:SS-0700" before the same steps.
  mobile <- read.csv(file.path(SUNCOR_BASE, "Updated/csv_emu/EMU_20260116.csv"))[, COMMON]
  tm <- mobile$Local_Time_MST; if (!all(grepl("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}\\.000000-0700$", tm))) stop("unexpected EMU_20260116 time format")
  mobile$Local_Time_MST <- paste0(substr(tm, 1, 10), " ", substr(tm, 12, 19), "-0700"); mobile$Site <- "EMU_20260116 (separate file)"
} else {
mobile <- read_route("Suncor"); mobile$Site <- "Suncor and Phillips 66 Terminal"
mobile1 <- read_route("Terminal"); mobile1$Site <- "Holly Energy Partners (Sinclair) Terminal"
mobile <- rbind(mobile, mobile1); rm(mobile1) }
COUNTS <- list(rows_read = nrow(mobile))
.off <- substr(mobile$Local_Time_MST, 20, 24); .off_tab <- table(.off[nzchar(.off)])
if (!identical(names(.off_tab), "-0700")) stop("Local_Time_MST offsets not uniform -0700: ", paste(names(.off_tab), collapse = ","))
mobile$date <- substr(mobile$Local_Time_MST, 1, 19); mobile$date <- lubridate::ymd_hms(mobile$date, tz = "UTC")   # fixed-MST wall clock
mobile <- mobile %>% dplyr::arrange(date)
mobile$GPS_flag <- trimws(as.character(mobile$GPS_flag)); mobile$GPS_flag[is.na(mobile$GPS_flag)] <- ""
QUAL_NULL <- c("AL","AN","AO","AQ","AT","AX","AY","AZ","BA","BD","BH","BK","BL","BM","BR","EC","MB","XX")
.gps_tok <- strsplit(toupper(mobile$GPS_flag), "[,.;[:space:]]+")
.gps_bad <- if (XG_ONLY) vapply(.gps_tok, function(z) any(z %in% c(QUAL_NULL, "XG")), logical(1)) else nzchar(mobile$GPS_flag)
gps_tab <- as.data.table(table(code = mobile$GPS_flag[nzchar(mobile$GPS_flag)]))[order(-N)]
COUNTS$gps_removed <- sum(.gps_bad)
mobile$Latitude <- ifelse(.gps_bad, NA, mobile$Latitude); mobile$Longitude <- ifelse(.gps_bad, NA, mobile$Longitude)
mobile <- mobile[!is.na(mobile$Latitude), ]; mobile <- mobile[!is.na(mobile$Longitude), ]
COUNTS$rows_after_gps <- nrow(mobile)
COUNTS$dup_rows <- sum(duplicated(mobile)); mobile <- mobile[!duplicated(mobile), ]

# ---------------- 03: flags ----------------
for (k in c("Benzene_flag", "Toluene_flag", "Xylene_flag", "Trimethylbenzene_flag", "Hydrogen_Sulfide_flag", "Hydrogen_Cyanide_flag")) mobile[[k]] <- str_trim(mobile[[k]])
QUAL_KEEP <- c("CD","CG","IH","IL","IR","IT","QG","QP","QT","QW","EH","LJ","MD","NS","QX")
# codes new in the 2026 workbooks, classified by the 2026 CDPHE codebook (Qualifier Flags sheet): HI "Value above typical range;
# not higher than linear upper range" = Informational Only -> kept; SX "Does not meet siting criteria" = QA qualifier -> kept;
# XG "GPS invalid" = Null Data Qualifier -> voids. None occurs in the original months, so the original build is unchanged.
QUAL_KEEP <- c(QUAL_KEEP, "HI", "SX"); QUAL_NULL <- c(QUAL_NULL, "XG")
qc_apply <- function(value, flag, label) {
  f <- toupper(trimws(as.character(flag))); f[is.na(f)] <- ""; tk <- strsplit(f, "[,.;[:space:]]+")
  seen <- unique(unlist(tk)); seen <- seen[nzchar(seen)]; unknown <- setdiff(seen, c(QUAL_NULL, QUAL_KEEP))
  if (length(unknown)) stop(sprintf("%s carries qualifier code(s) absent from the CDPHE codebook: %s", label, paste(sort(unknown), collapse = ", ")))
  void <- vapply(tk, function(z) any(z %in% QUAL_NULL), logical(1)); ifelse(void, NA_real_, value) }
br_with_value <- function(value, flag) { f <- toupper(trimws(as.character(flag))); f[is.na(f)] <- ""; sum(vapply(strsplit(f, "[,.;[:space:]]+"), function(z) "BR" %in% z, logical(1)) & !is.na(value)) }
POL <- c(Benzene = "Benzene", Toluene = "Toluene", Trimethylbenzene = "Trimethylbenzene", Xylene = "Xylene", Hydrogen_Sulfide = "Hydrogen sulfide", Hydrogen_Cyanide = "Hydrogen cyanide")
COUNTS$br_with_value <- sum(sapply(names(POL), function(p) br_with_value(mobile[[paste0(p, "_ppbV")]], mobile[[paste0(p, "_flag")]])))
if (COUNTS$br_with_value > 0) stop("BR-flagged rows carry a value: ", COUNTS$br_with_value)
COUNTS$h2s_reported <- sum(!is.na(mobile$Hydrogen_Sulfide_ppbV))
for (p in names(POL)) mobile[[paste0(p, "_ppbV")]] <- qc_apply(mobile[[paste0(p, "_ppbV")]], mobile[[paste0(p, "_flag")]], POL[[p]])
COUNTS$h2s_after_flags <- sum(!is.na(mobile$Hydrogen_Sulfide_ppbV))
mobile$Wind_Speed_mph <- ifelse(mobile$MetData_flag == "", mobile$Wind_Speed_mph, NA)
mobile$Wind_Direction_deg <- ifelse(mobile$MetData_flag == "", mobile$Wind_Direction_deg, NA)
mobile$day <- as.Date(mobile$date)
for (p in c("Benzene_ppbV", "Toluene_ppbV", "Trimethylbenzene_ppbV", "Xylene_ppbV")) mobile[[p]] <- ifelse(mobile$day == "2024-08-13" | mobile$day == "2024-08-14", NA, mobile[[p]])
mobile$Hydrogen_Cyanide_ppbV <- ifelse(mobile$day == "2025-01-02" | mobile$day == "2025-01-03", NA, mobile$Hydrogen_Cyanide_ppbV)
mobile$Hydrogen_Cyanide_ppbV <- ifelse(mobile$date > as.POSIXct("2025-01-22 00:00:00", tz = "UTC"), mobile$Hydrogen_Cyanide_ppbV, NA)
mobile$Hydrogen_Cyanide_ppbV <- ifelse(mobile$day %in% as.Date(c("2025-05-28", "2025-05-29", "2025-05-30")), NA, mobile$Hydrogen_Cyanide_ppbV)
.inlet_cols <- c("Benzene_ppbV", "Toluene_ppbV", "Trimethylbenzene_ppbV", "Xylene_ppbV", "Hydrogen_Cyanide_ppbV")
mobile <- mobile %>% dplyr::mutate(date = as.Date(date)) %>%
  dplyr::mutate(across(dplyr::all_of(.inlet_cols), ~ ifelse(date >= as.Date("2023-04-16") & date <= as.Date("2023-09-20"), NA, .)))
mobile <- subset(mobile, select = c("Asset..CAT.EMU.", "Site", "Local_Time_MST", "Latitude", "Longitude", "Wind_Speed_mph", "Wind_Direction_deg", "Relative_Humidity_percent", "Pressure_mb", "Temperature_F",
                                    "Hydrogen_Cyanide_ppbV", "Hydrogen_Sulfide_ppbV", "Benzene_ppbV", "Toluene_ppbV", "Trimethylbenzene_ppbV", "Xylene_ppbV"))
colnames(mobile) <- c("Asset", "Site", "date", "Latitude", "Longitude", "ws", "wd", "Relative_Humidity_percent", "Pressure_mb", "Temperature_F",
                      "Hydrogen_Cyanide_ppb", "Hydrogen_Sulfide_ppb", "Benzene_ppb", "Toluene_ppb", "Trimethylbenzene_ppb", "Xylene_ppb")
mobile$date <- substr(mobile$date, 1, 19); mobile$date <- lubridate::ymd_hms(mobile$date)
df <- mobile; rm(mobile)

# ---------------- delays ----------------
asset_delay <- function(asset, pollutant, t = NULL) {
  a <- toupper(trimws(as.character(asset))); if (any(is.na(a) | !nzchar(a))) stop("missing Asset"); is_cat <- a == "CAT"
  if (!README_DELAYS) return(switch(pollutant, btex = ifelse(is_cat, 4, 5), hcn = ifelse(is_cat, 6, 3), h2s = ifelse(is_cat, 21, 17)))
  q <- ifelse(t < as.POSIXct("2025-07-01", tz = "UTC"), 0L, ifelse(t < as.POSIXct("2025-10-01", tz = "UTC"), 1L, ifelse(t < as.POSIXct("2026-01-01", tz = "UTC"), 2L,
       ifelse(t < as.POSIXct("2026-04-01", tz = "UTC"), 3L, 4L))))
  tabs <- list(h2s = rbind(c(9, 9), c(9, 9), c(10, 9), c(12, 12), c(21, 17)), btex = rbind(c(6.5, 6.5), c(6.5, 6), c(2, 2), c(2, 2), c(4, 5)),
               hcn = rbind(c(7.5, 7.5), c(7.5, 6), c(2, 2), c(4, 2), c(6, 3)))
  M <- tabs[[pollutant]]; ifelse(is_cat, M[q + 1, 1], M[q + 1, 2]) }

# ---------------- 03: 1-s met panel ----------------
met <- df[, 1:10] %>% dplyr::mutate(day = as.Date(date), AssetSiteDay = paste0(Asset, "_", Site, "_", day), date_raw = date, date = floor_date(date, "second"))
met_u <- met %>% dplyr::arrange(AssetSiteDay, date, date_raw) %>% dplyr::group_by(AssetSiteDay, date) %>% dplyr::slice_tail(n = 1) %>% dplyr::ungroup() %>%
  dplyr::select(-date_raw) %>% dplyr::arrange(AssetSiteDay, date)
ap <- function(v, d) if (all(is.na(v))) v else na.approx(v, x = d, maxgap = 3, na.rm = FALSE)
asd <- unique(met_u$AssetSiteDay); met1_list <- vector("list", length(asd))
for (i in seq_along(asd)) { key <- asd[i]; temp <- met_u %>% dplyr::filter(AssetSiteDay == key) %>% dplyr::arrange(date); if (nrow(temp) == 0) next
  full_time <- tibble(date = seq(min(temp$date), max(temp$date), by = "1 sec"))
  met1_list[[i]] <- full_time %>% left_join(temp, by = "date") %>% dplyr::mutate(
    Latitude = ap(Latitude, date), Longitude = ap(Longitude, date), ws = ap(ws, date), wd = ap(wd, date),
    Relative_Humidity_percent = ap(Relative_Humidity_percent, date), Pressure_mb = ap(Pressure_mb, date), Temperature_F = ap(Temperature_F, date),
    Asset = first(temp$Asset), Site = first(temp$Site), day = first(temp$day), AssetSiteDay = key) }
met1 <- bind_rows(met1_list)
met1 <- met1 %>% dplyr::mutate(interpolated = if_else(paste0(AssetSiteDay, "_", date) %in% paste0(met_u$AssetSiteDay, "_", met_u$date), 0L, 1L))

# ---------------- 03: pollutants ----------------
btex <- df[, c(1, 2, 3, 13:16)]; h2s <- df[, c(1, 2, 3, 12)]; hcn <- df[, c(1, 2, 3, 11)]
btex$date <- floor_date(btex$date - dseconds(asset_delay(btex$Asset, "btex", btex$date)), "second")
h2s$date  <- floor_date(h2s$date  - dseconds(asset_delay(h2s$Asset,  "h2s",  h2s$date)),  "second")
hcn$date  <- floor_date(hcn$date  - dseconds(asset_delay(hcn$Asset,  "hcn",  hcn$date)),  "second")
nan2na <- function(x) ifelse(is.nan(x), NA_real_, x)
btex_1s <- btex %>% dplyr::group_by(Asset, Site, date) %>% dplyr::summarise(Benzene_ppb = mean(Benzene_ppb, na.rm = TRUE), Toluene_ppb = mean(Toluene_ppb, na.rm = TRUE),
  Trimethylbenzene_ppb = mean(Trimethylbenzene_ppb, na.rm = TRUE), Xylene_ppb = mean(Xylene_ppb, na.rm = TRUE), .groups = "drop") %>%
  dplyr::mutate(Benzene_ppb = nan2na(Benzene_ppb), Toluene_ppb = nan2na(Toluene_ppb), Trimethylbenzene_ppb = nan2na(Trimethylbenzene_ppb), Xylene_ppb = nan2na(Xylene_ppb))
h2s_1s <- h2s %>% dplyr::group_by(Asset, Site, date) %>% dplyr::summarise(Hydrogen_Sulfide_ppb = mean(Hydrogen_Sulfide_ppb, na.rm = TRUE), .groups = "drop") %>%
  dplyr::mutate(Hydrogen_Sulfide_ppb = nan2na(Hydrogen_Sulfide_ppb))
hcn_1s <- hcn %>% dplyr::group_by(Asset, Site, date) %>% dplyr::summarise(Hydrogen_Cyanide_ppb = mean(Hydrogen_Cyanide_ppb, na.rm = TRUE), .groups = "drop") %>%
  dplyr::mutate(Hydrogen_Cyanide_ppb = nan2na(Hydrogen_Cyanide_ppb))
met1_1s <- met1 %>% dplyr::arrange(Asset, Site, date) %>% dplyr::distinct(Asset, Site, date, .keep_all = TRUE)
keys <- bind_rows(btex_1s %>% dplyr::select(Asset, Site, date), h2s_1s %>% dplyr::select(Asset, Site, date), hcn_1s %>% dplyr::select(Asset, Site, date)) %>% dplyr::distinct()
met1_1s <- met1_1s %>% semi_join(keys, by = c("Asset", "Site", "date"))
df_out <- met1_1s %>% left_join(btex_1s, by = c("Asset", "Site", "date")) %>% left_join(h2s_1s, by = c("Asset", "Site", "date")) %>% left_join(hcn_1s, by = c("Asset", "Site", "date"))
df_out <- df_out %>% dplyr::filter(!is.na(Latitude), !is.na(Longitude))

# ---------------- 03: native cadence ----------------
H2S_INTERVAL_S <- 5; HCN_INTERVAL_S <- 2
avg_native <- function(x) { m <- mean(x, na.rm = TRUE); if (is.nan(m)) NA_real_ else m }
df_out <- df_out %>% dplyr::mutate(Hydrogen_Sulfide_ppb_raw = Hydrogen_Sulfide_ppb, Hydrogen_Cyanide_ppb_raw = Hydrogen_Cyanide_ppb,
    .epoch = as.numeric(date), .day = as.Date(date),
    .blk_h2s = floor((.epoch + asset_delay(Asset, "h2s", date)) / H2S_INTERVAL_S), .blk_hcn = floor((.epoch + asset_delay(Asset, "hcn", date)) / HCN_INTERVAL_S)) %>%
  dplyr::group_by(Asset, Site, .day, .blk_h2s) %>% dplyr::mutate(.mean_h2s = avg_native(Hydrogen_Sulfide_ppb)) %>% dplyr::ungroup() %>%
  dplyr::group_by(Asset, Site, .day, .blk_hcn) %>% dplyr::mutate(.mean_hcn = avg_native(Hydrogen_Cyanide_ppb)) %>% dplyr::ungroup() %>%
  dplyr::mutate(Hydrogen_Sulfide_ppb = dplyr::if_else(is.na(Hydrogen_Sulfide_ppb_raw), NA_real_, .mean_h2s),
                Hydrogen_Cyanide_ppb = dplyr::if_else(is.na(Hydrogen_Cyanide_ppb_raw), NA_real_, .mean_hcn)) %>%
  dplyr::select(-.epoch, -.day, -.blk_h2s, -.blk_hcn, -.mean_h2s, -.mean_hcn)

# ---------------- 03: CDPHE headquarters exclusion ----------------
hav_m <- function(lat1, lon1, lat2, lon2) { r <- pi/180; a <- sin((lat2 - lat1)*r/2)^2 + cos(lat1*r)*cos(lat2*r)*sin((lon2 - lon1)*r/2)^2; 2*6371008.8*asin(pmin(1, sqrt(a))) }
d_hq <- hav_m(df_out$Latitude, df_out$Longitude, 39.785189, -105.104411); in_hq <- !is.na(d_hq) & d_hq <= 300
COUNTS$hq_rows_removed <- sum(in_hq); df_out <- df_out[which(!in_hq), ]

# ---------------- 03: one value per acquisition bin ----------------
.dt <- data.table::as.data.table(df_out)
.dt[, `:=`(Hydrogen_Sulfide_ppb_rep = Hydrogen_Sulfide_ppb, Hydrogen_Cyanide_ppb_rep = Hydrogen_Cyanide_ppb, .row = .I, .epoch = as.numeric(date), .day = as.Date(date))]
thin <- function(col, species, B) {
  .dt[, .blk := floor((.epoch + asset_delay(Asset, species, date)) / B)]
  data.table::setorder(.dt, Asset, Site, .day, .blk, .epoch)
  .dt[!is.na(get(col)), .k := seq_len(.N), by = .(Asset, Site, .day, .blk)]
  .dt[!is.na(get(col)), .n := .N, by = .(Asset, Site, .day, .blk)]
  .dt[!is.na(get(col)) & .k != ceiling(.n / 2), (col) := NA_real_]
  .dt[, c(".blk", ".k", ".n") := NULL] }
thin("Hydrogen_Sulfide_ppb", "h2s", H2S_INTERVAL_S); thin("Hydrogen_Cyanide_ppb", "hcn", HCN_INTERVAL_S)
data.table::setorder(.dt, .row); .dt[, c(".row", ".epoch", ".day") := NULL]
df_out <- as.data.frame(.dt); rm(.dt)

# ---------------- save + counts ----------------
save(df_out, file = file.path(OUTD, sprintf("mobile_%s.RData", VARIANT)))
d <- as.data.table(df_out)[, `:=`(q = paste0(year(date), "Q", quarter(date)), hr = hour(date))]
den <- d[, .(rows = .N, sampling_days = uniqueN(day), vehicle_days = uniqueN(paste(Asset, day)), asset_site_days = uniqueN(AssetSiteDay),
             days_with_h2s = uniqueN(day[!is.na(Hydrogen_Sulfide_ppb)]), h2s_values = sum(!is.na(Hydrogen_Sulfide_ppb)),
             first_hour_mst = min(hr), last_hour_mst = max(hr), rows_before_07 = sum(hr < 7), rows_17_or_later = sum(hr >= 17)), by = q][order(q)]
den <- rbind(den, d[, .(q = "all", rows = .N, sampling_days = uniqueN(day), vehicle_days = uniqueN(paste(Asset, day)), asset_site_days = uniqueN(AssetSiteDay),
                        days_with_h2s = uniqueN(day[!is.na(Hydrogen_Sulfide_ppb)]), h2s_values = sum(!is.na(Hydrogen_Sulfide_ppb)),
                        first_hour_mst = min(hr), last_hour_mst = max(hr), rows_before_07 = sum(hr < 7), rows_17_or_later = sum(hr >= 17))])
den[, variant := VARIANT]; fwrite(den, file.path(RES, sprintf("denominators_%s.csv", VARIANT)))
fwrite(data.table(variant = VARIANT, item = names(COUNTS), value = unlist(COUNTS)), file.path(RES, sprintf("qa_counts_%s.csv", VARIANT)))
fwrite(gps_tab[, variant := VARIANT], file.path(RES, sprintf("gps_flags_%s.csv", VARIANT)))
print(den); print(unlist(COUNTS))
