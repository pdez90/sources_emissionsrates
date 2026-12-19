# 06  Write merged_1hz.csv, the 1-Hz car record read by step 71 of the main pipeline (R/methane_common.R, CAR_1HZ_FILE).
#     Written for this repo: the pipeline's own 06_outputs.R also needs steps 04-05 (GRA2PES prior); this writes the
#     same file with the same columns as 06_outputs.R does.
#     In:  work/plumes.rds   Out: <out_dir>/merged_1hz.csv

source("config.R"); source("R/functions.R")
m <- need("plumes.rds", "scripts/03_plumes.R")$m
fwrite(m[, .(drive, time_utc, time_local, lat, lon, speed_kmh, ch4_licor, ch4_aeris, c2h6, co2, h2o,
             d_ch4, d_c2h6, d_co2, plume_id)], file.path(out_dir, "merged_1hz.csv"))
say("Wrote %s (%d rows)", file.path(out_dir, "merged_1hz.csv"), nrow(m))
