# R ports of the P66 Python scripts

Each Python script is kept until its R port reproduces the reference outputs in `results/`. The checks below were run on
19 Dec 2026 against the Python 3.11 environment of `requirements.txt` (R 4.3.3, data.table 1.17.8).

| Script | R port | Check | Result |
|---|---|---|---|
| 01_ccnd_wind_5min.py | 01_ccnd_wind_5min.R (readxl) | Run on the seven CCND workbooks Q3 2024 to Q1 2026 (`P66_CCND_XLSX`); the Python script rerun on the same files on 28 Dec 2026 reproduces the committed `data/ccnd_wind5_cm6_cm8_cm10.csv.gz` (differences below 3e-13). | Same 184,032 five-minute stamps and the same missing values. Values identical except about 80 five-minute bins on 2024-12-31 18:00-23:59 and 2025-04-01 05:00-05:59, minutes that are in two workbooks (the corrupt Q1 2025 file also holds them). Python sorts the joined minutes with an unstable sort and keeps the first copy, so it mixes the two workbooks minute by minute; R takes the workbook of the minute's own quarter. Up to 2.2 m/s and 178 deg in those bins. Script 02 blanks only Jan-Mar 2025, so these bins reach scripts 03-05. |
| 02_join_benzene_wind.py | 02_join_benzene_wind.R | Output CSV against the Python output, column by column | Same rows, order, missing values and text columns; numbers differ by at most 6e-13 (decimal formatting of the CSV). |
| 03_fenceline_by_wind_section10.py | 03_fenceline_by_wind_section10.R | `p66_onsite_vs_offsite_sector_detection.csv` and every printed table | Detection percentages, ratios, counts (n_P66, n_off, n_days), bearings, distances, sector tables, peak sectors and lobe means identical. Bootstrap intervals use R's random stream, so they differ from the Python ones by bootstrap noise only: over six seeds in each language, the mean interval endpoints differ by a median 0.000-0.017 (percentage points) and 0.001-0.002 (ratios), with the same seed-to-seed spread (SD 0.05 percentage points, 0.014-0.018 for ratios); 1 of 60 endpoint comparisons has abs(t) > 3. |
| 06_location_map_summary.py | 06_location_map_summary.R | Run on the Python 3.11 location maps (both `locmap` and `locmap_multistart`, converted to .rds) | Held-out dLL per cell and best cells identical. Bootstrap-based fields differ by bootstrap noise: best-cell CI endpoints by up to ~40 units; cells beating background differ by 0-2 per row; cells indistinguishable from best equal except CM8 Tobit (single-start map) 109 (Python) vs 100 (R), a wide, flat region where the count depends on the draws. |
| 07_location_win_frequency.py | 07_location_win_frequency.R | As 06 | dLL identical; win frequencies differ by at most 0.015. |
| 04, 04b, 05, 05b | R/p66_model.R, R/p66_locmap.R and the scripts of the same names | Footprints and design matrix (CM8) vs Python: identical apart from values below 1e-150 (relative difference up to 1e-8). Full fits: in progress, run on the numpy draws (P66_PY_DRAWS) | Pending. |

`tools/export_numpy_draws.py` (validation only) writes the numpy folds, subsample uniforms and jitter normals, so an R run with
`P66_PY_DRAWS=<dir>` uses exactly the Python draws; without it the R scripts use R's own generator.

## 04b full run (20 Dec 2026), R on the numpy draws against the Python 3.11 reference

Best-of-five-starts held-out dLL, 36 rows (4 winds x 9 comparisons):
- Where the evidence is strong the two agree: rackNE beats the background at CM8 (R 778, Python 766; 95% day-bootstrap 90 to 1262 and 105 to 1278) and CM10 (581 and 587); the large negative rows (tanks, additive, NuStar, Suncor, full(rackNE) at CM8 and CM10) differ by 0.2-6%.
- Near zero they do not: 13 of 36 rows change sign, all with |dLL| < 60 and day-bootstrap intervals that include zero in both languages (CM6 and CM6+15 mostly). Per-start values differ much more (e.g. CM8 tanks start s0: R -765, Python 1355): L-BFGS-B in R (optim) and SciPy take different paths on this objective, which is the start sensitivity step 04b documents.
- Median |difference| 24 dLL units. Conclusions of section 11 (rackNE preferred at CM8 and CM10; nothing separable at CM6) are the same in both languages.
Python version kept: the R port reproduces the conclusions, not the numbers, of the unstable rows.
