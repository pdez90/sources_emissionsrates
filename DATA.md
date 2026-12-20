# Raw data provenance

## CCND community network (CM1–CM10)
- Quarterly Excel workbooks, Q3 2021 – Q4 2025, from the CCND program site's sensor-reports section.
- Gas sheets (H2S, NO2, SO2, CO, tVOC, BTEX) are 1-h rolling averages at 5-min stamps. Sheet names vary by year: "H2S", "H2S 1-hr", "H2S 1-Hour", "H2S-1hr".
- The WS (mph) and WD (deg) sheets are 1-min data.
- The Info sheet says "All data is collected in MST or MDT, as applicable".
- Instruments:
  - Through 2024, all sites: SensIT RAMP with an ENVEA Cairsens H2S/CH4S cell. Per the QAPP: detection limit 10 ppb, quantification limit 20 ppb, uncertainty ±30%.
  - From Q1 2025, CM1, CM2, CM6, CM7, CM8 and CM10: a Teledyne T101 measuring H2S and SO2 in alternating 10-min cycles (Onterris, Nov 2026).
  - CM3, CM4, CM5 and CM9 keep the original sensors and were decommissioned on 2026-01-01.
- No O3 is measured, and no interference or temperature/RH correction is applied (Onterris).
- Issues fixed in `R/ccnd_io.R`:
  - Q4 2023 wind Date/Time conflict;
  - Q1 2024 wind in UTC;
  - Q1 2025 wind AM/PM lost;
  - Q3 2021 wind stamps collapsing to midnight from 2021-09-04 22:02 (those rows dropped).
- Issues not fixed (data excluded or flagged):
  - CM8 Q1 2025;
  - a processing step change between 2024 and 2025;
  - no SO2 sheet in Q3–Q4 2023.

## CCND native 5-min data (Onterris, Nov 2026)
- Files: `2024 Historical Data.xlsx` and `2025 Historical Data.xlsx`, supplied by Antonios Tasoglou (Onterris) on request. Expected in `../ccnd_native_5min/`.
- Layout: one sheet per quarter; Date/Time (local wall clock, end of the 5-min interval), then CO (ppm), NO2, H2S and SO2 (ppb) for CM1–CM10.
- These are the 5-min values before the 1-h rolling average. Negatives are invalidated, not floored.
- QA flags have not been provided yet.
- Onterris has since corrected the public Q1 2024 dataset and is updating Q4 2023.

## CDPHE MT GOAT, Adams County Birch Street (39.82811, −104.93644)
- Source: the CDPHE air toxics repository, "Stationary Community Air Toxics Monitoring for HB21-1189 — MT GOAT Adams County Birch Street Site". The quarterly data packets are Google Drive zips (2025Q4, 2026Q1, 2026Q2).
- Format: AQDx v3 weekly CSVs at 1 s, fixed MST.
- H2S: Teledyne T101 UV fluorescence, MDL 0.4 ppb. Zero every 6 h (10 min); bump test at ~600 ppb daily.
- Met: MaxiMet GMX501. Wind speed is in mph (unit code 012).
- Clock issue: H2S stamps before 2025-10-24 01:45:26 MST are 6 h early (fixed in `R/birch_io.R`).

## NOAA ISD, Denver International Airport (USAF 725650, WBAN 03017)
- Standard ISD fixed-width files, 2024–2025, FM-15 reports.
- The 2025 file ends 2025-08-26, when it was downloaded.

## CDPHE mobile laboratories (CAT / EMU vans)
- `mobile.RData`, data frame `df_out`: 2,555,285 rows at 1 Hz, Feb 2023 to Jun 2025; `date` is a fixed-MST wall clock.
- Species used: H2S, benzene, toluene, xylenes, trimethylbenzene, HCN (ppb). H2S reads in 0.5-1 ppb steps.
- Not committed (CDPHE data shared for this project). Step 41 pairs passes within 300 m of each fixed site.

## TIGER roads
- `all_colorado_roads.RData` (sf; LINEARID, FULLNAME, RTTYP, MTFCC). Step 06 keeps S1100 (primary) and S1200
  (secondary) lines inside lon -105.00 to -104.86, lat 39.76 to 39.87 and samples them every 150 m ->
  `data/processed/road_points.csv` (committed). Divided highways appear as two lines.

## Bottom-up inventories
- NEI 2020 point inventory (FF10), `data/external/nei2020_adams_denver.csv` (5.9 MB, committed; public EPA data): the
  header row and every Adams (08001) and Denver (08031) County row of the EPA 2020 NEI nonEGU point file used by the 2020ha2
  modeling platform (`nonegu_2020NEI_POINT_20230128_stack_update_17apr2023_v2.csv`, #INVENTORY_VERSION=General Purpose
  Release, created 28 Jan 2023), unchanged (checked byte for byte, 19 Dec 2026). Rebuild:
  `grep -E '^(country_cd|"US","08001|"US","08031)' <FF10 file>`. Used by steps 07 and 134 (EMIS_RAW_NEI overrides).
  Facilities used: Suncor Energy - Denver Refinery, Phillips 66 Pipeline - Denver Terminal, Metro Wastewater Reclamation
  Dist/Trigen, Sinclair - Denver Products Terminal. Short tons x 0.90718.
