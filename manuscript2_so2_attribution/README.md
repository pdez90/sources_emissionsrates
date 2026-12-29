# Manuscript 2: attributing refinery SO2 to individual sources from fenceline and community monitors

Code and small inputs to reproduce the numbers, tables and Figures 1–7 of manuscript 2 (AMT submission) on the Suncor Commerce City
refinery. The paper inverts hourly SO2 at nine monitors for five sources: three flares (F1, GBR, Plant 2 flare C005) and two stacks
(H-25, SRU3 incinerator). Most results are simulations on the real monitor, wind and emission record, 1 April 2025 to 31 October 2026.

Final settings used throughout:
- Measurement-error rule: one trimmed SD (1st to 99th percentile) for all nine monitors.
- Unit conversion: 2.286 µg/m³ per ppb.
- Positions: NEI 2023 release points.
- Engine: `scripts/M_engine_v2.R`.

Single MAD (`mad1`) is reported as a sensitivity check. Every value printed in the paper, with the file it
comes from, is in `results/P/P07/P07_paper_numbers.csv`.

Run every command from this folder (the release root). All paths are relative to it.

## Requirements
- R 4.5. The paper used R 4.5.0 on macOS with an Apple M4 Max (16 cores).
- Packages, with the versions used:

  | Package | Version | Package | Version | Package | Version |
  |---|---|---|---|---|---|
  | data.table | 1.18.2.1 | ggplot2 | 4.0.4 | ragg | 1.4.0 |
  | pROC | 1.18.5 | quadprog | 1.5.8 | MASS | 7.3.65 |
  | readxl | 1.4.5 | patchwork | 1.3.0 | scales | 1.4.0 |
  | ggrepel | 0.9.6 | sf | 1.1.3 (Fig. 1 only) | parallel | base |

- `M_engine.R` sets `NCORE <- 12L` (`parallel::mclapply`). On Windows, set it to 1L. Results do not depend on the number of cores,
  because every replicate has its own seed.
- `curl` and `shasum`, only for the CCND download.

## What has to be downloaded first

Six of the nine monitors (CM1, CM2, CM6, CM7, CM8, CM10) and the on-site wind come from the Commerce City / Northern Denver (CCND) network.
CCND posts its quarterly Excel workbooks openly, with no login, at https://www.ccnd-air.com/Documents. The data are Suncor-funded and
run by a contractor, and we saw no stated licence. For that reason this folder does not redistribute them.

`scripts/prepare/prep_01_fetch_ccnd.sh` downloads the 19 workbooks used (Q3 2021 to Q1 2026) and checks them against the SHA-256 sums of
the versions used for the paper.

## Run order and expected time (16-core Mac, NCORE = 12)

### Preparation (about 2 minutes)

```bash
bash scripts/prepare/prep_01_fetch_ccnd.sh
Rscript scripts/prepare/prep_02_ccnd_hourly.R     # data/I/ccnd_local.rds, data/I/ccnd_hourly_utc.rds, results/I/I08_ccnd_clock.csv   (~45 s)
Rscript scripts/prepare/prep_03_engine_inputs.R   # data/L/L05_met.rds, data/K/K04_objects.rds                                       (~2 s)
Rscript scripts/prepare/prep_04_caches.R n10      # data/N/N10_jacobians.rds      (~15 s, 44 MB)
Rscript scripts/prepare/prep_04_caches.R n18      # data/N/N18_jacobians_nei.rds  (~15 s, 44 MB)
Rscript scripts/prepare/prep_04_caches.R n04c     # data/N/N04c_members.rds       (~15 s, 47 MB)
Rscript scripts/P02b_speed_sigma.R                # results/P/P02/P02_speed_sigma_single_mad.csv (already shipped)
Rscript scripts/P02_unit_tests.R                  # 18 unit tests of the corrected engine (~1 s)
```

These steps were checked on a fresh copy of this folder. The CCND tables, the met file, the engine's monitor matrix and per-monitor
error SDs, and all four caches came out bit-identical to the files used for the paper.

### Reruns (about 4–5 hours in total)

