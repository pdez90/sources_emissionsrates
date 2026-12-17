# Step 09: Hite-only influent BOD5 from EPA ECHO Discharge Monitoring Reports (NPDES CO0026638, Robert W. Hite Treatment Facility).
# Permitted feature 300 (influent structure), monitoring location G (raw sewage influent), parameter 00310 (BOD5, 20 C).
# Monthly 30-day averages and maximum 7-day averages, as concentration (mg/L) and load (kg/d). Public data.
# Source: https://echodata.epa.gov/echo/eff_rest_services.get_effluent_chart?p_id=CO0026638&parameter_code=00310&output=JSON
# Set HITE_DMR_JSON to a saved copy of that response to rebuild offline (ECHO throttles repeated requests).
# Output: data/reference/hite_dmr_influent_bod.csv (used by step 74 as a Hite-only check on the system-wide ACFR figure)
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
START <- envpath("HITE_DMR_START", "01/01/2023"); END <- envpath("HITE_DMR_END", format(Sys.Date(), "%m/%d/%Y"))
url <- sprintf("https://echodata.epa.gov/echo/eff_rest_services.get_effluent_chart?p_id=CO0026638&parameter_code=00310&start_date=%s&end_date=%s&output=JSON", START, END)
src <- envpath("HITE_DMR_JSON", "")
j <- tryCatch(jsonlite::fromJSON(if (nzchar(src)) src else url, simplifyVector = FALSE), error = function(e) NULL)
OUTF <- file.path(REPO, "data", "reference", "hite_dmr_influent_bod.csv")
if (is.null(j) || is.null(j$Results$PermFeatures)) {
  msg <- if (is.null(j)) "no response" else paste(unlist(j$Results$Error), collapse = " ")
  cat("ECHO DMR not available (", msg, "); keeping", OUTF, "\n"); quit(save = "no")
}
rows <- list()
for (pf in j$Results$PermFeatures) for (p in pf$Parameters) {
  if (p$ParameterCode != "00310" || p$MonitoringLocationCode != "G") next
  for (r in p$DischargeMonitoringReports) {
    if (is.null(r$DMRValueStdUnits)) next
    rows[[length(rows) + 1]] <- data.table(period_end = as.Date(r$MonitoringPeriodEndDate, "%d-%b-%y"), feature = pf$PermFeatureNmbr,
                                           stat = r$StatisticalBaseDesc, unit = r$StdUnitDesc, value = as.numeric(r$DMRValueStdUnits))
  }
}
D <- rbindlist(rows)
W <- dcast(D[stat %in% c("30DA AVG", "MX 7D AV")], period_end ~ stat + unit, value.var = "value", fun.aggregate = function(x) x[1])
setnames(W, c("period_end", "bod_mg_l_30d_avg", "bod_kg_d_30d_avg", "bod_mg_l_max_7d", "bod_kg_d_max_7d")[match(names(W),
  c("period_end", "30DA AVG_mg/L", "30DA AVG_kg/d", "MX 7D AV_mg/L", "MX 7D AV_kg/d"))])
W[, flow_mgd_implied := round(bod_kg_d_30d_avg/bod_mg_l_30d_avg*1000/3785.41, 1)]                     # load / concentration
W[, flag := fifelse(flow_mgd_implied < 80 | flow_mgd_implied > 200, "load and concentration inconsistent (likely a DMR entry error); load not used", "")]
W[, source := "EPA ECHO DMR, NPDES CO0026638, feature 300 influent, location G raw sewage influent, parameter 00310"]
num <- c("bod_kg_d_30d_avg", "bod_kg_d_max_7d"); W[, (num) := lapply(.SD, round), .SDcols = num]
fwrite(W[order(period_end)], OUTF)
cat(sprintf("Hite DMR influent BOD: %d months, %s to %s\n", nrow(W), min(W$period_end), max(W$period_end))); print(W[, .(period_end, bod_mg_l_30d_avg, bod_kg_d_30d_avg, flow_mgd_implied, flag)])