- CDPHE HB22-1244 toxic air contaminant report CY2024 (`TAC_Rpt_Data_2024__1-1-2026.xlsx`), AIRS 001-0003 (Suncor),
  001-0015 (P66), 001-0097 (Hite and ENGIE cogeneration). Pounds x 0.000453592.
- Summary: `data/reference/bottomup_inventory.csv` (step 07).

## AMMBEC car survey, October 2025 (methane steps 71-72)
- `merged_1hz.csv` from the AMMBEC car pipeline (plume_outputs): 1 Hz LI-COR CH4 and Aeris CH4/C2H6, GPS, `d_ch4`/`d_c2h6`
  (excess over the pipeline's rolling baseline); 34 drives, 2025-10-08 to 2025-10-31, 15 of them within 3 km of Hite. `time_utc` is ISO UTC.
- Location: `CAR_1HZ_FILE` (default `~/Downloads/Methane_Raw_Data/plume_outputs/merged_1hz.csv`). Not committed; only aggregates
  (per-transect flux rows, counts by drive and position class) go to `results/methane/`.

## Carbon Mapper scenes (methane step 70)
- `data/external/carbonmapper/hite_scenes.json` (~75 kB, committed): the methane scenes from Carbon Mapper's public STAC API
  (api.carbonmapper.org) whose footprint contains a Hite part or the old Hite point, with date, instrument, cloud cover, and the
  scene probability-of-detection summary (`cm:pod`). Cut from the pages saved on 2026-12-16 by the satellite cross-checks
  (Methane_AMMBEC/satellite, step 05); rebuild with `METHANE_CM_REBUILD=1` and `METHANE_CM_STAC_DIR`. Carbon Mapper data are
  published under CC BY 4.0; cite Carbon Mapper.

## Bottom-up inputs (methane step 73)
- `data/reference/methane_hite_bottomup_inputs.csv`: Hite flow, population served, biogas production (public plant profile),
  assumed influent BOD, and emission factors (IPCC 2006/2019, Moore et al. 2023, Scheutz & Fredenslund 2019), each with its source.

## AERMOD (step 127; added 2026-12-18)
- Inputs (runstreams, AERMET SFC/PFL, dated receptors) and the footprints are committed in `data/aermod/`; see `data/aermod/README.md`.
- The AERMOD v26135 executable is not committed. Build it from the EPA SCRAM source and point `AERMOD_EXE` at it.
- Footprints use the dated analyser positions: CM2 and CM10 from 2025-01-01, CM9 from 2025-03-13.

## Suncor tanks, Method 325 samplers and vans (step 124; added 2026-12-20)

- `data/reference/suncor_method325_samples.csv`: two-week passive benzene samples, 2018-2026 (3,597 rows), from the facility's
  public Method 325 reports: EPA WebFIRE for 2022 Q3-2025 Q4, the Environmental Integrity Project's copies for the other periods
  (`source` column). Built by `suncor/scripts/07` and `12` on branch `suncor-import-fixes`.
- `data/reference/suncor_osm_tanks.json`, `suncor_tank_clusters_osm.csv`: OpenStreetMap storage tanks (ODbL) and the hulls of the
  tank clusters near the south fence. No source gives coordinates for individual named tanks. T70/T75 and T777/T778 are placed
  approximately, from the wording of Suncor's 2021 stormwater management plan; the findings are from the 2 July 2024 EPA/CDPHE
  Notice of Violation.
- CDPHE mobile-laboratory 1-Hz record, 288 days (`MOBILE_EXT_RDATA`, default `~/Downloads/Suncor/mobile_ext/mobile_ext.RData`):
  not in the repository; step 124 writes day-paired summaries and 50-m cells with at least 5 days.

## NOAA weather for AERMOD (step 138; downloaded 2026-12-20)

- Denver International hourly surface weather, GHCNh station USW00003017, 2024 and 2025. It replaces the ISD file 725650-03017, which
  NOAA ended on 29 August 2025.
- IGRA v2 soundings (period of record): Dodge City USM00072451 is used. Denver 72469, Grand Junction 72476, North Platte 72562,
  Riverton 72672, Rapid City 72662, Albuquerque 72365 and Salt Lake City 72572 were downloaded to choose the station. Dodge City is the nearest of
  them with a morning (12Z) launch on at least 90% of days in every month of 2024 and 2025.
- URLs, download dates, sizes and SHA-256 checksums: `data/reference/noaa_downloads.csv`. The files (about 750 MB) are not committed;
  `NOAA_DOWNLOAD=1 Rscript scripts/138_aermet_noaa_weather.R` fetches any that are missing.