```bash
Rscript scripts/P01_stage1_checks.R basic; Rscript scripts/P01_stage1_checks.R d5; Rscript scripts/P01_stage1_checks.R timing
for p in b d pt; do Rscript scripts/P03_intervals.R $p v2; done                                                                      # ~45 min
for g in old nei; do Rscript scripts/P04_diagnostics.R real $g; Rscript scripts/P04_diagnostics.R n10sim $g; Rscript scripts/P04_diagnostics.R n18sim $g; done
Rscript scripts/P04_diagnostics.R eval; Rscript scripts/P04s_verdicts.R                                                             # ~50 min
Rscript scripts/P05_timing_invest.R invest; Rscript scripts/P05_timing_invest.R timing                                              # ~30 min
for s in trim mad1 double; do for u in 2.286 2.62; do Rscript scripts/P06_headline.R $s $u; done; done; Rscript scripts/P06s_summary.R   # ~1 min each
for s in trim mad1; do for p in setups real real10 grid g n19 n23 info neg nocorr nine n19h; do Rscript scripts/P08_paper_reruns.R $p $s; done; done   # ~2.5 h
N4_NREP=1000 Rscript scripts/P09_structural_ensemble.R                                                                              # ~14 min
Rscript scripts/P01b_rep_counts.R                 # replicate counts; needs the P04, P08 and P09 replicate files (~5 s)
Rscript scripts/P10_unit_tests.R                  # held-out split and shared random streams: 24 checks
Rscript scripts/P10_c005_height.R                 # Sect. 3.3 Plant 2 flare (C005) release height 30, 46, 76 m; needs the P03b and P06 results (~35 min)
Rscript scripts/P10_groupings.R                   # Sect. 3.3 source groupings (configuration B)
Rscript scripts/P10_wind_overall.R                # Sect. 2.2 station wind-direction difference over all speeds
Rscript scripts/P10_event_tests.R                 # Sect. 4.5 event tests, public records only (~2 min)
Rscript scripts/P07_paper_numbers.R                                                                                                 # the number table (~10 s)
```

Script notes:
- Held-out split (P10). Wherever an inversion is fitted to odd days and scored on even days, the 7-day background is estimated from the fitted days only (`prel(..., est=)` in `M_engine.R`; rules in `results/P/P10/P10_rules_frozen.txt`). `options(P.hofix=FALSE)` reproduces the earlier split, in which the background came from the full record.
- Shared random streams (P10). The investment comparison (`P05_timing_invest.R invest`, `P08_paper_reruns.R n19` and `n19h`) sets `options(P.paired=TRUE)`, so every configuration with the same seed has the same flare events, background and meteorological errors. All other runs keep the original single stream.
- Part E of `results/P/P10/P10_rules_addendum3.txt` (satellite flare-day counts) is no longer part of this paper; the frozen rules file is kept unedited, and the counts and their code are not in this folder.
- Numbers that are not rows of `P07_paper_numbers.csv` come straight from the P10 tables: source groupings and the Plant 2 flare height range (Sect. 3.3; `P10_groupings*.csv`, `P10_c005_height*.csv`), the all-speed wind-direction difference (Sect. 2.2; `P10_wind_difference_overall.csv`), paired RMSE differences (Sect. 3.6; `P10_paired_rmse_differences.csv`) and the event tests (Sect. 4.5; `P10_event_tests.csv`).
- `data/K/public_events/` holds the event windows and dates used in Sect. 4.5, transcribed from the refinery's published monthly summaries and notices and from CDPHE's public upset reports, with EPA hourly SO2.
- Names. `M_engine_v2.R` is the engine used for every result; it sources `M_run.R`, `M_engine.R` and `L_plume.R` and replaces the
  parts that were corrected, so all four files are needed. The `_v2` suffix on result files and `P2v2_`/`paper2_v2` on the figure
  scripts mark outputs of that engine; there is no other version in this folder.
- In `results/P/P01` and `results/P/P04`, the suffix `_old` on a file name means the original stack positions and `_nei` the NEI 2023
  positions. It is a geometry label, not an earlier version. The paper reports the NEI positions as the main result and the
  original positions (the "mixed" set) as a comparison, so both are needed.
- `P03_intervals.R` also accepts `v1`, and `P06_headline.R` accepts `double` and `2.62`. These rerun the settings used before the
  measurement-error and unit-conversion corrections and are kept only so the size of each correction can be checked. The default
  in every script is the final setting (trimmed SD, 2.286), and removing the switches would need a full rerun.
- Some scripts read small tables in `results/N/` written by the helper scripts they source.

### Figures (seconds each; PNG and PDF, Okabe–Ito colours)

```bash
Rscript scripts/P2_fig1_map.R            # figures/paper2/fig1_map.*
Rscript scripts/P2_fig2_models.R         # figures/paper2/fig2_models.*   (needs results/N/N06_predictions.rds, see Table 3 below)
for f in 3_winderror 4_compensating 5_timing 6_diagnostics 7_investments; do Rscript scripts/P2v2_fig$f.R; done   # figures/paper2_v2/
```

`P07_paper_numbers.R` and the Figure 3–7 scripts need no downloads: they read only shipped result files. Run from a fresh copy of this
folder, they reproduced the shipped `P07_paper_numbers.csv` and all Figure 3–7 `_data.csv` files byte for byte.

### Table 3 (model skill on held-out events)

