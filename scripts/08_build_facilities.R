# Step 8: other permitted facilities in the study box, for maps and for choosing candidate sources
#   -> data/reference/facilities_nearby.csv: every EPA TRI facility (2021-2023 totals, all chemicals) and every facility
#   with an H2S entry in the CDPHE toxic-air-contaminant report for CY2024, inside the study box (ROAD_BBOX: lon -105.00..-104.86, lat 39.76..39.87).
#   EMIS_RAW_TRI: TRI facility table (TRI Explorer export: name, ID, year, lat, lon, releases); EMIS_RAW_TAC: TAC workbook.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
RAW_TRI <- envpath("EMIS_RAW_TRI", file.path(dirname(dirname(PROJECT)), "Suncor", "TRI.csv"))
RAW_TAC <- envpath("EMIS_RAW_TAC", file.path(PROJECT, "docs", "TAC_Rpt_Data_2024__1-1-2026.xlsx"))
if (!file.exists(RAW_TRI) || !file.exists(RAW_TAC)) { message("TRI or TAC input not found; keeping data/reference/facilities_nearby.csv"); quit(save = "no") }
BX <- unname(ROAD_BBOX[c("xmin", "xmax", "ymin", "ymax")]); inbox <- function(la, lo) is.finite(la) & is.finite(lo) & lo >= BX[1] & lo <= BX[2] & la >= BX[3] & la <= BX[4]
num <- function(x) suppressWarnings(as.numeric(gsub(",", "", x)))
tri <- fread(RAW_TRI, encoding = "UTF-8"); setnames(tri, make.names(names(tri)))
tri <- tri[inbox(Latitude, Longitude), .(name = TRI.Facility.Name[1], lat = Latitude[1], lon = Longitude[1], tri_releases_lb_max = max(num(Releases..lb.), 0, na.rm = TRUE),
                                          tri_years = paste(sort(unique(Year)), collapse = ",")), by = .(tri_id = TRI.Facility.ID)]
tac <- as.data.table(readxl::read_excel(RAW_TAC, sheet = "2024 TAC Data Jan 2026", skip = 1)); setnames(tac, make.names(names(tac)))
tac[, `:=`(lat = num(Latitude), lon = num(Longitude))]
h <- tac[grepl("HYDROGEN SULFIDE", toupper(TAC.List.Name)) & inbox(lat, lon), .(name = Facility.Name[1], lat = lat[1], lon = lon[1], tac_h2s_tpy = sum(num(Estimated.Emissions..lbs.), na.rm = TRUE)*0.000453592),
         by = .(airs_id = Facility.AIRS.ID)]
out <- rbind(tri[, .(source_list = "EPA TRI 2021-2023", id = tri_id, name, lat, lon, tri_releases_lb_max, tri_years, tac_h2s_tpy = NA_real_)],
             h[, .(source_list = "CDPHE TAC 2024 (H2S)", id = airs_id, name, lat, lon, tri_releases_lb_max = NA_real_, tri_years = NA_character_, tac_h2s_tpy)])
fwrite(out, file.path(REPO, "data", "reference", "facilities_nearby.csv")); print(out[source_list != "EPA TRI 2021-2023"]); cat(nrow(tri), "TRI facilities in the box\n")
