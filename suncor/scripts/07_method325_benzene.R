# Suncor EPA Method 325 benzene fenceline samples (40 CFR 63.658), from the quarterly CEDRI reports posted on WebFIRE
# (https://cfpub.epa.gov/webfire/reports/esearch2.cfm, facility "Suncor", state CO; files "FLM Suncor Refinery YYYY Qn").
# Reads the EPA template sheets (Period Identifications, Sampler Information, Sample Results) into tidy tables.
suppressMessages({ library(data.table); library(readxl) })
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); RAW <- file.path(BASE, "raw", "webfire_method325"); OUT <- file.path(BASE, "results")
rd <- function(f, s, n) { d <- as.data.table(suppressMessages(read_excel(f, s, col_names = FALSE, col_types = "text")))
  h <- as.character(unlist(d[13])); d <- d[-(1:16)]; setnames(d, make.unique(ifelse(is.na(h), paste0("x", seq_along(h)), h)))
  d <- d[!grepl("^e\\.g\\.", RecordId) & rowSums(!is.na(d)) > 1]; d[, file := basename(f)]; d[, 1:min(n, ncol(d))][, file := basename(f)] }
# M325_WITH_2026=1 adds the 2026 reports (sensitivity); default = the primary WebFIRE record, 2022 Q3 - 2025 Q4.
W26 <- Sys.getenv("M325_WITH_2026", "0") == "1"; SFX <- if (W26) "_webfire2026" else ""
FS <- list.files(RAW, "^CO_FLM.*xlsx$", full.names = TRUE); if (!W26) FS <- FS[!grepl(" 2026 Q", basename(FS))]
xd <- function(x) { n <- suppressWarnings(as.numeric(x)); out <- as.Date(n, origin = "1899-12-30"); k <- is.na(n) & !is.na(x); out[k] <- as.Date(substr(x[k], 1, 10), tryFormats = c("%Y-%m-%d", "%m/%d/%Y")); y <- as.integer(format(out, "%Y")); j <- !is.na(y) & y < 100
  out[j] <- as.Date(paste0(y[j] + 2000, format(out[j], "-%m-%d"))); out }
PER <- rbindlist(lapply(FS, rd, s = "Period Identifications", n = 7), fill = TRUE)[, .(PeriodId, start = xd(PeriodStartDate), end = xd(PeriodEndDate),
  dc_period = as.numeric(PeriodAvg), dc_annual = as.numeric(AnnualAvg), PeriodComments)]
PER <- unique(PER, by = "PeriodId")
SAM <- unique(rbindlist(lapply(FS, rd, s = "Sampler Information", n = 6), fill = TRUE)[, .(SamplerName, lat = as.numeric(SamplerLatitude), lon = as.numeric(SamplerLongitude), SamplerType)])
RES <- rbindlist(lapply(FS, rd, s = "Sample Results", n = 12), fill = TRUE)[, .(PeriodId, SamplerName, SamplerType, benz = as.numeric(BenzeneAmt),
  benz_corr = as.numeric(CorrectedBenzeneAmt), bdl = BdlFlag, outlier = OutlierFlag, skipped = SkippedFlag, OtherData, ResultsComments, file)]
RES <- unique(RES, by = c("PeriodId", "SamplerName", "SamplerType"))
RES <- merge(RES, PER[, .(PeriodId, start, end)], by = "PeriodId", all.x = TRUE)
RES <- merge(RES, unique(SAM[SamplerType == "Regular Monitor", .(SamplerName, lat, lon)], by = "SamplerName"), by = "SamplerName", all.x = TRUE)
fwrite(RES[order(start, SamplerName)], file.path(OUT, paste0("method325_benzene_samples", SFX, ".csv"))); fwrite(PER[order(start)], file.path(OUT, paste0("method325_periods", SFX, ".csv")))
cat(sprintf("files %d, periods %d (%s to %s), samplers %d, regular samples %d\n", length(FS), nrow(PER), min(PER$start, na.rm = TRUE), max(PER$end, na.rm = TRUE),
            uniqueN(RES[SamplerType == "Regular Monitor", SamplerName]), nrow(RES[SamplerType == "Regular Monitor"])))
print(RES[SamplerType == "Regular Monitor", .(n = .N, mean_ugm3 = round(mean(benz, na.rm = TRUE), 2), median = round(median(benz, na.rm = TRUE), 2), p90 = round(quantile(benz, .9, na.rm = TRUE), 2),
  lat = lat[1], lon = lon[1]), by = SamplerName][order(-mean_ugm3)])
print(PER[, .(start, dc_period, dc_annual)][order(start)][c(1:3, (.N-2):.N)]); cat("max annual delta-c:", max(PER$dc_annual, na.rm = TRUE), "ug/m3 (action level 9)\n")
