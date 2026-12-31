# Step 179 (fetch): HRRR boundary-layer height (HPBL, surface product, analysis fxx = 0) for the hours around the step-110 year, so that
# steps 170 and 171 can cover the whole fenceline and mobile record: 2024-07-01 00:00 MST to 2026-10-01 00:00 MST, minus calendar 2025
# (already in data/processed/hrrr_hpbl_2025_sites.csv.gz). Owner approved the download on 23 Dec 2026 (about 18,000 hourly files was the
# upper estimate; this fetches about 11,000, since 2025 is reused).
# Same source, product, message and nearest-cell rule as scripts/py/110_hrrr_hpbl_fetch.py (public NOAA HRRR archive on AWS via Herbie;
# only the HPBL message is downloaded by byte range, read, and deleted; nearest cell by cos(lat)-weighted squared distance), run through
# reticulate (the r-reticulate virtualenv of step 93) so the step is R. Points: the CCND sites and Birch St (as step 110) plus the
# wastewater plant (SOURCES$HiteMain) and the refinery (SOURCES$Suncor), whose own cells steps 170 and 171 can then use.
# Env: HR_SHARD / HR_NSHARD (hours split across processes; reticulate must not be forked), HPBL_EXT_DIR (shard files, outside git;
#   default ~/Downloads/Suncor/hrrr_hpbl_ext). Resumable: hours already in a shard file are skipped.
# HR_COMBINE=1: combine the shards into data/processed/hrrr_hpbl_ext_sites.csv.gz (columns as the 2025 file) and report coverage.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressPackageStartupMessages(library(data.table))
DIR <- path.expand(envpath("HPBL_EXT_DIR", "~/Downloads/Suncor/hrrr_hpbl_ext")); dir.create(DIR, showWarnings = FALSE, recursive = TRUE)
fmt <- function(x) format(x, "%Y-%m-%d %H:%M", tz = "UTC")
HRS <- c(seq(as.POSIXct("2024-07-01 07:00", tz = "UTC"), as.POSIXct("2025-01-01 06:00", tz = "UTC"), by = 3600),
         seq(as.POSIXct("2026-01-01 07:00", tz = "UTC"), as.POSIXct("2026-10-01 06:00", tz = "UTC"), by = 3600))
if (nzchar(Sys.getenv("HR_COMBINE"))) {
  D <- rbindlist(lapply(list.files(DIR, "^hpbl_ext_shard\\d+\\.csv$", full.names = TRUE), fread, colClasses = list(character = "hour_utc")))
  D <- unique(D[is.finite(hpbl_m)], by = c("hour_utc", "site"))[order(hour_utc, site)]
  miss <- setdiff(fmt(HRS), unique(D$hour_utc)); cat(sprintf("%d of %d hours with HPBL; %d missing\n", uniqueN(D$hour_utc), length(HRS), length(miss)))
  if (length(miss)) fwrite(data.table(hour_utc = miss), file.path(DIR, "missing_hours.csv"))
  fwrite(D, file.path(PROCESSED, "hrrr_hpbl_ext_sites.csv.gz"))
  record("hrrr_hpbl_ext", hours_requested = length(HRS), hours_with_hpbl = uniqueN(D$hour_utc), first_hour_utc = min(D$hour_utc), last_hour_utc = max(D$hour_utc))
  quit(save = "no") }
library(reticulate)
SH <- as.integer(Sys.getenv("HR_SHARD", "1")); NS <- as.integer(Sys.getenv("HR_NSHARD", "1"))
PTS <- rbind(data.table(site = names(SITES), lat = sapply(SITES, `[`, 1), lon = sapply(SITES, `[`, 2)), data.table(site = "BIRCH", lat = BIRCH[1], lon = BIRCH[2]),
             data.table(site = c("HITE", "SUNCOR"), lat = c(SOURCES$HiteMain[1], SOURCES$Suncor[1]), lon = c(SOURCES$HiteMain[2], SOURCES$Suncor[2])))
hrs <- HRS[seq_along(HRS) %% NS == (SH - 1) %% NS]; out <- file.path(DIR, sprintf("hpbl_ext_shard%02d.csv", SH))
EX <- as.integer(sub("hpbl_ext_shard(\\d+)\\.csv", "\\1", list.files(DIR, "^hpbl_ext_shard\\d+\\.csv$")))
if (length(EX) && max(EX) > NS) stop(sprintf("%s holds shard files of a %d-shard fetch; run with HR_NSHARD=%d (HR_SHARD=1..%d) so hours already fetched are not fetched again", DIR, max(EX), max(EX), max(EX)))
done <- if (file.exists(out)) unique(fread(out, colClasses = list(character = "hour_utc"))[is.finite(hpbl_m)]$hour_utc) else character(0)
if (!file.exists(out)) writeLines("hour_utc,site,hpbl_m,grid_lat,grid_lon", out)
todo <- hrs[!fmt(hrs) %in% done]; cat(sprintf("shard %d/%d: %d hours, %d to fetch\n", SH, NS, length(hrs), length(todo)))
Sys.setenv(PYTHONIOENCODING = "utf-8", LANG = "en_US.UTF-8", LC_ALL = "en_US.UTF-8")
use_virtualenv("r-reticulate", required = TRUE)
py_run_string("
import numpy as np, warnings
warnings.filterwarnings('ignore')
from herbie import Herbie
_idx = None
def hpbl_at(hs, lats, lons):
    global _idx
    H = Herbie(hs, model='hrrr', product='sfc', fxx=0, verbose=False)
    ds = H.xarray(':HPBL:', remove_grib=True)
    if isinstance(ds, list): ds = ds[0]
    v = [x for x in ds.data_vars if x.lower() in ('blh', 'hpbl')][0]
    if _idx is None:
        la, lo = ds.latitude.values, ds.longitude.values; lo = np.where(lo > 180, lo - 360, lo); _idx = []
        for a, b in zip(lats, lons):
            j = np.unravel_index(np.argmin((la - a)**2 + ((lo - b)*np.cos(np.radians(a)))**2), la.shape); _idx.append((j, float(la[j]), float(lo[j])))
    arr = ds[v].values
    return [[float(arr[j]), g1, g2] for (j, g1, g2) in _idx]
")
t0 <- Sys.time()
for (k in seq_along(todo)) { hs <- fmt(todo[k])
  r <- tryCatch(py$hpbl_at(hs, PTS$lat, PTS$lon), error = function(e) { message("fail ", hs, " ", substr(conditionMessage(e), 1, 120)); NULL })
  if (!is.null(r)) { m <- do.call(rbind, lapply(r, unlist))
    fwrite(data.table(hour_utc = hs, site = PTS$site, hpbl_m = round(m[, 1], 1), grid_lat = round(m[, 2], 4), grid_lon = round(m[, 3], 4)), out, append = TRUE) }
  if (k %% 100 == 0) cat(sprintf("shard %d: %d/%d, %.0f min\n", SH, k, length(todo), as.numeric(difftime(Sys.time(), t0, units = "mins")))) }
cat(sprintf("shard %d done: %d hours fetched in %.0f min\n", SH, length(todo), as.numeric(difftime(Sys.time(), t0, units = "mins"))))
