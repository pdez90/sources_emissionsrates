# Step 7: bottom-up inventories for the study facilities -> data/reference/bottomup_inventory.csv (metric t/yr).
#   NEI 2020 point inventory (data/external/nei2020_adams_denver.csv, the Adams and Denver County rows of the FF10 file;
#   EMIS_RAW_NEI overrides) and the
#   CDPHE toxic-air-contaminant report for CY2024 (EMIS_RAW_TAC: TAC_Rpt_Data_2024__1-1-2026.xlsx).
#   NOx is reported as NO2 mass; VOC is total VOC mass.  Skips (keeps the committed file) if either input is absent.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
RAW_NEI <- envpath("EMIS_RAW_NEI", file.path(REPO, "data", "external", "nei2020_adams_denver.csv")); RAW_TAC <- envpath("EMIS_RAW_TAC", file.path(PROJECT, "docs", "TAC_Rpt_Data_2024__1-1-2026.xlsx"))
if (!file.exists(RAW_NEI) || !file.exists(RAW_TAC)) { message("NEI or TAC input not found; keeping data/reference/bottomup_inventory.csv"); quit(save = "no") }
n <- fread(cmd = sprintf("grep -E \"^(country_cd|\\\"US\\\",\\\"08001|08031\\\")\" %s", shQuote(RAW_NEI)))
map <- c(SO2="so2",NOX="no2",CO="co",VOC="tvoc","7783064"="h2s","71432"="benz","108883"="tol","100414"="ebz","1330207"="xyl")
n <- n[poll %in% names(map)]; n[, sp := map[poll]]
fac <- function(x) fifelse(grepl("SUNCOR",x),"Suncor",fifelse(grepl("METRO|TRIGEN",x),"Hite",fifelse(grepl("PHILLIPS",x),"P66",fifelse(grepl("SINCLAIR",x),"Sinclair",fifelse(grepl("TRUMBULL",x),"Trumbull",fifelse(grepl("DENVER ROOFING",x),"DenverRoofing","other"))))))
n <- n[facility_name %in% c("SUNCOR ENERGY - DENVER REFINERY","PHILLIPS 66 PIPELINE - DENVER TERMINAL","SINCLAIR - DENVER PRODUCTS TERMINAL","METRO WASTEWATER RECLAMATION DIST/TRIGEN","OWENS CORNING - TRUMBULL ASPHALT PLANT","OWENS CORNING DENVER ROOFING PLANT")]; n[, source := fac(facility_name)]
a <- n[, .(tpy = sum(ann_value)*0.90718), by=.(source, sp)][, inventory := "NEI 2020"]
t <- as.data.table(readxl::read_excel(RAW_TAC, sheet="2024 TAC Data Jan 2026", skip=1))
setnames(t, make.names(names(t)))
t <- t[Facility.AIRS.ID %in% c("001-0003","001-0015","001-0097","001-0063","001-0009")]
tm <- c("BENZENE"="benz","TOLUENE"="tol","XYLENE"="xyl","XYLENES"="xyl","ETHYLBENZENE"="ebz","HYDROGEN SULFIDE"="h2s")
u <- toupper(t$TAC.List.Name); t[, sp := fifelse(grepl("^BENZENE",u),"benz",fifelse(grepl("^TOLUENE",u),"tol",fifelse(grepl("XYLENE",u),"xyl",fifelse(grepl("^ETHYLBENZENE",u),"ebz",fifelse(grepl("HYDROGEN SULFIDE",u),"h2s",NA_character_)))))]; t <- t[!is.na(sp)]
t[, source := fifelse(Facility.AIRS.ID == "001-0063","Trumbull",fifelse(Facility.AIRS.ID == "001-0009","DenverRoofing",fifelse(grepl("SUNCOR",toupper(Facility.Name)),"Suncor",fifelse(grepl("PHILLIPS",toupper(Facility.Name)),"P66","Hite"))))]
b <- t[, .(tpy = sum(as.numeric(Estimated.Emissions..lbs.), na.rm=TRUE)*0.000453592), by=.(source, sp)][, inventory := "CDPHE TAC 2024"]
o <- rbind(a, b)[source != "other"]; setorder(o, inventory, source, sp)
fwrite(o, file.path(REPO, "data", "reference", "bottomup_inventory.csv"))
