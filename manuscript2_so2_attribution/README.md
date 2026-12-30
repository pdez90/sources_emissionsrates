# Attributing refinery SO2 to individual sources from fenceline and community monitors

Code, small inputs and results for the numbers, tables and Figures 1 to 7 of the paper on the Suncor Commerce City refinery. Hourly SO2 at nine monitors is
inverted for five sources: three flares (F1, GBR and the Plant 2 flare, C005) and two stacks (H-25 and the No. 3 SRU incinerator, SRU3). Most results are
simulations on the real monitor, wind and emission record of 1 April 2025 to 31 October 2026.

- What is run and how it is read: `rules/analysis_rules.txt` (written before the runs in this folder; hash beside it).
- Every number used in the text and tables, with its source file: `results/paper_numbers.csv`.
- Main case: trimmed-SD measurement error (`trim`). Files ending in `_mad` are the sensitivity case with a median-based error.

Run every command from this folder. All paths are relative to it.

## Sources

`scripts/prepare/04_source_table.R` writes `data/source_table.csv`, which every script reads.

| Source | Position (NAD83 / UTM 13N) | Height | Exit conditions | Origin |
|---|---|---|---|---|
| F1, Plant 1 main flare | 504174 E, 4406060 N | 30.48 m | effective source from heat release | 2021 modelling report |
| GBR flare | 39.80459, -104.94848 (latitude, longitude) | 76.2 m | as F1 | mapped from imagery |
| C005, Plant 2 flare | 504590 E, 4405681 N | 60.35 m | as F1 | 2021 modelling report |
| H-25 stack | 504692 E, 4406039 N | 45.72 m | 1.22 m, 850 K, 16.8 m/s | position and height: report |
| SRU3 incinerator | 504740 E, 4405820 N | 45.72 m | 0.8 m, 1000 K, 8 m/s | position and height: report |

The report took its stack data from the facility's permit forms. Its H-25 exit conditions (838.71 K, 16.15 m/s) are close to the values used here, which are
those of the AERMOD and HYSPLIT runs. Its SRU3 exit conditions (0.25 m, 2.94 m/s, 1042.04 K) differ and are tested in `sru3_stack.R`. AERMOD and HYSPLIT use
the EPA 2023 NEI position of H-25, 0.1 m from the one above.

## Requirements

R 4.5 with data.table, pROC, quadprog, MASS, readxl, ggplot2, patchwork, ggrepel, scales and ragg; sf only to check the coordinate conversion. The paper used R
4.5.0 on macOS with 16 cores. `SO2_CORES` sets the number of cores (default 12; 1 on Windows). Results do not depend on it: every replicate has its own seed.

## Data to download first

Six of the nine monitors (CM1, CM2, CM6, CM7, CM8, CM10) and a second wind record come from the Commerce City / Northern Denver (CCND) network, which posts quarterly
workbooks openly at https://www.ccnd-air.com/Documents. We saw no stated licence, so they are not redistributed here. The first step downloads the 19 workbooks and
checks them against the SHA-256 sums of the files used.

```bash
bash scripts/prepare/01_fetch_ccnd.sh
```

## Run

```bash
bash scripts/run_all.sh
```

This runs `prepare` (about 1 minute after the download), `main` and `figures`; each can be given alone. `results/run_times.csv` has the time of every step on
a 16-core Mac with up to three steps side by side, 5 cores each (about 5 hours of steps, 2 hours on the clock), and `logs/` receives the output. A replicate that fails is run once more on its own, and the script stops if it fails again.

