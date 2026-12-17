# Step 10: Hite digester-gas use from EIA Form 923 (plant 10180, "Metro Wastewater Reclamation District", operator ENGIE Denver
# Metro LLC: the Hite cogeneration plant). Page 1 "Generation and Fuel Data" of Schedules 2-5, every fuel row of the plant
# (OBG = other biomass gas = digester gas; natural gas, if any, kept separately), monthly: physical quantity, total fuel
# consumption (MMBtu, HHV; the whole fuel burned, not only the electric share), electric-share MMBtu, net generation (MWh).
# Zips: https://www.eia.gov/electricity/data/eia923/ (2023-2024 under archive/xls/, 2025-2026 under xls/), cached in
# data/external/eia923/ (gitignored; downloaded if absent). 2026 is year to date (the file name gives the last month).
# Conversion: all OBG heat counted as CH4 at HHV 55.5 MJ/kg (1 MMBtu = 1055.06 MJ) -> kg CH4/h used; check: biogas volume at
# 60% CH4 and 0.678 kg CH4/m3 (15 C, 1 atm). This is CH4 burned in the CHP plant: flared gas, boiler gas and losses are not in it.
# Output: data/reference/hite_eia923_monthly.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
EXT <- file.path(REPO, "data", "external", "eia923"); dir.create(EXT, showWarnings = FALSE, recursive = TRUE)
PLANT <- 10180; YEARS <- as.integer(strsplit(envpath("EIA923_YEARS", "2023,2024,2025,2026"), ",")[[1]])
MJ_PER_MMBTU <- 1055.06; HHV_CH4 <- 55.5; CH4_KG_M3 <- 0.678; FT3_PER_M3 <- 35.3147
zipf <- function(y) file.path(EXT, sprintf("f923_%d.zip", y))
for (y in YEARS) if (!file.exists(zipf(y))) {
  ok <- FALSE
  for (u in sprintf(c("https://www.eia.gov/electricity/data/eia923/xls/f923_%d.zip", "https://www.eia.gov/electricity/data/eia923/archive/xls/f923_%d.zip"), y)) {
    ok <- tryCatch(utils::download.file(u, zipf(y), mode = "wb", quiet = TRUE) == 0 && file.size(zipf(y)) > 1e6, error = function(e) FALSE, warning = function(w) FALSE)
    if (ok) break }
  if (!ok) { unlink(zipf(y)); stop(sprintf("EIA-923 %d not reachable at eia.gov; stopping", y)) }
}
mon <- month.name
read_year <- function(y) {
  tmp <- file.path(tempdir(), paste0("eia923_", y)); dir.create(tmp, showWarnings = FALSE)
  f <- grep("Schedules_2_3_4_5", utils::unzip(zipf(y), list = TRUE)$Name, value = TRUE)[1]; utils::unzip(zipf(y), f, exdir = tmp)
  x <- as.data.table(readxl::read_excel(file.path(tmp, f), sheet = "Page 1 Generation and Fuel Data", skip = 5, col_types = "text"))
  setnames(x, gsub("\\s+", " ", names(x))); x <- x[`Plant Id` == as.character(PLANT)]
  last <- suppressWarnings(as.integer(sub(".*_M_(\\d{2})_.*", "\\1", f))); if (is.na(last)) last <- 12L
  status <- if (grepl("Final", f)) "final" else sprintf("year to date (through month %d)", last)
  rbindlist(lapply(seq_len(nrow(x)), function(i) { r <- x[i]
    g <- function(pfx) suppressWarnings(as.numeric(unlist(r[, paste(pfx, mon), with = FALSE])))
    data.table(year = y, month = 1:12, plant_id = PLANT, plant_name = r$`Plant Name`, operator = r$`Operator Name`, prime_mover = r$`Reported Prime Mover`,
               fuel_code = r$`Reported Fuel Type Code`, unit = r$`Physical Unit Label`, quantity = g("Quantity"), elec_quantity = g("Elec_Quantity"),
               mmbtu_per_unit = g("MMBtuPer_Unit"), tot_mmbtu = g("Tot_MMBtu"), elec_mmbtu = g("Elec_MMBtu"), netgen_mwh = g("Netgen"),
               file = f, status = status)[month <= last] }))
}
D <- rbindlist(lapply(YEARS, read_year))
D[, hours := as.numeric(difftime(as.Date(sprintf("%d-%02d-01", year + (month == 12), month %% 12 + 1)), as.Date(sprintf("%d-%02d-01", year, month)), units = "hours"))]
D[fuel_code == "OBG", `:=`(ch4_kg_h_used = tot_mmbtu*MJ_PER_MMBTU/HHV_CH4/hours)]
D[fuel_code == "OBG", biogas_mft3_d_at60 := ch4_kg_h_used*24/CH4_KG_M3/0.60*FT3_PER_M3/1e6]
num <- c("ch4_kg_h_used", "biogas_mft3_d_at60"); D[, (num) := lapply(.SD, round, 3), .SDcols = num]
fwrite(D[order(year, month, fuel_code, prime_mover)], file.path(REPO, "data", "reference", "hite_eia923_monthly.csv"))
cat(sprintf("EIA-923 plant %d: %d rows; fuels %s; prime movers %s\n", PLANT, nrow(D), paste(unique(D$fuel_code), collapse = ","), paste(unique(D$prime_mover), collapse = ",")))
A <- D[, .(months = uniqueN(month), tot_mmbtu = sum(tot_mmbtu, na.rm = TRUE), elec_mmbtu = sum(elec_mmbtu, na.rm = TRUE), netgen_mwh = sum(netgen_mwh, na.rm = TRUE),
           quantity = sum(quantity, na.rm = TRUE)), by = .(year, fuel_code, status)]
A[fuel_code == "OBG", ch4_kg_h_used := round(tot_mmbtu*MJ_PER_MMBTU/HHV_CH4/(months*730.5))]; print(A)
