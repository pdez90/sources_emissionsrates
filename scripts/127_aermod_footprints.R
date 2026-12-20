# Step 127: AERMOD unit-emission footprints at the CCND monitors, from the inputs in data/aermod/ (18 Dec 2026).
# Inputs (committed): aermod_<MET>_<YEAR>.inp (met = CM8 or CM10 on-site wind, 2024 and 2025; source groups HMAIN, HNORTH
#   (Hite outlines as 75 m area cells, 3 m), SUNCOR and P66 (volume sources), 1 g/s each, urban option, flat terrain; written
#   for the earlier aermod_package), met/hite_<MET>_<YEAR>.sfc/.pfl (AERMET v26135 output: on-site CCND wind, Denver Intl
#   ISHD surface, North Platte IGRA upper air), receptors_ccnd.csv (UTM 13N, dated: CM2 and CM10 analysers moved on
#   1 Jan 2025, CM9 on 13 Mar 2025, Onterris 18 Dec 2026). The 2025 .inp files carry both the old and the new CM2, CM9 and
#   CM10 receptors (13 in all); the 2024 ones the original 10.
# Executable (not in git): AERMOD version 26135, EPA SCRAM source (https://gaftp.epa.gov/Air/aqmg/SCRAM/models/preferred/
#   aermod/aermod_source.zip) compiled with gfortran (-O2). Set AERMOD_EXE (default ../aermod_package/bin/aermod, the macOS
#   x86_64 build of the earlier package). The original runs were made on a Linux gfortran 11 build; the macOS build
#   reproduces them exactly at the 10 original receptors (CM8 and CM10 2025, every hour and group: max difference 0).
# Output: data/aermod/aermod_footprints.csv.gz with met, year, group, site, date_mst_hour_ending (YYMMDDHH), conc_ug_m3_per_gps,
#   each site at the analyser position valid in that hour (receptors_ccnd.csv). Read by steps 52, 63, 78, 86 and 87.
# AERMOD_REUSE=1 re-reads existing run folders in AERMOD_WORK without rerunning AERMOD. Runtime ~5 min per met-year (four, run in parallel).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
AD <- file.path(REPO, "data", "aermod"); EXE <- normalizePath(envpath("AERMOD_EXE", file.path(PROJECT, "aermod_package", "bin", "aermod")), mustWork = TRUE); AD <- AERMOD_DIR
RC <- fread(file.path(AD, "receptors_ccnd.csv"), colClasses = list(character = c("from", "to")))
RC[, `:=`(from_t = fifelse(is.na(from) | from == "", "00000000", format(as.Date(from), "%y%m%d00")), to_t = fifelse(is.na(to) | to == "", "99999999", format(as.Date(to), "%y%m%d00")))]
runs <- CJ(met = c("CM8", "CM10"), year = c(2024, 2025))
tmp <- envpath("AERMOD_WORK", file.path(tempdir(), "aermod")); dir.create(tmp, showWarnings = FALSE, recursive = TRUE)   # run folders (AERMOD writes its outputs there)
library(parallel)
if (Sys.getenv("AERMOD_REUSE") != "1") res <- mclapply(seq_len(nrow(runs)), function(i) { m <- runs$met[i]; y <- runs$year[i]; d <- file.path(tmp, paste0(m, "_", y)); dir.create(d, showWarnings = FALSE)
  file.copy(file.path(AD, sprintf("aermod_%s_%d.inp", m, y)), file.path(d, "aermod.inp"), overwrite = TRUE)   # AERMOD reads ./aermod.inp
  for (e in c("sfc", "pfl")) file.copy(file.path(AD, "met", sprintf("hite_%s_%d.%s", m, y, e)), d, overwrite = TRUE)
  system(sprintf("cd '%s' && '%s' > screen.txt 2>&1", d, EXE)) }, mc.cores = 4, mc.preschedule = FALSE)
rd <- function(f) { x <- fread(cmd = sprintf("grep -v '^\\*' '%s'", f), header = FALSE); x[, .(x = round(V1, 1), y = round(V2, 1), conc = V3, date = sprintf("%08d", as.integer(V9)))] }
OUTL <- list()
for (i in seq_len(nrow(runs))) { MET <- runs$met[i]; YR <- runs$year[i]; d <- file.path(tmp, paste0(MET, "_", YR))
  stopifnot(any(grepl("Processing Output Options", readLines(file.path(d, "screen.txt")))), any(grepl("AERMOD Finishes Successfully", readLines(file.path(d, "aermod.out")))))
  for (g in c("HMAIN", "HNORTH", "SUNCOR", "P66")) {
    P <- rd(file.path(d, sprintf("post_%s_%d_%s.plt", MET, YR, g)))
    P <- merge(P, RC[, .(x = round(utm_x, 1), y = round(utm_y, 1), site, from_t, to_t)], by = c("x", "y"), allow.cartesian = TRUE)
    P <- P[date > from_t & date <= to_t]                    # hour ending after the move's 00:00 MST
    OUTL[[length(OUTL) + 1]] <- P[, .(met = MET, year = YR, group = g, site, date_mst_hour_ending = date, conc_ug_m3_per_gps = conc)] } }
O <- rbindlist(OUTL); setorder(O, met, year, group, date_mst_hour_ending, site)
# AERMOD writes 0 for hours it cannot compute (calm wind, or missing meteorology). Those are not zero concentrations, so they are set
# to NA: an hour counts as invalid when every source group is 0 at every receptor, and the count must equal the calm + missing
# hours AERMOD reports. In 2025 the soundings behind the .sfc end in early May (no daytime mixing heights after that) and the Denver
# surface file ends in late August (no valid hour at all in September-December). Found 20 Dec 2026; these hours had been used as zeros.
O[, bad := all(conc_ug_m3_per_gps == 0), by = .(met, year, date_mst_hour_ending)]
for (i in seq_len(nrow(runs))) { a <- readLines(file.path(tmp, paste0(runs$met[i], "_", runs$year[i]), "aermod.out")); g <- function(k) as.integer(sub(".*of +([0-9]+) .*", "\\1", grep(k, a, value = TRUE, useBytes = TRUE)[1]))
  nb <- uniqueN(O[met == runs$met[i] & year == runs$year[i] & bad == TRUE]$date_mst_hour_ending); stopifnot(nb == g("Calm Hours Identified") + g("Missing Hours Identified")) }
cat("calm or missing hours set to NA:\n"); print(O[group == "HMAIN" & site == "CM1", .(hours = .N, invalid = sum(bad)), by = .(met, year, month = substr(date_mst_hour_ending, 3, 4))][, dcast(.SD, met + year ~ month, value.var = "invalid")])
O[bad == TRUE, conc_ug_m3_per_gps := NA][, bad := NULL]; setcolorder(O, c("met", "year", "group", "site", "date_mst_hour_ending", "conc_ug_m3_per_gps")); setorder(O, met, year, group, date_mst_hour_ending, site)
chk <- O[, .N, by = .(met, year, group, date_mst_hour_ending)]; if (!all(chk$N == 10)) { print(chk[N != 10][, .N, by = .(met, year, group, N)]); stop("not 10 sites per hour") }
fwrite(O, file.path(AD, "aermod_footprints.csv.gz")); cat("rows", nrow(O), "\n")
