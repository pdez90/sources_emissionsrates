# sources_emissionsrates

Source attribution and emission-rate estimates for hydrogen sulfide (H2S) in Commerce City / north Denver, Colorado. The study area covers the Metro Water Recovery **Robert W. Hite Treatment Facility**, the **Suncor** refinery and two Owens Corning asphalt plants (the facilities in the area that report H2S). The estimates come from two networks:

- the Suncor-funded Commerce City–North Denver (**CCND**) community sensor network, 10 sites;
- the CDPHE **MT GOAT Adams County Birch Street** reference site (Teledyne T101, 1 Hz H2S);
- **native 5-min CCND data for 2024–2025**, supplied by Onterris (the network operator) in November 2026.

The code is in **R**, except the HRRR weather downloads, which use the Python package Herbie (`scripts/py/110_hrrr_hpbl_fetch.py`, and through reticulate in steps 93 and 179).

> **Status: preliminary research code.** The results below are working estimates for a manuscript in preparation. They are not peer reviewed.

## Quick start

```bash
Rscript install_packages.R        # one time: data.table, R.utils, readxl, jsonlite, caTools, nnls
./run_all.sh --from-processed     # core steps, 20 to 60 min, uses the committed data/processed files
./run_all.sh                      # the same after a rebuild from raw files; see "Raw data"
```

`scripts/99_vet.R` prints PASS/FAIL for every check and exits non-zero if any check fails. Each step can also be run on its own, for example `Rscript scripts/30_invert.R`, from any directory.

## Layout

```
R/                    library (sourced by every script)
  config.R            paths, site/source coordinates, constants (gain, wind scale, Birch clock fix)
  utils_ts.R          rolling means / centred rolling quantile (pandas semantics), binning
  ccnd_io.R           CCND workbook extraction (readxl) and harmonization -> 5-min MST panel
  ccnd_native.R       Onterris native 5-min files (2024-2025): parsing, check against the published 1-h values
  birch_io.R          MT GOAT AQDx parsing, QC flags, Birch H2S clock fix -> 1-min series
  wind.R              NOAA ISD (DEN) parsing, CCND vane QA, regional transport wind
  gaussian.R          Gaussian plume kernel (Briggs urban), footprints, centerline factor
  validate.R          Birch vs CCND: timing, gain/offset (Deming + day bootstrap), wind comparison
  detect.R            network plume detection, geometry likelihood, chemistry likelihood ratio
  invert.R            zeros-retained ratio estimator, binned NNLS, plume-conditioned estimator, bootstrap
  multipollutant.R    species table, highway line sources, descriptive statistics, mobile-lab passes, multi-source NNLS,
                      plume-chemistry emission ratios, traffic screen
  results.R           key_numbers.json, CSV writer
  methane_common.R    methane (steps 70-73): Hite geometry (area split / old point), car-survey loader, Birch/CM8 valley wind
  methane_flux.R      car-transect CH4 flux (crosswind-integrated Gaussian plume, area-split weighting)
  methane_pod.R       Carbon Mapper scene probability-of-detection (Burr fit), scene cache builder
scripts/              01-07 build data, 10 validate, 20 detect, 30 invert (H2S), 40 descriptive statistics,
                      41 mobile vs fixed sites, 42 all-species emission estimates, 43 2025 plume chemistry, 44 unknown-source scan,
                      70-74 methane at Hite (satellite detectability, car flux, car peak positions, bottom-up, benchmarks), 99 vet;
                      all other steps are listed in REPRODUCE.md
data/external/carbonmapper/hite_scenes.json  public Carbon Mapper STAC methane scenes whose footprint covers Hite (step 70)
data/processed/       compact inputs (committed); every timestamp is fixed MST (UTC-7), interval end
  ccnd_5min_h2s.csv.gz    t_mst, quarter, h2s_CM1..CM10 (ppb, as published: trailing 1-h means, floored at 0)
  ccnd_5min_wind.csv.gz   u_, v_, ws_CM1..CM10 (m/s; u,v = vector towards)
  ccnd_5min_gases.csv.gz  no2, so2, co, tvoc, benz, tol, ebz, xyl x CM1..CM10 (as published)
  ccnd_native_5min.csv.gz native 5-min h2s, so2, no2 (ppb), co (ppm) x CM1..CM10, 2024-2025 (built by step 05; NOT committed:
                          shared by Onterris on request. Without it the native checks and Part C are skipped)
  birch_1min.csv.gz       Birch H2S (ppb, clock-fixed, QC-filtered, negatives kept), u, v, ws (m/s), 2025-10 .. 2026-06
  den_hourly.csv.gz       Denver Intl. Airport hourly wind
  road_points.csv         TIGER interstates/US highways (S1100) and arterials (S1200) in the study box, sampled every 150 m
data/reference/
  bottomup_inventory.csv  NEI 2020 and CDPHE TAC CY2024 emissions for Hite, Suncor, P66, Sinclair and the two asphalt plants (metric t/yr; step 07)
  facilities_nearby.csv   EPA TRI facilities (2021-2023, all chemicals) and CDPHE TAC 2024 H2S reporters in the study box (step 08)
  methane_hite_bottomup_inputs.csv  plant size and CH4 emission factors, each with its source (step 73)
  metro_bod_history.csv             Metro system flow and BOD5 load 2015-2024, 2024 ACFR (step 74)
  hite_eia923_monthly.csv           EIA-923 plant 10180 monthly fuel use and generation, all fuel rows (step 10)
  hite_dmr_influent_bod.csv         Hite-only monthly influent BOD5 from EPA DMRs, NPDES CO0026638 (step 09)
  wwtp_methane_benchmarks.csv       measured CH4 at other wastewater plants, with sources (step 74)
  wwtp_methane_factors.csv          Moore et al. measured/inventory ratio and per-volume intensity range (step 74)
suncor/               Suncor fenceline, Method 325, CEMS and event analyses: scripts, public inputs and results (see suncor/README.md)
p66/                  Phillips 66 fenceline benzene analysis (R; see p66/README.md)
car_methane/          rebuild of the car methane 1-Hz file (see car_methane/README.md)
shiny_app/            the public website
results/              outputs (CSV + key_numbers.json)
tests/expected.json   regression targets for 99_vet.R
```

