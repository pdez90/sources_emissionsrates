# EIP Fenceline dashboard bulk download (raw/eip/*.csv; EPA Method 325 data compiled by the Environmental Integrity
# Project, Jan 2018 onwards) -> the 07 sample format (results/method325_benzene_samples_eip.csv), a check against the
# WebFIRE parse for the overlap, and a by-year sampler summary.
suppressMessages(library(data.table))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results")
E <- unique(fread(list.files(file.path(BASE, "raw", "eip"), "\\.csv$", full.names = TRUE)[1]))
E <- E[unit == "ug/m3" & contaminant == "benzene" & !grepl("Blk|-D|Dup", sampler_name)]
S <- E[, .(benz = mean(concentration, na.rm = TRUE), n_rows = .N, flags = paste(na.omit(unique(flags)), collapse = ";")),
       by = .(SamplerName = sampler_name, start = as.Date(period_start), end = as.Date(period_end), lat = sampler_lat, lon = sampler_long, dc_period = period_delta)]
S[, `:=`(PeriodId = format(start, "%Y-%m%d"), SamplerType = "Regular Monitor", skipped = fifelse(is.finite(benz), "no", "yes"))]
cat("EIP periods:", uniqueN(S$start), " samplers:", uniqueN(S$SamplerName), " range:", format(range(S$start)), "\n")
# M325_WITH_2026=1: use 07's WebFIRE parse including 2026 (replaces the EIP copy of 2026) and write *_webfire2026 outputs.
SFX <- if (Sys.getenv("M325_WITH_2026", "0") == "1") "_webfire2026" else ""
W <- fread(file.path(OUT, paste0("method325_benzene_samples", SFX, ".csv")))[SamplerType == "Regular Monitor"][, start := as.Date(start)]
J <- merge(S[, .(SamplerName, start, eip = benz)], W[, .(SamplerName, start, webfire = benz)], by = c("SamplerName", "start"))
cat("overlap with WebFIRE:", nrow(J), "pairs; exact match share", round(mean(abs(J$eip - J$webfire) < 0.006, na.rm = TRUE), 3),
    "; max abs diff", max(abs(J$eip - J$webfire), na.rm = TRUE), "\n")
fwrite(S[, .(SamplerName, PeriodId, SamplerType, benz, skipped, start, end, lat, lon, dc_period, flags)], file.path(OUT, sub("\\.csv$", paste0(SFX, ".csv"), "method325_benzene_samples_eip.csv")))
Y <- dcast(S[, .(m = round(mean(benz, na.rm = TRUE), 2)), by = .(year = year(start), SamplerName)], SamplerName ~ year, value.var = "m")
Y <- Y[order(as.integer(sub("FL", "", SamplerName)))]; print(Y)
P <- unique(S[, .(start, dc_period)])[, .(periods = .N, mean_dc = round(mean(dc_period), 2), max_dc = max(dc_period)), by = .(year = year(start))]; print(P)
fwrite(Y, file.path(OUT, sub("\\.csv$", paste0(SFX, ".csv"), "method325_eip_sampler_by_year.csv"))); fwrite(P, file.path(OUT, sub("\\.csv$", paste0(SFX, ".csv"), "method325_eip_dc_by_year.csv")))
# --- EIP averages each field blank into the sampler it sits beside (e.g. FL6 2023-07-18: WebFIRE 5.37 + blank 0.10 ->
# EIP 2.735). In the WebFIRE overlap 171 of 1,375 samples (12%) are halved this way. Outside the overlap, flag samples
# whose period-relative value is < 0.65 x the sampler's usual level (catches 132 of 171, 20 false flags in the overlap)
# and undo the average (2x - 0.10). Combined file: WebFIRE where it exists, corrected EIP elsewhere.
S[, pm := median(benz, na.rm = TRUE), by = start][, sm := median(benz/pm, na.rm = TRUE), by = SamplerName]
S[, blank_avg_flag := (benz/pm)/sm < 0.65][, benz_fix := fifelse(blank_avg_flag, 2*benz - 0.10, benz)]
# M325_NO_BLANK_FIX=1 (sensitivity): keep the EIP values as downloaded (no undoing of the blank average); outputs tagged _noblankfix.
NBF <- Sys.getenv("M325_NO_BLANK_FIX", "0") == "1"; if (NBF) { S[, `:=`(blank_avg_flag = FALSE, benz_fix = benz)]; SFX <- paste0(SFX, "_noblankfix") }
Wr <- W[, .(SamplerName, PeriodId = as.character(PeriodId), SamplerType, benz, skipped, start, end = as.Date(end), lat, lon, source = "WebFIRE")]
Ex <- S[!start %in% W$start, .(SamplerName, PeriodId, SamplerType, benz = benz_fix, skipped, start, end, lat, lon, source = fifelse(blank_avg_flag, "EIP (blank-average undone)", "EIP"))]
C <- rbind(Wr, Ex)[order(start, SamplerName)]
cat("combined:", uniqueN(C$start), "periods,", nrow(C), "samples; EIP-only flagged & corrected:", Ex[grepl("undone", source), .N], "of", nrow(Ex), "\n")
fwrite(C, file.path(OUT, sub("\\.csv$", paste0(SFX, ".csv"), "method325_benzene_samples_combined.csv")))
Yc <- dcast(C[SamplerType == "Regular Monitor", .(m = round(mean(benz, na.rm = TRUE), 2)), by = .(year = year(start), SamplerName)], SamplerName ~ year, value.var = "m")
Yc <- Yc[order(as.integer(sub("FL", "", SamplerName)))]; print(Yc)
Yc[, south_high := SamplerName %in% c("FL6", "FL7", "FL8", "FL10")]
print(C[SamplerType == "Regular Monitor", .(south_high = mean(benz[SamplerName %in% c("FL6","FL7","FL8","FL10")]), others = mean(benz[!SamplerName %in% c("FL6","FL7","FL8","FL10")], na.rm = TRUE)), by = .(year = year(start))][, ratio := round(south_high/others, 2)][])
fwrite(Yc, file.path(OUT, sub("\\.csv$", paste0(SFX, ".csv"), "method325_combined_sampler_by_year.csv")))
