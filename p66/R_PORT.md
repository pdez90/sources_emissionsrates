# R ports of the P66 Python scripts

Each Python script is kept until its R port reproduces the reference outputs in `results/`. The checks below were run on
19 Dec 2026 against the Python 3.11 environment of `requirements.txt` (R 4.3.3, data.table 1.17.8).

| Script | R port | Check | Result |
|---|---|---|---|
| 02_join_benzene_wind.py | 02_join_benzene_wind.R | Output CSV against the Python output, column by column | Same rows, order, missing values and text columns; numbers differ by at most 6e-13 (decimal formatting of the CSV). |
| 03_fenceline_by_wind_section10.py | 03_fenceline_by_wind_section10.R | `p66_onsite_vs_offsite_sector_detection.csv` and every printed table | Detection percentages, ratios, counts (n_P66, n_off, n_days), bearings, distances, sector tables, peak sectors and lobe means identical. Bootstrap intervals use R's random stream, so they differ from the Python ones by bootstrap noise only: over six seeds in each language, the mean interval endpoints differ by a median 0.000-0.017 (percentage points) and 0.001-0.002 (ratios), with the same seed-to-seed spread (SD 0.05 percentage points, 0.014-0.018 for ratios); 1 of 60 endpoint comparisons has abs(t) > 3. |
| 06_location_map_summary.py | 06_location_map_summary.R | Run on the Python 3.11 location maps (both `locmap` and `locmap_multistart`, converted to .rds) | Held-out dLL per cell and best cells identical. Bootstrap-based fields differ by bootstrap noise: best-cell CI endpoints by up to ~40 units; cells beating background differ by 0-2 per row; cells indistinguishable from best equal except CM8 Tobit (single-start map) 109 (Python) vs 100 (R), a wide, flat region where the count depends on the draws. |
| 07_location_win_frequency.py | 07_location_win_frequency.R | As 06 | dLL identical; win frequencies differ by at most 0.015. |
| 04, 04b, 05, 05b | R/p66_model.R, R/p66_locmap.R and the scripts of the same names | Footprints and design matrix (CM8) vs Python: identical apart from values below 1e-150 (relative difference up to 1e-8). Full fits: in progress, run on the numpy draws (P66_PY_DRAWS) | Pending. |

`tools/export_numpy_draws.py` (validation only) writes the numpy folds, subsample uniforms and jitter normals, so an R run with
`P66_PY_DRAWS=<dir>` uses exactly the Python draws; without it the R scripts use R's own generator.
