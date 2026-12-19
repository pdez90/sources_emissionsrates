# 01  Read the raw LI-COR, Aeris and GPS files.
#     In:  Methane_Raw_Data (drive folders)
#     Out: work/raw.rds  (lic, ae, drives, gps)
# Run from the plume_pipeline folder:  Rscript scripts/01_read_raw.R

source("config.R"); source("R/functions.R")
t0 <- Sys.time()

say("LI-COR: %s", basename(licor_file))
lic <- read_licor(licor_file)
say("  %d seconds, %s to %s UTC", nrow(lic),
    format(as.POSIXct(min(lic$sec), origin = "1970-01-01", tz = "UTC")),
    format(as.POSIXct(max(lic$sec), origin = "1970-01-01", tz = "UTC")))

aeris_files <- list.files(data_dir, "^Ultra.*\\.txt$", recursive = TRUE, full.names = TRUE)
aeris_files <- aeris_files[!grepl("Eng|spectralite", aeris_files)]
aeris_files <- aeris_files[!duplicated(basename(aeris_files))]   # some folders hold copies
say("Aeris: %d files", length(aeris_files))
ae <- read_aeris(aeris_files)

drives <- ae[, .(start = min(sec), end = max(sec), folder = folder[1]), by = drive_file][order(start)]
drives[, drive := folder]
drives[, start_local := format(as.POSIXct(start, origin = "1970-01-01", tz = "UTC"),
                               tz = local_tz, "%a %b %d %H:%M")]
ae <- merge(ae, drives[, .(drive_file, drive)], by = "drive_file")
print(drives[, .(drive, start_local, hours = round((end - start) / 3600, 2))], nrows = 100)

com_files <- list.files(data_dir, "^COM.*\\.txt$", recursive = TRUE, full.names = TRUE)
say("GPS: %d COM files (NMEA)", length(com_files))
gps <- fill_1hz(rbindlist(lapply(com_files, read_nmea)), nmea_max_gap_s)[, src := "COM"]
gpx_files <- list.files(data_dir, "\\.gpx$", recursive = TRUE, full.names = TRUE)
gpx <- rbindlist(lapply(gpx_files, read_gpx))
if (nrow(gpx)) {
  gpx <- fill_1hz(gpx, gpx_max_gap_s)
  gpx[, speed_kmh := c(NA, haversine_m(lat[-.N], lon[-.N], lat[-1], lon[-1])) * 3.6]
  gpx[, src := "GPX"]
  gps <- rbind(gps, gpx[!sec %in% gps$sec], fill = TRUE)
}
setkey(gps, sec)
say("  %d GPS seconds (%d COM, %d GPX from %d files)", nrow(gps), sum(gps$src == "COM"),
    sum(gps$src == "GPX"), length(gpx_files))

saveRDS(list(lic = lic, ae = ae, drives = drives, gps = gps), work_path("raw.rds"))
say("Wrote %s (%.1f min)", work_path("raw.rds"), as.numeric(difftime(Sys.time(), t0, units = "mins")))
