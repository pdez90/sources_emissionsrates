# Rebuild merged_1hz.csv from the raw car data, for the version of record (300 s background) and the 60 s sensitivity.
# The vendored pipeline (config.R, R/, scripts/01-03) is not edited: the background window is set with PLUME_BG_BLOCK_S.
# Usage (from car_methane/):  Rscript run_car_methane.R /path/to/Methane_Raw_Data /path/outside/git
#   -> <out>/bg300/merged_1hz.csv (version of record; steps 71 and 130 read it via CAR_1HZ_FILE)
#   -> <out>/bg60/merged_1hz.csv  (sensitivity: the pipeline's current default since 30 Sep 2026)
# 01 and 02 do not depend on the window; they run once and their work/merged.rds is copied to the second folder.
a <- commandArgs(TRUE); stopifnot(length(a) == 2, dir.exists(a[1]))
raw <- normalizePath(a[1]); out <- a[2]; dir.create(out, showWarnings = FALSE, recursive = TRUE); out <- normalizePath(out)
run <- function(s, bg, dir) {
  env <- c(sprintf("PLUME_DATA_DIR=%s", raw), sprintf("PLUME_OUT_DIR=%s", dir), "PLUME_GRA2PES=none", sprintf("PLUME_BG_BLOCK_S=%d", bg))
  st <- system2(file.path(R.home("bin"), "Rscript"), file.path("scripts", s), env = env)
  if (st != 0) stop(s, " failed (background ", bg, " s)")
}
d300 <- file.path(out, "bg300"); d60 <- file.path(out, "bg60")
for (s in c("01_read_raw.R", "02_align_merge.R", "03_plumes.R", "06_write_merged_1hz.R")) run(s, 300, d300)
dir.create(file.path(d60, "work"), showWarnings = FALSE, recursive = TRUE)
file.copy(file.path(d300, "work", "merged.rds"), file.path(d60, "work", "merged.rds"), overwrite = TRUE)
file.copy(file.path(d300, "lags_by_drive.csv"), file.path(d60, "lags_by_drive.csv"), overwrite = TRUE)
for (s in c("03_plumes.R", "06_write_merged_1hz.R")) run(s, 60, d60)
cat("Version of record:", file.path(d300, "merged_1hz.csv"), "\nSensitivity:      ", file.path(d60, "merged_1hz.csv"), "\n")
