# Settings for the Denver mobile plume pipeline. Every script sources this file.
# Paths can be overridden from the terminal, e.g.
#   PLUME_DATA_DIR=/path/to/Methane_Raw_Data Rscript scripts/01_read_raw.R

suppressPackageStartupMessages(suppressWarnings(library(data.table)))

env <- function(name, default) { v <- Sys.getenv(name, ""); if (nzchar(v)) v else default }

# ---- Paths ----
data_dir    <- path.expand(env("PLUME_DATA_DIR", "~/Downloads/Methane_Raw_Data"))
licor_file  <- file.path(data_dir, "Fri_Oct31_morning/TG10-01156-2025-10-06T080000_Fullstudy.data")
out_dir     <- path.expand(env("PLUME_OUT_DIR", file.path(data_dir, "plume_outputs")))
work_dir    <- file.path(out_dir, "work")      # intermediate .rds files passed between scripts
fig_dir     <- file.path(out_dir, "figures")
# GRA2PES v2.0beta prior on the 4-km grid (July 2023, from the Paper 2 inversion).
# Set PLUME_GRA2PES=none to skip the inventory overlay.
gra2pes_rds <- path.expand(env("PLUME_GRA2PES",
                               "~/Methane_AMMBEC/inversion_outputs/prior_gra2pes_v2.0beta.rds"))
local_tz    <- "America/Denver"

# ---- Timing ----
bump_licor_s        <- c(10, 8, 7, 8, 7)  # LI-COR bump tests (s)
aeris_inlet_delay_s <- 5     # Aeris clock is on GPS time; inlet delay 0-9 s (script 02 check)
max_lag_s           <- 600   # LI-COR vs Aeris search window (the LI-COR clock is minutes off)
hp_window_s         <- 121   # high-pass window before correlating
run_gps_check       <- as.logical(env("PLUME_GPS_CHECK", "TRUE"))  # ~1 min

# ---- GPS ----
nmea_max_gap_s <- 5    # interpolate COM GPS over gaps up to this
gpx_max_gap_s  <- 60   # phone GPX points are sparser

# ---- Background and plumes ----
# Background timescale (s). 60 s since 30 Sep 2026: with 300 s, 31% of driving time was flagged as
# plume; 60 s halves that and keeps 96% of the strong robust plumes (tools/segmentation_sensitivity.R).
bg_block_s        <- as.numeric(env("PLUME_BG_BLOCK_S", "60"))
bg_quantile       <- 0.05
ch4_min_enh_ppb   <- as.numeric(env("PLUME_THRESHOLD_PPB", "100"))   # plume threshold floor (ppb above background)
ch4_n_sigma       <- 5
plume_min_dur_s   <- 3
plume_gap_merge_s <- 5
plume_pad_s       <- 10
plume_min_points  <- 8
base_radius_m     <- 300   # plumes this close to where drives start/end are flagged near_base

# ---- Source heuristics ----
denver_gas_c2c1 <- 0.13    # PSCo Denver delivered gas: 2025 average 0.131 (2024: 0.11)
c2_bio_max      <- 0.01    # C2H6:CH4 below this -> biogenic
c2_thermo_min   <- 0.04    # C2H6:CH4 above this -> thermogenic
c2_max_ci_width <- 0.10    # wider 95% interval -> "Unresolved"
co2_min_range   <- 10      # ppm (p95 - p5 in plume) for CO2 to count as enhanced
co2_min_r       <- 0.7     # CH4-CO2 correlation for CO2 to count as co-emitted
ch4co2_combustion_max <- 20   # ppb/ppm: vehicles ~0.1-1, gas appliances/engines up to ~20
ch4co2_biogas_min     <- 200  # ppb/ppm: landfill gas / digester ~1000

# ---- Persistence ----
site_diameter_m  <- 200   # plumes within this distance of each other form one site
pass_radius_m    <- 100   # the car "passed" a site when the track came this close
pass_gap_s       <- 180   # a new pass starts after this long away from the site
persist_min_days <- 3     # persistent: detected on at least this many days ...
persist_min_rate <- 0.5   # ... and on at least this share of passes
recur_min_days   <- 2     # recurring: detected on at least this many days

# ---- Source regimes (steps 08a-08f, 09) ----
cell_size_m       <- 100    # road cells for sampling effort
peak_match_s      <- 10     # a plume peak counts for a cell pass if within this many seconds of it
repeat_min_passes <- 3      # "repeated-sampling" cells: at least this many passes ...
repeat_min_days   <- 3      # ... on at least this many days
endmember_denver  <- c(0.10, 0.15)   # C2H6:CH4, PSCo Denver delivered gas, monthly range 2023-2025
endmember_djb     <- c(0.065, 0.10)  # DJ Basin gas (Paper 1 endmember review)
ratio_se_floor    <- 0.002  # added in quadrature to each plume's C2H6:CH4 SE
n_mc              <- 4000   # Monte Carlo draws for fossil fractions
site_min_plumes   <- 2      # resolved plumes a site needs to enter the repeatability model
n_boot            <- 500    # site bootstrap for the variance components
h2o_co2_liquid_max <- 1.4   # dH2O:dCO2 below this: gasoline/diesel combustion (~1.0-1.2)
h2o_co2_gas_min    <- 1.7   # above this: natural-gas combustion (~2.0)

# ---- Wind (step 08e) ----
# Preferred: a standardized CSV from HRRR point extraction or local (e.g. CDPHE) stations with
# columns datetime_utc, lat, lon, wind_speed (m/s), wind_direction (deg, from), source.
# Fallback: hourly airport observations downloaded from the Iowa Environmental Mesonet.
wind_file         <- env("PLUME_WIND_FILE", "")          # "" = none
wind_iem_stations <- c("DEN", "APA", "BJC", "BKF")      # Denver Intl, Centennial, Rocky Mtn Metro, Buckley
wind_max_gap_h    <- 2      # do not interpolate wind across longer gaps

# ---- Named major sources (Paper 2 config.R; Metro WWTP location is approximate) ----
major_sources <- data.table(
  name  = c("Denver Arapahoe Disposal Site (landfill)", "Tower Road landfill",
            "Metro Water Recovery (Hite WWTP)", "Suncor refinery", "Cherokee power station"),
  short = c("DADS", "Tower Rd", "Metro WWTP", "Suncor", "Cherokee"),
  type  = c("landfill", "landfill", "wastewater", "refinery", "power plant"),
  lat   = c(39.6592, 39.8364, 39.812, 39.802, 39.8074),
  lon   = c(-104.692, -104.759, -104.955, -104.945, -104.9639))

# ---- Outputs ----
write_merged_csv <- TRUE   # merged_1hz.csv is ~60 MB

for (d in c(out_dir, work_dir, fig_dir)) dir.create(d, showWarnings = FALSE, recursive = TRUE)