`scripts/N17_score_aermod.R` scores six models against observed SO2. It reads four inputs:
- **Gaussian, wind-averaged and puff predictions:** `results/N/N06_predictions.rds`. Regenerate it after the preparation steps with
  `Rscript scripts/N06_forward_comparison.R`. N06 uses the original engine, so its predictions are in ppb at 2.62 µg/m³ per ppb. Table 3
  reports Spearman rank correlations, which do not depend on that factor.
- **AERMOD predictions:** `results/N/aermod_return/` (shipped). AERMOD was run on another computer from the handover package in
  `results/N/aermod_handover/`. The kit is in `scripts/table3_models/aermod/`: `make_aermod_inputs.R` builds the inputs and
  `postfile_to_return_csv.R` converts the output. The AERMET/AERSURFACE meteorology is not part of this folder.
- **HYSPLIT predictions:** `results/hysplit/` (shipped). The runs used:
  - the scripts in `scripts/table3_models/hysplit/` (S03 and S03c, with helpers in S_hysplit.R);
  - HYSPLIT v5.1.0 binaries from the STILT repository (https://github.com/uataq/stilt, commit f1eecb994d5aacec40656da01a8d4d2b3d8ceec9);
  - NOAA ARL HRRR 3 km files from https://www.ready.noaa.gov/data/archives/hrrr/ (about 3.4 GB per 6-hour file; not included).

  To rerun HYSPLIT, set `HYSPLIT_ROOT` to a working folder containing `plan/` (copy `results/hysplit/plan/`), `met_crop/` and `stilt_repo/exe`.
- **Rules:** `results/N/aermod_return/N17_rules_frozen.txt` and `results/hysplit/S00_rules_frozen.txt`.

## Scripts → paper

| Paper item | Script (part) | Output |
|---|---|---|
| Sect. 2.7 perfect transport | P03_intervals.R pt | results/P/P03/P03pt_* |
| Table 2 A–B, Table 5, Fig. 4 | P08_paper_reruns.R setups | P08_setups_*, P08_setups_flare_stack_*, P08/reps/ |
| Table 2 C–D, Table 7, Fig. 5, Sect. 3.4 | P05_timing_invest.R timing; P01 timing (mass share) | P05_timing_cases_v2.csv, P01_08_* |
| Table 3, Fig. 2 | N06_forward_comparison.R, N17_score_aermod.R, P2_fig2_models.R | results/N/aermod_return/N17_skill.csv |
| Table 4, Fig. 3 | P08 grid | P08_wind_grid_S1_* |
| Sect. 3.2 transport factors / no correlation | P08 g / nocorr | P08_transport_factors_S1_*, P08_no_correlation_* |
| Sect. 3.2 DOFS, nine configurations, negative GBR | P08 info / nine / neg | P08_information_*, P08_nine_configs_*, P08_negative_share_* |
| Sect. 3.2 coverage, non-negativity, false detection | P03_intervals.R b, d | P03b_nonneg_v2.csv, P03d_coverage_v2.csv |
| Sect. 3.2 SRU3 omitted (group D) | P06_headline.R | P06_<rule>_<ppb>.csv |
| Sect. 3.2 structural ensemble | P09_structural_ensemble.R | results/P/P09/ |
| Table 6 | P08 n23 | P08_flare_size_*, P08_flare_stack_cor_* |
| Table 8, Fig. 6, Sect. 3.5 | P04_diagnostics.R (+ attribution AUC in P07) | results/P/P04/ |
| Real record (Sect. 3.1, 3.5) | P08 real, real10; P04 real | P08_real_*, P04_real_diagnostics_* |
| Table 9, Fig. 7 | P05_timing_invest.R invest | P05_investments_v2.csv |
| Table 10, weighting tests | P08 n19, n19h | P08_variance_identity_seed16000_*, P08_weighting_tests_seed19000_* |
| Fig. 1 | P2_fig1_map.R | figures/paper2/fig1_map_data.csv |
| All printed numbers | P07_paper_numbers.R | results/P/P07/P07_paper_numbers.csv |

`*` stands for the rule (`trim` = final, `mad1` = sensitivity). Every P08 file carries `sigma_rule` and `ug_per_ppb` columns.

## Seeds (unchanged from the original analyses)

| Analysis | Seed |
|---|---|
| Headline setups S0/S1/S2/W (P06, P08 setups, grid, g, nocorr) | 24000 + replicate (200 replicates; 100 for nocorr) |
| Flare size (P08 n23) | 15000 |
| Investments (P05 invest, P08 n19) | 16000 |
| Weighting tests (P08 n19h) | 19000 |
| Timing (P05 timing) | 11000 |
| Non-negativity (P03 b) | 1100 / 1200 / 1300 |
| Interval coverage (P03 d) | 14000 |
| Nine configurations | 2000 |
| GBR negative share | 1100 |
| Structural ensemble (P09) | 14000 + replicate |
| Diagnostics | as N10/N18: 1010; 181818 (+1 for G1); combination AUC bootstrap 1818 |
| Transport ensembles | 909 (50 members); 313 (20 members, transport variance) |

Run failures are never silent: a replicate that fails is rerun once on its own, and the run stops if it still fails.

## Frozen rules (written before the runs they govern)

| Rules file | Covers |
|---|---|
| results/P/P02/P02_rules_frozen.txt, addenda 1–3, P02_rules_sha256.txt | the corrections and reruns |
| results/M/M00_rules_frozen.txt | the engine |
| results/N/N00_rules_frozen.txt | reserved hours, N4/N6 |
| results/N/N11_rules_frozen.txt | timing |
| results/N/N12_rules_frozen.txt | investments |
| results/N/N18/N18_rules_frozen.txt | diagnostics validation |
| results/N/N19/N19_rules_frozen.txt | variance identity |
| results/N/N22/N22_rules_frozen.txt | NEI recheck |
| results/N/N24/N24_rules_frozen.txt | headline setups |
| results/N/aermod_return/N17_rules_frozen.txt | Table 3 |
| results/hysplit/S00_rules_frozen.txt | HYSPLIT |

`*_sha256.txt` files hold the hashes recorded at freezing.

## Inputs shipped in this folder (all public or derived from public data)

| File | Content | Public source |
|---|---|---|
| data/K/epa_so2_hourly.rds | hourly SO2 at EPA sites 08-001-3001 (shown as 0013001), 08-031-0002, 08-031-0026, 1 Apr 2025 – 31 Oct 2026 | EPA AQS (https://aqs.epa.gov/aqsweb/airdata/download_files.html, hourly_42401) and, after the last AQS hour, AirNow hourly files (https://files.airnowtech.org/airnow/) |
| data/I/aqs_no2_hourly.rds | hourly NO2 at three EPA sites (used only to set the CCND clocks) | EPA AQS hourly_42602 |
| data/I/wind_hourly.rds, data/L/L01_met.rds | hourly resultant wind at EPA sites (Welby 3001, La Casa 0026, 0027, 0028) | EPA AQS hourly_WIND and AirNow |
| data/K/cems_hourly.rds | Suncor hourly CEMS (H-25 SO2 lb/h, SRU3 SO2 concentration, others) | Suncor public CEMS site, Historical Data, https://suncorcems.sensible-edp.com/Historical |
| data/L/L02_G_central.rds | monitor coordinates and central footprints (computed) | monitor coordinates from AQS and CCND |
| data/D/viirs_overpasses.csv | VIIRS night overpass times and geometry | NASA VJ114IMG / VNP14IMG 375 m active fire granules (LP DAAC / LAADS; granule IDs and SHA-256 in the file) |
| results/D/s2_timeseries.csv, results/D/landsat_timeseries.csv | clear-sky Sentinel-2 and Landsat overpass dates | Sentinel-2 L2A (Earth Search on AWS, https://earth-search.aws.element84.com/v1), Landsat 8/9 Collection 2 Level-2 (Microsoft Planetary Computer) |
| data/N/Gbar_ref20_nei.rds | wind-averaged 20° footprints (computed) | rebuild with prep_04_caches.R gbar (checked identical) |
| results/M, results/N | correlation scales, reserved and selected hours, tables read by the helper scripts, AERMOD handover and return | computed |

NEI 2023 stack positions (H-25 = release point -100, SRU3 = -220) are written into `scripts/M_engine.R` from the EPA 2023 NEI point-source
data. Flare positions and stack parameters are listed in `results/N/aermod_handover/sources.csv`.

## Deliberately not included

- **CCND workbooks and anything containing CCND observations.** Regenerate them with the preparation steps. This covers:
  - `ccnd_local.rds`, `ccnd_hourly_utc.rds`, `L05_met.rds`, `K04_objects.rds`;
  - `results/N/N06_predictions.rds`;
  - the observed series in `fig2_models_example_event.csv`.
- **Large caches** (N10, N18, N04c Jacobians, 44–47 MB each) and the replicate files of P09. Rebuild them with `prep_04_caches.R` and the
  scripts above.
- **Raw downloads behind the shipped tables:**
  - EPA AQS zip files and AirNow hourly files;
  - Suncor CEMS monthly files;
  - VIIRS granules, Sentinel-2 and Landsat scenes;
  - HRRR met files and HYSPLIT binaries;
  - the AERMET/AERSURFACE setup.

  The scripts that turned these into the shipped tables belong to earlier, broader workstreams (satellite flare detection, event tests).
  They are not needed to reproduce this paper from the shipped tables.
- **Not used by this paper and not included:**
  - VIIRS Nightfire (VNF) data, which are under licence;
  - Carbon Mapper data;
  - native 5-minute fenceline data;
  - CDPHE 1 Hz mobile records.
- **Ambient SO2 from 20 December 2026 onward:** none. The analysis period ends 31 October 2026.
