# Step 134: process-level reported emissions for Suncor (Commerce City refinery, both plants: one NEI facility and one
# CDPHE AIRS ID, 001-0003) and the Phillips 66 Denver Terminal (AIRS 001-0015), from the raw inventory files of step 07.
#   NEI 2020 point inventory, FF10 format (data/external/nei2020_adams_denver.csv, the Adams/Denver County rows; EMIS_RAW_NEI overrides). It has
#     unit, process, release point and SCC ids and the EIS calculation-method code, but no SCC description and no
#     description of the method code.
#   CDPHE TAC report for CY2024 (EMIS_RAW_TAC). It has one row per facility and TAC: "Point AIRS ID" lists all points of
#     the facility in one text field, so it cannot be split by point, unit or process.
#   SCC descriptions (EMIS_RAW_SCCDESC): EPA's SCC description file of the 2014 emissions-modeling platform
#     (sccdesc_2014platform_09sep2016_v0.txt, distributed with InMAP 1.9.6). Every SCC of the two facilities must be in it.
# Categories are assigned from the SCC description text, first matching rule wins (`category_of` below); loading-rack
# fugitives under Transportation and Marketing count as loading. TAC rows stay at facility level.
# Totals by facility and pollutant are checked against data/reference/bottomup_inventory.csv (step 07): stop if > 1% apart.
# Out: results/inventory_by_process/{nei2020_by_process.csv, tac2024_by_point.csv, summary_by_category.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
RAW_NEI <- envpath("EMIS_RAW_NEI", file.path(REPO, "data", "external", "nei2020_adams_denver.csv")); RAW_TAC <- envpath("EMIS_RAW_TAC", file.path(PROJECT, "docs", "TAC_Rpt_Data_2024__1-1-2026.xlsx"))
RAW_SCC <- envpath("EMIS_RAW_SCCDESC", "")
stopifnot("NEI file not found (EMIS_RAW_NEI)" = file.exists(RAW_NEI), "TAC file not found (EMIS_RAW_TAC)" = file.exists(RAW_TAC),
          "SCC description file not found (EMIS_RAW_SCCDESC)" = file.exists(RAW_SCC))
OUT <- file.path(RESULTS, "inventory_by_process"); dir.create(OUT, showWarnings = FALSE)
TON <- 0.90718; LB <- 0.000453592

# ---- NEI 2020 FF10
hdr <- names(fread(RAW_NEI, nrows = 0)); cat("NEI FF10 columns (", length(hdr), "):\n", paste(hdr, collapse = ", "), "\n\n", sep = "")
n <- fread(cmd = sprintf("grep -E \"^(country_cd|\\\"US\\\",\\\"08001|08031\\\")\" %s", shQuote(RAW_NEI)), colClasses = list(character = c("scc", "unit_id", "process_id", "rel_point_id", "agy_unit_id", "agy_process_id")))
FAC <- c("SUNCOR ENERGY - DENVER REFINERY" = "Suncor", "PHILLIPS 66 PIPELINE - DENVER TERMINAL" = "P66")
n <- n[facility_name %in% names(FAC)][, facility := FAC[facility_name]]
POL <- c("71432" = "benzene", "7783064" = "H2S", CH4 = "methane", VOC = "VOC", SO2 = "SO2")
n <- n[poll %in% names(POL)][, pollutant := POL[poll]]
sl <- readLines(RAW_SCC); sl <- sl[!startsWith(sl, "#")]
S <- fread(text = sl, header = FALSE, colClasses = "character")[, 1:2]; setnames(S, c("scc", "scc_description"))
n <- merge(n, S, by = "scc", all.x = TRUE)
if (anyNA(n$scc_description)) stop("SCC without description: ", paste(unique(n[is.na(scc_description), scc]), collapse = ", "))
category_of <- function(d) { d <- tolower(d); fcase(
  grepl("flare|flaring", d), "flares",                          # includes blowdown systems with flaring
  grepl("catalytic cracking", d), "FCCU",
  grepl("sulfur recovery|sulfur plant|claus", d), "sulfur recovery",
  grepl("wastewater|waste water|oil/water separator|api separator", d), "wastewater",
  grepl("cooling tower", d), "cooling towers",
  grepl("loading|tank car|tank truck|marine vessel|transportation and marketing", d), "loading",
  grepl("fugitive|equipment leak|valves|pump seal|compressor seal|flanges", d), "equipment leaks",   # before tanks: storage-area fugitives and terminal valves/flanges
  grepl("storage|tank", d), "tanks",
  grepl("process heater|boiler|external combustion", d), "process heaters and boilers",
  default = "other") }
