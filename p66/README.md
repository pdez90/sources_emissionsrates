# P66 import: Phillips 66 Commerce City terminal, benzene fenceline analyses

Branch `p66-import`. Scripts reproduce the Phillips 66 (P66) results in the combined paper: fenceline-by-wind attribution (README section 10 of the source thread), source-configuration held-out test (section 11) and the 2-D held-out localization map (section 12). All inputs are public (P66 HB21-1189 fenceline data packets; CCND public quarterly wind workbooks; CDPHE/EPA permit and NEI/TRI values). No credentials are used.

Scripts are the analysis-notebook cells, extracted verbatim and run in order; only file paths were changed (`data/` in, `results/` out). Python 3.11, numpy, pandas, scipy, openpyxl; the versions of the
18 Dec 2026 re-run are pinned in `requirements.txt` (`pip install -r p66/requirements.txt`, or the same versions from conda-forge).

**Reference outputs (18 Dec 2026).** The results in `results/` were regenerated with Python 3.11.18 and the versions in
`requirements.txt`; they replace the earlier outputs, whose library versions were not recorded. Changes from the earlier
outputs: section 10 and the inventory check identical; lognormal held-out dLL identical (CM8 rackNE 1814.3, CM10 2715.2) with
bootstrap intervals shifted (CM8 rackNE 1244.1-2312.5 -> 1286.5-2365.0); Tobit CM10 rackNE -3804.7 -> -3804.9, CM6 rackNE
4.1 -> 15.4, full minus rackNE CM8 -845.5 -> -877.8, CM10 -575.5 -> -565.2, CM6 267.2 -> 247.1, CM6+15 -33.3 -> -5.3, CM8
NuStar 1787.0 -> 1731.6, CM6 additive -13.0 -> 11.2; location map best cells unchanged, censored-lognormal best dLL CM8 1549.8
-> 1550.3 and CM10 2418.0 -> 2418.1, cells beating background CM10 18 -> 20 (lognormal). A Python 3.9 run gave the same kind of
differences, so they come from library versions (random-number streams and optimizer paths). The Tobit fits' sensitivity to
the optimizer start is checked by `04b_tobit_start_stability.py` (~1.5 h with 4 threads; see section 11 below).

## Data (`data/`)
| File | What |
|---|---|
| p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz | P66 open-path 5-min valid data, all compounds; `conc_ppb_or_NA_if_below_MDL` blank = below the per-value MDL |
| ccnd_wind5_cm6_cm8_cm10.csv.gz | CCND CM6/CM8/CM10 wind, vector-averaged 1 min → 5 min, local time (output of script 01) |
| p66_fenceline_paths.csv | 6 beam end points (reflector ends estimated from report Fig. 1) |
| p66_tanks_individual.csv | 19 tanks: location, diameter, benzene PTE |
| p66_path_source_bearings.csv | bearing from each beam midpoint to each source |
| p66_sources_for_simulation.csv, nustar_sources_for_simulation.csv | source inventory (v5) |

