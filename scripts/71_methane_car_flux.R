# Step 71: Hite CH4 emission rate from the Oct 2025 car transects (AMMBEC car survey, LI-COR CH4 + Aeris C2H6, 1 Hz), using the
# repo's own valley wind: Birch 10-min vector means, CM8 (regional, x 1/0.37) where Birch has no data. Ported from satellite steps
# 07 and 10; method in R/methane_flux.R. Primary: area-split Hite geometry, minimum wind 0.8 m/s (TRANSPORT_MIN_WS).
# Sensitivities: minimum wind 1.5 m/s (satellite step 07's default), CM8 alone, and the satellite scripts' single point.
# Input: CAR_1HZ_FILE (default ~/Downloads/Methane_Raw_Data/plume_outputs/merged_1hz.csv; not in git). Skips if absent.
# Outputs (aggregates only): results/methane/methane_car_flux_transects.csv (one row per downwind transect and variant),
#   methane_car_flux_summary.csv, methane_car_pass_status.csv. Limits: transects 1-2 km from a ~1 km plant; roads not normal to
#   the plume and may miss its edges; Q good to a factor of ~3.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
for (f in c("methane_common", "methane_flux")) source(file.path(REPO, "R", paste0(f, ".R")))
OUT <- file.path(RESULTS, "methane"); dir.create(OUT, showWarnings = FALSE)
if (!car_available()) { cat("SKIP step 71: car 1-Hz file not found at", CAR_1HZ_FILE, "(set CAR_1HZ_FILE)\n"); quit(save = "no") }

m <- car_load()
rng <- as.POSIXct(range(m$sec), origin = "1970-01-01", tz = TZ_MST)
W <- valley_wind(rng[1], rng[2])
cat(sprintf("Car: %d points, %d drives, %s to %s MST; wind: %d Birch 10-min, %d CM8 records\n", nrow(m), uniqueN(m$drive),
            format(rng[1], "%Y-%m-%d"), format(rng[2], "%Y-%m-%d"), sum(W$station == "BIRCH"), sum(W$station == "CM8R")))

V <- data.table(variant = c("split, Birch else CM8, min 0.8", "split, Birch else CM8, min 1.5", "split, CM8 alone, min 0.8",
                            "point, Birch else CM8, min 0.8", "point, Birch else CM8, min 1.5", "point, CM8 alone, min 0.8"),
                geometry = rep(c("split", "point"), each = 3), min_wind = rep(c(0.8, 1.5, 0.8), 2),
                order = rep(c("BIRCH,CM8R", "BIRCH,CM8R", "CM8R"), 2))
res <- rbindlist(lapply(seq_len(nrow(V)), function(i) {
  r <- car_flux(m, hite_geometry(V$geometry[i]), W, V$min_wind[i], strsplit(V$order[i], ",")[[1]])
  cbind(variant = V$variant[i], geometry = V$geometry[i], r) }), fill = TRUE)
fwrite(res[, .N, by = .(variant, status)], file.path(OUT, "methane_car_pass_status.csv"))
tr <- res[status == "downwind transect"][, U := round(U, 2)][, wind_from_deg := round(wind_from_deg)]
fwrite(tr[, !c("pass", "status")], file.path(OUT, "methane_car_flux_transects.csv"))
S <- tr[, car_flux_summary(.SD), by = variant]
fwrite(S, file.path(OUT, "methane_car_flux_summary.csv"))

cat("\nDownwind transects (kg CH4/h):\n")
print(tr[, .(variant, time_mst, station, U, wind_from_deg, x_mean_km, parts_crossed, y_span_km, peak_dch4_ppb, stability, Q_kg_hr,
             Q_less_stable, Q_more_stable, c2h6_ch4, other_source_upwind)], nrows = 200)
cat("\nSummary, all downwind transects (kg CH4/h):\n"); print(S[subset == "all downwind transects"])
g <- function(v, sub) S[variant == v & subset == sub]
p <- g(V$variant[1], "all downwind transects"); e <- g(V$variant[1], "ethane-free"); o <- g(V$variant[4], "ethane-free")
if (nrow(p)) record("methane_car_flux", hite_split_all_q_median_kg_hr = p$Q_median, hite_split_all_n = p$n,
                    hite_split_ethanefree_q_median_kg_hr = e$Q_median, hite_split_ethanefree_q_min_kg_hr = e$Q_min,
                    hite_split_ethanefree_q_max_kg_hr = e$Q_max, hite_split_ethanefree_n = e$n,
                    hite_point_ethanefree_q_median_kg_hr = if (nrow(o)) o$Q_median else NA)
