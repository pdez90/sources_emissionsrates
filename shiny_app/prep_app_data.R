# Builds the data for the Shiny app (shiny_app/data/*.rds) from the pipeline outputs.
# Run from the repo root after run_all.sh:  Rscript shiny_app/prep_app_data.R
# shiny_app/data/ (full, git-ignored) holds the Onterris native 5-min data and the CDPHE 1-Hz mobile record, which are
# not public. shiny_app/public_data/ (committed) leaves them out; the app uses data/ when present, else public_data/.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), ".."))
source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(REPO, "shiny_app", "data"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
sv <- function(x, f) { saveRDS(x, file.path(OUT, f), compress = "xz"); cat(sprintf("%-28s %6.1f MB\n", f, file.size(file.path(OUT, f))/1e6)) }
rd <- function(f) { p <- file.path(RESULTS, f); if (file.exists(p)) fread(p) else NULL }
P <- load_panel(gases = TRUE)
# ---- sites, sources ----
st <- data.table(site = names(ALL_SITES), lat = sapply(ALL_SITES, `[`, 1), lon = sapply(ALL_SITES, `[`, 2))
st[, instrument := fifelse(site == "BIRCH", "Teledyne T101 (CDPHE reference)", fifelse(site %in% T101_SITES, "Teledyne T101 from 2025 (original sensor before)", "Original low-cost sensor"))]
st[, decommissioned := site %in% c("CM3", "CM4", "CM5", "CM9")]
sk <- c("HiteMain", "HiteNorth", "Suncor", "Trumbull", "DenverRoofing")      # modelled H2S sources (P66 reports no H2S)
src <- data.table(src_id = sk, source = c("Hite (main)", "Hite (north)", "Suncor refinery", "Trumbull asphalt plant (Owens Corning)",
  "Denver roofing plant (Owens Corning)"), lat = sapply(SOURCES[sk], `[`, 1), lon = sapply(SOURCES[sk], `[`, 2),
  where = c("Centre of the plant's main area (OpenStreetMap outline, 52 ha)", "Centre of the plant's north area (OpenStreetMap outline, 14 ha)",
            "EPA TRI facility coordinate", "EPA NEI 2020 facility coordinate", "EPA NEI 2020 facility coordinate"))
fac <- if (file.exists(file.path(REPO, "data", "reference", "facilities_nearby.csv"))) fread(file.path(REPO, "data", "reference", "facilities_nearby.csv")) else NULL
sv(list(sites = st, sources = src, species = SPECIES_INFO, gain = CCND_GAIN, t101_start = T101_START, facilities = fac), "meta.rds")
# ---- CCND published: hourly values (the 1-h means on the hour) for all species; 5-min for H2S ----
hh <- which(as.integer(format(P$t, "%M", tz = TZ_MST)) == 0)
H <- list(t = P$t[hh]); for (k in SPECIES_INFO$sp) if (!is.null(P[[k]])) H[[k]] <- round(P[[k]][hh, , drop = FALSE], 4)
H$ws <- round(sqrt(P$u[hh, ]^2 + P$v[hh, ]^2), 2); H$wd <- round(wind_from(P$u[hh, ], P$v[hh, ]), 0)
sv(H, "ccnd_hourly.rds"); sv(list(t = P$t, h2s = round(P$h2s, 3)), "ccnd_h2s_5min.rds")
# ---- regional transport wind (CM8 x 1/0.37, 1-h smoothed) for the whole record ----
W <- regional_wind(P, P$t); sv(list(t = P$t, u = round(W$U, 2), v = round(W$V, 2)), "wind_regional.rds")
# ---- native 5-min (Onterris; private) ----
if (file.exists(file.path(PROCESSED, "ccnd_native_5min.csv.gz"))) { N <- load_native(); for (k in setdiff(names(N), "t")) N[[k]] <- round(N[[k]], 3); sv(N, "ccnd_native5.rds") }
# ---- Birch Street 1-min ----
b1 <- birch_load_1min(); sv(b1[, .(t, h2s = round(h2s, 3), ws = round(ws, 2), wd = round(wind_from(u, v), 0))], "birch_1min.rds")
# ---- events ----
ev <- list()
for (nm in c("q4_2025", "2025")) { e <- rd(if (nm == "q4_2025") "q4_2025_events.csv" else "events_2025.csv"); s <- rd(if (nm == "q4_2025") "q4_2025_event_sites.csv" else "event_sites_2025.csv")
  if (is.null(e)) next
  mst <- function(x) as.POSIXct(if (inherits(x, "POSIXct")) format(x, "%Y-%m-%d %H:%M:%S", tz = "UTC") else as.character(x), tz = TZ_MST)  # fread reads MST wall clock as UTC
  e[, `:=`(t0 = mst(t0), t1 = mst(t1))]; s[, tpeak := mst(tpeak)]
  ev[[nm]] <- list(events = e, sites = s) }
sv(ev, "events.rds")
# ---- results tables ----
R <- list(estimates = rd("estimates.csv"), key = load_keys(), multipollutant = rd("multipollutant_vs_inventories.csv"), plume_chem = rd("plume_chemistry_2025.csv"),
          plume_chem_q = rd("plume_chemistry_2025_by_quarter.csv"), traffic = rd("h2s_traffic_screen_2025.csv"), scan = rd("unknown_source_grid_scan_2025.csv"),
          roses = rd("unknown_source_residual_roses_2025.csv"), desc_site = rd("descriptive_ccnd_by_site_year.csv"), desc_net = rd("descriptive_ccnd_network_by_year.csv"),
          desc_mobile = rd("descriptive_mobile_by_year.csv"), mobile_cmp = rd("mobile_vs_ccnd_passes.csv"), mobile_site = rd("mobile_vs_ccnd_by_site.csv"),
          bottomup = fread(file.path(REPO, "data", "reference", "bottomup_inventory.csv")))
sv(R, "results.rds")
# ---- mobile labs (CDPHE; private): 1 Hz inside the study box, passes, 200 m grid ----
if (file.exists(RAW_MOBILE)) {
  M <- mobile_load(); M <- copy(M[in_bbox(Latitude, Longitude)])
  setnames(M, c("Latitude", "Longitude", unname(MOBILE_SPECIES)), c("lat", "lon", names(MOBILE_SPECIES)))
  for (k in names(MOBILE_SPECIES)) M[[k]] <- round(M[[k]], 2); M[, `:=`(lat = round(lat, 5), lon = round(lon, 5))]
  M[, day := as.Date(format(t, "%Y-%m-%d", tz = TZ_MST))]; sv(M, "mobile_1hz.rds")
  sv(list(passes = rd("mobile_passes.csv"), grid = rd("mobile_grid200m_means.csv")), "mobile_summary.rds")
} else message("mobile file not found (EMIS_RAW_MOBILE): mobile pages will be empty")
# public build (committed; used by the deployed app): everything except the Onterris native 5-min data and the
# CDPHE mobile record (1 Hz, passes, 200 m grid). Summary tables of the mobile comparison stay in results.rds.
PUB <- file.path(REPO, "shiny_app", "public_data"); dir.create(PUB, showWarnings = FALSE)
for (f in c("meta.rds", "ccnd_hourly.rds", "ccnd_h2s_5min.rds", "wind_regional.rds", "birch_1min.rds", "events.rds", "results.rds"))
  file.copy(file.path(OUT, f), file.path(PUB, f), overwrite = TRUE)
cat("done ->", OUT, "(private) and", PUB, "(public)\n")
source(file.path(REPO, "shiny_app", "prep_findings.R"))