| Paper item | Script | Results |
|---|---|---|
| Headline totals, Table 5, Fig. 4, SRU3 omitted | `headline.R` | `headline/` |
| Table 4, Fig. 3; other transport errors; no error correlation | `wind_error_grid.R`, `transport_factors.R` | `sensitivity/` |
| Information content, nine configurations, negative estimates | `information.R` | `information/` |
| Interval coverage, non-negativity, false detection, perfect transport | `intervals.R`, `structural_ensemble.R` | `intervals/` |
| Source groupings | `groupings.R` | `groupings/` |
| Table 6, flare size | `flare_size.R` | `flare_size/` |
| Table 7, Fig. 5, flare timing | `timing.R` | `timing/` |
| Table 8, Fig. 6, failure diagnostics | `diagnostics.R` | `diagnostics/` |
| Tables 9 and 10, Fig. 7, monitoring additions | `investments.R`, `weighting_tests.R` | `investments/` |
| Real record | `real_record.R`, `diagnostics.R real` | `real_record/`, `diagnostics/` |
| Table 3, Fig. 2, forward models | `forward_models.R`, `score_forward_models.R` | `forward_models/` |
| Plant 2 flare height | `plant2_flare_height.R` | `plant2_flare_height/` |
| SRU3 stack data | `sru3_stack.R` | `sru3_stack/` |
| Sect. 4.5, reported release events | `event_tests.R` | `event_tests/` |
| Study period, missing hours, flare activity, replicate counts | `record_checks.R`, `replicate_counts.R` | `record_checks/` |
| Error correlation, wind-direction error | `prepare/05_settings.R` | `settings/` |
| Engine tests | `unit_tests.R` | `unit_tests/` |

`engine.R` (with `plume.R`) holds the simulation and inversion, `setup.R` the settings shared by all scripts.

**AERMOD and HYSPLIT** were run once, outside this folder; their output is in `data/aermod/return/` and `data/hysplit/`. Their input kits are in
`scripts/table3_models/`. The AERMOD meteorology, the HYSPLIT binaries (v5.1.0, https://github.com/uataq/stilt, commit f1eecb99) and the HRRR files
(https://www.ready.noaa.gov/data/archives/hrrr/) are not included. Both outputs are in ppb at 2.62 ug/m3 per ppb and are converted to 2.286 when read.
Two met file paths inside `aermod.out` were shortened, so its hash differs from the one in `input_sha256.txt`. The three frozen files kept with these runs
(`N17_rules_frozen.txt`, `S00_rules_frozen.txt`, `reserved_hours.csv`) name files by the labels used when they were written: N6 is the comparison in
`forward_models.R`, S03 and S03c are the HYSPLIT runs for the selected and reserved events, and the "M engine" is `engine.R`.

## Inputs in this folder

| File in `data/` | Content | Public source |
|---|---|---|
| `epa_so2_hourly.rds`, `aqs_no2_hourly.rds`, `wind_hourly.rds`, `met_hourly.rds` | hourly SO2 (Welby, shown as 0013001; 08-031-0002; La Casa, 08-031-0026), NO2 (clock check only) and wind | EPA AQS (https://aqs.epa.gov/aqsweb/airdata/download_files.html), then AirNow hourly files |
| `cems_hourly.rds` | Suncor hourly emission monitoring (H-25 SO2, SRU3 SO2 concentration) | https://suncorcems.sensible-edp.com/Historical |
| `monitors.csv` | monitor coordinates | AQS and CCND |
| `satellite/viirs_overpasses.csv` | night overpass times and geometry | NASA VJ114IMG / VNP14IMG |
| `satellite/clear_day_passes.csv` | dates of clear Sentinel-2 and Landsat passes | Sentinel-2 L2A, Landsat 8/9 Collection 2 |
| `h25_events/` | H-25 release events for Table 3 | from the emission record and wind |
| `public_events/` | Suncor monthly summaries and notices, CDPHE upset reports, EPA SO2 for 2023 to 2026 | Suncor and CDPHE web pages, EPA |

Not included: the CCND workbooks and every file with CCND observations (`data/ccnd/`, `data/so2_monitors_hourly.rds`, `results/forward_models/predictions.rds`,
`figures/fig2_models_example_event.csv`), the figure images (the figure scripts write PNG and PDF into `figures/`), and large files rebuilt by the scripts (`data/cache/`,
`results/intervals/structural_ensemble_reps.rds`). The analysis
uses no licensed VIIRS Nightfire data and no ambient SO2 from 20 December 2026 onward.