## Raw data (not committed; see DATA.md)

| Data | Default location (relative to the repo's parent folder) | Source |
|---|---|---|
| CCND quarterly workbooks | `../ccnd_network/` | CCND program website, sensor reports |
| MT GOAT Birch Street zips (`MTGOAT_AdamsCountyBirchStreetBeta_YYYYQ#.zip`) | `../cdphe_birch_st_ADCO/mtgoat/` | CDPHE air toxics repository, HB21-1189 stationary monitoring |
| NOAA ISD DEN (`725650-03017-YYYY`) | `../noaa_isd/` | NOAA NCEI ISD |
| CCND native 5-min (`2024 Historical Data.xlsx`, `2025 Historical Data.xlsx`) | `../ccnd_native_5min/` | Onterris, on request (Nov 2026) |
| CDPHE mobile labs, 1 Hz (`mobile.RData`, data frame `df_out`) | `../../Suncor/` | CDPHE (CAT/EMU vans), 2023-02 to 2025-06 |
| TIGER roads (`all_colorado_roads.RData`, sf) | `../../Suncor/` | US Census TIGER/Line |
| NEI 2020 point file (FF10), Adams and Denver County rows (committed); CDPHE TAC CY2024 workbook | `data/external/nei2020_adams_denver.csv` (`EMIS_RAW_NEI` overrides); `docs/` | EPA 2020 NEI; CDPHE HB22-1244 |
| AMMBEC car survey, Oct 2025, 1 Hz (`merged_1hz.csv`: LI-COR CH4, Aeris C2H6) | `CAR_1HZ_FILE` (default `~/Downloads/Methane_Raw_Data/plume_outputs/merged_1hz.csv`) | AMMBEC methane campaign car pipeline |

Override these locations with `EMIS_RAW_CCND`, `EMIS_RAW_BIRCH`, `EMIS_RAW_DEN`, `EMIS_RAW_NATIVE`, `EMIS_RAW_MOBILE`, `EMIS_RAW_ROADS`, `EMIS_RAW_NEI` and `EMIS_RAW_TAC`.
Steps 40-42 run from the committed files; the mobile parts of 40-41 are skipped if the mobile file is absent.

## Method summary

1. **Harmonize.**
   - Published CCND gases are trailing 1-h means of 5-min data, stamped in local time at the end of the hour, and converted here to fixed MST.
   - Onterris supplied the underlying 5-min data for 2024–2025. The trailing 1-h mean of those values reproduces the published H2S to within 0.02 ppb for 99.96% of points.
   - Onterris removes negative values as invalid, and reports zeros and positives. 91% of 2024 5-min H2S values are exactly zero (site median), against 42% in 2025.
   - The CCND wind files carry several time-stamp errors, which are fixed:
     - Q4 2023: the Date and Time columns conflict;
     - Q1 2024: stamped in UTC;
     - Q1 2025: AM/PM lost;
     - Q3 2021: stamps collapse to midnight after 2021-09-04 22:02, and those rows are dropped.
   - The Birch H2S stamps before 2025-10-24 01:45 MST are 6 h early: there is a 6.0 h gap at that point, and before it H2S lags Birch's own wind by 330 min. They are shifted.
2. **Validate against the reference.** CM4 sits 150 m from Birch.
   - CM4 lags Birch by about 10 min.
   - CM4's enhancement gain is **0.72** (Deming; day bootstrap 0.63–0.82), with a +2.6 ppb offset. The native 5-min data give **0.74** (0.69–0.81).
   - From Q1 2025, CM1, CM2, CM6, CM7, CM8 and CM10 measure H2S and SO2 with a **Teledyne T101**, the same analyzer model as Birch. CM3, CM4, CM5 and CM9 keep the original sensors and were decommissioned on 2026-01-01.
   - CCND wind speeds are about 0.37–0.48× Birch's.
   - Several CCND vanes drift or jump by 30–90° between quarters (`results/wind_qa_vs_den.csv`). CM8 is stable: −3 to −17° against DEN, and +6° against Birch.
   - **The regional wind is therefore Birch, or CM8 scaled by 1/0.37.**
3. **Detect and attribute plumes** (Q4 2025), following Patel et al. 2025 and 2026.
   - Enhancement is measured above a 6-h centred rolling 10th-percentile baseline. A plume must exceed max(3σ, 2 ppb) for at least 15 min. Plumes are merged across sites within 45 min.
   - The geometry likelihood counts both the sites that saw the plume and the sites that were downwind but silent.
   - A chemistry likelihood ratio (benzene/H2S, CO co-enhancement, NO2/H2S) is trained on plumes whose geometry is unambiguous.
   - Stagnation events (wind below 0.8 m/s, or seen at six or more sites for more than 5 h) are flagged as not plume-resolvable.
4. **Estimate emissions.**
   - *Primary: the zeros-retained ratio.* Q = Σ observed enhancement / Σ Gaussian footprint, summed over every time the site is downwind of the target source and the target dominates the modelled footprint (other sources < 0.3 × target). Downwind times with no detected plume are included as zeros.
   - **Instrument-specific gain:** enhancements from the original sensors (all sites in 2024, and CM3, CM4, CM5, CM9 in 2025) are divided by 0.70. T101 periods are not corrected (dates from `data/reference/ccnd_site_history.csv`, Onterris, 18 Dec 2026: 2025-01-01 for CM1, CM2, CM6, CM7 and CM10; 2025-04-02 for CM8; CM8 Q1 2025 is masked).
   - The result is the median over sites, with a day-block bootstrap (CM9 excluded everywhere; CM6, which reported no H2S in Q4 2025, is also excluded from the 2024-2025 estimates). Applying 0.70 everywhere is a sensitivity case (`EMIS_GAIN_SCHEME=uniform`).
   - *Sensitivities:* geometry (Hite main and north polygons, point), the gain scheme and the original-sensor gain, the dominance filter, regime, a joint binned NNLS, and the native 5-min H2S with a 15-min wind (Part C).
   - *Plume-conditioned* (Patel et al. 2026 centerline): reported as an **upper bound**. Only about 10% of Hite-downwind transport time contains a detected Hite plume, so selecting on plumes biases this estimate high, and it is unstable (heavy tail).

## Key results (t/yr; preliminary; from `results/estimates.csv`)

| Estimate | Hite WWTP | Suncor refinery | Asphalt plants |
|---|---|---|---|
| 2025, zeros-retained, transport (CM8-scaled wind) | **21.4** (18.4–23.8) | **7.7** (6.6–9.2) | 19 (14–26) |
| 2025, all hours | 15 | 7.5 | 12 |
| 2025, joint binned NNLS, transport | 14 | 3.7 | 21 |
| 2025, native 5-min H2S (sensitivity) | 22 (19–25) | 8.6 (7.2–10.3) | |
| Q4 2025, zeros-retained, transport (Birch wind) | 20 (15–26) | 10 (8–16) | |
| Q4 2025, plume-conditioned per-event median (upper bound; unstable) | ~146 | ~20 | |
| 2024 (diagnostic only; 91% of 5-min values are zero) | 5.2 | 1.8 | 2.7 |
| Reported (CDPHE HB22-1244 TAC, CY2024) | 1.9 (ENGIE cogeneration only) | 2.3 | 9.3 (5.4 + 3.9) |

Notes:

- For 2025 Hite, T101 sites alone give 16.5 t/yr and the original-sensor sites alone give 43.6 t/yr.
- The asphalt plants are 2.4-9 km from the monitors; their ratio estimate (19) equals the largest null-point value
  (5-19), so the measurements do not constrain how much they emit. They contribute little at the monitors: at 19 t/yr
  the model gives them 0.01-0.04 ppb of mean H2S enhancement per site (about 8% of the modelled source contribution
  across the network, against 59% for Hite and 33% for Suncor), above 1 ppb in <1% of transport hours, and adding them
  leaves the 2025 Hite estimate unchanged.
- The area-split geometry (main 79% / north 21%) fits better than north-only (Q4 2025 site spread 0.34 vs 0.79).
- CM9 sees a broad NNW sector that is not explained by Hite.

## Other analyses

Each analysis below has its own output folder. The current values are in `results/key_numbers.json` and
`results/manuscript_numbers.md`; the script headers give the methods, and [REPRODUCE.md](REPRODUCE.md) lists the inputs of every step.

| Analysis | Steps | Outputs |
|---|---|---|
| Other pollutants, mobile labs against fixed sites, plume chemistry | 40-43 | `results/descriptive_*.csv`, `mobile_vs_ccnd_*.csv`, `multipollutant_*.csv`, `plume_chemistry_2025*.csv` |
| Search for unmodelled H2S sources | 44, 119, 122, 123, 125 | `results/unknown_source_*.csv`, `cm9_*`, `van_near_sewer/` |
| Simulations with known emissions (fixed sites, AERMOD, mobile routes) | 50, 51, 55, 63, 67, 87, 112 | `results/osse/`, `mobile_osse/`, `peak_bias/`, `calibration/` |
| Fictitious sources, background methods, condition weighting | 64-66, 77, 137, 167 | `results/placebo/`, `background/`, `weighting/`, `estimator_selection/`, `background_treatments/` |
| Virtual monitoring campaigns | 75, 80 | `results/virtual_campaigns/`, `campaign_objectives/` |
| Refinery detection limits, ranking of the facilities, added monitors | 141, 147, 148, 151, 155, 161, 162, 165 | `results/suncor_detection/`, `scenario_test/`, `monitor_configs/`, `monitor_grid/`, `ranking/`, `zero_emission_ladder/` |
| Dispersion models and AERMOD weather | 86-88, 114, 127, 138, 139 | `results/transport_plausibility/`, `aermod_weather/`, `data/aermod/` |
| Methane at Hite (satellite detectability, car and van surveys, bottom-up) | 60, 70-74, 83, 130, 132, 171, 174 | `results/methane/`, `car_leak_algorithms/`, `methane_boundary_layer/`, `car_methane/` |
| CDPHE night mobile surveys | 69, 79, 84, 97 | `results/night_mobile/` |
| Benzene at the Suncor and Phillips 66 fencelines | 101, 103, 109, 124, 149, 158, 170, 173, `suncor/`, `p66/` | `results/benzene_*`, `suncor_tanks/`, `fenceline_boundary_layer/`, `suncor/results/`, `p66/results/` |
| Community burden and health benchmarks | 68, 99 (attributable exposure), 131, 180, 181 | `results/community_burden/`, `health_benchmarks/`, `hourly_definition/` |
| Manuscript and SI figures | 56, 136, 152, 153, 161, 168, 169, 172, 175-178 | `results/paper_figs/`, `results/si/` |

## Website (Shiny app)

`shiny_app/` is an R Shiny app for exploring the data and results: a site map, time series (published 1-h, 5-min and
native 5-min, with Birch and the regional wind), diurnal/weekday/monthly patterns and pollution roses, a plume browser
(each detected event with its upwind lines, all-site H2S, source probabilities and co-pollutants), the emission
estimates and checks, the unknown-source scan, plume chemistry against inventories, and the CDPHE mobile labs
(200 m means, single drives against the CCND sites, pass-by-pass comparison).

```
Rscript shiny_app/prep_app_data.R        # after run_all.sh; writes shiny_app/data/*.rds (~20 MB)
Rscript -e 'shiny::runApp("shiny_app")'
```

Needs the R packages shiny, bslib, plotly, DT and data.table. The prep script writes two builds:
`shiny_app/data/` (git-ignored; adds the Onterris native 5-min data and the CDPHE 1-Hz mobile record) and
`shiny_app/public_data/` (committed; everything else, with the mobile comparison as summary tables). The app uses
`data/` when it exists and `public_data/` otherwise, so a local run shows everything and the deployed copy
(Posit Connect Cloud, from this repo; `shiny_app/manifest.json` lists only `app.R` and `public_data/`) shows the
public build. Rebuild the manifest after adding R packages:
`Rscript -e 'rsconnect::writeManifest("shiny_app", appFiles = c("app.R", file.path("public_data", list.files("shiny_app/public_data"))))'`

## Source selection

A facility is modelled as an H2S source only when an emission inventory reports H2S from it. In the study box (222 NEI
2020 facilities, 35 TRI facilities), the NEI lists H2S only for Suncor (2.2 t/yr); CDPHE's TAC report for 2024 lists
Suncor (2.3), the ENGIE cogeneration plant at Hite (1.9), the Owens Corning Trumbull asphalt plant (5.4; NEI SO2 24) and
Denver roofing plant (3.9; NEI SO2 3.4), and United Asphalts (<0.01). Metro's 2025 APEN for a planned gas-treatment unit
lists ~108 t/yr of H2S in the biogas it would treat; no inventory covers process H2S from the wastewater plant itself.

| Facility | H2S reported (t/yr) | Decision |
|---|---|---|
| Hite (Metro Water Recovery) | 1.9 (TAC, cogeneration) | Modelled: study target; process H2S not inventoried |
| Suncor refinery | 2.3 (TAC), 2.2 (NEI) | Modelled |
| Trumbull asphalt plant (Owens Corning) | 5.4 (TAC) | Modelled |
| Denver roofing plant (Owens Corning) | 3.9 (TAC) | Modelled |
| Phillips 66 terminal | none | Not modelled (reports BTEX and VOC, no H2S) |
| United Asphalts | <0.01 (TAC) | Not modelled (negligible) |

The model has five source points: Hite main and north areas, Suncor, and the two asphalt plants (`ASPHALT_SPLIT`, by
reported H2S; NEI coordinates and stack heights 24 and 14 m). "Refinery" in the outputs is Suncor alone, and the
inventory comparisons for the refinery use Suncor's inventory. The plume detection (step 20) attributes events to Hite
or Suncor; asphalt-plant plumes fall in "other/local". `data/reference/bottomup_inventory.csv` (step 07) holds the
inventory values. The Suncor coordinate is its EPA TRI facility coordinate; Hite (a publicly owned treatment works) is
not in TRI.

## Main caveats

- The original-sensor gain (0.70) comes from one collocated sensor (CM4) over one quarter.
- The T101 sites are assumed to need no correction because they use the same analyzer model as Birch; they have not been collocated with Birch.
- The T101 installation dates come from Onterris (18 Dec 2026) at day resolution; times of day are not given.
- The original-sensor sites (44 t/yr) and the T101 sites (17 t/yr) still disagree for 2025 Hite. The far original-sensor sites (CM3, CM5) may also see other sources, or their gain may differ from CM4's.
- The regional-wind assumption is weakest at night and in stagnation.
- The rolling-percentile background can absorb part of broad plumes.
- P66 (no reported H2S) lies in nearly the same direction as Suncor from most sites, so any H2S it emits is counted in the Suncor estimate.
- 2024 is heavily censored (91% of 5-min H2S values are zero) and is not pooled with 2025. It is a lower bound at best.
- Null-source test (current values, step 65: fictitious sources at the same distances as Hite, rolling background): the ratio estimator assigns 4.7-17.6 t/yr of H2S to them (median 8.7, 95th percentile 17.6). Hite clears that floor; the
  refinery H2S estimate does not, so it should be presented as an upper bound. With the highway term in the dominance
  filter, 2025 Hite drops from 21 to 15 t/yr and the joint NNLS Hite from 12 to 8.2 t/yr.

## References
- Patel, M. Y. et al. (2025) Plume detection and emissions quantification potential using a dense sensor network. *ACS EST Air* 2, 1099–1106.
- Patel, M. Y. et al. (2026) Using network observations to constrain CO and CO2 emissions from an oil refinery. *JGR Atmospheres*.
