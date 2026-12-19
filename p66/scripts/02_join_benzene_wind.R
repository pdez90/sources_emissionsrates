# R port of 02_join_benzene_wind.py (notebook cell 55): benzene rows of the P66 fenceline file, joined to CCND 5-min wind.
# Timestamps are kept as local-time text (as in the source files), so no time-zone conversion takes place.
# In: data/p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz, data/ccnd_wind5_cm6_cm8_cm10.csv.gz
# Out: data/p66_benzene_with_wind.csv.gz (input to scripts 03-05)
suppressPackageStartupMessages(library(data.table))
.here <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))
DATA <- file.path(dirname(.here), "data")

b <- fread(file.path(DATA, "p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz"), colClasses = list(character = "datetime_local"))
b <- b[tolower(compound) == "benzene"]
b[, det := !is.na(conc_ppb_or_NA_if_below_MDL)]
cat(nrow(b), "\n"); print(b[, .(det = round(mean(det), 4)), keyby = path])
# DST check on P66 stamps: duplicates on fall-back night? (text comparison works for "YYYY-MM-DD HH:MM:SS")
for (d in c("2024-11-03", "2025-11-02")) {
  s <- b[datetime_local >= paste(d, "00:30") & datetime_local < paste(d, "02:30") & path == 1]
  cat(d, "rows path1 00:30-02:30:", nrow(s), "dups:", sum(duplicated(s$datetime_local)), "\n") }
s <- b[datetime_local >= "2025-03-09 01:30" & datetime_local < "2025-03-09 03:30" & path == 1]
cat("2025-03-09 spring rows path1 01:30-03:30:", nrow(s), sort(unique(as.integer(substr(s$datetime_local, 12, 13)))), "\n")

w5 <- fread(file.path(DATA, "ccnd_wind5_cm6_cm8_cm10.csv.gz"), colClasses = list(character = 1))
setnames(w5, 1, "datetime_local")
bad <- w5$datetime_local >= "2025-01-01" & w5$datetime_local < "2025-04-01"   # Q1 2025 file: hours 06-17 missing, night minutes duplicated -> unusable
for (v in setdiff(names(w5), "datetime_local")) set(w5, which(bad), v, NA_real_)
stopifnot(!anyDuplicated(w5$datetime_local))
m <- w5[b, on = "datetime_local"]; setcolorder(m, c(names(b), setdiff(names(w5), "datetime_local")))   # left join in b's row order
ok <- !is.na(m$CM8_wd)
cat("benzene rows with CM8 wind:", round(mean(ok), 3), "period", min(m$datetime_local[ok]), max(m$datetime_local[ok]), "\n")
fwrite(m, file.path(DATA, "p66_benzene_with_wind.csv.gz"))
