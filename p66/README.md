# P66 import: Phillips 66 Commerce City terminal, benzene fenceline analyses

Scripts reproduce the Phillips 66 (P66) results in the combined paper: fenceline-by-wind attribution (section 10 below), source-configuration held-out test (section 11) and the 2-D held-out localization map (section 12). All inputs are public (P66 HB21-1189 fenceline data packets; CCND public quarterly wind workbooks; CDPHE/EPA permit and NEI/TRI values). No credentials are used.

Scripts are in R (4.3.3; packages data.table, readxl, ggplot2). Shared model code is in `R/p66_model.R` (section 11) and `R/p66_locmap.R` (section 12). Every random draw (day folds, non-detect subsamples, optimizer start jitter, bootstrap resamples) comes from R's generator with the fixed seeds set in the scripts, so a rerun gives identical results. The results in `results/` are from the run of 28-29 Dec 2026. The Python versions of the scripts (`*.py`, `requirements.txt`) are kept beside the R scripts for now.

## Data (`data/`)
| File | What |
|---|---|
| p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz | P66 open-path 5-min valid data, all compounds; `conc_ppb_or_NA_if_below_MDL` blank = below the per-value MDL |
| ccnd_wind5_cm6_cm8_cm10.csv.gz | CCND CM6/CM8/CM10 wind, vector-averaged 1 min → 5 min, local time (output of script 01) |
| p66_fenceline_paths.csv | 6 beam end points (reflector ends estimated from report Fig. 1) |
| p66_tanks_individual.csv | 19 tanks: location, diameter, benzene PTE |
| p66_path_source_bearings.csv | bearing from each beam midpoint to each source |
| p66_sources_for_simulation.csv, nustar_sources_for_simulation.csv | source inventory (v5) |

