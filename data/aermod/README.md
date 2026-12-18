# AERMOD inputs and dated unit-emission footprints (step 127; added 2026-12-18)

AERMOD gives an independent dispersion model for the Hite, Suncor and P66 footprints at the ten CCND monitors (steps 52,
56, 63, 78, 86, 87, 88). These files were first built in a separate package (`../aermod_package`, Sep 2026). They are
now in the repo so the footprints can be rebuilt with the corrected, dated analyser positions.

| File | What |
|---|---|
| `aermod_<MET>_<YEAR>.inp` | AERMOD runstreams for met = CM8 or CM10 on-site wind and year 2024 or 2025. Source groups HMAIN (main Hite outline, OSM way 851439381) and HNORTH (north outline, way 1482663200) are 75 m ground-level area cells at 3 m; SUNCOR (39.8033, −104.9456, 20 m, σy0 100 m, σz0 10 m) and P66 (39.7967, −104.9424, 5 m, σy0 50 m, σz0 5 m) are volume sources. Each group emits 1 g/s. URBANOPT population 2,900,000, flat terrain, flagpole 3 m. The 2025 files have 13 receptors: the 10 original ones plus the new CM2, CM9 and CM10 analyser positions. The 2024 files have the original 10. |
| `met/hite_<MET>_<YEAR>.sfc`, `.pfl` | AERMET v26135 output. On-site hourly wind from CM8 or CM10 (anemometer height assumed 3 m). Surface data from Denver International ISHD 725650-03017. Upper air from North Platte, NE, IGRA USM00072562, because the Denver sounding is not in IGRA after 2022. Surface characteristics: one sector, albedo 0.18, Bowen ratio 1.0, roughness 0.4 m. |
| `receptors_ccnd.csv` | Receptor positions with validity dates, in UTM 13N. CM2 and CM10 analysers moved on 2025-01-01 and CM9 on 2025-03-13 (Onterris, 18 Dec 2026; see `data/reference/ccnd_site_history.csv`). |
| `aermod_footprints.csv.gz` | Output of `scripts/127_aermod_footprints.R`. Columns: met, year, group, site, date_mst_hour_ending (YYMMDDHH), conc_ug_m3_per_gps. In every hour each site is taken at the analyser position valid then. |

**Executable (not in git).** AERMOD version 26135, compiled from the EPA SCRAM source
(https://gaftp.epa.gov/Air/aqmg/SCRAM/models/preferred/aermod/aermod_source.zip) with gfortran at `-O2`. The build steps are in
`../aermod_package/run_all.sh`. Set `AERMOD_EXE` to the binary. The default is `../aermod_package/bin/aermod`, the macOS x86_64 build.

**Builds compared.** The original runs used a Linux gfortran 11 build, which reproduces 8 EPA AERMOD test cases (max relative
difference 1.9e-4). On 2026-12-18 the macOS build reran all four met-years. At the 10 original receptors it reproduced the
Linux POSTFILEs exactly (max absolute difference 0, every hour and group). AERMET was not rerun: the SFC/PFL files here are
the Linux AERMET output.

Run: `AERMOD_EXE=/path/to/aermod Rscript scripts/127_aermod_footprints.R`. This takes about 5 min with the four met-years in parallel.