n[, category := category_of(scc_description)]
erp <- c("1" = "fugitive", "2" = "vertical stack", "3" = "horizontal stack", "4" = "goose neck", "5" = "vertical with rain cap", "6" = "downward-facing vent")   # FF10 erptype codes
NP <- n[, .(facility, facility_name, eis_facility_id = facility_id, agy_facility_id, unit_id, agy_unit_id, process_id, agy_process_id,
            rel_point_id, release_point_type_code = erptype, release_point_type = erp[as.character(erptype)], scc, scc_description, category,
            pollutant, poll_code = poll, emissions_t_yr = ann_value*TON, calc_method_code = calc_method, calc_year)]
setorder(NP, facility, pollutant, -emissions_t_yr)
fwrite(NP, file.path(OUT, "nei2020_by_process.csv"))

# ---- CDPHE TAC 2024
t <- as.data.table(readxl::read_excel(RAW_TAC, sheet = "2024 TAC Data Jan 2026", skip = 1, col_types = "text"))   # all text: no silent coercion
cat("TAC 2024 columns (", ncol(t), "):\n", paste(names(t), collapse = ", "), "\n\n", sep = "")
t <- t[`Facility AIRS ID` %in% c("001-0003", "001-0015")][, facility := fifelse(`Facility AIRS ID` == "001-0003", "Suncor", "P66")]
u <- toupper(t$`TAC List Name`)
t[, pollutant := fcase(grepl("^BENZENE", u), "benzene", grepl("HYDROGEN SULFIDE", u), "H2S", grepl("^METHANE", u), "methane", default = NA_character_)]
stopifnot(t[, .N, by = .(facility, `TAC List Name`)][, all(N == 1)], !anyNA(suppressWarnings(as.numeric(t[!is.na(pollutant), `Estimated Emissions (lbs)`]))))   # one row per facility and TAC (no point split)
TP <- t[!is.na(pollutant), .(facility, facility_name = `Facility Name`, airs_id = `Facility AIRS ID`, point_airs_ids = `Point AIRS ID`,
  n_point_ranges = lengths(strsplit(`Point AIRS ID`, ";")), pollutant, tac_list_name = `TAC List Name`, cas = `CAS Number`,
  emissions_lb = as.numeric(`Estimated Emissions (lbs)`), emissions_t_yr = as.numeric(`Estimated Emissions (lbs)`)*LB,
  method_1 = `Emission Estimation Method 1`, method_2 = `Emission Estimation Method 2`, method_3 = `Emission Estimation Method 3`,
  method_4 = `Emission Estimation Method 4`, comments = Comments, division_comment = `Division Comment`, version = Version)]
fwrite(TP, file.path(OUT, "tac2024_by_point.csv"))

# ---- summary by category, and check against step 07
SM <- rbind(NP[, .(emissions_t_yr = sum(emissions_t_yr), n_processes = .N), by = .(facility, pollutant, category)][, inventory := "NEI 2020"],
            TP[, .(emissions_t_yr = sum(emissions_t_yr), n_processes = NA_integer_), by = .(facility, pollutant)][, `:=`(category = "facility total (TAC report not split by point)", inventory = "CDPHE TAC 2024")])
setcolorder(SM, c("inventory", "facility", "pollutant", "category"))
SM[, share_of_facility := emissions_t_yr/sum(emissions_t_yr), by = .(inventory, facility, pollutant)]
setorder(SM, inventory, facility, pollutant, -emissions_t_yr)
fwrite(SM, file.path(OUT, "summary_by_category.csv"))
ref <- fread(file.path(REPO, "data", "reference", "bottomup_inventory.csv"))[source %in% c("Suncor", "P66")]
ref[, pollutant := c(benz = "benzene", h2s = "H2S", tvoc = "VOC", so2 = "SO2")[sp]]
chk <- merge(SM[, .(t134 = sum(emissions_t_yr)), by = .(inventory, facility, pollutant)], ref[!is.na(pollutant), .(inventory, facility = source, pollutant, t07 = tpy)],
             by = c("inventory", "facility", "pollutant"), all = TRUE)
chk[, rel_diff := abs(t134 - t07)/t07]; cat("Totals vs step 07 (bottomup_inventory.csv):\n"); print(chk)
bad <- chk[!is.na(t07) & (is.na(t134) | rel_diff > 0.01)]
if (nrow(bad)) stop("step-134 totals differ from step 07 by more than 1% (or are missing): ", paste(bad[, paste(inventory, facility, pollutant)], collapse = "; "))

options(width = 200)
cat("\nSuncor benzene and H2S by category, metric t/yr:\n"); print(SM[facility == "Suncor" & pollutant %in% c("benzene", "H2S"), .(inventory, pollutant, category, emissions_t_yr = signif(emissions_t_yr, 4), n_processes, share = round(share_of_facility, 3))])
cat("\nNEI calculation-method codes (the FF10 file has codes only, no descriptions):\n"); print(NP[, .(rows = .N, t_yr = round(sum(emissions_t_yr), 3)), keyby = .(calc_method_code, pollutant)])
cat("\nTAC estimation methods (Suncor and P66, benzene/H2S/methane rows):\n"); print(unique(TP[, .(facility, pollutant, method_1, method_2, method_3, method_4)]))