## Scripts (`scripts/`), run in order from `scripts/` with `Rscript`
Run times are from an 8-core Mac shared with other jobs.
1. `01_ccnd_wind_5min.R` (needs the seven CCND quarterly workbooks Q3 2024 to Q1 2026 in `data/ccnd_xlsx/` or the folder in `P66_CCND_XLSX`) → `data/ccnd_wind5_cm6_cm8_cm10.csv.gz`. The Q1 2025 workbook is corrupt (06–17 h missing); script 02 blanks Jan–Mar 2025.
2. `02_join_benzene_wind.R` → `data/p66_benzene_with_wind.csv.gz` (benzene only, joined to wind; input to scripts 03–05; not kept in git).
3. `03_fenceline_by_wind_section10.R` → `p66_onsite_vs_offsite_sector_detection.csv`.
4. `04_source_config_heldout_section11.R` (~4.5 h) → `p66_source_config_heldout_bootstrap.csv` (lognormal), `p66_source_config_heldout_tobit.csv`, `p66_source_config_rates_tobit.csv`, `p66_inventory_detection_check.csv`; intermediate `p66_cv_rows.csv`, `p66_cv_Q.csv` (not kept in git).
4b. `04b_tobit_start_stability.R` (~5 h) → `p66_tobit_start_stability.csv`, `p66_tobit_start_fits.csv`: the section 11 Tobit fits from five optimizer starts, with the best-of-starts held-out dLL.
5. `05_location_map_heldout_job.R <WIND>` for WIND in CM8, CM10, CM6, CM6+15 (~5 h each, the four in parallel) → `results/locmap/<WIND>.rds` (not kept in git).
6. `06_location_map_summary.R` → `p66_source_location_heldout_map.csv`, `p66_source_location_heldout_summary.csv`, and `p66_source_location_scan.csv` (censored-lognormal held-out gain and fitted rate per cell for CM8, CM10 and CM6: the website's map input).
7. `07_location_win_frequency.R` → `p66_source_location_win_frequency.csv` (share of 2,000 day-bootstrap draws in which each cell has the largest held-out gain); `07b_tobit_maps.R` → `p66_source_location_tobit_maps.png`.
5b. `05b_location_map_multistart.R <WIND>` (~10–12 h each, the four in parallel) → `results/locmap_multistart/<WIND>.rds` (not kept in git): every section 12 Tobit fit from five optimizer starts (as 04b), keeping per fold the start with the best training fit. Then scripts 06, 07 and 07b with `P66_LOCMAP=locmap_multistart P66_SUFFIX=_multistart` → the same files with suffix `_multistart`.

## Results
**What the analyses support.** (1) Benzene at the fence is explained better by a source at the loading rack than by background alone: with the censored lognormal model at every wind, and with the Tobit model at CM8 and CM10. (2) Adding the other candidate sources (tanks, the rack's north-central point, NuStar, Suncor, the vapour combustor) to the rack does not improve the held-out fit. (3) Those smaller sources cannot be told apart from background: with the lognormal model their held-out gains are within a few units of zero. **The Tobit fits depend on the optimizer start:** L-BFGS-B reports convergence from every start but stops at different local optima, so single-start Tobit values are not reliable on their own. The Tobit values below keep, in each fold, the start with the best training fit (five starts), which does not guarantee the global optimum. Tobit cell-level detail at CM6 and CM6+15, and the counts of cells beating background, change with the random draws and are not used.

**Section 10 (script 03), detection % with wind from inside P66 vs from NuStar/Suncor, ratio (95% day-block bootstrap interval):**
- CM8: path 4 5.5 vs 3.8 (1.45×), path 5 8.2 vs 4.4 (1.88×), path 6 23.8 vs 12.1 (1.98×)
- CM10: path 4 4.6 vs 2.8 (1.62×), path 5 9.5 vs 2.6 (3.61×), path 6 25.7 vs 15.7 (1.64×)
- CM6: path 4 5.6 vs 2.7 (2.04×), path 5 10.1 vs 1.3 (7.71×), path 6 18.3 vs 16.3 (1.12×, 0.98–1.30)
- CM6+15°: path 4 5.8 vs 2.9 (2.01×), path 5 11.3 vs 1.5 (7.37×), path 6 20.3 vs 17.7 (1.15×)

**Section 11 (scripts 04, 04b), held-out ΔLL vs background (95% day-block bootstrap interval):**
- Censored lognormal, rackNE alone: CM8 1756.4 (1234.3 to 2265.8), CM10 2753.3 (2210.3 to 3331.4), CM6 693.1 (494.0 to 902.6), CM6+15 462.8 (303.0 to 619.1); fraction of days better 0.712, 0.604, 0.653, 0.669. Tanks, rackNC and offsite (NuStar + Suncor): |ΔLL| < 6.
- Tobit, best of five starts (`p66_tobit_start_stability.csv`, `dLL_best_of_starts`), rackNE alone: CM8 749.7 (115.8 to 1207.5), CM10 623.1 (245.5 to 962.2), CM6 −8.4 (−58.3 to 38.7), CM6+15 −12.5 (−29.5 to −1.4). Full minus rackNE vs full: CM8 −753.9 (−1237.6 to −107.1), CM10 −656.4 (−975.9 to −287.2), CM6 −1.5 (−81.4 to 69.4), CM6+15 10.5 (−17.1 to 39.4). At CM8 and CM10 the Tobit also favours rackNE (removing it from the full model loses fit), in line with the lognormal test. At CM6 and CM6+15 the Tobit comparisons are undetermined.
- Inventory check: path 2 tanks at the TRI rate are predicted above the MDL 2.92% of the time (CM8), against observed detection 0.26%.

**Section 12 (scripts 05–07, 05b), best single-source cell of 176 (11 latitudes × 16 longitudes, about 56 m × 60 m), held-out ΔLL (95% interval), distance to the plan rack (39.797649, −104.938393), cells not distinguishable from the best:**
| Wind | Censored lognormal | Tobit, five starts |
|---|---|---|
| CM8 | 39.7975, −104.9381; 1494.3 (1042.6 to 1945.3); 30 m; 1 cell | 39.7980, −104.9388; 785.6 (493.7 to 1049.0); 52 m; 5 cells (30–80 m) |
| CM10 | 39.7975, −104.9381; 2438.7 (1953.7 to 2946.3); 30 m; 1 cell | 39.7975, −104.9388; 1315.9 (923.3 to 1713.4); 38 m; 2 cells (38–80 m) |
| CM6 | 39.7975, −104.9388; 865.4 (620.4 to 1109.9); 38 m; 1 cell | 39.7965, −104.9409; 555.2 (160.2 to 1232.9); 249 m; 8 cells (38–644 m) |
| CM6+15 | 39.7975, −104.9388; 481.0 (325.7 to 649.6); 38 m; 2 cells (30–38 m) | 39.7965, −104.9409; 628.0 (220.3 to 1360.0); 249 m; 5 cells (119–698 m) |

Bootstrap win frequency of the lognormal best cell: CM8 0.98, CM10 1.00, CM6 0.995, CM6+15 0.85 (0.15 for the 30 m cell). Tobit, five starts: CM8 0.49 / 0.43 / 0.07 for the 38, 52 and 30 m cells; CM10 0.90 for the 38 m cell; at CM6 and CM6+15 the wins are split between cells 38 to 698 m from the rack. With both models, at CM8 and CM10 the source is within about 80 m of the plan rack. At CM6 and CM6+15 only the lognormal model places it at the rack.

## Caveats
Wind is off-site (CCND, 1–2 km away); P66's own 5-min Met 1 record is not public. Beam height (2 m) and reflector ends are assumed; Gaussian plume without downwash. Fitted rates are model-dependent and are not emission estimates.
