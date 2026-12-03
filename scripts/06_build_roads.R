# Step 6: highway / arterial line sources (TIGER S1100 / S1200 within the study box) -> data/processed/road_points.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
if (!file.exists(RAW_ROADS)) { message("roads file not found (EMIS_RAW_ROADS); using the committed data/processed/road_points.csv"); quit(save = "no") }
d <- road_points_build(); print(d[, .(points = .N, km = km_total[1]), by = group])