## Scripts (`scripts/`), run in order
1. `01_ccnd_wind_5min.py` (optional; needs the CCND xlsx in `data/ccnd_xlsx/`) → `ccnd_wind5_cm6_cm8_cm10.csv.gz`. Q1 2025 workbook is corrupt (06–17 h missing); script 02 blanks Jan–Mar 2025.
2. `02_join_benzene_wind.py` → `data/p66_benzene_with_wind.csv.gz` (benzene only, joined to wind; input to scripts 03–05).
3. `03_fenceline_by_wind_section10.py` → `p66_onsite_vs_offsite_sector_detection.csv`.
4. `04_source_config_heldout_section11.py` (~45 min) → `p66_source_config_heldout_bootstrap.csv` (lognormal), `p66_source_config_heldout_tobit.csv`, `p66_source_config_rates_tobit.csv`, `p66_inventory_detection_check.csv`. It also writes `p66_inventory_rate_consistency.csv` and `p66_inventory_rate_profile.csv`: **not valid results** (degenerate lognormal background), do not use.
4b. `04b_tobit_start_stability.py` (~1.5 h) → `p66_tobit_start_stability.csv`, `p66_tobit_start_fits.csv`: the section 11 Tobit fits from five optimizer starts, with the best-of-starts held-out dLL.
5. `05_location_map_heldout_job.py <WIND>` for WIND in CM8, CM10, CM6, CM6+15 (~30 min each, can run in parallel) → `results/locmap/<WIND>.npz`.
6. `06_location_map_summary.py` → `p66_source_location_heldout_map.csv`, `p66_source_location_heldout_summary.csv`.
7. `07_location_win_frequency.py` → `p66_source_location_win_frequency.csv` (share of 2,000 day-bootstrap draws in which each cell has the largest held-out gain); `07b_tobit_maps.R` → `p66_source_location_tobit_maps.png`.
5b. `05b_location_map_multistart.py <WIND>` (~2.8 h each with one thread, the four in parallel) → `results/locmap_multistart/<WIND>.npz`: every section 12 Tobit fit from five optimizer starts (as 04b), keeping per fold the start with the best training fit. Then scripts 06, 07 and 07b with `P66_LOCMAP=locmap_multistart P66_SUFFIX=_multistart` → the same files with suffix `_multistart`.

Reference outputs are in `results/`.

## Numbers each script should reproduce
Model fits use fixed seeds, so ΔLL totals and "fraction of days better" should match exactly. Bootstrap CIs in script 03/04 depend on the random stream order and should match to within bootstrap noise (the original run shared one generator across cells).

**Section 10 (script 03), detection % with wind from inside P66 vs from NuStar/Suncor, ratio:**
- CM8: path 4 5.5 vs 3.8 (1.45×), path 5 8.2 vs 4.4 (1.88×), path 6 23.8 vs 12.1 (1.98×)
- CM10: path 4 4.6 vs 2.8 (1.62×), path 5 9.5 vs 2.6 (3.61×), path 6 25.7 vs 15.7 (1.64×)
- CM6: path 4 5.6 vs 2.7 (2.04×), path 5 10.1 vs 1.3 (7.7×), path 6 18.3 vs 16.3 (1.12×, CI 0.98–1.29)
- CM6+15°: path 4 5.8 vs 2.9 (2.01×), path 5 11.3 vs 1.5 (7.37×), path 6 20.3 vs 17.7 (1.15×)

**Section 11 (script 04), held-out ΔLL vs background:**
- Lognormal, rackNE alone: CM8 1814.3, CM10 2715.2, CM6 698.4, CM6+15 466.7 (fraction of days better 0.703, 0.600, 0.645, 0.658). Tanks, rackNC, offsite: |ΔLL| < 5.
- Tobit, rackNE alone: CM8 2943.9, CM10 −3804.9, CM6 15.4, CM6+15 −17.2. Full minus rackNE vs full: CM8 −877.8, CM10 −565.2, CM6 247.1, CM6+15 −5.3.
- **Tobit optimizer stability (script 04b).** Refitting every Tobit model of script 04 from five starts (same folds and subsamples) moves the held-out dLL by hundreds to thousands of units: L-BFGS-B reports convergence from every start but stops at different local optima (training objective up to ~1,000 units above the best start). The script-04 Tobit values above therefore depend on the start and are not reliable on their own. Keeping, in each fold, the start with the highest training likelihood (`p66_tobit_start_stability.csv`, `dLL_best_of_starts`): rackNE alone CM8 765.6 (104.5 to 1278.0), CM10 586.7 (191.7 to 978.1), CM6 21.2 (−35.2 to 87.3), CM6+15 −10.1 (−29.3 to 0.9); full minus rackNE vs full CM8 −859.6 (−1287.9 to −349.5), CM10 −542.4 (−934.2 to −95.2), CM6 −21.1 (−84.9 to 34.6), CM6+15 −20.4 (−63.2 to 4.7). At CM8 and CM10 the Tobit therefore also favours rackNE (removing it from the full model loses fit), in line with the lognormal test; CM10 rackNE changes sign from script 04's −3804.9. At CM6 and CM6+15 every Tobit comparison changes sign across starts or versions (including CM6 additive and CM6+15 full minus rackNE) and its interval spans zero: undetermined. Five starts do not guarantee the global optimum.
- Inventory check: path 2 tanks at TRI rate predicted above MDL 2.92% (CM8) vs observed detection 0.26%.

