# sources_emissionsrates

Source attribution and emission-rate estimates for hydrogen sulfide (H2S) in Commerce City / north Denver, Colorado. The study area covers the Metro Water Recovery **Robert W. Hite Treatment Facility**, the **Suncor** refinery and two Owens Corning asphalt plants (the facilities in the area that report H2S). The estimates come from two networks:

- the Suncor-funded Commerce City–North Denver (**CCND**) community sensor network, 10 sites;
- the CDPHE **MT GOAT Adams County Birch Street** reference site (Teledyne T101, 1 Hz H2S);
- **native 5-min CCND data for 2024–2025**, supplied by Onterris (the network operator) in November 2026.

All code is in **R**.

> **Status: preliminary research code.** The results below are working estimates for a manuscript in preparation. They are not peer reviewed.

## Quick start

```bash
Rscript install_packages.R        # one time: data.table, R.utils, readxl, jsonlite, caTools, nnls
./run_all.sh --from-processed     # ~2 min, uses the committed data/processed files
./run_all.sh                      # full rebuild from raw files (~15 min); see "Raw data"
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
                      70-74 methane at Hite (satellite detectability, car flux, car peak positions, bottom-up, benchmarks), 99 vet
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
   - The result is the median over sites, with a day-block bootstrap (CM9 excluded everywhere; CM6, which reported no H2S in Q4 2025, is also excluded from the 2024-2025 estimates). Earlier runs applied 0.70 everywhere; that version is kept as a sensitivity case (`EMIS_GAIN_SCHEME=uniform`).
   - *Sensitivities:* geometry (Hite main and north polygons, point), the gain scheme and the original-sensor gain, the dominance filter, regime, a joint binned NNLS, and the native 5-min H2S with a 15-min wind (Part C).
   - *Plume-conditioned* (Patel et al. 2026 centerline): reported as an **upper bound**. Only about 10% of Hite-downwind transport time contains a detected Hite plume, so selecting on plumes biases this estimate high, and it is unstable (heavy tail).

## Key results (t/yr; preliminary; updated 2026-12-20 to the full rerun of 2026-12-19, `results/estimates.csv`)

| Estimate | Hite WWTP | Suncor refinery | Asphalt plants |
|---|---|---|---|
| 2025, zeros-retained, transport (CM8-scaled wind) | **21.4** (18.4–23.8) | **7.7** (6.6–9.2) | 19 (14–26) |
| 2025, all hours | 15 | 7.5 | 12 |
| 2025, joint binned NNLS, transport | 14 | 3.7 | 21 |
| 2025, native 5-min H2S (sensitivity) | 22 (19–25) | 8.6 (7.2–10.3) | |
| Q4 2025, zeros-retained, transport (Birch wind) | 20 (15–26) | 10 (8–16) | |
| Q4 2025, plume-conditioned per-event median (upper bound; unstable) | ~146 | ~20 | |
| 2024 (diagnostic only; 91% of 5-min values are zero) | 5.2 | 1.8 | 2.7 |
| Earlier source set (Hite, Suncor + P66, no asphalt plants), 2025 transport, run of 2026-12-04 | 21 | 8.0 | |
| Reported (CDPHE HB22-1244 TAC, CY2024) | 1.9 (ENGIE cogeneration only) | 2.3 | 9.3 (5.4 + 3.9) |

Notes:

- For 2025 Hite, T101 sites alone give 16.5 t/yr and the original-sensor sites alone give 43.6 t/yr.
- The dated sections below (steps 42-44, 60-75) give the numbers of the run on the date in their heading; several moved slightly in the full rerun of 2026-12-19. The current values are in `results/key_numbers.json` and `results/manuscript_numbers.md`.
- The asphalt plants are 2.4-9 km from the monitors; their ratio estimate (19) equals the largest null-point value
  (5-19), so the measurements do not constrain how much they emit. They contribute little at the monitors: at 19 t/yr
  the model gives them 0.01-0.04 ppb of mean H2S enhancement per site (about 8% of the modelled source contribution
  across the network, against 59% for Hite and 33% for Suncor), above 1 ppb in <1% of transport hours, and adding them
  leaves the 2025 Hite estimate unchanged.
- The area-split geometry (main 79% / north 21%) fits better than north-only (Q4 2025 site spread 0.34 vs 0.79).
- CM9 sees a broad NNW sector that is not explained by Hite.

## Other pollutants and the mobile labs (added 2026-12-02; exploratory)

CCND also reports SO2, NO2, CO, tVOC and (2025, six sites) benzene, toluene, ethylbenzene and xylenes. Only H2S has a
reference check (Birch); the other species are used as published.

- **Descriptive statistics** (`results/descriptive_*.csv`). 2025 network means: H2S 1.9 ppb (p99 16; full rerun of 2026-12-19), SO2 0.47 ppb
  (40% zeros), NO2 15.9 ppb, CO 0.14 ppm, tVOC 0.05 ppm, benzene 0.57, toluene 0.67, ethylbenzene 1.17, xylenes 2.98 ppb.
  Benzene-toluene and ethylbenzene-xylene correlate (Spearman 0.68); H2S correlates weakly with everything (<= 0.24).
- **Mobile vs fixed sites** (`results/mobile_vs_ccnd_*.csv`; 865 passes within 300 m of a site in the full rerun of 2026-12-19 (938 earlier), 2023-2025). Pass-level
  agreement is poor for every species (Spearman -0.19 to 0.17). Mobile H2S reads in 0.5-1 ppb steps with a drifting
  offset; at these low concentrations neither record resolves short-term variation. CCND xylenes are 4-7x the mobile values
  at the same places and times (median 0.94 vs 0.21 ppb; mean 2.0 vs 0.27) and ethylbenzene exceeds benzene, so the CCND xylene/ethylbenzene
  channels look biased high. Benzene and toluene medians agree within ~1.7x.
- **Emission rates of other species** (`results/multipollutant_*.csv`; 2025, transport). Three estimators:
  zeros-retained ratio, joint NNLS with a highway line source, and plume chemistry (Q_X = Q_H2S x dX/dH2S in attributed
  Q4 2025 plumes). A **null-source test** (fictitious points >= 2 km from any facility) gives ratio estimates of
  5-14 t/yr for H2S and similar or larger values for every other species. Only Hite H2S (15-21 t/yr) clears that floor
  (2.1x); Suncor H2S (6-7 t/yr) does not, and neither do the Hite or refinery ratio estimates for any other species.
  The NNLS assigns nearly all non-H2S enhancement to the highways.
- **Plume chemistry** is the only source-specific estimate for the other species. In Q4 2025 (step 42) it gives, for Hite, tVOC 20 t/yr
  (isobutylene-equivalent; NEI 2020 VOC 16), CO 23 (NEI 39), NO2 11 (NEI NOx 62), toluene 1.5 (TAC 0.43). For Suncor
  (11 events) it gives benzene 0.9 (TAC 1.8), toluene 0.8 (TAC 2.4) and xylenes 2.6 (TAC 1.9), but SO2 0.7, NO2 13 and
  CO 67 against NEI 208, 571 and 438: ground sites do not see the hot, buoyant stack emissions, so these are the
  ground-level (fugitive) part co-emitted with H2S. CO, benzene and NO2 were also used to attribute the plumes, so their
  ratios are partly circular.
- **Plume chemistry over all of 2025** (step 43; `results/plume_chemistry_2025*.csv`). Detection over 2025 with the
  CM8-scaled wind finds 1,048 events: 68 Hite and 16 Suncor transport events (geometry + chemistry), or 65 and 8 by
  geometry alone, which avoids circularity for CO, benzene and NO2. Q1 has almost none (CM8 masked). The two
  attributions agree within a factor of 1.6. With Q_H2S from step 30 (Hite 20.7, Suncor 7.3 t/yr), geometry-only:
  Hite tVOC 40 [26-60] (isobutylene-eq; NEI VOC 16), toluene 1.4 [1.0-1.9] (TAC 0.43), benzene 0.9, SO2 3.6, NO2 20
  (NEI NOx 62); Suncor (8 events) benzene 0.9 [0.7-1.3] (TAC 1.8), toluene 1.5 [0.4-3.9] (TAC 2.4), xylenes 2.7
  (TAC 1.9), SO2 1.0, NO2 23, CO 71 (NEI 208, 571, 438). Hite CO/H2S varies 3x between quarters (3.6-11.8), so the Hite
  CO estimate (120-140 t/yr) is not reliable; traffic near Hite likely contributes.
- **Inverse check.** If Suncor's CDPHE TAC 2024 benzene and toluene are right, the measured ratios imply Suncor H2S of
  12-14 t/yr, above the 7 t/yr inverted from H2S and the 2.3 t/yr reported. For Hite, TAC
  toluene and NEI VOC imply 6-8 t/yr, below the 21 t/yr inverted. Either the inventories are off for these species or
  the CCND BTEX/tVOC channels are biased; none of them has a reference check.
- **Traffic screen** (drop 5-min steps with an NO2 or CO plume but no H2S; 11% of transport steps): 2025 Hite H2S
  20.7 -> 20.1, Suncor 7.3 -> 7.5, null-point median 8.2 -> 6.4. The refinery estimate still does not clear the
  null test. One null point 2.5 km NNW of Hite gets 19 t/yr, consistent with the unexplained NNW signal at CM9.
- **Search for unmodelled H2S sources** (step 44; `results/unknown_source_*.csv`). After subtracting Hite (20.7),
  Suncor (7.3) and the asphalt plants (19) t/yr, the south and south-west sites (CM2, CM6, CM9) all keep excess H2S with wind from
  330-360 deg, and CM8 with wind from 230-240 deg. A grid scan (a trial source at every node of a ~550 m grid, fitted to
  all sites' residuals) peaks at 39.810, -104.962, 550 m due west of the modelled Hite centre, at about 9-12 t/yr. The
  peak is the same with all sites, without CM9, and without CM6 and CM9. A weaker ridge runs 2-3 km NNW from there
  (39.825-39.835, -104.969 to -104.975; 19-27 t/yr), along the line the southern sites look down, so its distance is
  poorly constrained. This fits the west side of the Hite site: Metro's own odor study names the Delgany interceptor
  system on the plant's north-west corner (I-70 siphon, 1977; interceptor, 1979) as an H2S source and an odor-control
  facility for the Delgany and South Thornton interceptors was bid at 6450 York St in 2023. Interceptor and headworks
  emissions on the west edge are therefore the leading explanation; if they are added to the plant, the Hite site total
  could be ~30 t/yr rather than 21. Confirming this needs Metro's site layout and the odor-control start-up date.
- **Highways**: CO 26 t per km of carriageway per year (TIGER S1100 lines in the box, 186 km), within the range expected
  from traffic volumes, but the same estimator also assigns 145 t/yr of H2S to the highways, so the highway terms absorb
  any spatially widespread enhancement and are upper bounds.

## Methane at Hite: satellites, car transects, bottom-up, benchmarks (steps 70-74; added 2026-12-17; exploratory)

Ported from the satellite cross-checks of the AMMBEC methane project (Methane_AMMBEC/satellite, scripts 06-10). The aircraft
inversion there puts roughly 0.6 t CH4/h at Hite. These steps use this repo's area-split Hite geometry (main 39.8069, -104.9549 at
0.79; north 39.8140, -104.9561 at 0.21) and its own Birch / CM8 wind; the single point the satellite scripts used (EPA RMP,
39.8111, -104.9536) is kept as a comparison. Outputs are aggregates in `results/methane/` (see `results/methane/README_methane.md`).

- **Step 70, Carbon Mapper detectability.** 13 public scenes cover a Hite part, 12 with a probability-of-detection curve (11 EMIT,
  1 Tanager on 2026-03-25 with 50% POD at 201 kg/h). Chance that the record holds at least one detection if Hite emits 600 kg/h:

  | Arrangement | Area split | Old point |
  |---|---|---|
  | one source | 1.00 | 1.00 |
  | two sources, main 79% / north 21% | 0.99 | |
  | 3 sources | 0.91 | 0.89 |
  | 6 sources | 0.44 | 0.43 |
  | 12 sources | 0.12 | 0.11 |

  Rate the record had a 50% (95%) chance to catch: 196 (365) kg/h for one source, 247 (457) for the two-area split, ~1,030 (1,640)
  for 12 sources. The non-detection rules out a concentrated 600 kg/h source, not a distributed one; the area split changes
  nothing material.
- **Step 71, car-transect flux** (Oct 2025; Birch 10-min wind, CM8 x 1/0.37 in Birch gaps; minimum wind 0.8 m/s). Three
  ethane-free transects that cross the plume axis, on three evenings/mornings 1.0-1.3 km downwind:

  | Variant | Area split (kg CH4/h) | Old point (kg CH4/h) |
  |---|---|---|
  | Birch else CM8, min 0.8 m/s, ethane-free (primary) | **435** (247-860), n = 3 | 500 (342-674), n = 3 |
  | same, all downwind transects | 341 (33-860), n = 4 | 500 (342-674), n = 3 |
  | Birch else CM8, min 1.5 m/s | 341 (247-435), n = 2 | 421 (342-500), n = 2 |
  | CM8 alone, min 0.8 m/s | 153 (149-1,012), n = 3 | 199 (196-981), n = 3 |

  The old-point rows reproduce the satellite step 10 run (504, 349-673; 426; 205) to within rounding of the wind files. Per transect
  the split moves Q by -28% to +28%: the main centre is 0.2-0.45 km closer to the transects, which lowers sigma_z and Q (Oct 21: 342
  -> 247; Oct 23: 500 -> 435), while on Oct 26 the wider two-part sector takes in more enhancement (CY +28%; 674 -> 860). The extra split transect (Oct 29, 2.6 km downwind, 23 ppb peak) carries fossil ethane
  (C2H6:CH4 0.04) and does not cross the axis, so it is not counted in the primary row. One stability class either way moves the
  primary median to 860 or leaves it at 435. Treat as good to a factor of ~3.
- **Step 72, peak positions** (no wind). With the split footprints, 13 ethane-free peaks on 4 of 15 drives sit within 0.5 km of
  Hite (9 on 2 drives with the old point and its 0.45 km circle); every road that close to Hite is also within 0.5 km of
  Cherokee, which burns pipeline gas (fossil) and so cannot explain ethane-free peaks. Peak-by-peak positions, road cells and the map
  stay local (`data/interim/methane/`).
- **Step 73, bottom-up.** IPCC Tier 1 liquid train 118 kg/h (10-421); measured US whole-plant factors 223 (32-771); digester
  gas loss 98 (5-197) on the EIA-923 digester CH4 (99, 4-232 on the earlier third-party biogas, kept as a sensitivity). The car's 435 kg/h implies 0.066 g CH4/g BOD (Moore et al. 2023: median 0.034, 90th percentile 0.099) or
  33% of the CH4 the CHP plant burns (EIA-923) if it were all gas loss; the aircraft's 600 kg/h implies 0.092 and 46% (BOD 259 mg/L, Metro 2024).
- **Step 74, benchmarks and inventory status.** Hite at 130 MGD (492,000 m3/d) and influent BOD5 259 mg/L (127 t BOD/day):
  Metro Water Recovery's 2024 system load / flow (2024 ACFR p. 98: 148 US tons/day at 137 MGD; Hite plus the Northern Treatment
  Plant, assumed the same at Hite). One parameter, `HITE_BOD_MG_L` or `bod_conc` in `methane_hite_bottomup_inputs.csv`. The
  2015-2024 ACFR concentrations (`metro_bod_history.csv`, recomputed from tons and flow) span 259-312 mg/L; Hite's own DMR
  influent BOD5 (step 09, `hite_dmr_influent_bod.csv`, NPDES CO0026638) averages 252 mg/L in 2024, 271 in 2023-2025 and 277 in
  Oct 2025. Intensities at 259: car 21 g CH4/m3, 0.082 kg CH4/kg BOD; CDPHE mobile labs 4-8 g/m3, 0.016-0.032; bottom-up 11-18
  g/m3, 0.041-0.070. Factor predictions for Hite at 259 (259-312): IPCC Tier 1 96 (96-115) kg/h, Moore et al. 2023 median 181
  (180-218), 90th percentile 526 (526-634); IPCC x Moore's 1.9 measured/inventory ratio 182. Other plants (8, with sources) are in
  `data/reference/wwtp_methane_benchmarks.csv`; factors not already in the inputs file in `wwtp_methane_factors.csv`. EPA GHGRP
  has no Hite record (Envirofacts PUB_DIM_FACILITY, CO names containing METRO or WASTEWATER, and zip 80229: 0 rows; Suncor is
  1007923). Gridded priors for the combined Hite + Suncor cell (GRA2PES waste ~385 kg/h, EPA gridded ~200-250 kg/h) are recorded
  from project notes; the gridded files are not in the repo. Outputs: `results/methane/{benchmark_table, hite_intensity,
  bod_sensitivity, inventory_status}.csv`, `results/paper_figs/fig6_wwtp_benchmark.{png,csv}`.
- **Step 10, EIA-923 digester gas.** Plant 10180 (Metro Wastewater Reclamation District, operator ENGIE Denver Metro LLC) reports
  monthly OBG (digester gas) burned in its gas turbines (and a little in IC engines); no natural gas. Total fuel consumption 609,614
  MMBtu (2023), 608,541 (2024), 593,176 (2025), 443,280 (Jan-Sep 2026); heat content 0.58-0.60 MMBtu/Mcf (about 59% CH4). With all
  OBG heat as CH4 (HHV 55.5 MJ/kg): 1,323, 1,317, 1,287 and 1,286 kg CH4/h used (2.7 Mft3/d of 60% biogas); October 2025 1,058 kg/h
  (the year's lowest month). This is gas burned for power and heat, not gas made: flared and lost gas are extra.
  `results/methane/biogas_mass_balance.csv` gives the loss fraction E/(U+E) if each estimate came wholly from the biogas system:
  car 435 kg/h vs Oct 2025 EIA 29% (19-45% over the car range); CDPHE van 6-12% (vs the Feb 2023-Jun 2025 EIA mean 1,313 kg/h);
  bottom-up 14-22%. With larger U (Metro's 3.2 Mft3/d, ~1 million Dth/yr, or the 4.32 Mft3/d RNG design) the car fraction falls to 17-22%.
  `biogas_leak_partition.csv`: at leak fractions f = 2-30% of digester CH4 (loss = U f/(1-f), EIA U), the part of each estimate
  left unexplained. Car 435 kg/h: 95% at f = 2%, 73% at 10%, 39% at 20%, ~0 at 30%; CDPHE 171: gone by f = 10-15%; bottom-up 223: by f = 15%.
  October 2025 DMR (277 mg/L, 132.7 t BOD5/d at the DMR flow of 126.5 MGD) gives car 0.079 kg CH4/kg BOD (0.077 at 130 MGD).

## Step 60 bootstrap fix (2026-12-17)
The day-block bootstrap of the step-60 mobile CH4/H2S emission collapsed days drawn more than once (`%in%`), so its intervals were
too narrow. Fixed (indices keep multiplicity): primary CH4 1,496 t/yr, 95% 639-2,725 (was 747-2,403); 171 kg/h (73-311, was 85-274).
H2S from the vans 8.9 t/yr (-1.2 to 20.1; was 1.1-17.0). Point estimates are unchanged. No other bootstrap in the repo had the pattern.
Seasonal breakdown (`results/methane/methane_hite_emission_by_season.csv`, season's own control): winter 260 kg/h (15 days), spring 72 (13),
summer 244 (5), autumn 775 (7); 25% of day estimates are <= 0.

## CDPHE night mobile surveys (step 69; added 2026-12-17; exploratory)
8 Dec 2025 (EMU, 1 s) and 9 Mar 2026 (CAT, 2 s), from the CDPHE workbook (not committed; NIGHT_XLSX). Van wind is apparent wind, so
Birch 1-min wind is used. Dec 8 Hite H2S: zeros-retained 56 t/yr (31-126; 36 with CM8 wind), mean plume 56; the Toxics peak chain keeps
nothing as written (night stability, negative baseline) and 4 plumes averaging 122 t/yr with the gate opened, where the route-specific
simulation expects x4-5.5 inflation. Fixed sites the same evening: 23-45 t/yr (Birch wind). No methanethiol in the workbook. CH4 peaks
cluster beside Suncor and Hite north; the 29.9 ppm 9 Mar peak is a 5-s spike on the north road, 1.5 km E of the NW hotspot, not
downwind of Hite. Details: `results/night_mobile/README_night_mobile.md`.

## Background methods (step 65; added 2026-12-17)
`scripts/65_background_methods.R` reruns the 2025 primary estimate, the step-64 placebo map (370 clean nodes; 100 distance-matched within
+/-30% of Hite's 2,890 m) and the S5 simulation (Q = 0/5/20/50, 20 replicates) under 11 background definitions: rolling q05/q10/q25 over
3-24 h, rolling medians (q50_6h, q50_24h: signed enhancement), matched crosswind controls (sites with no known-source footprint at that step),
upwind controls (within 60 deg upwind of Hite) and a joint per-site GAM (hourly; smooth time trend + cyclic hour + source footprints).
Results in results/background/ (background_summary.csv, background_real_placebos.csv, background_osse.csv, background_methods.png).
- Rolling low percentiles (q05-q25) give 17.4-23.5 t/yr with a placebo floor of 6-12 t/yr (distance-matched median) and a false positive of
  5-11 t/yr at Q = 0; implied truth 22.9-25.2.
- Crosswind controls (11.9; implied 19.5, 17.1-22.4), q50_24h (12.4; implied 19.7) and the GAM (7.1; implied 12.4) cut the placebo floor to
  0-1 t/yr and the false positive to 2-3 t/yr; Hite stays at the 98th-100th percentile of the distance-matched placebos.
- Upwind controls have no false positive (-1.2) but a heavy placebo tail (p95 74 t/yr; Hite at the 86th percentile).

## Condition-weighted estimates (step 66; added 2026-12-17)
`scripts/66_condition_weighted.R`: 2025 zeros-retained estimates by stratum (season, 6-h block, wind class, kernel stability class,
season x hour, month x hour), reweighted to the 2025 frequency of each stratum and corrected by the steady-source simulation factor
for that stratum (S5, 10 replicates). Results in results/weighting/.
- Reweighted: season 18.9, 6-h block 22.5, season x hour 21.5, month x hour 21.2, stability 36.7 (pooled 20.7). After the steady-source
  correction they converge to 22.6-31.1 (stability 23.5, season 22.6; the pooled correction gives 25.1).
- Emission correlated with conditions (+/-50%, true mean fixed): the corrected pooled estimate recovers 0.79 (more emission in
  unstable/neutral hours) to 1.23 (more in stable hours) of the truth; daytime-heavy emission 0.85; temperature, wind and calm cases 1.00-1.08.
  Stratum-weighted corrected estimates stay within 0.78-1.21 in every case.

## Virtual campaigns (step 75; added 2026-12-17)
`scripts/75_virtual_campaigns.R`: 500 campaigns per design x duration (5-180 sampling days) resampled from the 2025 record at the primary
sites (daytime: weekdays 08-18 h MST; night 18-06 h; random days; a block in each season; triggered: only steps when any site's
enhancement is >= 5 ppb), each estimated zeros-retained, plume-conditioned
and peak, and compared with the full-record estimate; OSSE truth 25 t/yr (steady and 50% duty) and a daytime-plus-one-continuous-monitor hybrid.
Results in results/virtual_campaigns/ and results/paper_figs/virtual_campaigns.png.
- The weekday daytime window is 30% of the time but holds 14% of > 5 ppb episodes, 13% of > 10 ppb and 18% of the Hite burden.
- Zeros-retained: random days reach +/-50% for 90% of campaigns in 10 days, seasonal 20, daytime and night 60; triggered campaigns are
  biased high (x1.4-1.5) and never get there.
- Plume-conditioned is biased about x2 (x3-5 in daytime) and never reaches +/-50%; peak is x4-16 and never reaches it.

## Night surveys of 8 Jun and 24 Aug 2026 (step 69 extension; added 2026-12-17)
The CDPHE workbook now has four nights; step 69 reads every dated sheet. Birch wind ends 2026-06-30 and the CCND workbooks end with
Q1 2026, so 8 Jun has Birch wind and the Birch receptor only and 24 Aug has no independent wind (concentration evidence only).
H2S estimates are run with all values, without HI-flagged values, without parked near-calm rows and without all parked rows
(night_hite_estimates.csv); night_usability.csv says which rows can support an inversion; night_stationary_episodes.csv locates
the parked high-H2S episodes against Hite, the Delgany odor-control site (6450 York St, approximate), the residual-scan peak and Suncor.
- 8 Jun: H2S to 416 ppb; 3,033 rows >= 100 ppb (all HI-flagged), 2,678 of them while parked 380-400 m WSW of Hite (39.809, -104.960),
  200 m from the residual-scan peak, with the van's wind 0.1-0.4 mph but Birch wind from 80-86 deg (10-12 deg off the Hite bearing).
  Birch saw at most 1.1-2.3 ppb at those times. Zeros-retained with all values 576 t/yr (95-11,900): not usable; without the parked rows
  31 (-2 to 235); without HI values 63 (-4 to 894). Birch was downwind of Hite in 0-2 five-min steps, so no fixed-site estimate.
- 24 Aug: H2S to 607 ppb; 754 rows >= 100 ppb, 705 while parked, mainly 62 min at 39.8025, -104.957 (850 m S of Hite, 1.0 km W of
  Suncor; van wind 0.4 mph from 191 deg, i.e. not from Hite), and 30 min 43 m from the Delgany odor-control site (max 109 ppb). No
  emission estimate is possible.
- The 29.9 ppm CH4 apex is on 9 Mar 2026 (flag EH). 8 Jun CH4: Hite-only sector +120 ppb vs control +77; Suncor-only +566.

## Interactive explorer (Shiny app, private)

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

## Source selection (updated 2026-12-04)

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

## Provenance

This R code is a port of a Python prototype. It was checked against that prototype on the same raw files:

| Component | Agreement with the prototype |
|---|---|
| CCND H2S/gas panel | identical |
| Wind panel | identical except 10 values |
| Birch 1-min series | identical |
| 2024–2025 estimates | identical |
| Q4 2025 plume events | the same 290 events; 92% share the same geometry class |

The remaining class differences come from one deliberate change. The R version evaluates wind at the event's central 5-min step; the prototype dropped sites when the midpoint fell between steps.

## References
- Patel, M. Y. et al. (2025) Plume detection and emissions quantification potential using a dense sensor network. *ACS EST Air* 2, 1099–1106.
- Patel, M. Y. et al. (2026) Using network observations to constrain CO and CO2 emissions from an oil refinery. *JGR Atmospheres*.

## Audit of the earlier mobile encounter fluxes (step 82; added 2026-12-17)
Analysis only; the air-toxics repository and its outputs are read, never changed. `scripts/82_mobile_inversion_audit.R` takes the
four retained Hite H2S plumes of the air-toxics P07/P08 chain (705, 1964, 471, 1003 t/yr, baseline scenario) and, for each van day,
re-estimates the day with zeros-retained, mean-plume, 10-min-mean and encounter-mean estimators, then reruns the step-55 chain on
that day's route and HRRR wind with Q_T = 0-100 t/yr over the same van's H2S record from other days (200 draws). The background
carrier is real van data and may itself contain Hite plumes, so the null (Q_T = 0) is conservative in the direction of finding
signal. Outputs: `results/mobile_audit/`.

## Peak-bias breakdown (step 67; added 2026-12-17)

`scripts/67_peak_bias_breakdown.R` (18 replicates, true rate 25 t/yr on the real van routes) splits the ~25x inflation
of the mobile peak chain one factor at a time. With perfect data the estimator steps alone give x3.9 (P08 inversion vs
transport kernel x1.19; 1-s maximum within the encounter x1.5; plume flags and P07 acceptance x2.5). Real background
variability is the dominant data factor (x7.4 on top, chain x29), integer rounding adds nothing on its own (x0.98) and
wind error alone very little (x1.06). All factors together give x24 (5-95%: 10-58), less than the product of the
one-at-a-time factors (x34.5; interaction 0.70). Zeros-retained on the same routes: x0.87 with perfect data, x4.7 with all
factors (single-day route estimates; the annual fixed-site estimator is calibrated separately). Outputs: results/peak_bias/,
results/paper_figs/peak_bias_waterfall.png.
