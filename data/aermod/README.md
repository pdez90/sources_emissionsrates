# AERMOD inputs and dated unit-emission footprints (step 127; added 2026-12-18)

AERMOD gives an independent dispersion model for the Hite, Suncor and P66 footprints at the ten CCND monitors (steps 52,
56, 63, 78, 86, 87, 88). These files were first built in a separate package (`../aermod_package`, Sep 2026). They are
now in the repo so the footprints can be rebuilt with the corrected, dated analyser positions.

| File | What |
|---|---|
| `aermod_<MET>_<YEAR>.inp` | AERMOD runstreams for met = CM8 or CM10 on-site wind and year 2024 or 2025. Source groups HMAIN (main Hite outline, OSM way 851439381) and HNORTH (north outline, way 1482663200) are 75 m ground-level area cells at 3 m; SUNCOR (39.8033, −104.9456, 20 m, σy0 100 m, σz0 10 m) and P66 (39.7967, −104.9424, 5 m, σy0 50 m, σz0 5 m) are volume sources. Each group emits 1 g/s. URBANOPT population 2,900,000, flat terrain, flagpole 3 m. The 2025 files have 13 receptors: the 10 original ones plus the new CM2, CM9 and CM10 analyser positions. The 2024 files have the original 10. |
| `met/hite_<MET>_<YEAR>.sfc`, `.pfl` | AERMET v26135 output. On-site hourly wind from CM8 or CM10 (anemometer height assumed 3 m). Surface data from Denver International, GHCNh USW00003017. Upper air from Dodge City, KS, IGRA USM00072451. Built by `scripts/138_aermet_noaa_weather.R`, which also records how the sounding station was chosen. Surface characteristics: one sector, albedo 0.18, Bowen ratio 1.0, roughness 0.4 m. |
| `receptors_ccnd.csv` | Receptor positions with validity dates, in UTM 13N. CM2 and CM10 analysers moved on 2025-01-01 and CM9 on 2025-03-13 (Onterris, 18 Dec 2026; see `data/reference/ccnd_site_history.csv`). |
| `aermod_footprints.csv.gz` | Output of `scripts/127_aermod_footprints.R`. Columns: met, year, group, site, date_mst_hour_ending (YYMMDDHH), conc_ug_m3_per_gps. In every hour each site is taken at the analyser position valid then. |

**Weather files rebuilt on 20 Dec 2026 (step 138).** The first 2025 files used the ISD hourly file for Denver, which NOAA ended on
29 August 2025, and North Platte soundings, where morning launches almost stopped in early May 2025. AERMOD could not compute 4,609
(CM8 wind) and 4,666 (CM10 wind) of the 8,760 hours of 2025 and wrote 0 for them; the repository read those zeros as real. The files
here use NOAA's successor to ISD (GHCNh, read directly by AERMET v26135) and Dodge City soundings, for 2024 and 2025 alike, and step
127 sets hours AERMOD cannot compute to NA. Denver itself has had no soundings since July 2022. Counts by month, the station
choice and the met differences are in `results/aermod_weather/`; URLs, dates and checksums in `data/reference/noaa_downloads.csv`.

| File | What |
|---|---|
| `aermod_elevated_CM8_2025.inp`, `aermod_elevated_footprints.csv.gz` | Step 135: the 2025 CM8 run with two groups added, ELEV (Suncor's 40 SO2 stacks from the 2020 NEI) and FENCE (the fence area, 3 m), and Birch Street as a receptor. Missing hours are 0 in this file; step 135 sets them to NA when it reads it. |

**Executable (not in git).** AERMOD version 26135, compiled from the EPA SCRAM source
(https://gaftp.epa.gov/Air/aqmg/SCRAM/models/preferred/aermod/aermod_source.zip) with gfortran at `-O2`. The build steps are in
`../aermod_package/run_all.sh`. Set `AERMOD_EXE` to the binary. The default is `../aermod_package/bin/aermod`, the macOS x86_64 build.

**Builds compared.** The original runs used a Linux gfortran 11 build, which reproduces 8 EPA AERMOD test cases (max relative
difference 1.9e-4). On 2026-12-18 the macOS build reran all four met-years. At the 10 original receptors it reproduced the
Linux POSTFILEs exactly (max absolute difference 0, every hour and group). On 2026-12-20 the macOS AERMET reproduced the first Linux
CM8 2025 SFC file exactly; the SFC/PFL files here are macOS output.

Run: `AERMOD_EXE=/path/to/aermod Rscript scripts/127_aermod_footprints.R`. This takes about 5 min with the four met-years in parallel.