**Section 12 (scripts 05–06), best single-source cell (176 cells), held-out ΔLL, distance to plan rack, cells not distinguishable from best:**
| Wind | Lognormal | Tobit |
|---|---|---|
| CM8 | 39.7975, −104.9381; 1550.3; 30 m; 1 cell | 39.7975, −104.9388; 2886.5; 38 m; 109 cells |
| CM10 | 39.7975, −104.9381; 2418.1; 30 m; 1 cell | 39.7975, −104.9388; 1229.1; 38 m; 2 cells |
| CM6 | 39.7975, −104.9388; 865.0; 38 m; 1 cell | 39.7965, −104.9395; 505.4; 159 m; 4 cells (38–249 m) |
| CM6+15 | 39.7975, −104.9388; 485.0; 38 m; 2 cells | 39.7965, −104.9409; 575.8; 249 m; 3 cells (119–249 m) |

**Section 12 Tobit from five optimizer starts (script 05b, best training fit per fold; `p66_source_location_heldout_summary_multistart.csv`).** The script-05 Tobit map uses one start, and section 11 showed that the Tobit optimizer stops at different solutions from different starts. Best cell; held-out ΔLL (95% CI); distance to plan rack; cells not distinguishable from best; bootstrap win frequency of the leading cells (`p66_source_location_win_frequency_multistart.csv`):
| Wind | Tobit, five starts | script 05 (one start) |
|---|---|---|
| CM8 | 39.7980, −104.9388; 730.8 (328.7 to 1034.6); 52 m; 5 cells (30–80 m); wins 0.42 / 0.34 / 0.19 for the 38 m, 52 m and 30 m cells | 39.7975, −104.9388; 2886.5 (986.2 to 6429.7); 38 m; 109 cells (30–752 m) |
| CM10 | 39.7975, −104.9388; 1220.4 (790.1 to 1624.5); 38 m; 2 cells; wins 0.96 | 1229.1; same cell |
| CM6 | 39.7965, −104.9395; 505.8 (229.0 to 935.3); 159 m; 4 cells (38–249 m); wins 0.39 / 0.31 / 0.28 for the 159, 38 and 249 m cells | 505.4; same cell |
| CM6+15 | 39.7965, −104.9409; 575.7 (212.1 to 1194.7); 249 m; 3 cells (119–249 m); wins 0.90 | 575.8; same cell |

With five starts, the CM10, CM6 and CM6+15 maps are unchanged (best cells identical, ΔLL within 9). The CM8 map changes. The best-fitting background from five starts fits better than script 05's single-start background, so every cell's gain over it is smaller. The cells indistinguishable from the best drop from 109 (30–752 m from the rack) to 5 (30–80 m), all beside the plan rack. The CM8 single-start Tobit map (2886.5; 109 cells) therefore reflected the optimizer start, not the data. At CM8 and CM10 the five-start Tobit agrees with the lognormal model: the source is within about 80 m of the rack. At CM6 and CM6+15 the Tobit best cell is 159–249 m from the rack and the rack cell is not among the best (as with one start). Five starts do not guarantee the global optimum.

## Caveats
Wind is off-site (CCND, 1–2 km away); P66's own 5-min Met 1 record is not public. Beam height (2 m) and reflector ends are assumed; Gaussian plume without downwash. Fitted rates are model-dependent and are not emission estimates.
