# Changes in manuscript_numbers.md

Written by `scripts/133_manuscript_numbers_diff.R`: f6390f8 -> WORKTREE (relative tolerance 0.001). Rows are keyed by table title and their text cells; a row whose text changed shows as removed + added.

- Tables: 194 before, 218 now; 24 added, 0 removed.
- Changed numeric cells in tables present in both: 8513 (in 2165 rows of 93 tables); rows added to existing tables: 34; rows removed: 34.

## Changed values (old -> new), by table

**2025 Hite network estimate (transport, CM8-scaled wind) with alternative positions**

| row | changed (column: old -> new) |
|---|---|
| CM10 canister only | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.9 -> 18.4; site_median: 20.7 -> 21.4 |
| CM2 + CM8 web table | CM10: 14 -> 15.2 |
| CM5 canister only | CM10: 14 -> 15.2; CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| S1: CM2 web table | CM10: 14 -> 15.2 |
| S2: CM2 web + CM5 canister report | CM10: 14 -> 15.2 |
| primary (repo positions) | CM10: 14 -> 15.2; CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |

**2025 transport estimates: primary vs Q1 2025 dropped (sensitivity)**

| row | changed (column: old -> new) |
|---|---|
| Q1_2025_dropped_all_sites / Hite | ci_hi: 23.6 -> 24.6; ci_lo: 18 -> 18.6; site_median: 21.2 -> 21.8 |
| Q1_2025_dropped_all_sites / NNLS Asphalt | site_median: 21.6 -> 21.3 |
| Q1_2025_dropped_all_sites / NNLS Hite | site_median: 12.3 -> 14 |
| Q1_2025_dropped_all_sites / NNLS Suncor | site_median: 3.89 -> 3.69 |
| Q1_2025_dropped_all_sites / Refinery | ci_hi: 9.91 -> 9.49; ci_lo: 6.44 -> 6.57; site_median: 7.58 -> 7.62; t101_median: 5.59 -> 6.23 |
| Q1_2025_dropped_all_sites / Suncor | ci_hi: 9.91 -> 9.49; ci_lo: 6.44 -> 6.57; site_median: 7.58 -> 7.62; t101_median: 5.59 -> 6.23 |
| primary_CM8_Q1_masked / Hite | ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| primary_CM8_Q1_masked / NNLS Asphalt | site_median: 21.6 -> 21.4 |
| primary_CM8_Q1_masked / NNLS Hite | site_median: 11.9 -> 13.6 |
| primary_CM8_Q1_masked / NNLS Suncor | site_median: 3.91 -> 3.68 |
| primary_CM8_Q1_masked / Refinery | ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7; t101_median: 6.08 -> 6.09 |
| primary_CM8_Q1_masked / Suncor | ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7; t101_median: 6.08 -> 6.09 |

**AERMOD harmonisation ladder (step 86)**

| row | changed (column: old -> new) |
|---|---|
| 52 sites, all 5-min, asphalt / AERMOD / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / TRUE / all_5min | Q: 16.2 -> 16.6 |
| 52 sites, all 5-min, no asphalt / AERMOD / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / FALSE / all_5min | Q: 17.6 -> 17.8 |
| Gaussian, 52 sites hour-end no asphalt / Gaussian / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / FALSE / hour_end | Q: 20.4 -> 22 |
| Gaussian, step 63 configuration / Gaussian / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / TRUE / all_5min | Q: 20.7 -> 21.4 |
| drop asphalt from the screen / AERMOD / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / FALSE / all_5min | Q: 17.6 -> 17.8 |
| harmonised hourly means (AERMOD) / AERMOD / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / TRUE / hourly_mean | Q: 14.8 -> 16 |
| harmonised hourly means (base) / base / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / TRUE / hourly_mean | Q: 27.3 -> 27.8 |
| step 63 configuration / AERMOD / CM1 CM2 CM3 CM4 CM5 CM7 CM8 CM10 / TRUE / all_5min | Q: 16.2 -> 16.6 |

**All zeros-retained runs (estimates.csv)**

| row | changed (column: old -> new) |
|---|---|
| A_Q4_2025_birchwind / Hite / main / all | ci_lo: 8.01 -> 7.97; cm9: 62 -> 43.5; spread_log: 0.501 -> 0.518 |
| A_Q4_2025_birchwind / Hite / main / transport | ci_hi: 21.3 -> 24; ci_lo: 11.9 -> 12.1; cm9: 118.5 -> 83.5; site_median: 15.4 -> 16.7; spread_log: 0.387 -> 0.399 |
| A_Q4_2025_birchwind / Hite / north / all | ci_lo: 8.9 -> 8.74; cm9: 90.7 -> 77.5; site_median: 10.8 -> 10.9; spread_log: 0.651 -> 0.696 |
| A_Q4_2025_birchwind / Hite / north / transport | ci_hi: 18.6 -> 18.5; ci_lo: 10.6 -> 10.5; cm9: 158.4 -> 139.1; spread_log: 0.731 -> 0.788 |
| A_Q4_2025_birchwind / Hite / point / all | ci_hi: 11.3 -> 11.5; ci_lo: 7.8 -> 8.11; cm9: 74.7 -> 59.5; spread_log: 0.458 -> 0.512 |
| A_Q4_2025_birchwind / Hite / point / transport | ci_hi: 22.2 -> 22.1; ci_lo: 12 -> 12.1; cm9: 136.3 -> 111.6; spread_log: 0.4 -> 0.471 |
| A_Q4_2025_birchwind / Hite / split / all | ci_hi: 14.8 -> 15.3; ci_lo: 10.4 -> 10.7; cm9: 69.5 -> 53.1; site_median: 12.7 -> 13.1; spread_log: 0.375 -> 0.392 |
| A_Q4_2025_birchwind / Hite / split / transport | ci_hi: 24.8 -> 26.4; ci_lo: 14.9 -> 15; cm9: 130.2 -> 100.6; site_median: 18.7 -> 20; spread_log: 0.32 -> 0.341 |
| A_Q4_2025_birchwind / Hite / split / transport_dom1 | site_median: 23.7 -> 24.7 |
| A_Q4_2025_birchwind / Hite / split / transport_dom1e+09 | site_median: 27.1 -> 31.2 |
| A_Q4_2025_birchwind / Hite / split / transport_origgain0.64 | site_median: 18.7 -> 20 |
| A_Q4_2025_birchwind / Hite / split / transport_origgain0.83 | site_median: 18.7 -> 20 |
| A_Q4_2025_birchwind / Hite / split / transport_origgain1 | site_median: 18.7 -> 20 |
| A_Q4_2025_birchwind / Hite / split / transport_uniformgain0.7 | site_median: 26.7 -> 28.5 |
| A_Q4_2025_birchwind / Refinery / point / transport | ci_hi: 16.6 -> 16.3; ci_lo: 8.6 -> 8.21 |
| A_Q4_2025_birchwind / Suncor / point / transport | ci_hi: 16.6 -> 16.3; ci_lo: 8.6 -> 8.21 |
| B_cm8wind / Asphalt / point / all #2 | ci_hi: 13.2 -> 14.5; ci_lo: 9.58 -> 10.2; site_median: 11.2 -> 12.2 |
| B_cm8wind / Asphalt / point / all / Q4_2025 | ci_hi: 15.4 -> 15.9; ci_lo: 8.65 -> 9.29; site_median: 10.6 -> 11.2; site_min: 10.4 -> 10.6 |
| B_cm8wind / Asphalt / point / transport #2 | ci_lo: 13.3 -> 13.8; site_min: 12.1 -> 12.8 |
| B_cm8wind / Asphalt / point / transport / Q4_2025 | site_min: 14.5 -> 15.5 |
| B_cm8wind / Hite / split / all #2 | ci_hi: 15.3 -> 16.5; ci_lo: 13 -> 13.6; site_median: 14 -> 15.1 |
| B_cm8wind / Hite / split / all / Q4_2025 | ci_hi: 15.4 -> 15.8; ci_lo: 12.4 -> 12.6 |
| B_cm8wind / Hite / split / transport #2 | ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4; site_min: 14 -> 15.2 |
| B_cm8wind / Hite / split / transport / Q4_2025 | ci_hi: 25.6 -> 25.9; ci_lo: 18.5 -> 18.6; site_min: 15.5 -> 16.7 |
| B_cm8wind / Refinery / point / all #2 | ci_hi: 8.12 -> 8.53; ci_lo: 6.31 -> 6.48; site_median: 7.21 -> 7.53 |
| B_cm8wind / Refinery / point / all / Q4_2025 | ci_hi: 9.87 -> 9.9 |
| B_cm8wind / Refinery / point / transport #2 | ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7 |
| B_cm8wind / Refinery / point / transport / Q4_2025 | ci_hi: 15.5 -> 15.7; ci_lo: 10.3 -> 10.6; site_median: 12 -> 12.5 |
| B_cm8wind / Suncor / point / all #2 | ci_hi: 8.12 -> 8.53; ci_lo: 6.31 -> 6.48; site_median: 7.21 -> 7.53 |
| B_cm8wind / Suncor / point / all / Q4_2025 | ci_hi: 9.87 -> 9.9 |
| B_cm8wind / Suncor / point / transport #2 | ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7 |
| B_cm8wind / Suncor / point / transport / Q4_2025 | ci_hi: 15.5 -> 15.7; ci_lo: 10.3 -> 10.6; site_median: 12 -> 12.5 |
| C_native5min / Hite / split / transport | ci_hi: 23.8 -> 25; ci_lo: 18.5 -> 19; site_median: 21.4 -> 21.8 |
| C_native5min / Hite / split / transport / Q4_2025 | ci_hi: 33.6 -> 35.6; ci_lo: 22.7 -> 23.1 |
| C_native5min / Refinery / point / transport | ci_hi: 9.91 -> 10.3; ci_lo: 6.9 -> 7.2; site_median: 8.16 -> 8.55 |
| C_native5min / Refinery / point / transport / Q4_2025 | ci_hi: 19 -> 19.9; ci_lo: 11.8 -> 12.5; site_median: 15.6 -> 16.4 |

**Alt-kernel pieces (step 86)**

| row | changed (column: old -> new) |
|---|---|
| alt | Q: 104 -> 107; day_Q: 71.6 -> 74.5; night_Q: 90.6 -> 85.5 |
| area | Q: 35 -> 35.1; day_Q: 31.9 -> 32 |
| base | Q: 27.3 -> 27.8; day_Q: 27.3 -> 28.6; night_Q: 33.3 -> 36.7 |
| sigma | Q: 38.5 -> 38.7; day_Q: 38.5 -> 39.3; night_Q: 40.7 -> 41.6 |
| stab | night_Q: 71 -> 75.5 |

**Attributable exposure by site and time window**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / Oct 2025 - Jun 2026 / all hours | hite_pct_of_all_enh: 2.15 -> 2.23; hite_pct_of_conc: 1.5 -> 1.56; hite_pct_of_eligible_enh: 5.39 -> 5.57; suncor_pct_of_conc: 1.41 -> 1.48; suncor_pct_of_eligible_enh: 5.05 -> 5.32; unattributed_pct_of_all_enh: 95.4 -> 95.2; unattributed_pct_of_conc: 96.8 -> 96.6; unattributed_pct_of_eligible_enh: 88.4 -> 87.9 |
| BIRCH / Oct 2025 - Jun 2026 / daytime 08-18 | hite_pct_of_all_enh: 1.75 -> 1.81; hite_pct_of_conc: 1.15 -> 1.19; hite_pct_of_eligible_enh: 3 -> 3.1; suncor_pct_of_conc: 0.894 -> 0.94; suncor_pct_of_eligible_enh: 2.33 -> 2.45; unattributed_pct_of_all_enh: 96.5 -> 96.4; unattributed_pct_of_conc: 97.7 -> 97.6; unattributed_pct_of_eligible_enh: 94 -> 93.8 |
| BIRCH / Oct 2025 - Jun 2026 / night | hite_pct_of_all_enh: 2.25 -> 2.33; hite_pct_of_conc: 1.6 -> 1.65; hite_pct_of_eligible_enh: 6.37 -> 6.59; suncor_pct_of_conc: 1.55 -> 1.63; suncor_pct_of_eligible_enh: 6.18 -> 6.5; unattributed_pct_of_all_enh: 95.1 -> 94.9; unattributed_pct_of_conc: 96.5 -> 96.4; unattributed_pct_of_eligible_enh: 86 -> 85.5 |
| CM1 / all hours | hite_pct_of_all_enh: 3.86 -> 4; hite_pct_of_conc: 0.836 -> 0.865; hite_pct_of_eligible_enh: 9 -> 9.32; suncor_pct_of_conc: 0.472 -> 0.497; suncor_pct_of_eligible_enh: 5.09 -> 5.35; unattributed_pct_of_all_enh: 92.4 -> 92.1; unattributed_pct_of_conc: 98.4 -> 98.3; unattributed_pct_of_eligible_enh: 82.3 -> 81.7 |
| CM1 / daytime 08-18 | hite_pct_of_all_enh: 3.39 -> 3.51; hite_pct_of_conc: 0.592 -> 0.613; hite_pct_of_eligible_enh: 5.41 -> 5.6; suncor_pct_of_conc: 0.268 -> 0.282; suncor_pct_of_eligible_enh: 2.45 -> 2.58; unattributed_pct_of_all_enh: 94 -> 93.8; unattributed_pct_of_conc: 99 -> 98.9; unattributed_pct_of_eligible_enh: 90.5 -> 90.2 |
| CM1 / night | hite_pct_of_all_enh: 4.06 -> 4.2; hite_pct_of_conc: 0.976 -> 1.01; hite_pct_of_eligible_enh: 11.7 -> 12.1; suncor_pct_of_conc: 0.589 -> 0.62; suncor_pct_of_eligible_enh: 7.08 -> 7.44; unattributed_pct_of_all_enh: 91.7 -> 91.4; unattributed_pct_of_conc: 98 -> 97.9; unattributed_pct_of_eligible_enh: 76.1 -> 75.3 |
| CM10 / all hours | asphalt_pct_of_conc: 0.914 -> 0.88; asphalt_pct_of_eligible_enh: 4.6 -> 4.43; hite_pct_of_all_enh: 7.33 -> 6.75; hite_pct_of_conc: 5.92 -> 5.45; hite_pct_of_eligible_enh: 29.8 -> 27.4; suncor_pct_of_conc: 7.32 -> 6.57; suncor_pct_of_eligible_enh: 36.8 -> 33; unattributed_pct_of_all_enh: 82.5 -> 84; unattributed_pct_of_conc: 85.8 -> 87.1; unattributed_pct_of_eligible_enh: 28.8 -> 35.1 |
| CM10 / daytime 08-18 | asphalt_pct_of_conc: 0.752 -> 0.72; asphalt_pct_of_eligible_enh: 2.02 -> 1.93; hite_pct_of_all_enh: 7.53 -> 6.83; hite_pct_of_conc: 6 -> 5.44; hite_pct_of_eligible_enh: 16.1 -> 14.6; suncor_pct_of_conc: 9.22 -> 8.84; suncor_pct_of_eligible_enh: 24.7 -> 23.7; unattributed_pct_of_all_enh: 79.9 -> 81.2; unattributed_pct_of_conc: 84 -> 85; unattributed_pct_of_eligible_enh: 57.2 -> 59.8 |
| CM10 / night | asphalt_pct_of_conc: 0.95 -> 0.916; asphalt_pct_of_eligible_enh: 5.95 -> 5.73; hite_pct_of_all_enh: 7.29 -> 6.73; hite_pct_of_conc: 5.91 -> 5.46; hite_pct_of_eligible_enh: 37 -> 34.1; suncor_pct_of_conc: 6.89 -> 6.06; suncor_pct_of_eligible_enh: 43.1 -> 37.9; unattributed_pct_of_all_enh: 83 -> 84.7; unattributed_pct_of_conc: 86.2 -> 87.6; unattributed_pct_of_eligible_enh: 14 -> 22.2 |
| CM2 / all hours | asphalt_pct_of_conc: 1.43 -> 1.3; asphalt_pct_of_eligible_enh: 3.68 -> 3.34; hite_pct_of_all_enh: 22.6 -> 23.4; hite_pct_of_conc: 18.2 -> 18.9; hite_pct_of_eligible_enh: 47 -> 48.6; suncor_pct_of_conc: 4.02 -> 5.53; suncor_pct_of_eligible_enh: 10.4 -> 14.3; unattributed_pct_of_all_enh: 70.7 -> 68.2; unattributed_pct_of_conc: 76.3 -> 74.3; unattributed_pct_of_eligible_enh: 39 -> 33.8 |
| CM2 / daytime 08-18 | asphalt_pct_of_conc: 1.38 -> 1.25; asphalt_pct_of_eligible_enh: 2.45 -> 2.21; hite_pct_of_all_enh: 38.4 -> 42.5; hite_pct_of_conc: 30.2 -> 33.3; hite_pct_of_eligible_enh: 53.6 -> 59.2; suncor_pct_of_conc: 4.54 -> 6.61; suncor_pct_of_eligible_enh: 8.06 -> 11.7; unattributed_pct_of_all_enh: 54 -> 47.5; unattributed_pct_of_conc: 63.9 -> 58.8; unattributed_pct_of_eligible_enh: 35.9 -> 26.8 |
| CM2 / night | asphalt_pct_of_conc: 1.44 -> 1.31; asphalt_pct_of_eligible_enh: 4.25 -> 3.87; hite_pct_of_all_enh: 18.3 -> 18.2; hite_pct_of_conc: 14.9 -> 14.8; hite_pct_of_eligible_enh: 43.9 -> 43.7; suncor_pct_of_conc: 3.88 -> 5.23; suncor_pct_of_eligible_enh: 11.4 -> 15.4; unattributed_pct_of_all_enh: 75.2 -> 73.7; unattributed_pct_of_conc: 79.8 -> 78.6; unattributed_pct_of_eligible_enh: 40.4 -> 37 |
| CM3 / all hours | hite_pct_of_all_enh: 0.705 -> 0.73; hite_pct_of_conc: 0.395 -> 0.408; hite_pct_of_eligible_enh: 1.63 -> 1.68; suncor_pct_of_conc: 0.211 -> 0.222; suncor_pct_of_eligible_enh: 0.871 -> 0.916; unattributed_pct_of_eligible_enh: 96.9 -> 96.8 |
| CM3 / daytime 08-18 | hite_pct_of_all_enh: 0.916 -> 0.948; hite_pct_of_conc: 0.57 -> 0.59; hite_pct_of_eligible_enh: 1.27 -> 1.32; suncor_pct_of_conc: 0.263 -> 0.276; suncor_pct_of_eligible_enh: 0.586 -> 0.617; unattributed_pct_of_all_enh: 98.3 -> 98.2 |
| CM3 / night | hite_pct_of_all_enh: 0.665 -> 0.688; hite_pct_of_conc: 0.365 -> 0.378; hite_pct_of_eligible_enh: 1.75 -> 1.81; suncor_pct_of_conc: 0.203 -> 0.213; suncor_pct_of_eligible_enh: 0.973 -> 1.02; unattributed_pct_of_eligible_enh: 96.6 -> 96.5 |
| CM4 / all hours | hite_pct_of_all_enh: 3.21 -> 3.32; hite_pct_of_conc: 1.43 -> 1.48; hite_pct_of_eligible_enh: 7.8 -> 8.07; suncor_pct_of_conc: 1.1 -> 1.16; suncor_pct_of_eligible_enh: 6.02 -> 6.33; unattributed_pct_of_all_enh: 93.8 -> 93.6; unattributed_pct_of_conc: 97.2 -> 97.1; unattributed_pct_of_eligible_enh: 85 -> 84.4 |
| CM4 / daytime 08-18 | hite_pct_of_all_enh: 3.67 -> 3.8; hite_pct_of_conc: 1.46 -> 1.5; hite_pct_of_eligible_enh: 5.64 -> 5.83; suncor_pct_of_conc: 0.927 -> 0.975; suncor_pct_of_eligible_enh: 3.59 -> 3.78; unattributed_pct_of_all_enh: 93.6 -> 93.3; unattributed_pct_of_eligible_enh: 90.1 -> 89.7 |
| CM4 / night | hite_pct_of_all_enh: 3.09 -> 3.2; hite_pct_of_conc: 1.42 -> 1.47; hite_pct_of_eligible_enh: 8.86 -> 9.17; suncor_pct_of_conc: 1.15 -> 1.21; suncor_pct_of_eligible_enh: 7.2 -> 7.58; unattributed_pct_of_all_enh: 93.9 -> 93.6; unattributed_pct_of_conc: 97.2 -> 97.1; unattributed_pct_of_eligible_enh: 82.4 -> 81.8 |
| CM5 / all hours | hite_pct_of_all_enh: 1.28 -> 1.32; hite_pct_of_conc: 0.614 -> 0.635; hite_pct_of_eligible_enh: 2.59 -> 2.68; suncor_pct_of_conc: 0.342 -> 0.36; suncor_pct_of_eligible_enh: 1.45 -> 1.52; unattributed_pct_of_all_enh: 97.7 -> 97.6; unattributed_pct_of_eligible_enh: 95.3 -> 95.2 |
| CM5 / daytime 08-18 | hite_pct_of_all_enh: 0.928 -> 0.96; hite_pct_of_conc: 0.519 -> 0.537; hite_pct_of_eligible_enh: 1.22 -> 1.26; suncor_pct_of_conc: 0.312 -> 0.329; suncor_pct_of_eligible_enh: 0.733 -> 0.771; unattributed_pct_of_all_enh: 98.3 -> 98.2; unattributed_pct_of_eligible_enh: 97.8 -> 97.7 |
| CM5 / night | hite_pct_of_all_enh: 1.41 -> 1.46; hite_pct_of_conc: 0.644 -> 0.666; hite_pct_of_eligible_enh: 3.65 -> 3.78; suncor_pct_of_conc: 0.352 -> 0.37; suncor_pct_of_eligible_enh: 2 -> 2.1; unattributed_pct_of_all_enh: 97.5 -> 97.4; unattributed_pct_of_eligible_enh: 93.5 -> 93.2 |
| CM6 / all hours / excluded from every estimate | hite_pct_of_all_enh: 13.1 -> 13.6; hite_pct_of_conc: 6 -> 6.2; hite_pct_of_eligible_enh: 24.2 -> 25; suncor_pct_of_conc: 1.95 -> 2.05; suncor_pct_of_eligible_enh: 7.85 -> 8.25; unattributed_pct_of_all_enh: 80 -> 79.3; unattributed_pct_of_conc: 90.9 -> 90.6; unattributed_pct_of_eligible_enh: 63.2 -> 62 |
| CM6 / daytime 08-18 / excluded from every estimate | hite_pct_of_all_enh: 10 -> 10.4; hite_pct_of_conc: 4.51 -> 4.67; hite_pct_of_eligible_enh: 14.9 -> 15.4; suncor_pct_of_conc: 1.17 -> 1.23; suncor_pct_of_eligible_enh: 3.88 -> 4.08; unattributed_pct_of_all_enh: 85.8 -> 85.4; unattributed_pct_of_conc: 93.6 -> 93.4; unattributed_pct_of_eligible_enh: 78.9 -> 78.2 |
| CM6 / night / excluded from every estimate | hite_pct_of_all_enh: 15.6 -> 16.1; hite_pct_of_conc: 7.18 -> 7.43; hite_pct_of_eligible_enh: 35.1 -> 36.3; suncor_pct_of_conc: 2.56 -> 2.7; suncor_pct_of_eligible_enh: 12.5 -> 13.2; unattributed_pct_of_all_enh: 75.4 -> 74.6; unattributed_pct_of_conc: 88.7 -> 88.3; unattributed_pct_of_eligible_enh: 44.8 -> 42.9 |
| CM7 / all hours | hite_pct_of_all_enh: 4.86 -> 5.03; hite_pct_of_conc: 3.6 -> 3.72; hite_pct_of_eligible_enh: 15 -> 15.5; suncor_pct_of_conc: 1.95 -> 2.05; suncor_pct_of_eligible_enh: 8.13 -> 8.56; unattributed_pct_of_all_enh: 91 -> 90.6; unattributed_pct_of_conc: 93.3 -> 93.1; unattributed_pct_of_eligible_enh: 72.1 -> 71.2 |
| CM7 / daytime 08-18 | hite_pct_of_all_enh: 3.64 -> 3.76; hite_pct_of_conc: 2.77 -> 2.86; hite_pct_of_eligible_enh: 6.76 -> 7; suncor_pct_of_conc: 1.59 -> 1.67; suncor_pct_of_eligible_enh: 3.88 -> 4.08; unattributed_pct_of_all_enh: 93.3 -> 93.1; unattributed_pct_of_conc: 94.9 -> 94.7; unattributed_pct_of_eligible_enh: 87.6 -> 87.1 |
| CM7 / night | hite_pct_of_all_enh: 5.3 -> 5.48; hite_pct_of_conc: 3.88 -> 4.01; hite_pct_of_eligible_enh: 21.3 -> 22; suncor_pct_of_conc: 2.08 -> 2.18; suncor_pct_of_eligible_enh: 11.4 -> 12; unattributed_pct_of_all_enh: 90.1 -> 89.8; unattributed_pct_of_conc: 92.8 -> 92.5; unattributed_pct_of_eligible_enh: 60.3 -> 59 |
| CM8 / all hours | hite_pct_of_all_enh: 10.8 -> 11.2; hite_pct_of_conc: 8.45 -> 8.74; hite_pct_of_eligible_enh: 51.2 -> 53; suncor_pct_of_conc: 5.92 -> 6.23; suncor_pct_of_eligible_enh: 35.9 -> 37.8; unattributed_pct_of_all_enh: 80.9 -> 80.1; unattributed_pct_of_conc: 85.1 -> 84.5; unattributed_pct_of_eligible_enh: 9.52 -> 5.88 |
| CM8 / daytime 08-18 | hite_pct_of_all_enh: 16.2 -> 16.8; hite_pct_of_conc: 13 -> 13.4; hite_pct_of_eligible_enh: 30.7 -> 31.8; suncor_pct_of_conc: 6.41 -> 6.74; suncor_pct_of_eligible_enh: 15.2 -> 16; unattributed_pct_of_all_enh: 74.8 -> 73.9; unattributed_pct_of_conc: 79.9 -> 79.1; unattributed_pct_of_eligible_enh: 52.3 -> 50.5 |
| CM8 / night | hite_pct_of_all_enh: 10.1 -> 10.5; hite_pct_of_conc: 7.89 -> 8.16; hite_pct_of_eligible_enh: 59.3 -> 61.3; suncor_pct_of_conc: 5.86 -> 6.17; suncor_pct_of_eligible_enh: 44 -> 46.3; unattributed_pct_of_all_enh: 81.7 -> 80.9; unattributed_pct_of_conc: 85.7 -> 85.1; unattributed_pct_of_eligible_enh: -7.3 -> -11.6 |
| CM9 / all hours / excluded from every estimate | asphalt_pct_of_conc: 0.918 -> 1.19; asphalt_pct_of_eligible_enh: 2.88 -> 3.73; hite_pct_of_all_enh: 4.49 -> 6.02; hite_pct_of_conc: 3.06 -> 4.09; hite_pct_of_eligible_enh: 9.59 -> 12.8; suncor_pct_of_conc: 0.935 -> 1.19; suncor_pct_of_eligible_enh: 2.94 -> 3.75; unattributed_pct_of_all_enh: 92.8 -> 90.5; unattributed_pct_of_conc: 95.1 -> 93.5; unattributed_pct_of_eligible_enh: 84.6 -> 79.7 |
| CM9 / daytime 08-18 / excluded from every estimate | asphalt_pct_of_conc: 1.23 -> 1.29; asphalt_pct_of_eligible_enh: 2.91 -> 3.05; hite_pct_of_all_enh: 6.42 -> 8.05; hite_pct_of_conc: 4.28 -> 5.36; hite_pct_of_eligible_enh: 10.1 -> 12.7; suncor_pct_of_conc: 1.28 -> 1.32; suncor_pct_of_eligible_enh: 3.04 -> 3.14; unattributed_pct_of_all_enh: 89.8 -> 88; unattributed_pct_of_conc: 93.2 -> 92; unattributed_pct_of_eligible_enh: 83.9 -> 81.1 |
| CM9 / night / excluded from every estimate | asphalt_pct_of_conc: 0.83 -> 1.16; asphalt_pct_of_eligible_enh: 2.87 -> 4; hite_pct_of_all_enh: 3.96 -> 5.46; hite_pct_of_conc: 2.71 -> 3.74; hite_pct_of_eligible_enh: 9.38 -> 12.9; suncor_pct_of_conc: 0.837 -> 1.16; suncor_pct_of_eligible_enh: 2.89 -> 4; unattributed_pct_of_all_enh: 93.6 -> 91.2; unattributed_pct_of_conc: 95.6 -> 94; unattributed_pct_of_eligible_enh: 84.9 -> 79.1 |

**Attributable exposure, network summary (8 primary CCND sites)**

| row | changed (column: old -> new) |
|---|---|
| median over the 8 primary CCND sites / all hours | asphalt_pct_of_eligible_enh: 3.49 -> 3.34; hite_pct_of_all_enh: 4.36 -> 4.52; hite_pct_of_conc: 2.51 -> 2.6; hite_pct_of_eligible_enh: 12 -> 12.4; suncor_pct_of_conc: 1.52 -> 1.6; suncor_pct_of_eligible_enh: 7.07 -> 7.44; unattributed_pct_of_all_enh: 91.7 -> 91.4; unattributed_pct_of_conc: 95.3 -> 95.1; unattributed_pct_of_eligible_enh: 77.2 -> 76.4 |
| median over the 8 primary CCND sites / daytime 08-18 | asphalt_pct_of_conc: 0.481 -> 0.473; hite_pct_of_all_enh: 3.65 -> 3.78; hite_pct_of_conc: 2.11 -> 2.18; hite_pct_of_eligible_enh: 6.2 -> 6.41; suncor_pct_of_conc: 1.26 -> 1.32; suncor_pct_of_eligible_enh: 3.74 -> 3.93; unattributed_pct_of_all_enh: 93.4 -> 93.2; unattributed_pct_of_conc: 96.2 -> 96; unattributed_pct_of_eligible_enh: 88.8 -> 88.4 |
| median over the 8 primary CCND sites / night | asphalt_pct_of_eligible_enh: 4.11 -> 3.92; hite_pct_of_all_enh: 4.68 -> 4.84; hite_pct_of_conc: 2.65 -> 2.74; hite_pct_of_eligible_enh: 16.5 -> 17.1; suncor_pct_of_conc: 1.61 -> 1.7; suncor_pct_of_eligible_enh: 9.3 -> 9.78; unattributed_pct_of_all_enh: 90.9 -> 90.6; unattributed_pct_of_conc: 95 -> 94.8; unattributed_pct_of_eligible_enh: 68.2 -> 67.1 |
| pooled over the 8 primary CCND sites / all hours | asphalt_pct_of_conc: 0.408 -> 0.394; asphalt_pct_of_eligible_enh: 1.9 -> 1.84; hite_pct_of_all_enh: 6.39 -> 6.54; hite_pct_of_conc: 3.48 -> 3.56; hite_pct_of_eligible_enh: 16.2 -> 16.6; suncor_pct_of_conc: 1.85 -> 1.99; suncor_pct_of_eligible_enh: 8.63 -> 9.28; unattributed_pct_of_all_enh: 89.5 -> 89.1; unattributed_pct_of_conc: 94.3 -> 94; unattributed_pct_of_eligible_enh: 73.3 -> 72.3 |
| pooled over the 8 primary CCND sites / daytime 08-18 | asphalt_pct_of_conc: 0.345 -> 0.332; asphalt_pct_of_eligible_enh: 1 -> 0.966; hite_pct_of_all_enh: 8.33 -> 8.9; hite_pct_of_conc: 4.29 -> 4.58; hite_pct_of_eligible_enh: 12.5 -> 13.3; suncor_pct_of_conc: 1.62 -> 1.82; suncor_pct_of_eligible_enh: 4.72 -> 5.29; unattributed_pct_of_all_enh: 87.8 -> 86.9; unattributed_pct_of_conc: 93.7 -> 93.3; unattributed_pct_of_eligible_enh: 81.8 -> 80.4 |
| pooled over the 8 primary CCND sites / night | asphalt_pct_of_conc: 0.425 -> 0.412; asphalt_pct_of_eligible_enh: 2.38 -> 2.3; hite_pct_of_all_enh: 5.88 -> 5.93; hite_pct_of_conc: 3.25 -> 3.28; hite_pct_of_eligible_enh: 18.2 -> 18.3; suncor_pct_of_conc: 1.92 -> 2.04; suncor_pct_of_eligible_enh: 10.7 -> 11.4; unattributed_pct_of_all_enh: 89.9 -> 89.6; unattributed_pct_of_conc: 94.4 -> 94.3; unattributed_pct_of_eligible_enh: 68.7 -> 68 |

**Background methods (step 65; see run status in README)**

| row | changed (column: old -> new) |
|---|---|
| crosswind | Q_real: 11.9 -> 12.3; Q_true_implied: 19.5 -> 20.5; fp_osse_median: 2.19 -> 2.28; fp_osse_p95: 2.53 -> 2.62; hite_pct_all: 81.1 -> 81.4; hite_pct_among_placebos: 98 -> 99; implied_p05: 17.1 -> 17.7; implied_p95: 22.4 -> 22.7; intercept: 2.09 -> 2.15; placebo_all_gt5: 0.289 -> 0.286; placebo_all_median: 2.43 -> 2.84; placebo_all_p95: 18.2 -> 18; placebo_real_median: 0.932 -> 1.06; placebo_real_p95: 9.3 -> 7.2; ratio_q20: 0.609 -> 0.598; signal_over_placebo: 11 -> 11.3; slope: 0.501 -> 0.497 |
| gam | Q_real: 7.12 -> 7.61; Q_true_implied: 12.4 -> 14.1; fp_osse_median: 2.4 -> 2.42; fp_osse_p95: 2.88 -> 2.89; hite_pct_all: 91.9 -> 92.7; implied_p05: 8.18 -> 9.2; implied_p95: 15.5 -> 16.6; intercept: 2.21 -> 2.24; placebo_all_gt5: 0.159 -> 0.154; placebo_all_median: 0.393 -> 0.44; placebo_all_p95: 8.26 -> 8.37; placebo_real_median: 0.222 -> 0.313; placebo_real_p95: 3.4 -> 3.46; signal_over_placebo: 6.9 -> 7.3; slope: 0.379 -> 0.366 |
| q05_6h | Q_real: 21.6 -> 22.6; Q_true_implied: 25.1 -> 26.8; hite_pct_all: 79.2 -> 80; hite_pct_among_placebos: 98 -> 96.9; implied_p05: 20.8 -> 22.1; implied_p95: 31.7 -> 33.1; intercept: 7.12 -> 7.24; placebo_all_gt5: 0.97 -> 0.976; placebo_all_median: 12.8 -> 13; placebo_all_p95: 40.5 -> 39.9; placebo_real_median: 9.04 -> 9.53; placebo_real_p95: 19.3 -> 19.6; signal_over_placebo: 12.5 -> 13; slope: 0.573 -> 0.569 |
| q10_12h | Q_real: 22.5 -> 24.1; Q_true_implied: 24.2 -> 27.2; hite_pct_all: 78.9 -> 80; hite_pct_among_placebos: 97 -> 96.9; implied_p05: 20 -> 22; implied_p95: 31.5 -> 33.3; intercept: 8.36 -> 8.4; placebo_all_gt5: 0.981 -> 0.984; placebo_all_median: 14 -> 14.1; placebo_real_median: 9.61 -> 10.3; placebo_real_p95: 20.8 -> 21.8; ratio_q20: 0.979 -> 0.981; signal_over_placebo: 12.9 -> 13.8; slope: 0.593 -> 0.569 |
| q10_24h | Q_real: 23.4 -> 25.1; Q_true_implied: 22.9 -> 25.8; fp_osse_median: 10.9 -> 11; hite_pct_all: 77.8 -> 79.5; hite_pct_among_placebos: 96 -> 95.9; implied_p05: 18.1 -> 20.6; implied_p95: 31.1 -> 32.9; intercept: 9.97 -> 9.98; placebo_all_gt5: 0.989 -> 0.992; placebo_all_median: 16 -> 16.2; placebo_real_median: 12.4 -> 12.5; placebo_real_p95: 22.1 -> 23.3; signal_over_placebo: 11 -> 12.7; slope: 0.586 -> 0.581 |
| q10_3h | Q_true_implied: 25 -> 24.9; hite_pct_all: 81.6 -> 81.4; hite_pct_among_placebos: 99 -> 98; implied_p95: 31.5 -> 31.2; intercept: 4.74 -> 4.81; placebo_all_gt5: 0.941 -> 0.943; placebo_real_median: 7.82 -> 8.21; ratio_q20: 0.732 -> 0.738; signal_over_placebo: 9.74 -> 9.34; slope: 0.518 -> 0.519 |
| q10_6h | Q_real: 20.7 -> 21.4; Q_true_implied: 25.2 -> 26.5; hite_pct_all: 79.7 -> 80.5; hite_pct_among_placebos: 98 -> 96.9; implied_p05: 20.9 -> 22; implied_p95: 31.7 -> 32.8; intercept: 6.33 -> 6.43; placebo_all_gt5: 0.957 -> 0.959; placebo_all_p95: 37.6 -> 37.5; placebo_real_median: 8.42 -> 8.69; placebo_real_p95: 17.5 -> 17.6; signal_over_placebo: 12.3 -> 12.7; slope: 0.559 -> 0.547 |
| q25_6h | Q_real: 17.4 -> 17.6; Q_true_implied: 25 -> 25.5; fp_osse_median: 5.39 -> 5.4; implied_p05: 21 -> 21.2; implied_p95: 31 -> 31.1; intercept: 4.15 -> 4.27; placebo_all_gt5: 0.841 -> 0.868; placebo_all_median: 9.13 -> 9.06; placebo_all_p95: 29.1 -> 28.8; placebo_real_median: 6.3 -> 6.47; placebo_real_p95: 12.8 -> 12.9; ratio_q20: 0.722 -> 0.724; slope: 0.525 -> 0.526 |
| q50_24h | Q_true_implied: 19.7 -> 19.6; hite_pct_all: 90.8 -> 90.3; implied_p95: 25 -> 25.3; intercept: 2.22 -> 2.28; placebo_all_median: 4.19 -> 4.06; placebo_all_p95: 14 -> 14.1; placebo_real_median: -0.005 -> 0.093; placebo_real_p95: 6.79 -> 6.73; ratio_q20: 0.632 -> 0.628; signal_over_placebo: 12.4 -> 12.3; slope: 0.525 -> 0.514 |
| q50_6h | Q_real: 7.03 -> 7.35; Q_true_implied: 16.2 -> 17.2; fp_osse_p95: 2.06 -> 2.09; hite_pct_all: 92.4 -> 94.3; implied_p05: 13 -> 13.8; implied_p95: 21 -> 22.1; intercept: 0.835 -> 0.887; placebo_all_gt5: 0.154 -> 0.165; placebo_all_median: 1.61 -> 1.64; placebo_all_p95: 7.27 -> 7.43; placebo_real_median: 0.911 -> 0.917; placebo_real_p95: 3.81 -> 3.69; ratio_q20: 0.416 -> 0.41; signal_over_placebo: 6.12 -> 6.43; slope: 0.389 -> 0.382 |
| upwind | Q_real: 15.1 -> 18.7; Q_true_implied: 25.5 -> 31.3; fp_osse_median: -1.15 -> -0.886; fp_osse_p95: 0.551 -> 0.695; hite_pct_all: 80.7 -> 82.9; hite_pct_among_placebos: 86 -> 88.7; implied_p05: 21.6 -> 26.5; implied_p95: 30 -> 36.1; intercept: -1.25 -> -0.946; placebo_all_gt5: 0.33 -> 0.346; placebo_all_median: 2.84 -> 3.53; placebo_all_p95: 213.6 -> 167.5; placebo_real_median: 1.68 -> 2.92; placebo_real_p95: 73.7 -> 51.4; ratio_q20: 0.577 -> 0.592; signal_over_placebo: 13.4 -> 15.8; slope: 0.64 -> 0.628 |

**Birch wind / Birch receptor reruns (Q4 2025 and later; Hite)**

| row | changed (column: old -> new) |
|---|---|
| birch / ccnd_birch / Q4_2025 / all / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | Q_tpy: 13.4 -> 13.6; ci_hi: 14.9 -> 15.6; ci_lo: 10.8 -> 11.1 |
| birch / ccnd_birch / Q4_2025 / transport / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | ci_hi: 24 -> 25.7; ci_lo: 14.9 -> 15.2 |
| birch / ccnd_birch / pooled_Q4_2025_Q2_2026 / all / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | Q_tpy: 13.4 -> 13.6; ci_hi: 15 -> 15.5; ci_lo: 10.9 -> 11.1 |
| birch / ccnd_birch / pooled_Q4_2025_Q2_2026 / transport / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | ci_hi: 24.5 -> 25.3; ci_lo: 14.1 -> 14.7 |
| cm8 / ccnd_birch / Q4_2025 / all / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | ci_hi: 15 -> 15.3; ci_lo: 11.8 -> 11.9 |
| cm8 / ccnd_birch / Q4_2025 / transport / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | ci_hi: 26.6 -> 26.9; ci_lo: 18.3 -> 18.4 |
| cm8 / ccnd_birch / pooled_Q4_2025_Q2_2026 / all / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | ci_hi: 14.7 -> 15.3; ci_lo: 11.7 -> 11.9 |
| cm8 / ccnd_birch / pooled_Q4_2025_Q2_2026 / transport / Hite / CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH | ci_hi: 26.7 -> 27.1; ci_lo: 17.9 -> 18 |

**Burden attribution by site (step 68)**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / Oct 2025 - Jun 2026 | hite_mod_mean_ppb: 0.0286 -> 0.0296; hite_share_of_enh: 0.0215 -> 0.0223; hite_share_of_observed: 0.015 -> 0.0156; hite_share_of_transport_obs: 0.0355 -> 0.0367; suncor_mod_mean_ppb: 0.0268 -> 0.0282; suncor_share_of_observed: 0.0141 -> 0.0148 |
| CM1 | hite_mod_mean_ppb: 0.0124 -> 0.0129; hite_share_of_enh: 0.0386 -> 0.04; hite_share_of_observed: 0.00836 -> 0.00865; hite_share_of_transport_obs: 0.0154 -> 0.0159; suncor_mod_mean_ppb: 0.00703 -> 0.0074; suncor_share_of_observed: 0.00472 -> 0.00497 |
| CM10 | asphalt_mod_mean_ppb: 0.0129 -> 0.0124; asphalt_share_of_observed: 0.00914 -> 0.0088; hite_mod_mean_ppb: 0.0835 -> 0.0769; hite_mod_mean_ppb_calibrated: 0.1 -> 0.0895; hite_outside_08_18: 0.816 -> 0.818; hite_share_of_enh: 0.0733 -> 0.0675; hite_share_of_observed: 0.0592 -> 0.0545; hite_share_of_transport_obs: 0.235 -> 0.216; suncor_mod_mean_ppb: 0.103 -> 0.0926; suncor_share_of_observed: 0.0732 -> 0.0657 |
| CM2 | asphalt_mod_mean_ppb: 0.0207 -> 0.0188; asphalt_share_of_observed: 0.0143 -> 0.013; hite_mod_mean_ppb: 0.264 -> 0.273; hite_outside_08_18: 0.638 -> 0.614; hite_share_of_enh: 0.226 -> 0.234; hite_share_of_observed: 0.182 -> 0.189; hite_share_of_transport_obs: 0.389 -> 0.402; suncor_mod_mean_ppb: 0.0582 -> 0.0801; suncor_share_of_observed: 0.0402 -> 0.0553 |
| CM3 | hite_mod_mean_ppb: 0.0108 -> 0.0111; hite_share_of_enh: 0.00705 -> 0.0073; hite_share_of_observed: 0.00395 -> 0.00408; hite_share_of_transport_obs: 0.0094 -> 0.00973; suncor_mod_mean_ppb: 0.00577 -> 0.00607; suncor_share_of_observed: 0.00211 -> 0.00222 |
| CM4 | hite_mod_mean_ppb: 0.063 -> 0.0652; hite_share_of_enh: 0.0321 -> 0.0332; hite_share_of_observed: 0.0143 -> 0.0148; hite_share_of_transport_obs: 0.0319 -> 0.033; suncor_mod_mean_ppb: 0.0486 -> 0.0511; suncor_share_of_observed: 0.011 -> 0.0116 |
| CM5 | hite_mod_mean_ppb: 0.0244 -> 0.0252; hite_share_of_enh: 0.0128 -> 0.0132; hite_share_of_observed: 0.00614 -> 0.00635; hite_share_of_transport_obs: 0.0133 -> 0.0138; suncor_mod_mean_ppb: 0.0136 -> 0.0143; suncor_share_of_observed: 0.00342 -> 0.0036 |
| CM6 | hite_mod_mean_ppb: 0.0803 -> 0.0831; hite_share_of_enh: 0.131 -> 0.136; hite_share_of_observed: 0.06 -> 0.062; hite_share_of_transport_obs: 0.112 -> 0.116; suncor_mod_mean_ppb: 0.0261 -> 0.0274; suncor_share_of_observed: 0.0195 -> 0.0205 |
| CM7 | hite_mod_mean_ppb: 0.018 -> 0.0187; hite_share_of_enh: 0.0486 -> 0.0503; hite_share_of_observed: 0.036 -> 0.0372; hite_share_of_transport_obs: 0.111 -> 0.115; suncor_mod_mean_ppb: 0.00979 -> 0.0103; suncor_share_of_observed: 0.0195 -> 0.0205 |
| CM8 | hite_mod_mean_ppb: 0.245 -> 0.253; hite_share_of_enh: 0.108 -> 0.112; hite_share_of_observed: 0.0845 -> 0.0874; hite_share_of_transport_obs: 0.367 -> 0.379; suncor_mod_mean_ppb: 0.172 -> 0.181; suncor_share_of_observed: 0.0592 -> 0.0623 |
| CM9 | asphalt_mod_mean_ppb: 0.0216 -> 0.0279; asphalt_share_of_observed: 0.00918 -> 0.0119; hite_mod_mean_ppb: 0.0718 -> 0.0962; hite_mod_mean_ppb_calibrated: 0.0865 -> 0.112; hite_outside_08_18: 0.693 -> 0.713; hite_share_of_enh: 0.0449 -> 0.0602; hite_share_of_observed: 0.0306 -> 0.0409; hite_share_of_transport_obs: 0.0681 -> 0.0912; suncor_mod_mean_ppb: 0.022 -> 0.0281; suncor_share_of_observed: 0.00935 -> 0.0119 |

**CCND diurnal profile 2025 (ppb by hour)**

| row | changed (column: old -> new) |
|---|---|
| h2s | mean: 2.71 -> 2.62 |
| h2s #10 | mean: 1.48 -> 1.27 |
| h2s #11 | mean: 1.4 -> 1.16 |
| h2s #12 | mean: 1.13 -> 0.967 |
| h2s #13 | mean: 1.11 -> 0.926 |
| h2s #14 | mean: 1.11 -> 0.93 |
| h2s #15 | mean: 1.12 -> 0.926 |
| h2s #16 | mean: 1.22 -> 1.03 |
| h2s #17 | mean: 1.37 -> 1.17 |
| h2s #18 | mean: 1.64 -> 1.44 |
| h2s #19 | mean: 1.91 -> 1.71 |
| h2s #2 | mean: 2.7 -> 2.62 |
| h2s #20 | mean: 2.19 -> 2.01 |
| h2s #21 | mean: 2.46 -> 2.3 |
| h2s #22 | mean: 2.51 -> 2.4 |
| h2s #23 | mean: 2.46 -> 2.36 |
| h2s #24 | mean: 2.55 -> 2.46 |
| h2s #3 | mean: 2.78 -> 2.71 |
| h2s #4 | mean: 2.95 -> 2.87 |
| h2s #5 | mean: 3.02 -> 2.94 |
| h2s #6 | mean: 2.95 -> 2.87 |
| h2s #7 | mean: 2.54 -> 2.47 |
| h2s #8 | mean: 2.1 -> 1.98 |
| h2s #9 | mean: 1.73 -> 1.54 |

**CM8 / Birch model-free sector contrast by 3-h bin (Hite-sector vs other enhancement, ppb)**

| row | changed (column: old -> new) |
|---|---|
| 2025, CM8 wind / CM8 / 00-03 | enh_other: 0.655 -> 0.656 |
| 2025, CM8 wind / CM8 / 03-06 | enh_from_hite: 3.17 -> 3.38; enh_other: 1.13 -> 1.36; excess: 2.04 -> 2.02 |
| 2025, CM8 wind / CM8 / 06-09 | enh_from_hite: 4.31 -> 5.36; enh_other: 1.9 -> 2.45; excess: 2.41 -> 2.91 |
| 2025, CM8 wind / CM8 / 09-12 | enh_from_hite: 6.79 -> 9.25; enh_other: 2.07 -> 2.82; excess: 4.72 -> 6.43 |
| 2025, CM8 wind / CM8 / 12-15 | enh_from_hite: 3.94 -> 5.4; enh_other: 0.999 -> 1.35; excess: 2.94 -> 4.05 |
| 2025, CM8 wind / CM8 / 15-18 | enh_from_hite: 5.94 -> 7.55; enh_other: 1.04 -> 1.42; excess: 4.89 -> 6.14 |
| 2025, CM8 wind / CM8 / 18-21 | enh_other: 0.585 -> 0.597 |

**CM9 2025 mean enhancement by wind sector vs modelled Hite at 20.7 t/yr from the old and new position**

| row | changed (column: old -> new) |
|---|---|
|  | model_old_ppb: 0.151 -> 0.084 |
|  #2 | model_old_ppb: 1.21 -> 1.38 |
|  #24 | model_old_ppb: 0.004 -> 0.003 |
|  #3 | model_old_ppb: 0.109 -> 0.663 |
|  #4 | model_old_ppb: 0.004 -> 0.019 |
|  #5 | model_old_ppb: 0 -> 0.001 |

**CM9 included (CM9 is excluded from every published estimate)**

| row | changed (column: old -> new) |
|---|---|
| CM9 excluded (primary) | ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| CM9 included, new position all 2025 | ci_hi: 24.1 -> 25.2; ci_lo: 18.3 -> 18.7; site_median: 21.3 -> 21.5 |
| CM9 included, old until 2025-04-01 then new | ci_hi: 24.1 -> 25.2; ci_lo: 18.3 -> 18.7; cm9_rate: 62.3 -> 61.5; site_median: 21.3 -> 21.5 |
| CM9 included, old until 2025-07-01 then new | ci_hi: 24.1 -> 25.2; ci_lo: 18.3 -> 18.7; cm9_rate: 66.7 -> 61.5; site_median: 21.3 -> 21.5 |
| CM9 included, repo position | ci_hi: 24.1 -> 25.2; ci_lo: 18.3 -> 18.7; cm9_rate: 78 -> 61.5; site_median: 21.3 -> 21.5 |

**Calibration lines and implied true rates (all families)**

| row | changed (column: old -> new) |
|---|---|
| nnls_transport_2025 / S5 (15 deg, Gaussian noise, same kernel) | Q_true_implied: 28.1 -> 32.3; intercept: 1.41 -> 1.44; p05: 21.4 -> 27.7; p95: 32.6 -> 36.9; real_estimate: 11.9 -> 13.6; slope: 0.372 -> 0.378 |
| nnls_transport_2025 / S5 30 deg | Q_true_implied: 39.8 -> 44.9; intercept: 1.68 -> 1.69; p05: 30.8 -> 38.4; p95: 46.3 -> 51.6; real_estimate: 11.9 -> 13.6; slope: 0.256 -> 0.265 |
| nnls_transport_2025 / S7 zeros noise | Q_true_implied: 29 -> 32.9; p05: 22.1 -> 28.5; p95: 33.4 -> 37.7; real_estimate: 11.9 -> 13.6; slope: 0.371 -> 0.378 |
| nnls_transport_2025 / S8 different kernel | Q_true_implied: 109.1 -> 127.5; intercept: 0.94 -> 0.96; p05: 92.5 -> 113.2; p95: 122.3 -> 138.2; real_estimate: 11.9 -> 13.6 |
| nnls_transport_2025 / S9 realistic (zeros + kernel + CM8-Birch wind error) | Q_true_implied: 114.5 -> 129.9; intercept: 0.7 -> 0.72; p05: 104.2 -> 122; p95: 125.9 -> 142; real_estimate: 11.9 -> 13.6; slope: 0.098 -> 0.099 |
| peak_based_q4 / S5 (15 deg, Gaussian noise, same kernel) | Q_true_implied: 123.1 -> 106.2; intercept: 4.38 -> 4.43; p05: 83.6 -> 63.1; p95: 188.8 -> 162.3; real_estimate: 230.2 -> 233.1; slope: 1.82 -> 2.15 |
| peak_based_q4 / S5 30 deg | Q_true_implied: 110.5 -> 102.6; intercept: 3.39 -> 3.81; p05: 80.6 -> 69.3; p95: 158.3 -> 161.5; real_estimate: 230.2 -> 233.1; slope: 2.03 -> 2.26 |
| peak_based_q4 / S7 zeros noise | Q_true_implied: 127.8 -> 106.3; intercept: 5.09 -> 5.77; p05: 88.2 -> 62.9; p95: 237.4 -> 164.1; real_estimate: 230.2 -> 233.1; slope: 1.77 -> 2.13 |
| peak_based_q4 / S8 different kernel | Q_true_implied: 617.5 -> 683.9; intercept: 6.34 -> 4.85; p05: -2,120.6 -> -7,242.1; p95: 2,145.9 -> 8,719.3; real_estimate: 230.2 -> 233.1; slope: 0.22 -> 0.261 |
| peak_based_q4 / S9 realistic (zeros + kernel + CM8-Birch wind error) | Q_true_implied: 614.6 -> 616.8; intercept: 6.14 -> 6.35; p05: -1,238.4 -> -978; p95: 2,414.3 -> 2,773.2; real_estimate: 230.2 -> 233.1; slope: 0.285 -> 0.219 |
| plume_conditioned_q4 / S5 (15 deg, Gaussian noise, same kernel) | Q_true_implied: 171.4 -> 176.1; intercept: 1.68 -> 2.06; p05: 108.4 -> 89.6; p95: 264.4 -> 249.6; real_estimate: 139.6 -> 145.8; slope: 0.806 -> 0.816 |
| plume_conditioned_q4 / S5 30 deg | Q_true_implied: 178.2 -> 184.8; intercept: 1.76 -> 1.66; p05: 119.7 -> 115.1; p95: 283 -> 288.7; real_estimate: 139.6 -> 145.8; slope: 0.778 -> 0.776 |
| plume_conditioned_q4 / S7 zeros noise | Q_true_implied: 190 -> 197; intercept: 2.65 -> 2.59; p05: 129.6 -> 96.9; p95: 351.6 -> 270.5; real_estimate: 139.6 -> 145.8; slope: 0.719 -> 0.73 |
| plume_conditioned_q4 / S8 different kernel | Q_true_implied: 708.6 -> 688.4; intercept: 5.04 -> 3.7; p05: -28.2 -> -1,618.1; p95: 4,170.6 -> 2,918.4; real_estimate: 139.6 -> 145.8; slope: 0.156 -> 0.171 |
| plume_conditioned_q4 / S9 realistic (zeros + kernel + CM8-Birch wind error) | Q_true_implied: 638.4 -> 651.8; intercept: 5.21 -> 5.25; p05: -3,690.4 -> -27.5; p95: 1,556.7 -> 2,360.7; real_estimate: 139.6 -> 145.8; slope: 0.179 -> 0.138 |
| ratio_allhours_2025 / S5 (15 deg, Gaussian noise, same kernel) | Q_true_implied: 22.7 -> 25.5; intercept: 4.35 -> 4.29; p05: 20.8 -> 23.1; p95: 25.1 -> 28.1; real_estimate: 14 -> 15.1; slope: 0.431 -> 0.428 |
| ratio_allhours_2025 / S5 30 deg | Q_true_implied: 29.7 -> 32.3; p05: 26.1 -> 29; p95: 33.3 -> 36.8; real_estimate: 14 -> 15.1; slope: 0.335 -> 0.341 |
| ratio_allhours_2025 / S7 zeros noise | Q_true_implied: 24.5 -> 27.2; intercept: 3.31 -> 3.33; p05: 22.7 -> 25.2; p95: 26.9 -> 30; real_estimate: 14 -> 15.1; slope: 0.435 -> 0.437 |
| ratio_allhours_2025 / S8 different kernel | Q_true_implied: 94.7 -> 104.6; intercept: 2.58 -> 2.59; p05: 88.4 -> 97.8; p95: 108.3 -> 119.2; real_estimate: 14 -> 15.1; slope: 0.119 -> 0.118 |
| ratio_allhours_2025 / S9 realistic (zeros + kernel + CM8-Birch wind error) | Q_true_implied: 99.3 -> 108.3; intercept: 1.58 -> 1.59; p05: 91 -> 99.8; p95: 107.6 -> 116.4; real_estimate: 14 -> 15.1 |
| ratio_transport_2025 / S5 (15 deg, Gaussian noise, same kernel) | Q_true_implied: 24.9 -> 26.3; intercept: 6.59 -> 6.62; p05: 20.8 -> 21.9; p95: 31.5 -> 32.6; real_estimate: 20.7 -> 21.4; slope: 0.577 -> 0.56 |
| ratio_transport_2025 / S5 30 deg | Q_true_implied: 34 -> 35.8; intercept: 6.25 -> 6.24; p05: 27.2 -> 28.6; p95: 40.6 -> 43; real_estimate: 20.7 -> 21.4; slope: 0.436 -> 0.428 |
| ratio_transport_2025 / S7 zeros noise | Q_true_implied: 28.2 -> 29.7; intercept: 4.42 -> 4.4; p05: 24.8 -> 26.1; p95: 33.3 -> 34.3; real_estimate: 20.7 -> 21.4; slope: 0.571 -> 0.573 |
| ratio_transport_2025 / S8 different kernel | Q_true_implied: 101.8 -> 106.7; intercept: 4.88 -> 4.87; p05: 89.4 -> 93.3; p95: 117.7 -> 128.5; real_estimate: 20.7 -> 21.4; slope: 0.156 -> 0.154 |
| ratio_transport_2025 / S9 realistic (zeros + kernel + CM8-Birch wind error) | Q_true_implied: 114.5 -> 122.8; intercept: 2.79 -> 2.82; p05: 104.7 -> 111.5; p95: 127.9 -> 135.4; real_estimate: 20.7 -> 21.4; slope: 0.156 -> 0.152 |
| ratio_transport_q4_birch / S5 (15 deg, Gaussian noise, same kernel) | Q_true_implied: 20.6 -> 22.1; intercept: 5.61 -> 6.52; p05: 15.6 -> 16.4; p95: 26.8 -> 28.8; real_estimate: 18.7 -> 20; slope: 0.6 -> 0.581 |
| ratio_transport_q4_birch / S5 30 deg | Q_true_implied: 24.1 -> 26.6; intercept: 6.39 -> 6.75; p05: 18.4 -> 20.2; p95: 34.9 -> 36.4; real_estimate: 18.7 -> 20; slope: 0.51 -> 0.486 |
| ratio_transport_q4_birch / S7 zeros noise | Q_true_implied: 24 -> 26.3; intercept: 4.27 -> 4.4; p05: 18.3 -> 20.1; p95: 31 -> 33.3; real_estimate: 18.7 -> 20; slope: 0.584 -> 0.578 |
| ratio_transport_q4_birch / S8 different kernel | Q_true_implied: 71 -> 77.3; intercept: 3.7 -> 3.87; p05: 52.2 -> 57.3; p95: 93.3 -> 100.8; real_estimate: 18.7 -> 20; slope: 0.211 -> 0.207 |
| ratio_transport_q4_birch / S9 realistic (zeros + kernel + CM8-Birch wind error) | Q_true_implied: 90.1 -> 100.7; intercept: 2.59 -> 2.6; p05: 69 -> 72.6; p95: 128 -> 143.9; real_estimate: 18.7 -> 20; slope: 0.178 -> 0.176 |

**Campaign objectives at fixed observation hours (step 80)**

| row | changed (column: old -> new) |
|---|---|
| obs_hours / daytime | P_attr_correct: 0.613 -> 0.67; downwind_obs: 236 -> 250; mal_q10: 0.788 -> 0.699; med_ratio_cw: 1.4 -> 1.45; med_ratio_q10: 0.771 -> 0.939; no_est_q10: 0.04 -> 0.0433; p05_cw: -2.46 -> -2.04; p05_q10: 0.147 -> 0.128; p95_cw: 11.2 -> 12; p95_q10: 5.23 -> 5.12; within50_cw: 0.208 -> 0.217; within50_q10: 0.375 -> 0.394 |
| obs_hours / daytime #2 | P_attr_correct: 0.633 -> 0.767; downwind_obs: 446 -> 456; mal_q10: 0.65 -> 0.651; med_ratio_cw: 1.17 -> 1.14; med_ratio_q10: 0.74 -> 0.737; p05_cw: -1.44 -> -1.52; p05_q10: 0.243 -> 0.226; p95_cw: 20.3 -> 29.2; p95_q10: 5.66 -> 5.47; within50_cw: 0.25 -> 0.261; within50_q10: 0.477 -> 0.487 |
| obs_hours / daytime #3 | P_attr_correct: 0.657 -> 0.803; downwind_obs: 940 -> 935; mal_q10: 0.575 -> 0.572; med_ratio_cw: 0.898 -> 1.06; med_ratio_q10: 0.787 -> 0.813; p05_cw: -1 -> -0.736; p05_q10: 0.267 -> 0.271; p95_cw: 5.93 -> 6.18; p95_q10: 2.63 -> 2.64; within50_cw: 0.22 -> 0.243; within50_q10: 0.49 -> 0.46 |
| obs_hours / daytime #4 | P_attr_correct: 0.797 -> 0.83; downwind_obs: 1,930 -> 1,920; mal_q10: 0.345 -> 0.352; med_ratio_cw: 1.04 -> 1.16; med_ratio_q10: 0.982 -> 0.915; p05_cw: 0.0169 -> 0.301; p05_q10: 0.436 -> 0.424; p95_cw: 8.83 -> 9.96; p95_q10: 1.95 -> 1.97; within50_cw: 0.477 -> 0.503; within50_q10: 0.663 -> 0.703 |
| obs_hours / daytime #5 | P_attr_correct: 0.913 -> 0.967; downwind_obs: 2,750 -> 2,790; mal_q10: 0.325 -> 0.314; med_ratio_cw: 1.38 -> 1.46; med_ratio_q10: 1.11 -> 0.967; p05_cw: 0.652 -> 0.695; p05_q10: 0.589 -> 0.569; p95_cw: 3.4 -> 3.17; p95_q10: 1.95 -> 1.91; within50_cw: 0.56 -> 0.557; within50_q10: 0.753 -> 0.78 |
| obs_hours / daytime #6 | downwind_obs: 5,490 -> 5,410; mal_q10: 0.235 -> 0.202; med_ratio_cw: 1.36 -> 1.21; med_ratio_q10: 1.17 -> 1.1; p05_cw: 0.732 -> 0.779; p05_q10: 0.791 -> 0.815; p95_q10: 1.67 -> 1.61; within50_cw: 0.687 -> 0.703; within50_q10: 0.777 -> 0.847 |
| obs_hours / daytime #7 | downwind_obs: 8,190 -> 8,150; mal_q10: 0.16 -> 0.13; med_ratio_cw: 0.981 -> 0.847; med_ratio_q10: 1.17 -> 1.14; p05_cw: 0.716 -> 0.712; p05_q10: 0.912 -> 0.932; p95_cw: 1.27 -> 1.34; p95_q10: 1.38 -> 1.33; within50_cw: 0.973 -> 0.963 |
| obs_hours / night | P_attr_correct: 0.68 -> 0.66; P_detect: 0.687 -> 0.677; mal_q10: 0.369 -> 0.326; med_ratio_cw: 1.55 -> 1.7; med_ratio_q10: 1.1 -> 1.12; no_est_q10: 0.223 -> 0.253; p05_cw: -0.287 -> -0.109; p05_q10: 0.323 -> 0.371; p95_cw: 6.19 -> 6.92; p95_q10: 2.68 -> 3.91; within50_cw: 0.33 -> 0.286; within50_q10: 0.674 -> 0.656 |
| obs_hours / night #2 | P_attr_correct: 0.74 -> 0.77; downwind_obs: 237 -> 224; mal_q10: 0.295 -> 0.292; med_ratio_cw: 1.34 -> 1.39; med_ratio_q10: 0.939 -> 1.01; p05_cw: -1.13 -> -2.11; p05_q10: 0.273 -> 0.188; p95_cw: 3.34 -> 3.67; p95_q10: 2.37 -> 2.17; within50_cw: 0.384 -> 0.32; within50_q10: 0.712 -> 0.687 |
| obs_hours / night #3 | P_attr_correct: 0.657 -> 0.66; downwind_obs: 498 -> 468; mal_q10: 0.27 -> 0.273; med_ratio_cw: 0.975 -> 0.982; med_ratio_q10: 0.952 -> 0.955; no_est_q10: 0.0167 -> 0.0433; p05_cw: -1.8 -> -1.68; p05_q10: 0.253 -> 0.188; p95_cw: 3.23 -> 2.99; p95_q10: 1.79 -> 1.66; within50_cw: 0.478 -> 0.481; within50_q10: 0.719 -> 0.732 |
| obs_hours / night #4 | P_attr_correct: 0.613 -> 0.703; downwind_obs: 1,120 -> 1,170; mal_q10: 0.143 -> 0.146; med_ratio_q10: 0.99 -> 0.974; p05_cw: -1.24 -> -1.31; p05_q10: 0.275 -> 0.239; p95_cw: 1.98 -> 2.08; p95_q10: 1.41 -> 1.4; within50_cw: 0.54 -> 0.56; within50_q10: 0.86 -> 0.82 |
| obs_hours / night #5 | P_attr_correct: 0.65 -> 0.703; downwind_obs: 1,740 -> 1,730; mal_q10: 0.111 -> 0.103; med_ratio_cw: 1.02 -> 1.07; med_ratio_q10: 0.988 -> 0.995; p05_cw: -1.01 -> -1.3; p05_q10: 0.471 -> 0.455; p95_cw: 1.69 -> 1.76; p95_q10: 1.38 -> 1.33; within50_cw: 0.657 -> 0.68; within50_q10: 0.903 -> 0.9 |
| obs_hours / night #6 | P_attr_correct: 0.843 -> 0.847; downwind_obs: 3,410 -> 3,380; mal_q10: 0.0546 -> 0.0581; med_ratio_cw: 1.27 -> 1.32; med_ratio_q10: 1 -> 1.02; p05_cw: 0.604 -> 0.624; p05_q10: 0.922 -> 0.93; p95_cw: 1.56 -> 1.53; p95_q10: 1.19 -> 1.21; within50_cw: 0.89 -> 0.917 |
| obs_hours / night #7 | P_attr_correct: 0.85 -> 0.89; downwind_obs: 5,050 -> 4,860; mal_q10: 0.0578 -> 0.0524; med_ratio_q10: 1.03 -> 1.01; p05_cw: 0.693 -> 0.719; p05_q10: 0.912 -> 0.918; p95_cw: 1.47 -> 1.49; p95_q10: 1.12 -> 1.18; within50_cw: 0.997 -> 0.957 |
| obs_hours / random | P_attr_correct: 0.733 -> 0.783; downwind_obs: 181 -> 179; mal_q10: 0.398 -> 0.351; med_ratio_cw: 1.16 -> 1.44; med_ratio_q10: 0.926 -> 1.03; p05_cw: -0.0921 -> 0.0554; p05_q10: 0.335 -> 0.41; p95_cw: 3.87 -> 4.09; p95_q10: 2.54 -> 2.49; within50_cw: 0.388 -> 0.387; within50_q10: 0.647 -> 0.683 |
| obs_hours / random #2 | P_attr_correct: 0.717 -> 0.783; P_detect: 0.923 -> 0.93; downwind_obs: 364 -> 363; mal_q10: 0.267 -> 0.222; med_ratio_cw: 1.11 -> 1.25; med_ratio_q10: 0.95 -> 0.979; p05_cw: 0.231 -> 0.334; p05_q10: 0.523 -> 0.546; p95_q10: 1.94 -> 1.88; within50_cw: 0.56 -> 0.533; within50_q10: 0.843 -> 0.863 |
| obs_hours / random #3 | P_attr_correct: 0.823 -> 0.89; downwind_obs: 748 -> 740; mal_q10: 0.175 -> 0.174; med_ratio_cw: 1.07 -> 1.15; med_ratio_q10: 0.92 -> 0.933; p05_cw: 0.453 -> 0.473; p05_q10: 0.629 -> 0.634; p95_cw: 1.91 -> 1.94; p95_q10: 1.41 -> 1.39; within50_cw: 0.773 -> 0.71; within50_q10: 0.973 -> 0.97 |
| obs_hours / random #4 | P_attr_correct: 0.903 -> 0.943; downwind_obs: 1,480 -> 1,470; mal_q10: 0.113 -> 0.112; med_ratio_cw: 1.03 -> 1.13; med_ratio_q10: 0.979 -> 0.992; p05_cw: 0.525 -> 0.512; p05_q10: 0.718 -> 0.733; p95_cw: 1.61 -> 1.62; p95_q10: 1.3 -> 1.28; within50_cw: 0.847 -> 0.833 |
| obs_hours / random #5 | P_attr_correct: 0.95 -> 0.977; downwind_obs: 2,220 -> 2,210; mal_q10: 0.114 -> 0.111; med_ratio_cw: 0.98 -> 1.04; med_ratio_q10: 0.958 -> 0.98; p05_cw: 0.607 -> 0.629; p05_q10: 0.766 -> 0.745; p95_cw: 1.49 -> 1.59; p95_q10: 1.26 -> 1.27; within50_cw: 0.933 -> 0.887 |
| obs_hours / random #6 | downwind_obs: 4,480 -> 4,450; mal_q10: 0.0766 -> 0.0742; med_ratio_cw: 0.982 -> 1.03; med_ratio_q10: 0.959 -> 0.968; p05_cw: 0.638 -> 0.658; p95_cw: 1.29 -> 1.4; p95_q10: 1.13 -> 1.14; within50_cw: 0.99 -> 0.973 |
| obs_hours / random #7 | downwind_obs: 6,710 -> 6,670; mal_q10: 0.0574 -> 0.0599; med_ratio_cw: 0.98 -> 1.02; med_ratio_q10: 0.97 -> 0.993; p05_cw: 0.646 -> 0.652; p05_q10: 0.852 -> 0.849; p95_cw: 1.25 -> 1.33; p95_q10: 1.11 -> 1.14 |
| obs_hours / seasonal | P_attr_correct: 0.63 -> 0.69; P_detect: 0.71 -> 0.733; downwind_obs: 214 -> 220; mal_q10: 0.51 -> 0.49; med_ratio_cw: 0.911 -> 1.04; med_ratio_q10: 0.807 -> 0.87; p05_cw: -0.856 -> -0.588; p05_q10: 0.222 -> 0.245; p95_cw: 4.53 -> 4.48; p95_q10: 2.81 -> 2.73; within50_cw: 0.379 -> 0.387; within50_q10: 0.56 -> 0.581 |
| obs_hours / seasonal #2 | P_attr_correct: 0.647 -> 0.7; downwind_obs: 341 -> 330; mal_q10: 0.353 -> 0.312; med_ratio_cw: 1.03 -> 1.09; med_ratio_q10: 0.87 -> 0.896; p05_cw: -0.431 -> -0.549; p05_q10: 0.373 -> 0.386; p95_cw: 3.36 -> 3.16; p95_q10: 2 -> 2.03; within50_cw: 0.44 -> 0.417; within50_q10: 0.733 -> 0.747 |
| obs_hours / seasonal #3 | P_attr_correct: 0.65 -> 0.76; P_detect: 0.973 -> 0.98; downwind_obs: 724 -> 716; mal_q10: 0.251 -> 0.225; med_ratio_cw: 0.869 -> 0.949; med_ratio_q10: 0.875 -> 0.893; p05_cw: -0.103 -> 0.106; p05_q10: 0.434 -> 0.472; p95_cw: 2.39 -> 2.58; p95_q10: 1.56 -> 1.51; within50_cw: 0.54 -> 0.547; within50_q10: 0.853 -> 0.867 |
| obs_hours / seasonal #4 | P_attr_correct: 0.827 -> 0.873; mal_q10: 0.192 -> 0.184; med_ratio_cw: 0.932 -> 1.01; med_ratio_q10: 0.907 -> 0.924; p05_cw: 0.317 -> 0.363; p05_q10: 0.573 -> 0.579; p95_cw: 1.85 -> 1.89; within50_cw: 0.707 -> 0.7; within50_q10: 0.96 -> 0.963 |
| obs_hours / seasonal #5 | P_attr_correct: 0.873 -> 0.917; downwind_obs: 2,090 -> 2,050; mal_q10: 0.143 -> 0.144; med_ratio_cw: 1.01 -> 1.09; med_ratio_q10: 0.948 -> 0.941; p05_cw: 0.31 -> 0.345; p05_q10: 0.678 -> 0.662; p95_cw: 1.76 -> 1.82; p95_q10: 1.3 -> 1.32; within50_cw: 0.723 -> 0.693; within50_q10: 0.99 -> 0.993 |
| obs_hours / seasonal #6 | P_attr_correct: 0.943 -> 0.977; downwind_obs: 4,200 -> 4,210; mal_q10: 0.0997 -> 0.107; med_ratio_cw: 1.01 -> 1.09; med_ratio_q10: 0.969 -> 0.984; p05_cw: 0.56 -> 0.552; p05_q10: 0.717 -> 0.73; p95_cw: 1.56 -> 1.61; p95_q10: 1.23 -> 1.26; within50_cw: 0.9 -> 0.84 |
| obs_hours / seasonal #7 | P_attr_correct: 0.993 -> 1; downwind_obs: 6,400 -> 6,410; mal_q10: 0.103 -> 0.111; med_ratio_cw: 1.01 -> 1.06; med_ratio_q10: 0.98 -> 1; p05_cw: 0.63 -> 0.614; p05_q10: 0.748 -> 0.727; p95_cw: 1.41 -> 1.52; p95_q10: 1.19 -> 1.23; within50_cw: 0.977 -> 0.94 |
| obs_hours / triggered | P_attr_correct: 0.683 -> 0.747; downwind_obs: 159 -> 160; mal_q10: 0.464 -> 0.443; med_ratio_cw: 1.75 -> 1.94; med_ratio_q10: 1.33 -> 1.42; no_est_q10: 0.05 -> 0.0567; p05_cw: -1.61 -> -2.28; p05_q10: 0.334 -> 0.422; p95_cw: 9.13 -> 5.69; p95_q10: 4.31 -> 3.31; within50_cw: 0.206 -> 0.227; within50_q10: 0.46 -> 0.449 |
| obs_hours / triggered #2 | P_attr_correct: 0.693 -> 0.727; downwind_obs: 330 -> 328; mal_q10: 0.38 -> 0.422; med_ratio_cw: 1.43 -> 1.37; med_ratio_q10: 1.36 -> 1.38; p05_cw: -0.644 -> -1.03; p05_q10: 0.432 -> 0.467; p95_cw: 5.88 -> 4.15; p95_q10: 3.33 -> 2.59; within50_cw: 0.333 -> 0.357; within50_q10: 0.57 -> 0.546 |
| obs_hours / triggered #3 | P_attr_correct: 0.697 -> 0.727; downwind_obs: 693 -> 704; mal_q10: 0.378 -> 0.4; med_ratio_cw: 1.34 -> 1.3; med_ratio_q10: 1.42 -> 1.47; p05_cw: -1.45 -> -1.16; p05_q10: 0.483 -> 0.743; p95_cw: 3.43 -> 3.1; p95_q10: 2.15 -> 2.12; within50_cw: 0.41 -> 0.397; within50_q10: 0.59 -> 0.56 |
| obs_hours / triggered #4 | P_attr_correct: 0.823 -> 0.833; downwind_obs: 1,310 -> 1,330; mal_q10: 0.316 -> 0.312; med_ratio_cw: 1.28 -> 1.3; med_ratio_q10: 1.37 -> 1.35; p05_cw: -0.918 -> -1.09; p05_q10: 0.852 -> 0.989; p95_cw: 1.92 -> 1.96; p95_q10: 1.92 -> 1.93; within50_cw: 0.573 -> 0.497; within50_q10: 0.693 -> 0.723 |
| obs_hours / triggered #5 | P_attr_correct: 0.87 -> 0.923; downwind_obs: 1,760 -> 1,850; mal_q10: 0.312 -> 0.306; med_ratio_cw: 1.24 -> 1.33; med_ratio_q10: 1.36 -> 1.35; p05_cw: -0.0871 -> 0.0981; p05_q10: 1.11 -> 1.19; p95_cw: 1.89 -> 1.83; p95_q10: 2.04 -> 1.97; within50_cw: 0.533 -> 0.53; within50_q10: 0.78 -> 0.737 |
| obs_hours / triggered #6 | downwind_obs: 3,330 -> 3,410; mal_q10: 0.374 -> 0.358; med_ratio_cw: 1.42 -> 1.48; med_ratio_q10: 1.45 -> 1.43; p05_cw: 0.323 -> 0.31; p05_q10: 1.22 -> 1.21; p95_cw: 1.72 -> 1.71; p95_q10: 1.81 -> 1.76; within50_cw: 0.543 -> 0.553; within50_q10: 0.62 -> 0.583 |
| obs_hours / triggered #7 | downwind_obs: 5,100 -> 5,210; mal_q10: 0.46 -> 0.472; med_ratio_q10: 1.58 -> 1.6; p05_cw: 0.883 -> 0.913; p05_q10: 1.33 -> 1.29; p95_cw: 1.79 -> 1.75; p95_q10: 1.86 -> 1.91; within50_cw: 0.397 -> 0.393; within50_q10: 0.31 -> 0.143 |

**Condition weighting: recovery of modulated truths (step 66)**

| row | changed (column: old -> new) |
|---|---|
| calm_plus50 | w_hour_block: 0.855 -> 0.841; w_month_x_hour: 0.797 -> 0.814; w_season: 0.868 -> 0.862; w_season_x_hour: 0.837 -> 0.836; w_stability: 1.49 -> 1.45; wc_hour_block: 1.03 -> 1.04; wc_month_x_hour: 1.04 -> 1.03; wc_season_x_hour: 1.05 -> 1.04 |
| day_plus50 | pooled_corrected: 0.853 -> 0.842; pooled_transport: 0.703 -> 0.695; w_hour_block: 0.747 -> 0.735; w_month_x_hour: 0.757 -> 0.752; w_season: 0.724 -> 0.721; w_season_x_hour: 0.763 -> 0.749; w_stability: 1.52 -> 1.47; wc_hour_block: 0.948 -> 0.949; wc_month_x_hour: 0.963 -> 0.948; wc_season: 0.866 -> 0.865; wc_season_x_hour: 0.979 -> 0.959; wc_stability: 0.961 -> 0.966; wc_wind_class: 0.844 -> 0.847 |
| stable_minus50 | pooled_corrected: 0.788 -> 0.78; pooled_transport: 0.649 -> 0.645; w_month_x_hour: 0.666 -> 0.674; w_season: 0.656 -> 0.647; w_season_x_hour: 0.679 -> 0.671; w_stability: 1.3 -> 1.29; wc_hour_block: 0.814 -> 0.825; wc_month_x_hour: 0.844 -> 0.84; wc_season: 0.781 -> 0.775; wc_season_x_hour: 0.87 -> 0.856; wc_stability: 0.832 -> 0.84; wc_wind_class: 0.786 -> 0.787 |
| stable_plus50 | pooled_corrected: 1.23 -> 1.22; w_month_x_hour: 0.907 -> 0.916; w_season_x_hour: 0.943 -> 0.944; w_stability: 1.6 -> 1.55; wc_hour_block: 1.17 -> 1.18; wc_stability: 1.2 -> 1.19 |
| steady | pooled_transport: 0.824 -> 0.826; w_hour_block: 0.818 -> 0.814; w_month_x_hour: 0.789 -> 0.806; w_season: 0.838 -> 0.837; w_season_x_hour: 0.827 -> 0.824; w_stability: 1.45 -> 1.41; wc_hour_block: 1 -> 1.02; wc_season_x_hour: 1.04 -> 1.03 |
| warm_plus50 | w_hour_block: 0.882 -> 0.873; w_month_x_hour: 0.825 -> 0.828; w_season: 0.89 -> 0.889; w_season_x_hour: 0.876 -> 0.877; w_stability: 1.55 -> 1.49; w_wind_class: 1.22 -> 1.21; wc_hour_block: 1.07 -> 1.08 |
| windy_plus50 | pooled_corrected: 0.998 -> 0.983; pooled_transport: 0.823 -> 0.812; w_month_x_hour: 0.79 -> 0.802; w_season: 0.833 -> 0.82; w_season_x_hour: 0.813 -> 0.812; w_stability: 1.43 -> 1.4; wc_hour_block: 0.984 -> 1; wc_month_x_hour: 1.02 -> 1.01; wc_season: 0.992 -> 0.982; wc_stability: 0.989 -> 0.982 |

**Condition weighting: strata (step 66)**

| row | changed (column: old -> new) |
|---|---|
| hour_block / 00-06 | Q: 24.8 -> 28.4; Q_corr: 29.7 -> 33.1; factor: 0.832 -> 0.858; hi: 29.3 -> 32.3; hi_corr: 35.2 -> 37.6; lo: 18.4 -> 21; lo_corr: 22.1 -> 24.4; steady_Q: 16.6 -> 17.2 |
| hour_block / 06-12 | Q: 17.1 -> 17.7; Q_corr: 14.9 -> 15.4; hi: 21.4 -> 21.3; hi_corr: 18.6 -> 18.5; lo: 13.4 -> 14.3; lo_corr: 11.7 -> 12.4 |
| hour_block / 12-18 | Q: 27.2 -> 28.5; Q_corr: 47.2 -> 49.4; hi: 34.7 -> 34.3; hi_corr: 60.2 -> 59.5; lo: 19.3 -> 21.1; lo_corr: 33.4 -> 36.6 |
| hour_block / 18-24 | Q_corr: 29.3 -> 32.3; factor: 0.709 -> 0.642; hi: 25.7 -> 26.3; hi_corr: 36.2 -> 40.9; lo: 16.5 -> 16.4; lo_corr: 23.3 -> 25.5; steady_Q: 14.2 -> 12.8 |
| season / DJF | Q_corr: 26.1 -> 26; hi: 30.9 -> 31.1; hi_corr: 30.7 -> 30.8; lo: 20 -> 20.9; lo_corr: 19.9 -> 20.6; steady_Q: 20.1 -> 20.2 |
| season / JJA | Q: 17.6 -> 20; Q_corr: 23.4 -> 26.2; factor: 0.753 -> 0.763; hi: 22.4 -> 24; hi_corr: 29.7 -> 31.4; lo: 15.7 -> 17; lo_corr: 20.8 -> 22.3; steady_Q: 15.1 -> 15.3 |
| season / MAM | Q_corr: 18.6 -> 19.3; factor: 0.844 -> 0.811; hi: 20.6 -> 20.7; hi_corr: 24.4 -> 25.6; lo: 12.9 -> 13.8; lo_corr: 15.3 -> 17; steady_Q: 16.9 -> 16.2 |
| season / SON | Q: 18.9 -> 19.6; Q_corr: 24 -> 24.9; hi: 26.1 -> 27.3; hi_corr: 33.2 -> 34.7; lo: 14.9 -> 15.2; lo_corr: 19 -> 19.3 |
| stability / A-B | Q_corr: 21.9 -> 23.2; factor: 2.33 -> 2.19; hi: 72.4 -> 72.6; hi_corr: 31.1 -> 33.1; lo: 37.9 -> 38.3; lo_corr: 16.3 -> 17.5; steady_Q: 46.5 -> 43.8 |
| stability / C | hi: 79.3 -> 80.6; hi_corr: 39.3 -> 39.9; lo: 35.4 -> 37.7; lo_corr: 17.5 -> 18.7 |
| stability / D | Q: 46 -> 53; Q_corr: 18.3 -> 21; factor: 2.51 -> 2.53; hi: 64.9 -> 66.6; hi_corr: 25.9 -> 26.4; lo: 33.7 -> 37.9; lo_corr: 13.4 -> 15; steady_Q: 50.2 -> 50.5 |
| stability / E-F | Q: 16.6 -> 17.9; Q_corr: 23.4 -> 25.1; hi: 19.1 -> 20; hi_corr: 26.9 -> 28.2; lo: 14.6 -> 15.6; lo_corr: 20.6 -> 21.9 |
| wind_class / 0.8-1.5 | Q: 15.9 -> 16.5; Q_corr: 21.3 -> 22.1; hi: 19.7 -> 20.3; hi_corr: 26.4 -> 27.2; lo: 14.5 -> 15; lo_corr: 19.4 -> 20.1 |
| wind_class / 1.5-3 | Q: 18.1 -> 20.5; Q_corr: 24.5 -> 27.7; hi: 21.2 -> 23.4; hi_corr: 28.7 -> 31.5; lo: 15.6 -> 16.1; lo_corr: 21 -> 21.7 |
| wind_class / >=3 | Q: 45.5 -> 49.7; Q_corr: 17.1 -> 18.7; hi: 61.5 -> 64.5; hi_corr: 23.2 -> 24.3; lo: 34.9 -> 39; lo_corr: 13.1 -> 14.7 |

**Condition weighting: summary (step 66)**

| row | changed (column: old -> new) |
|---|---|
| hour_block | spread_max: 27.2 -> 28.5; spread_min: 17.1 -> 17.7; weighted_all_hi: 25 -> 25.6; weighted_all_hours: 22.4 -> 23.8; weighted_all_hours_corrected: 30.4 -> 32.6; weighted_all_lo: 19.5 -> 20.9; weighted_transport: 22.5 -> 23.8; weighted_transport_corrected: 31.1 -> 33.2 |
| month_x_hour | spread_min: 4.16 -> 4.01; weighted_all_hi: 40.5 -> 32.7; weighted_all_hours: 21.7 -> 22.6; weighted_all_hours_corrected: 30 -> 31.8; weighted_all_lo: 19 -> 20; weighted_transport: 21.2 -> 22.3; weighted_transport_corrected: 29.6 -> 31.5 |
| pooled (primary) | weighted_all_hours: 20.7 -> 21.4; weighted_all_hours_corrected: 25.1 -> 25.9; weighted_transport: 20.7 -> 21.4; weighted_transport_corrected: 25.1 -> 25.9 |
| season | weighted_all_hi: 22.4 -> 22.9; weighted_all_hours: 19.2 -> 20.1; weighted_all_hours_corrected: 22.9 -> 24.1; weighted_all_lo: 18 -> 18.6; weighted_transport: 18.9 -> 19.7; weighted_transport_corrected: 22.6 -> 23.8 |
| season_x_hour | spread_max: 36.9 -> 39.6; weighted_all_hi: 25.1 -> 26; weighted_all_hours: 21.7 -> 22.7; weighted_all_hours_corrected: 29.7 -> 31; weighted_all_lo: 19.4 -> 20.5; weighted_transport: 21.5 -> 22.5; weighted_transport_corrected: 29.7 -> 31 |
| stability | spread_min: 16.6 -> 17.9; weighted_all_hi: 38.5 -> 40.1; weighted_all_hours: 33 -> 34.4; weighted_all_hours_corrected: 23.4 -> 24.9; weighted_all_lo: 28.8 -> 30.2; weighted_transport: 36.7 -> 38.4; weighted_transport_corrected: 23.5 -> 25 |
| wind_class | spread_max: 45.5 -> 49.7; spread_min: 15.9 -> 16.5; weighted_all_hi: 29.4 -> 30.6; weighted_all_hours: 24 -> 26.2; weighted_all_hours_corrected: 21.6 -> 23.5; weighted_all_lo: 21.4 -> 23.2; weighted_transport: 24 -> 26.2; weighted_transport_corrected: 21.6 -> 23.5 |

**Cross-model (AERMOD vs Gaussian truth/inversion) summary**

| row | changed (column: old -> new) |
|---|---|
| AA / AERMOD truth, AERMOD inversion / AERMOD / nnls_transport_2025 | p95: 40.2 -> 40.1; real_estimate: 36.5 -> 36.4 |
| AA / AERMOD truth, AERMOD inversion / AERMOD / ratio_allhours_2025 | p05: 36.5 -> 36.6; p95: 46.3 -> 46.4 |
| AA / AERMOD truth, AERMOD inversion / AERMOD / ratio_transport_2025 | Q_true_implied: 16.3 -> 16.2; slope: 0.617 -> 0.618 |
| AG / AERMOD truth, Gaussian inversion / Gaussian / nnls_transport_2025 | Q_true_implied: 60.7 -> 72.1; intercept: 0.99 -> 0.98; p05: 49.9 -> 59.1; p95: 70 -> 82.9; real_estimate: 11.9 -> 13.6; slope: 0.18 -> 0.175 |
| AG / AERMOD truth, Gaussian inversion / Gaussian / ratio_allhours_2025 | Q_true_implied: 96.6 -> 106.6; intercept: 2.85 -> 2.83; p05: 84.8 -> 93.7; p95: 120.8 -> 133; real_estimate: 14 -> 15.1; slope: 0.117 -> 0.115 |
| AG / AERMOD truth, Gaussian inversion / Gaussian / ratio_transport_2025 | Q_true_implied: 47.6 -> 52.1; intercept: 5.19 -> 5.25; p05: 37.8 -> 41.8; p95: 56.5 -> 63.8; real_estimate: 20.7 -> 21.4; slope: 0.331 -> 0.314 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion / AERMOD / nnls_transport_2025 | Q_true_implied: 28.5 -> 30.2; intercept: 1.4 -> 2.06; p05: 26.1 -> 28; p95: 33.1 -> 34.1; real_estimate: 36.5 -> 36.4; slope: 1.23 -> 1.14 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion / AERMOD / ratio_allhours_2025 | Q_true_implied: 88.6 -> 90.4; intercept: 9.39 -> 9.38; p05: 66.1 -> 68.5; p95: 111.4 -> 116.7; slope: 0.266 -> 0.254 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion / AERMOD / ratio_transport_2025 | Q_true_implied: 29.4 -> 30.9; intercept: 7.43 -> 7.67; p05: 25.4 -> 26.1; p95: 36.8 -> 38.5; slope: 0.304 -> 0.291 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion / AERMOD / nnls_transport_2025 | Q_true_implied: 34.2 -> 34.4; intercept: 2.72 -> 3.43; p05: 29.8 -> 29.6; p95: 40.3 -> 39.2; real_estimate: 36.5 -> 36.4; slope: 0.991 -> 0.967 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion / AERMOD / ratio_allhours_2025 | Q_true_implied: 78.2 -> 80; intercept: 9.09 -> 8.98; p05: 60.5 -> 61.8; p95: 99.9 -> 101.7 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion / AERMOD / ratio_transport_2025 | Q_true_implied: 27.7 -> 28.1; intercept: 7.61 -> 7.73; p05: 19.7 -> 20.4; p95: 40.2 -> 40.9; slope: 0.304 -> 0.302 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion / Gaussian / nnls_transport_2025 | Q_true_implied: 20.4 -> 23.5; intercept: 1.08 -> 1.1; p05: 17.7 -> 21.4; p95: 22.1 -> 25.8; real_estimate: 11.9 -> 13.6; slope: 0.534 -> 0.532 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion / Gaussian / ratio_allhours_2025 | Q_true_implied: 20.4 -> 22.6; intercept: 3.87 -> 3.9; p05: 18 -> 20.5; p95: 21.5 -> 23.8; real_estimate: 14 -> 15.1; slope: 0.51 -> 0.513 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion / Gaussian / ratio_transport_2025 | Q_true_implied: 21.9 -> 23.3; intercept: 5.54 -> 5.74; p05: 20.3 -> 21.7; p95: 26.4 -> 27.7; real_estimate: 20.7 -> 21.4; slope: 0.69 -> 0.676 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion / Gaussian / nnls_transport_2025 | Q_true_implied: 28.1 -> 32.3; intercept: 1.41 -> 1.44; p05: 21.4 -> 27.7; p95: 32.6 -> 36.9; real_estimate: 11.9 -> 13.6; slope: 0.372 -> 0.378 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion / Gaussian / ratio_allhours_2025 | Q_true_implied: 22.7 -> 25.5; intercept: 4.35 -> 4.29; p05: 20.8 -> 23.1; p95: 25.1 -> 28.1; real_estimate: 14 -> 15.1; slope: 0.431 -> 0.428 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion / Gaussian / ratio_transport_2025 | Q_true_implied: 24.9 -> 26.3; intercept: 6.59 -> 6.62; p05: 20.8 -> 21.9; p95: 31.5 -> 32.6; real_estimate: 20.7 -> 21.4; slope: 0.577 -> 0.56 |

**Diurnal ratio by 3-h bin: primary vs Q1 2025 dropped**

| row | changed (column: old -> new) |
|---|---|
| Q1_2025_dropped_all_sites / 00-03 | hi: 25.2 -> 26.9; lo: 12.2 -> 13.7 |
| Q1_2025_dropped_all_sites / 03-06 | Q: 24.5 -> 28.5; hi: 32 -> 34.9; lo: 16.6 -> 19.9 |
| Q1_2025_dropped_all_sites / 06-09 | hi: 20.7 -> 20.6; lo: 11.9 -> 12.1 |
| Q1_2025_dropped_all_sites / 09-12 | hi: 107.3 -> 109.4; lo: 57.1 -> 55.1 |
| Q1_2025_dropped_all_sites / 12-15 | hi: 62.2 -> 64.6; lo: 33.5 -> 31.4 |
| Q1_2025_dropped_all_sites / 15-18 | hi: 26 -> 28.9; lo: 13.6 -> 14.6 |
| Q1_2025_dropped_all_sites / 18-21 | Q: 20.4 -> 21.1; hi: 26.2 -> 28.1; lo: 14.9 -> 15.5 |
| Q1_2025_dropped_all_sites / 21-24 | hi: 25.7 -> 26.6; lo: 16.5 -> 16.2 |
| primary_CM8_Q1_masked / 00-03 | hi: 25.2 -> 26.9; lo: 12.2 -> 13.7 |
| primary_CM8_Q1_masked / 03-06 | Q: 25 -> 28.6; hi: 31.8 -> 34.4; lo: 17.3 -> 19.5 |
| primary_CM8_Q1_masked / 06-09 | hi: 19 -> 19.4; lo: 11.9 -> 12.1 |
| primary_CM8_Q1_masked / 09-12 | hi: 97 -> 98.1; lo: 38.7 -> 41.1 |
| primary_CM8_Q1_masked / 12-15 | hi: 65.8 -> 64.1; lo: 34.9 -> 33.2 |
| primary_CM8_Q1_masked / 15-18 | Q: 21 -> 23.9; hi: 28.2 -> 30.9; lo: 15.4 -> 16.2 |
| primary_CM8_Q1_masked / 18-21 | Q: 20.4 -> 21.1; hi: 26.2 -> 26.1; lo: 15.8 -> 13.9 |
| primary_CM8_Q1_masked / 21-24 | hi: 25.7 -> 26.6; lo: 16.5 -> 16.2 |

**Diurnal: AERMOD footprints by bin**

| row | changed (column: old -> new) |
|---|---|
| 2025 AERMOD (CM8 met), transport, hourly / 00-03 | Q: 19.4 -> 25.8; hi: 27.3 -> 33.2; lo: 14.3 -> 16.2; n_sites: 4 -> 3 |
| 2025 AERMOD (CM8 met), transport, hourly / 03-06 | Q: 22.8 -> 24.2; hi: 34.1 -> 36.1; lo: 16.7 -> 18; n_sites: 5 -> 4 |
| 2025 AERMOD (CM8 met), transport, hourly / 06-09 | Q: 13.9 -> 24.3; hi: 26.8 -> 37; lo: 8.62 -> 16.2; n_sites: 3 -> 2 |
| 2025 AERMOD (CM8 met), transport, hourly / 09-12 | Q: 6.74 -> 7.35; hi: 11.1 -> 12.3; lo: 2.25 -> 3.02 |
| 2025 AERMOD (CM8 met), transport, hourly / 12-15 | Q: 11.7 -> 11.1; hi: 18.6 -> 17.7; lo: 6.72 -> 5.94 |
| 2025 AERMOD (CM8 met), transport, hourly / 15-18 | Q: 11.2 -> 14.2; hi: 19.7 -> 26.8; lo: 5.3 -> 6.55 |
| 2025 AERMOD (CM8 met), transport, hourly / 18-21 | Q: 20.8 -> 21.9; hi: 28.9 -> 31.6; lo: 13.9 -> 14.6 |
| 2025 AERMOD (CM8 met), transport, hourly / 21-24 | hi: 48.4 -> 51.2; lo: 13.3 -> 13.6 |

**Diurnal: Hite plumes per 100 downwind hours**

| row | changed (column: old -> new) |
|---|---|
| 2025 events (step 43, CM8 wind) / 00-03 | downwind_hours: 191.1 -> 189.8; events_per_100h: 4.19 -> 4.74; n_hite_events: 8 -> 9 |
| 2025 events (step 43, CM8 wind) / 03-06 | downwind_hours: 208 -> 206; events_per_100h: 1.44 -> 1.94; n_hite_events: 3 -> 4 |
| 2025 events (step 43, CM8 wind) / 06-09 | downwind_hours: 346.3 -> 345.3 |
| 2025 events (step 43, CM8 wind) / 09-12 | downwind_hours: 369.3 -> 370.9 |
| 2025 events (step 43, CM8 wind) / 12-15 | downwind_hours: 407 -> 398.1; events_per_100h: 1.72 -> 2.51; n_hite_events: 7 -> 10 |
| 2025 events (step 43, CM8 wind) / 15-18 | downwind_hours: 392.3 -> 368.8; events_per_100h: 4.33 -> 4.88; n_hite_events: 17 -> 18 |
| 2025 events (step 43, CM8 wind) / 18-21 | downwind_hours: 216.7 -> 205.4; events_per_100h: 6 -> 6.33 |
| 2025 events (step 43, CM8 wind) / 21-24 | downwind_hours: 188.8 -> 182.8; events_per_100h: 7.42 -> 8.2; n_hite_events: 14 -> 15 |
| Q4 2025 events (step 20, Birch wind) / 00-03 | downwind_hours: 48.7 -> 50.8; events_per_100h: 6.16 -> 7.87; n_hite_events: 3 -> 4 |
| Q4 2025 events (step 20, Birch wind) / 03-06 | downwind_hours: 44.8 -> 46.3; events_per_100h: 4.46 -> 2.16; n_hite_events: 2 -> 1 |
| Q4 2025 events (step 20, Birch wind) / 06-09 | downwind_hours: 55.8 -> 58.7; events_per_100h: 3.58 -> 3.41 |
| Q4 2025 events (step 20, Birch wind) / 09-12 | downwind_hours: 94.3 -> 99.1; events_per_100h: 4.24 -> 4.04 |
| Q4 2025 events (step 20, Birch wind) / 12-15 | downwind_hours: 118.1 -> 129.8; events_per_100h: 4.23 -> 5.39; n_hite_events: 5 -> 7 |
| Q4 2025 events (step 20, Birch wind) / 15-18 | downwind_hours: 108.7 -> 115.8; events_per_100h: 7.36 -> 6.91 |
| Q4 2025 events (step 20, Birch wind) / 18-21 | downwind_hours: 58.2 -> 59.9; events_per_100h: 6.88 -> 6.68 |
| Q4 2025 events (step 20, Birch wind) / 21-24 | downwind_hours: 40.4 -> 43.2; events_per_100h: 14.8 -> 13.9 |

**Diurnal: steady-source artefact and corrected rates**

| row | changed (column: old -> new) |
|---|---|
| 00-03 | Q_corrected_S2: 29.9 -> 29.7; Q_corrected_S5: 25.1 -> 25.3; hi: 25.2 -> 26.9; hi_corrected_S5: 34 -> 36.4; lo: 12.2 -> 13.7; lo_corrected_S5: 16.5 -> 18.6 |
| 03-06 | Q_corrected_S2: 30.3 -> 35.1; Q_corrected_S5: 25.7 -> 29.6; Q_real: 25 -> 28.6; hi: 31.8 -> 34.4; hi_corrected_S5: 32.6 -> 35.6; lo: 17.3 -> 19.5; lo_corrected_S5: 17.8 -> 20.2; steady_S2: 16.5 -> 16.3; steady_S5: 19.5 -> 19.4 |
| 06-09 | Q_corrected_S2: 20.7 -> 20.9; hi: 19 -> 19.4; hi_corrected_S5: 18 -> 18.4; lo: 11.9 -> 12.1; lo_corrected_S5: 11.2 -> 11.4; steady_S2: 15.3 -> 15.2 |
| 09-12 | Q_corrected_S2: 38.6 -> 40.5; hi: 97 -> 98.1; hi_corrected_S5: 32.4 -> 32.8; lo: 38.7 -> 41.1; lo_corrected_S5: 12.9 -> 13.7; steady_S2: 38.7 -> 36.9 |
| 12-15 | Q_corrected_S2: 44 -> 44.5; hi: 65.8 -> 64.1; hi_corrected_S5: 44.1 -> 42.9; lo: 34.9 -> 33.2; lo_corrected_S5: 23.4 -> 22.2; steady_S2: 22 -> 21.7 |
| 15-18 | Q_corrected_S2: 49.8 -> 56; Q_corrected_S5: 46.2 -> 52.4; Q_real: 21 -> 23.9; hi: 28.2 -> 30.9; hi_corrected_S5: 62 -> 67.7; lo: 15.4 -> 16.2; lo_corrected_S5: 33.7 -> 35.5; steady_S2: 8.44 -> 8.54; steady_S5: 9.11 -> 9.12 |
| 18-21 | Q_corrected_S2: 30.7 -> 30.9; Q_corrected_S5: 30.1 -> 33; Q_real: 20.4 -> 21.1; factor_S5: 0.68 -> 0.64; hi: 26.2 -> 26.1; hi_corrected_S5: 38.7 -> 40.9; lo: 15.8 -> 13.9; lo_corrected_S5: 23.3 -> 21.8; steady_S2: 13.3 -> 13.6; steady_S5: 13.5 -> 12.8 |
| 21-24 | Q_corrected_S2: 28.8 -> 31.6; Q_corrected_S5: 29 -> 31.8; factor_S5: 0.72 -> 0.66; hi: 25.7 -> 26.6; hi_corrected_S5: 35.5 -> 40; lo: 16.5 -> 16.2; lo_corrected_S5: 22.8 -> 24.4; steady_S2: 14.6 -> 13.3; steady_S5: 14.5 -> 13.3 |

**Diurnal: zeros-retained rate by 3-h bin**

| row | changed (column: old -> new) |
|---|---|
| 2025 CM8 wind, all hours / 00-03 | Q: 14.4 -> 15.1; hi: 16.4 -> 17.2; lo: 12.2 -> 12.6 |
| 2025 CM8 wind, all hours / 03-06 | hi: 15.3 -> 15.4; lo: 10.9 -> 11.3 |
| 2025 CM8 wind, all hours / 06-09 | Q: 13.4 -> 13.5; hi: 15.9 -> 16.1; lo: 11.6 -> 11.4 |
| 2025 CM8 wind, all hours / 09-12 | hi: 121.7 -> 122.7; lo: 69.5 -> 65 |
| 2025 CM8 wind, all hours / 12-15 | hi: 61.3 -> 59.1; lo: 28.3 -> 30.4 |
| 2025 CM8 wind, all hours / 15-18 | Q: 12.9 -> 15.4; hi: 17.8 -> 20.2; lo: 9.13 -> 9.69 |
| 2025 CM8 wind, all hours / 18-21 | Q: 15.9 -> 17; hi: 19.2 -> 20.2; lo: 12.6 -> 12.8 |
| 2025 CM8 wind, all hours / 21-24 | Q: 15 -> 17.2; hi: 18.8 -> 20.2; lo: 12.8 -> 14 |
| 2025 CM8 wind, transport / 00-03 | hi: 25.2 -> 26.9; lo: 12.3 -> 13.7 |
| 2025 CM8 wind, transport / 03-06 | Q: 25 -> 28.6; hi: 31.8 -> 34.4; lo: 17.3 -> 19.5 |
| 2025 CM8 wind, transport / 06-09 | hi: 19 -> 19.4; lo: 11.9 -> 12.1 |
| 2025 CM8 wind, transport / 09-12 | hi: 97 -> 98.1; lo: 38.7 -> 41.1 |
| 2025 CM8 wind, transport / 12-15 | hi: 65.8 -> 64.1; lo: 34.9 -> 33.2 |
| 2025 CM8 wind, transport / 15-18 | Q: 21 -> 23.9; hi: 28.2 -> 30.9; lo: 15.4 -> 16.2 |
| 2025 CM8 wind, transport / 18-21 | Q: 20.4 -> 21.1; hi: 26.2 -> 26.1; lo: 15.8 -> 13.9 |
| 2025 CM8 wind, transport / 21-24 | hi: 25.7 -> 26.6; lo: 16.5 -> 16.2 |
| 2025 CM8 wind, transport, weekdays / 00-03 | Q: 18.4 -> 18.7; hi: 25.2 -> 27.4; lo: 11.4 -> 11.1 |
| 2025 CM8 wind, transport, weekdays / 03-06 | Q: 31.1 -> 33.9; hi: 38.3 -> 40.1; lo: 19.8 -> 21.2 |
| 2025 CM8 wind, transport, weekdays / 06-09 | hi: 23 -> 22.6; lo: 13.6 -> 13.8 |
| 2025 CM8 wind, transport, weekdays / 09-12 | Q: 75.3 -> 77.1; hi: 95.5 -> 96.4; lo: 34.7 -> 35.9 |
| 2025 CM8 wind, transport, weekdays / 12-15 | hi: 67.4 -> 69.1; lo: 29.2 -> 30.8 |
| 2025 CM8 wind, transport, weekdays / 15-18 | Q: 20.6 -> 24.5; hi: 31.8 -> 34.6; lo: 14.8 -> 15 |
| 2025 CM8 wind, transport, weekdays / 18-21 | Q: 23.2 -> 24; hi: 29.4 -> 31.6; lo: 15.5 -> 15.7 |
| 2025 CM8 wind, transport, weekdays / 21-24 | Q: 23.6 -> 23.2; hi: 28.1 -> 27.1; lo: 16.5 -> 17.2 |
| 2025 CM8 wind, transport, weekends / 00-03 | hi: 34.7 -> 37.1; lo: 12.8 -> 13.2 |
| 2025 CM8 wind, transport, weekends / 03-06 | Q: 14.5 -> 19; hi: 23.6 -> 25.8; lo: 11.2 -> 11.5 |
| 2025 CM8 wind, transport, weekends / 06-09 | hi: 14.8 -> 14.9; lo: 5.98 -> 6.83 |
| 2025 CM8 wind, transport, weekends / 09-12 | hi: 93.9 -> 97.4; lo: 21.5 -> 19.6 |
| 2025 CM8 wind, transport, weekends / 12-15 | hi: 63 -> 62.4; lo: 18.1 -> 17.9 |
| 2025 CM8 wind, transport, weekends / 15-18 | Q: 16.1 -> 18.2; hi: 28 -> 30; lo: 8.82 -> 8.04 |
| 2025 CM8 wind, transport, weekends / 18-21 | hi: 24.1 -> 24.9; lo: 11.2 -> 10.7 |
| 2025 CM8 wind, transport, weekends / 21-24 | Q: 18.7 -> 20.4; hi: 28.2 -> 31.2; lo: 12 -> 11.8 |

**Episodic test statistics vs null (rows with a real value)**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / base / lognorm / native_acf1_on | n: 60 -> 40; null_median: 0.894 -> 0.888; null_p95: 0.943 -> 0.942; p_two: 0.15 -> 0.124; pct: 0.933 -> 0.95 |
| BIRCH / base / lognorm / native_cv | n: 60 -> 40; null_median: 1.42 -> 1.37; null_p05: 1.14 -> 1.13; null_p95: 2.74 -> 2.11; p_two: 0.683 -> 0.574; pct: 0.667 -> 0.725 |
| BIRCH / base / lognorm / native_frac_off | n: 60 -> 40; null_median: 0.189 -> 0.178; null_p05: 0.133 -> 0.132; null_p95: 0.253 -> 0.254; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / lognorm / native_hill | n: 60 -> 40; null_median: 2.43 -> 2.51; null_p05: 1.39 -> 1.44; null_p95: 4.12 -> 4.47; p_two: 0.85 -> 0.974; pct: 0.583 -> 0.525 |
| BIRCH / base / lognorm / native_p95_mean | n: 60 -> 40; null_median: 3.59 -> 3.61; null_p05: 2.68 -> 2.7; null_p95: 4.37 -> 4.57; p_two: 0.616 -> 0.674; pct: 0.7 -> 0.675 |
| BIRCH / base / lognorm / native_p99_mean | n: 60 -> 40; null_median: 7.12 -> 6.92; null_p05: 5.2 -> 5.17; null_p95: 11.3 -> 11; p_two: 0.65 -> 0.524; pct: 0.683 -> 0.75 |
| BIRCH / base / lognorm / native_run_on | n: 60 -> 40; null_median: 8.42 -> 8.45; null_p05: 7.76 -> 7.86; null_p95: 9.02 -> 9.01; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / onoff / native_acf1_on | n: 60 -> 40; null_median: 0.901 -> 0.902; null_p05: 0.859 -> 0.862; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / onoff / native_cv | n: 60 -> 40; null_median: 2.5 -> 2.49; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / onoff / native_frac_off | n: 60 -> 40; null_median: 0.546 -> 0.554; null_p05: 0.479 -> 0.487; null_p95: 0.606 -> 0.61; p_two: 0.983 -> 1; pct: 0.517 -> 0.5 |
| BIRCH / base / onoff / native_hill | n: 60 -> 40; null_median: 2.19 -> 2.04; null_p05: 1.29 -> 1.32; null_p95: 4.49 -> 4.5; p_two: 0.65 -> 0.774; pct: 0.683 -> 0.625 |
| BIRCH / base / onoff / native_p95_mean | n: 60 -> 40; null_median: 6.04 -> 5.99; null_p05: 5.2 -> 5.24; null_p95: 7.59 -> 7.61; p_two: 0.0497 -> 0.0744; pct: 0.0167 -> 0.025 |
| BIRCH / base / onoff / native_p99_mean | n: 60 -> 40; null_median: 12.8 -> 12.3; null_p05: 9.55 -> 9.46; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / onoff / native_run_on | n: 60 -> 40; null_p05: 5.5 -> 5.56; null_p95: 7.5 -> 7.51; p_two: 0.15 -> 0.174; pct: 0.933 -> 0.925 |
| BIRCH / base / onoff50 / native_acf1_on | n: 60 -> 40; null_median: 0.919 -> 0.922; null_p05: 0.891 -> 0.896; p_two: 0.183 -> 0.224; pct: 0.917 -> 0.9 |
| BIRCH / base / onoff50 / native_cv | n: 60 -> 40; null_median: 1.45 -> 1.48; p_two: 0.483 -> 0.474; pct: 0.767 -> 0.775 |
| BIRCH / base / onoff50 / native_frac_off | n: 60 -> 40; null_median: 0.391 -> 0.398; null_p05: 0.289 -> 0.285; null_p95: 0.464 -> 0.47; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / onoff50 / native_hill | n: 60 -> 40; null_median: 3.69 -> 3.74; null_p05: 2.35 -> 2.3; null_p95: 6.43 -> 5.3; p_two: 0.216 -> 0.174; pct: 0.1 -> 0.075 |
| BIRCH / base / onoff50 / native_p95_mean | n: 60 -> 40; null_median: 4.11 -> 4.15; null_p05: 3.54 -> 3.44; null_p95: 4.91 -> 4.95; p_two: 0.55 -> 0.674; pct: 0.267 -> 0.325 |
| BIRCH / base / onoff50 / native_p99_mean | n: 60 -> 40; null_median: 6.35 -> 6.34; null_p05: 4.82 -> 4.72; null_p95: 8.06 -> 8.07; p_two: 0.183 -> 0.174; pct: 0.917 -> 0.925 |
| BIRCH / base / onoff50 / native_run_on | n: 60 -> 40; null_p05: 6.89 -> 6.9; null_p95: 8.64 -> 8.67; p_two: 0.716 -> 0.774; pct: 0.35 -> 0.375 |
| BIRCH / base / steady / native_acf1_on | n: 60 -> 40; null_median: 0.907 -> 0.909; null_p05: 0.866 -> 0.872; null_p95: 0.945 -> 0.944; p_two: 0.183 -> 0.174; pct: 0.917 -> 0.925 |
| BIRCH / base / steady / native_cv | n: 60 -> 40; null_median: 0.859 -> 0.857; null_p05: 0.733 -> 0.724; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / steady / native_frac_off | n: 60 -> 40; null_median: 0.134 -> 0.133; null_p05: 0.0845 -> 0.0855; null_p95: 0.212 -> 0.208; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / steady / native_hill | n: 60 -> 40; null_median: 4.43 -> 4.48; null_p05: 2.89 -> 3.12; null_p95: 9.41 -> 7.52; p_two: 0.0497 -> 0.0244; pct: 0.0167 -> 0 |
| BIRCH / base / steady / native_p95_mean | n: 60 -> 40; null_median: 2.67 -> 2.66; null_p05: 2.4 -> 2.39; null_p95: 2.99 -> 2.96; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / steady / native_p99_mean | n: 60 -> 40; null_median: 3.82 -> 3.76; null_p05: 3.26 -> 3.28; null_p95: 4.72 -> 4.76; p_two: 0.0164 -> 0.0244 |
| BIRCH / base / steady / native_run_on | n: 60 -> 40; null_median: 8.89 -> 8.86; null_p05: 8.19 -> 8.36; p_two: 0.0164 -> 0.0244 |
| BIRCH / realistic / lognorm / native_acf1_on | n: 200 -> 100; null_median: 0.894 -> 0.888; null_p05: 0.85 -> 0.859; null_p95: 0.923 -> 0.92; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / lognorm / native_cv | n: 200 -> 100; null_median: 0.967 -> 0.986; null_p95: 1.51 -> 1.59; p_two: 0.095 -> 0.13; pct: 0.955 -> 0.94 |
| BIRCH / realistic / lognorm / native_frac_off | n: 200 -> 100; null_median: 0.506 -> 0.513; null_p95: 0.59 -> 0.592; p_two: 0.395 -> 0.49; pct: 0.805 -> 0.76 |
| BIRCH / realistic / lognorm / native_hill | n: 200 -> 100; null_p05: 1.6 -> 1.45; p_two: 0.765 -> 0.73; pct: 0.38 -> 0.36 |
| BIRCH / realistic / lognorm / native_p95_mean | n: 200 -> 100; null_p05: 2.27 -> 2.22; null_p95: 3.37 -> 3.81; p_two: 0.055 -> 0.11; pct: 0.975 -> 0.95 |
| BIRCH / realistic / lognorm / native_p99_mean | n: 200 -> 100; null_median: 4.79 -> 4.96; null_p05: 3.64 -> 3.56; null_p95: 8.4 -> 9.18; p_two: 0.135 -> 0.17; pct: 0.935 -> 0.92 |
| BIRCH / realistic / lognorm / native_run_on | n: 200 -> 100; null_median: 6.59 -> 6.47; null_p05: 5.64 -> 5.68; null_p95: 7.64 -> 7.34; p_two: 0.205 -> 0.0899; pct: 0.9 -> 0.96 |
| BIRCH / realistic / onoff / native_acf1_on | n: 200 -> 100; null_median: 0.91 -> 0.906; null_p05: 0.867 -> 0.866; p_two: 0.215 -> 0.23; pct: 0.895 -> 0.89 |
| BIRCH / realistic / onoff / native_cv | n: 200 -> 100; null_p95: 1.8 -> 1.82; p_two: 0.995 -> 0.97; pct: 0.505 -> 0.52 |
| BIRCH / realistic / onoff / native_frac_off | n: 200 -> 100; null_p05: 0.647 -> 0.645; null_p95: 0.797 -> 0.8; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / onoff / native_hill | n: 200 -> 100; null_median: 3.59 -> 3.67; null_p05: 2.16 -> 2.02; p_two: 0.425 -> 0.41; pct: 0.21 -> 0.2 |
| BIRCH / realistic / onoff / native_p95_mean | n: 200 -> 100; null_median: 4.49 -> 4.44; null_p05: 3.84 -> 3.82; null_p95: 5.33 -> 5.36; p_two: 0.125 -> 0.17; pct: 0.06 -> 0.08 |
| BIRCH / realistic / onoff / native_p99_mean | n: 200 -> 100; null_p05: 5.68 -> 5.66; null_p95: 9.56 -> 10.1; p_two: 0.515 -> 0.41; pct: 0.745 -> 0.8 |
| BIRCH / realistic / onoff / native_run_on | n: 200 -> 100; null_median: 6.21 -> 6.02; null_p05: 4.74 -> 4.76; null_p95: 7.74 -> 7.7; p_two: 0.245 -> 0.21; pct: 0.88 -> 0.9 |
| BIRCH / realistic / onoff50 / native_acf1_on | n: 200 -> 100; null_median: 0.927 -> 0.923; null_p05: 0.892 -> 0.888; null_p95: 0.959 -> 0.955; p_two: 0.425 -> 0.39; pct: 0.79 -> 0.81 |
| BIRCH / realistic / onoff50 / native_cv | n: 200 -> 100; null_median: 0.932 -> 0.925; null_p05: 0.817 -> 0.818; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / onoff50 / native_frac_off | n: 200 -> 100; null_median: 0.535 -> 0.537; null_p95: 0.639 -> 0.615; p_two: 0.79 -> 0.86; pct: 0.608 -> 0.575 |
| BIRCH / realistic / onoff50 / native_hill | n: 200 -> 100; null_median: 4.9 -> 4.82; null_p05: 3.25 -> 3.19; null_p95: 8.25 -> 8.14; p_two: 0.015 -> 0.0299; pct: 0.005 -> 0.01 |
| BIRCH / realistic / onoff50 / native_p95_mean | n: 200 -> 100; null_p05: 2.48 -> 2.51; null_p95: 3.32 -> 3.25; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / onoff50 / native_p99_mean | n: 200 -> 100; null_p05: 3.33 -> 3.3; null_p95: 4.9 -> 4.92; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / onoff50 / native_run_on | n: 200 -> 100; null_median: 7.3 -> 7.19; null_p95: 8.77 -> 8.68; p_two: 0.835 -> 0.79; pct: 0.585 -> 0.61 |
| BIRCH / realistic / steady / native_acf1_on | n: 200 -> 100; null_median: 0.877 -> 0.875; null_p05: 0.83 -> 0.831; null_p95: 0.913 -> 0.912; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady / native_cv | n: 200 -> 100; null_median: 0.579 -> 0.574; null_p05: 0.494 -> 0.489; null_p95: 0.66 -> 0.651; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady / native_frac_off | n: 200 -> 100; null_median: 0.34 -> 0.345; null_p05: 0.264 -> 0.261; null_p95: 0.438 -> 0.429; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady / native_hill | n: 200 -> 100; null_median: 6.12 -> 6.21; null_p05: 4.18 -> 4.29; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady / native_p95_mean | n: 200 -> 100; null_p05: 1.87 -> 1.86; null_p95: 2.27 -> 2.28; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady / native_p99_mean | n: 200 -> 100; null_median: 2.71 -> 2.67; null_p05: 2.33 -> 2.28; null_p95: 3.21 -> 3.08; p_two: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady / native_run_on | n: 200 -> 100; null_median: 7.12 -> 6.99; null_p05: 6.22 -> 6.23; p_two: 0.535 -> 0.55; pct: 0.735 -> 0.73 |
| CM8 / base / lognorm / hourly_acf1_on | n: 60 -> 40; null_median: 0.246 -> 0.257; null_p95: 0.497 -> 0.498; p_two: 0.516 -> 0.574; pct: 0.25 -> 0.275 |
| CM8 / base / lognorm / hourly_cv | n: 60 -> 40; null_p05: 1.55 -> 1.49; null_p95: 3.44 -> 3.55; p_two: 0.283 -> 0.374; pct: 0.133 -> 0.175 |
| CM8 / base / lognorm / hourly_day_cv | n: 60 -> 40; null_median: 1.3 -> 1.29; null_p05: 0.951 -> 0.947; null_p95: 2.38 -> 2.21; p_two: 0.516 -> 0.574; pct: 0.25 -> 0.275 |
| CM8 / base / lognorm / hourly_frac_off | n: 60 -> 40; null_p05: 0.116 -> 0.128; p_two: 0.0164 -> 0.0244 |
| CM8 / base / lognorm / hourly_hill | n: 60 -> 40; null_median: 1.5 -> 1.56; null_p05: 1.02 -> 1.03; null_p95: 2.5 -> 2.74; p_two: 0.0497 -> 0.0744; pct: 0.983 -> 0.975 |
| CM8 / base / lognorm / hourly_p95_mean | n: 60 -> 40; null_median: 3.55 -> 3.6; null_p05: 2.63 -> 2.51; null_p95: 4.54 -> 4.44; p_two: 0.35 -> 0.324; pct: 0.833 -> 0.85 |
| CM8 / base / lognorm / hourly_p99_mean | n: 60 -> 40; null_median: 9.08 -> 8.7; null_p05: 6.53 -> 6.11; null_p95: 14.5 -> 13.5; p_two: 0.25 -> 0.324; pct: 0.117 -> 0.15 |
| CM8 / base / lognorm / hourly_run_on | n: 60 -> 40; p_two: 0.0164 -> 0.0244 |
| CM8 / base / onoff / hourly_acf1_on | n: 60 -> 40; null_median: 0.258 -> 0.26; null_p05: 0.0394 -> 0.0525; p_two: 0.25 -> 0.174; pct: 0.117 -> 0.075 |
| CM8 / base / onoff / hourly_cv | n: 60 -> 40; null_median: 3.17 -> 3.29; null_p05: 2.45 -> 2.37; p_two: 0.0164 -> 0.0244 |
| CM8 / base / onoff / hourly_day_cv | n: 60 -> 40; null_median: 2.05 -> 2.14; null_p95: 4.22 -> 3.27; p_two: 0.0164 -> 0.0244 |
| CM8 / base / onoff / hourly_frac_off | n: 60 -> 40; null_p05: 0.613 -> 0.625; null_p95: 0.736 -> 0.738; p_two: 0.0164 -> 0.0244 |
| CM8 / base / onoff / hourly_hill | n: 60 -> 40; null_median: 1.69 -> 1.65; null_p05: 1.04 -> 1.01; null_p95: 2.74 -> 2.36; p_two: 0.0497 -> 0.0744; pct: 0.983 -> 0.975 |
| CM8 / base / onoff / hourly_p95_mean | n: 60 -> 40; null_median: 5.63 -> 5.39; null_p05: 3.98 -> 4; null_p95: 7.6 -> 7.05; p_two: 0.25 -> 0.274; pct: 0.117 -> 0.125 |
| CM8 / base / onoff / hourly_p99_mean | n: 60 -> 40; null_median: 13.5 -> 14.4; null_p95: 20.2 -> 23.1; p_two: 0.0164 -> 0.0244 |
| CM8 / base / onoff / hourly_run_on | n: 60 -> 40; null_median: 1.11 -> 1.1; null_p05: 1.06 -> 1.05; null_p95: 1.2 -> 1.21; p_two: 0.116 -> 0.174; pct: 0.05 -> 0.075 |
| CM8 / base / onoff50 / hourly_acf1_on | n: 60 -> 40; null_median: 0.0593 -> 0.0857; null_p05: -0.147 -> -0.0931; null_p95: 0.299 -> 0.287; p_two: 0.883 -> 0.974; pct: 0.567 -> 0.525 |
| CM8 / base / onoff50 / hourly_cv | n: 60 -> 40; null_median: 1.99 -> 1.98; null_p95: 2.61 -> 2.55; p_two: 0.183 -> 0.224; pct: 0.0833 -> 0.1 |
| CM8 / base / onoff50 / hourly_day_cv | n: 60 -> 40; null_median: 1.18 -> 1.14; null_p05: 0.942 -> 0.914; null_p95: 2.23 -> 1.82; p_two: 0.983 -> 0.974; pct: 0.483 -> 0.525 |
| CM8 / base / onoff50 / hourly_frac_off | n: 60 -> 40; null_p05: 0.374 -> 0.362; p_two: 0.483 -> 0.549; pct: 0.767 -> 0.738 |
| CM8 / base / onoff50 / hourly_hill | n: 60 -> 40; null_median: 1.85 -> 1.81; null_p95: 3.21 -> 3.22; p_two: 0.15 -> 0.174; pct: 0.933 -> 0.925 |
| CM8 / base / onoff50 / hourly_p95_mean | n: 60 -> 40; null_p05: 3.11 -> 3.32; null_p95: 4.58 -> 4.51; p_two: 0.616 -> 0.624 |
| CM8 / base / onoff50 / hourly_p99_mean | n: 60 -> 40; null_median: 8.74 -> 8.35; null_p05: 6.17 -> 6.16; null_p95: 12.4 -> 12.3; p_two: 0.283 -> 0.324; pct: 0.133 -> 0.15 |
| CM8 / base / onoff50 / hourly_run_on | n: 60 -> 40; null_p05: 1.08 -> 1.09; p_two: 0.0164 -> 0.0244 |
| CM8 / base / steady / hourly_acf1_on | n: 60 -> 40; null_median: 0.365 -> 0.369; null_p05: -0.107 -> -0.123; p_two: 0.45 -> 0.524; pct: 0.217 -> 0.25 |
| CM8 / base / steady / hourly_cv | n: 60 -> 40; null_p05: 1.02 -> 1.01; p_two: 0.25 -> 0.274; pct: 0.883 -> 0.875 |
| CM8 / base / steady / hourly_day_cv | n: 60 -> 40; null_median: 0.905 -> 0.902; null_p05: 0.653 -> 0.628; null_p95: 1.51 -> 1.42; p_two: 0.483 -> 0.474; pct: 0.767 -> 0.775 |
| CM8 / base / steady / hourly_frac_off | n: 60 -> 40; null_median: 0.092 -> 0.101; null_p95: 0.136 -> 0.148; p_two: 0.0164 -> 0.0244 |
| CM8 / base / steady / hourly_hill | n: 60 -> 40; null_median: 1.71 -> 1.7; null_p95: 3.11 -> 2.82; p_two: 0.15 -> 0.124; pct: 0.933 -> 0.95 |
| CM8 / base / steady / hourly_p95_mean | n: 60 -> 40; null_median: 2.8 -> 2.86; null_p05: 2.39 -> 2.36; null_p95: 3.62 -> 3.68; p_two: 0.0164 -> 0.0244 |
| CM8 / base / steady / hourly_p99_mean | n: 60 -> 40; null_median: 6.55 -> 6.56; null_p05: 4.68 -> 3.96; null_p95: 8.94 -> 8.71; p_two: 0.683 -> 0.624; pct: 0.667 -> 0.7 |
| CM8 / base / steady / hourly_run_on | n: 60 -> 40; p_two: 0.0164 -> 0.0244 |
| CM8 / realistic / lognorm / hourly_acf1_on | n: 200 -> 100; null_median: 0.182 -> 0.165; null_p95: 0.46 -> 0.396; p_two: 0.675 -> 0.63; pct: 0.335 -> 0.31 |
| CM8 / realistic / lognorm / hourly_cv | n: 200 -> 100; null_median: 1.73 -> 1.78; null_p95: 2.59 -> 2.72; p_two: 0.745 -> 0.69; pct: 0.37 -> 0.34 |
| CM8 / realistic / lognorm / hourly_day_cv | n: 200 -> 100; null_p05: 0.896 -> 0.904; null_p95: 1.96 -> 1.92; p_two: 0.915 -> 0.97; pct: 0.455 -> 0.48 |
| CM8 / realistic / lognorm / hourly_frac_off | n: 200 -> 100; null_median: 0.319 -> 0.313; null_p05: 0.257 -> 0.258; null_p95: 0.368 -> 0.38; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / lognorm / hourly_hill | n: 200 -> 100; null_median: 1.82 -> 1.81; null_p05: 1.14 -> 1.18; null_p95: 3.15 -> 3.25; p_two: 0.125 -> 0.15; pct: 0.94 -> 0.93 |
| CM8 / realistic / lognorm / hourly_p95_mean | n: 200 -> 100; null_median: 3.61 -> 3.6; null_p05: 2.85 -> 2.76; null_p95: 4.48 -> 4.47; p_two: 0.295 -> 0.27; pct: 0.855 -> 0.87 |
| CM8 / realistic / lognorm / hourly_p99_mean | n: 200 -> 100; null_median: 7.9 -> 7.93; null_p05: 5.76 -> 5.99; null_p95: 12.3 -> 11.8; p_two: 0.565 -> 0.61; pct: 0.28 -> 0.3 |
| CM8 / realistic / lognorm / hourly_run_on | n: 200 -> 100; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff / hourly_acf1_on | n: 200 -> 100; null_p05: -0.00157 -> -0.0317; null_p95: 0.658 -> 0.592; p_two: 0.225 -> 0.25; pct: 0.11 -> 0.12 |
| CM8 / realistic / onoff / hourly_cv | n: 200 -> 100; null_median: 2.63 -> 2.62; null_p05: 2.1 -> 2.08; null_p95: 3.4 -> 3.44; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff / hourly_day_cv | n: 200 -> 100; null_median: 1.76 -> 1.79; null_p05: 1.38 -> 1.41; null_p95: 2.64 -> 2.52; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff / hourly_frac_off | n: 200 -> 100; null_p05: 0.718 -> 0.711; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff / hourly_hill | n: 200 -> 100; null_median: 1.81 -> 1.82; null_p05: 1.13 -> 1.11; null_p95: 2.82 -> 2.77; p_two: 0.055 -> 0.0699; pct: 0.975 -> 0.97 |
| CM8 / realistic / onoff / hourly_p95_mean | n: 200 -> 100; null_median: 5.37 -> 5.35; null_p05: 4.05 -> 4.03; null_p95: 6.49 -> 6.44; p_two: 0.155 -> 0.21; pct: 0.075 -> 0.1 |
| CM8 / realistic / onoff / hourly_p99_mean | n: 200 -> 100; null_median: 12.1 -> 12; null_p05: 8.82 -> 8.38; p_two: 0.015 -> 0.0099; pct: 0.005 -> 0 |
| CM8 / realistic / onoff / hourly_run_on | n: 200 -> 100; null_p95: 1.23 -> 1.21; p_two: 0.265 -> 0.35; pct: 0.13 -> 0.17 |
| CM8 / realistic / onoff50 / hourly_acf1_on | n: 200 -> 100; null_median: 0.0193 -> 0.00155; null_p05: -0.286 -> -0.249; null_p95: 0.278 -> 0.284; p_two: 0.625 -> 0.59; pct: 0.69 -> 0.71 |
| CM8 / realistic / onoff50 / hourly_cv | n: 200 -> 100; null_median: 1.62 -> 1.61; null_p95: 1.93 -> 1.9; p_two: 0.965 -> 0.91; pct: 0.52 -> 0.55 |
| CM8 / realistic / onoff50 / hourly_day_cv | n: 200 -> 100; null_median: 1.04 -> 1.03; null_p05: 0.869 -> 0.864; null_p95: 1.74 -> 1.81; p_two: 0.635 -> 0.59; pct: 0.685 -> 0.71 |
| CM8 / realistic / onoff50 / hourly_frac_off | n: 200 -> 100; null_p05: 0.435 -> 0.429; null_p95: 0.564 -> 0.566; p_two: 0.56 -> 0.62; pct: 0.278 -> 0.305 |
| CM8 / realistic / onoff50 / hourly_hill | n: 200 -> 100; null_median: 2.07 -> 2.11; null_p95: 3.32 -> 3.06; p_two: 0.175 -> 0.13; pct: 0.915 -> 0.94 |
| CM8 / realistic / onoff50 / hourly_p95_mean | n: 200 -> 100; null_median: 3.72 -> 3.68; null_p95: 4.37 -> 4.24; p_two: 0.285 -> 0.21; pct: 0.86 -> 0.9 |
| CM8 / realistic / onoff50 / hourly_p99_mean | n: 200 -> 100; null_median: 7.36 -> 7.28; null_p05: 5.55 -> 5.64; null_p95: 9.79 -> 9.8; p_two: 0.715 -> 0.77; pct: 0.355 -> 0.38 |
| CM8 / realistic / onoff50 / hourly_run_on | n: 200 -> 100; null_median: 1.12 -> 1.11; p_two: 0.055 -> 0.0499; pct: 0.025 -> 0.02 |
| CM8 / realistic / steady / hourly_acf1_on | n: 200 -> 100; null_median: 0.365 -> 0.381; null_p95: 0.696 -> 0.713; p_two: 0.185 -> 0.15; pct: 0.09 -> 0.07 |
| CM8 / realistic / steady / hourly_cv | n: 200 -> 100; null_p05: 0.852 -> 0.846; null_p95: 1.14 -> 1.15; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / steady / hourly_day_cv | n: 200 -> 100; null_median: 0.816 -> 0.835; null_p05: 0.629 -> 0.625; null_p95: 1.28 -> 1.3; p_two: 0.275 -> 0.31; pct: 0.865 -> 0.85 |
| CM8 / realistic / steady / hourly_frac_off | n: 200 -> 100; null_median: 0.123 -> 0.117; null_p05: 0.0859 -> 0.0856; null_p95: 0.16 -> 0.153; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / steady / hourly_hill | n: 200 -> 100; null_median: 2.42 -> 2.44; null_p05: 1.78 -> 1.63; null_p95: 3.57 -> 3.51; p_two: 0.405 -> 0.49; pct: 0.8 -> 0.76 |
| CM8 / realistic / steady / hourly_p95_mean | n: 200 -> 100; null_p05: 2.33 -> 2.34; p_two: 0.00498 -> 0.0099 |
| CM8 / realistic / steady / hourly_p99_mean | n: 200 -> 100; null_median: 4.87 -> 5; null_p05: 4 -> 3.81; null_p95: 6.3 -> 6.19; p_two: 0.025 -> 0.0299 |
| CM8 / realistic / steady / hourly_run_on | n: 200 -> 100; p_two: 0.00498 -> 0.0099 |

**Episodic test verdicts**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / base / lognorm | D2_null_median: 4.5 -> 5.51; D2_real: 97.4 -> 103.8; n_stats_outside_5_95: 2 -> 3; p_value: 0.0164 -> 0.0244 |
| BIRCH / base / onoff | D2_null_median: 5.27 -> 5.58; D2_real: 23 -> 22.2; p_value: 0.0492 -> 0.0244 |
| BIRCH / base / onoff50 | D2_null_median: 5.53 -> 5.42; D2_real: 13.7 -> 12.9; p_value: 0.148 -> 0.171 |
| BIRCH / base / steady | D2_null_median: 5.35 -> 5.17; D2_real: 342.3 -> 366.2; p_value: 0.0164 -> 0.0244 |
| BIRCH / realistic / lognorm | D2_null_median: 5 -> 4.91; D2_real: 25.9 -> 24.6; p_value: 0.0348 -> 0.0396 |
| BIRCH / realistic / onoff | D2_null_median: 4.92 -> 5.13; D2_real: 20.6 -> 18.9; p_value: 0.0498 -> 0.0891 |
| BIRCH / realistic / onoff50 | D2_null_median: 5.37 -> 5.08; D2_real: 152.3 -> 146.9; p_value: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady | D2_null_median: 4.82 -> 5.14; D2_real: 1,134 -> 1,116; p_value: 0.00498 -> 0.0099 |
| CM8 / base / lognorm | D2_null_median: 13.8 -> 13.1; D2_real: 280.7 -> 274.2; p_value: 0.0164 -> 0.0244 |
| CM8 / base / onoff | D2_null_median: 14.3 -> 14.7; D2_real: 109.1 -> 117.9; n_stats_outside_5_95: 13 -> 12; p_value: 0.0164 -> 0.0244 |
| CM8 / base / onoff50 | D2_null_median: 13.2 -> 13; D2_real: 52.4 -> 60.6; p_value: 0.0164 -> 0.0244 |
| CM8 / base / steady | D2_null_median: 13.9 -> 14.3; D2_real: 552.9 -> 483.2; p_value: 0.0164 -> 0.0244 |
| CM8 / realistic / lognorm | D2_null_median: 13.2 -> 13.6; D2_real: 133.1 -> 130.8; p_value: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff | D2_null_median: 13.4 -> 13.8; D2_real: 129.7 -> 128.1; p_value: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff50 | D2_null_median: 13.4 -> 13.8; D2_real: 180 -> 165.7; p_value: 0.00498 -> 0.0099 |
| CM8 / realistic / steady | D2_null_median: 14.6 -> 14.7; D2_real: 2,708 -> 2,509; p_value: 0.00498 -> 0.0099 |

**Episodic test, CM8 and Birch, base family, steady vs on/off nulls**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / lognorm / native_cv | null_median: 0.967 -> 0.986; null_p95: 1.51 -> 1.59; p_two: 0.095 -> 0.13 |
| BIRCH / lognorm / native_frac_off | null_median: 0.506 -> 0.513; null_p95: 0.59 -> 0.592; p_two: 0.395 -> 0.49 |
| BIRCH / onoff / native_cv | null_p95: 1.8 -> 1.82; p_two: 0.995 -> 0.97 |
| BIRCH / onoff / native_frac_off | null_p05: 0.647 -> 0.645; null_p95: 0.797 -> 0.8; p_two: 0.00498 -> 0.0099 |
| BIRCH / onoff50 / native_cv | null_median: 0.932 -> 0.925; null_p05: 0.817 -> 0.818; p_two: 0.00498 -> 0.0099 |
| BIRCH / onoff50 / native_frac_off | null_median: 0.535 -> 0.537; null_p95: 0.639 -> 0.615; p_two: 0.79 -> 0.86 |
| BIRCH / steady / native_cv | null_median: 0.579 -> 0.574; null_p05: 0.494 -> 0.489; null_p95: 0.66 -> 0.651; p_two: 0.00498 -> 0.0099 |
| BIRCH / steady / native_frac_off | null_median: 0.34 -> 0.345; null_p05: 0.264 -> 0.261; null_p95: 0.438 -> 0.429; p_two: 0.00498 -> 0.0099 |
| CM8 / lognorm / hourly_cv | null_median: 1.73 -> 1.78; null_p95: 2.59 -> 2.72; p_two: 0.745 -> 0.69 |
| CM8 / lognorm / hourly_day_cv | null_p05: 0.896 -> 0.904; null_p95: 1.96 -> 1.92; p_two: 0.915 -> 0.97 |
| CM8 / lognorm / hourly_frac_off | null_median: 0.319 -> 0.313; null_p05: 0.257 -> 0.258; null_p95: 0.368 -> 0.38; p_two: 0.00498 -> 0.0099 |
| CM8 / lognorm / native_cv | null_p05: 1.8 -> 1.79; null_p95: 3.12 -> 2.84; p_two: 0.185 -> 0.13 |
| CM8 / lognorm / native_day_cv | null_median: 0.929 -> 0.938; null_p05: 0.704 -> 0.707; null_p95: 1.58 -> 1.47; p_two: 0.665 -> 0.61 |
| CM8 / lognorm / native_frac_off | null_median: 0.385 -> 0.386; null_p05: 0.342 -> 0.343; p_two: 0.00498 -> 0.0099 |
| CM8 / onoff / hourly_cv | null_median: 2.63 -> 2.62; null_p05: 2.1 -> 2.08; null_p95: 3.4 -> 3.44; p_two: 0.00498 -> 0.0099 |
| CM8 / onoff / hourly_day_cv | null_median: 1.76 -> 1.79; null_p05: 1.38 -> 1.41; null_p95: 2.64 -> 2.52; p_two: 0.00498 -> 0.0099 |
| CM8 / onoff / hourly_frac_off | null_p05: 0.718 -> 0.711; p_two: 0.00498 -> 0.0099 |
| CM8 / onoff / native_cv | null_median: 3.02 -> 3; null_p05: 2.63 -> 2.57; p_two: 0.365 -> 0.41 |
| CM8 / onoff / native_day_cv | null_p05: 1.08 -> 1.09; null_p95: 1.86 -> 1.8; p_two: 0.055 -> 0.0699 |
| CM8 / onoff / native_frac_off | null_p05: 0.734 -> 0.73; null_p95: 0.836 -> 0.828; p_two: 0.00498 -> 0.0099 |
| CM8 / onoff50 / hourly_cv | null_median: 1.62 -> 1.61; null_p95: 1.93 -> 1.9; p_two: 0.965 -> 0.91 |
| CM8 / onoff50 / hourly_day_cv | null_median: 1.04 -> 1.03; null_p05: 0.869 -> 0.864; null_p95: 1.74 -> 1.81; p_two: 0.635 -> 0.59 |
| CM8 / onoff50 / hourly_frac_off | null_p05: 0.435 -> 0.429; null_p95: 0.564 -> 0.566; p_two: 0.56 -> 0.62 |
| CM8 / onoff50 / native_cv | null_median: 1.81 -> 1.82; null_p05: 1.67 -> 1.65; p_two: 0.00498 -> 0.0099 |
| CM8 / onoff50 / native_day_cv | null_median: 0.841 -> 0.842; null_p05: 0.679 -> 0.692; null_p95: 1.07 -> 1.06; p_two: 0.205 -> 0.23 |
| CM8 / onoff50 / native_frac_off | null_median: 0.52 -> 0.519; null_p05: 0.471 -> 0.466; null_p95: 0.566 -> 0.567; p_two: 0.025 -> 0.0299 |
| CM8 / steady / hourly_cv | null_p05: 0.852 -> 0.846; null_p95: 1.14 -> 1.15; p_two: 0.00498 -> 0.0099 |
| CM8 / steady / hourly_day_cv | null_median: 0.816 -> 0.835; null_p05: 0.629 -> 0.625; null_p95: 1.28 -> 1.3; p_two: 0.275 -> 0.31 |
| CM8 / steady / hourly_frac_off | null_median: 0.123 -> 0.117; null_p05: 0.0859 -> 0.0856; null_p95: 0.16 -> 0.153; p_two: 0.00498 -> 0.0099 |
| CM8 / steady / native_cv | p_two: 0.00498 -> 0.0099 |
| CM8 / steady / native_day_cv | null_p05: 0.583 -> 0.598; null_p95: 0.828 -> 0.813; p_two: 0.00498 -> 0.0099 |
| CM8 / steady / native_frac_off | null_median: 0.206 -> 0.207; null_p05: 0.171 -> 0.168; p_two: 0.00498 -> 0.0099 |

**Episodic verdict (all families)**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / base / lognorm | D2_null_median: 4.5 -> 5.51; D2_real: 97.4 -> 103.8; n_stats_outside_5_95: 2 -> 3; p_value: 0.0164 -> 0.0244 |
| BIRCH / base / onoff | D2_null_median: 5.27 -> 5.58; D2_real: 23 -> 22.2; p_value: 0.0492 -> 0.0244 |
| BIRCH / base / onoff50 | D2_null_median: 5.53 -> 5.42; D2_real: 13.7 -> 12.9; p_value: 0.148 -> 0.171 |
| BIRCH / base / steady | D2_null_median: 5.35 -> 5.17; D2_real: 342.3 -> 366.2; p_value: 0.0164 -> 0.0244 |
| BIRCH / realistic / lognorm | D2_null_median: 5 -> 4.91; D2_real: 25.9 -> 24.6; p_value: 0.0348 -> 0.0396 |
| BIRCH / realistic / onoff | D2_null_median: 4.92 -> 5.13; D2_real: 20.6 -> 18.9; p_value: 0.0498 -> 0.0891 |
| BIRCH / realistic / onoff50 | D2_null_median: 5.37 -> 5.08; D2_real: 152.3 -> 146.9; p_value: 0.00498 -> 0.0099 |
| BIRCH / realistic / steady | D2_null_median: 4.82 -> 5.14; D2_real: 1,134 -> 1,116; p_value: 0.00498 -> 0.0099 |
| CM8 / base / lognorm | D2_null_median: 13.8 -> 13.1; D2_real: 280.7 -> 274.2; p_value: 0.0164 -> 0.0244 |
| CM8 / base / onoff | D2_null_median: 14.3 -> 14.7; D2_real: 109.1 -> 117.9; n_stats_outside_5_95: 13 -> 12; p_value: 0.0164 -> 0.0244 |
| CM8 / base / onoff50 | D2_null_median: 13.2 -> 13; D2_real: 52.4 -> 60.6; p_value: 0.0164 -> 0.0244 |
| CM8 / base / steady | D2_null_median: 13.9 -> 14.3; D2_real: 552.9 -> 483.2; p_value: 0.0164 -> 0.0244 |
| CM8 / realistic / lognorm | D2_null_median: 13.2 -> 13.6; D2_real: 133.1 -> 130.8; p_value: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff | D2_null_median: 13.4 -> 13.8; D2_real: 129.7 -> 128.1; p_value: 0.00498 -> 0.0099 |
| CM8 / realistic / onoff50 | D2_null_median: 13.4 -> 13.8; D2_real: 180 -> 165.7; p_value: 0.00498 -> 0.0099 |
| CM8 / realistic / steady | D2_null_median: 14.6 -> 14.7; D2_real: 2,708 -> 2,509; p_value: 0.00498 -> 0.0099 |

**Episodic: share off by time of day, weekday and wind direction**

| row | changed (column: old -> new) |
|---|---|
| BIRCH / base / off_dir_p | null_p95: 0.286 -> 0.293 |
| BIRCH / realistic / off_dir_m10_0 | null_p95: 0.6 -> 0.8 |
| BIRCH / realistic / off_dir_p | null_p05: 0.279 -> 0.286 |
| BIRCH / realistic / off_weekday | null_p95: 0.615 -> 0.538 |
| CM8 / base / off_dir_m | null_p05: 0.0253 -> 0.0373 |
| CM8 / base / off_dir_p | null_median: 0.136 -> 0.144; null_p05: 0.0758 -> 0.075 |
| CM8 / base / off_h00 | null_p95: 0.143 -> 0.146 |
| CM8 / base / off_h06 | null_p05: 0 -> 0.0257 |
| CM8 / base / off_h09 | null_p95: 0.128 -> 0.188 |
| CM8 / base / off_h15 | null_p95: 0.25 -> 0.256 |
| CM8 / base / off_h18 | null_p95: 0.213 -> 0.263 |
| CM8 / base / off_h21 | null_p05: 0.0417 -> 0.0396 |
| CM8 / base / off_weekend | null_p95: 0.167 -> 0.143 |
| CM8 / realistic / off_dir_m | null_p95: 0.0513 -> 0.0506 |
| CM8 / realistic / off_dir_p | null_median: 0.242 -> 0.227 |
| CM8 / realistic / off_weekday | null_median: 0.124 -> 0.116; null_p05: 0.0826 -> 0.0822 |

**Equal-budget campaigns: budget needed (step 80)**

| row | changed (column: old -> new) |
|---|---|
| deployments / random / cw | budget_for_90pct_within50: 60 -> 90 |
| deployments / seasonal / cw | budget_for_90pct_within50: 60 -> 90 |
| downwind_obs / random / cw | budget_for_90pct_within50: 2,000 -> 4,000 |
| obs_hours / night / cw | budget_for_90pct_within50: 2,160 -> 1,440 |
| obs_hours / random / cw | budget_for_90pct_within50: 720 -> 1,440 |
| obs_hours / seasonal / cw | budget_for_90pct_within50: 1,440 -> 2,160 |
| receptor_hours / night / cw | budget_for_90pct_within50: 17,280 -> Inf |
| receptor_hours / random / cw | budget_for_90pct_within50: 3,840 -> 5,760 |
| receptor_hours / seasonal / cw | budget_for_90pct_within50: 11,520 -> 17,280 |

**Equal-budget campaigns: design scores (step 80)**

| row | changed (column: old -> new) |
|---|---|
| deployments / daytime | overall: 4.4 -> 4.29; r_attr: 3.57 -> 3 |
| deployments / night | overall: 3.14 -> 3.17; r_attr: 4.29 -> 4.43 |
| deployments / random | overall: 1.17 -> 1.14; r_attr: 1.29 -> 1.14 |
| deployments / triggered | overall: 3.49 -> 3.54; r_attr: 3.29 -> 3.57 |
| downwind_obs / daytime | overall: 4.31 -> 4.2; r_attr: 3.14 -> 2.43; r_rate: 4.57 -> 4.71 |
| downwind_obs / night | overall: 2.14 -> 2.37; r_attr: 3.14 -> 4.14; r_detect: 1.43 -> 1.29; r_rate: 1.14 -> 1.43 |
| downwind_obs / random | overall: 2.09 -> 1.97; r_attr: 1.71 -> 1.29; r_rate: 1.86 -> 1.71 |
| downwind_obs / seasonal | overall: 3 -> 2.94; r_attr: 4.14 -> 4; r_rate: 3.14 -> 3 |
| downwind_obs / triggered | r_detect: 1 -> 1.14; r_rate: 4.29 -> 4.14 |
| obs_hours / daytime | overall: 4.31 -> 4.2; r_attr: 3 -> 2.43 |
| obs_hours / night | overall: 2.63 -> 2.74; r_attr: 3.86 -> 4.57; r_rate: 1.71 -> 1.57 |
| obs_hours / random | overall: 1.66 -> 1.69; r_attr: 1.14 -> 1; r_detect: 1.14 -> 1.29; r_rate: 1.43 -> 1.57 |
| obs_hours / seasonal | overall: 2.8 -> 2.66; r_attr: 3.71 -> 3.14; r_detect: 1.86 -> 1.71 |
| obs_hours / triggered | overall: 2.57 -> 2.63; r_attr: 2.29 -> 2.57 |
| receptor_hours / daytime | overall: 4.17 -> 4; r_attr: 3 -> 2.14 |
| receptor_hours / night | overall: 2.6 -> 2.77; r_attr: 3.57 -> 4.14; r_rate: 1.71 -> 2 |
| receptor_hours / random | overall: 1.66 -> 1.6; r_rate: 1.57 -> 1.29 |
| receptor_hours / seasonal | overall: 2.74 -> 2.69; r_attr: 3.86 -> 3.57 |
| receptor_hours / triggered | overall: 2.63 -> 2.74; r_attr: 2.14 -> 2.71 |

**Estimator selection (step 77)**

| row | changed (column: old -> new) |
|---|---|
| crosswind | Q: 11.9 -> 12.3; a: 1.97 -> 2.15; a_30: 2.08 -> 1.95; b: 0.474 -> 0.497; b_30: 0.29 -> 0.296; boot_hi: 14.8 -> 15.8; boot_lo: 7.44 -> 7.96; c1: 0.625 -> 0.61; c2b: 0.556 -> 0.605; c3: 0.1 -> 0.114; c4: 18.2 -> 18; c5: 2 -> 1.02; c6: 0.618 -> 0.639; fp_median: 2 -> 2.28; fp_p95: 2.15 -> 2.62; hite_pct_dm: 98 -> 99; implied: 21.1 -> 20.5; implied_30: 35.2 -> 35.7; implied_hi: 22.3 -> 22.7; implied_hi_30: 40.4 -> 45; implied_lo: 19.9 -> 17.7; implied_lo_30: 30.1 -> 25.2; pl_all_median: 2.43 -> 2.84; pl_all_p95: 18.2 -> 18; pl_dm_median: 0.932 -> 1.06; pl_dm_p95: 9.3 -> 7.2; rank_c2a: 2 -> 3; rank_c2b: 3 -> 4; ratio20_30: 0.444 -> 0.395; rel_width: 0.618 -> 0.639; score: 21 -> 23 |
| gam | Q: 7.15 -> 7.64; a: 2.02 -> 2.24; a_30: 1.79 -> 1.59; b: 0.38 -> 0.366; b_30: 0.212 -> 0.232; boot_hi: 8.72 -> 9.76; boot_lo: 4.76 -> 5.09; c1: 0.721 -> 0.745; c2a: 0.516 -> 0.506; c2b: 0.701 -> 0.687; c3: 0.117 -> 0.122; c4: 8.26 -> 8.37; c6: 0.554 -> 0.611; fp_median: 2.34 -> 2.43; fp_p95: 2.58 -> 2.82; implied: 14.4 -> 14.3; implied_30: 26.7 -> 26.4; implied_hi: 17.5 -> 17; implied_hi_30: 32 -> 32.5; implied_lo: 11.3 -> 9.21; implied_lo_30: 21.4 -> 17.1; pl_all_median: 0.393 -> 0.44; pl_all_p95: 8.26 -> 8.37; pl_dm_median: 0.222 -> 0.313; pl_dm_p95: 3.4 -> 3.46; ratio20_15: 0.484 -> 0.494; ratio20_30: 0.299 -> 0.313; rel_width: 0.554 -> 0.611 |
| q10_6h | Q: 20.7 -> 21.4; a: 6.14 -> 6.43; a_30: 5.77 -> 6.12; b: 0.528 -> 0.547; b_30: 0.38 -> 0.408; boot_hi: 22.4 -> 24.1; boot_lo: 17.8 -> 18.1; c1: 0.779 -> 0.774; c2a: 0.18 -> 0.133; c2b: 0.342 -> 0.303; c3: 0.375 -> 0.389; c4: 37.6 -> 37.5; c5: 2 -> 3.06; c6: 0.225 -> 0.28; fp_median: 7.5 -> 7.78; fp_p95: 8.01 -> 8.13; hite_pct_dm: 98 -> 96.9; implied: 28.4 -> 26.5; implied_30: 40.6 -> 37.9; implied_hi: 33.1 -> 32.8; implied_hi_30: 47.4 -> 44.7; implied_lo: 23.6 -> 22; implied_lo_30: 33.8 -> 28.7; pl_all_p95: 37.6 -> 37.5; pl_dm_median: 8.42 -> 8.69; pl_dm_p95: 17.5 -> 17.6; rank_c5: 3 -> 4; ratio20_15: 0.82 -> 0.867; ratio20_30: 0.658 -> 0.697; rel_width: 0.225 -> 0.28; score: 20 -> 21 |
| q50_24h | a: 2.23 -> 2.28; a_30: 2.07 -> 2.47; b: 0.494 -> 0.514; b_30: 0.374 -> 0.36; boot_hi: 15 -> 15.8; boot_lo: 10.4 -> 10.7; c1: 0.618 -> 0.6; c2a: 0.425 -> 0.372; c2b: 0.531 -> 0.518; c3: 0.179 -> 0.171; c4: 14 -> 14.1; c6: 0.371 -> 0.407; fp_median: 3.58 -> 3.42; fp_p95: 3.6 -> 3.86; implied: 20.9 -> 19.6; implied_30: 28.3 -> 27.6; implied_hi: 23.4 -> 25.3; implied_hi_30: 32.5 -> 33.7; implied_lo: 18.5 -> 16.1; implied_lo_30: 24.1 -> 21.6; pl_all_median: 4.19 -> 4.06; pl_all_p95: 14 -> 14.1; pl_dm_median: -0.00473 -> 0.093; pl_dm_p95: 6.79 -> 6.73; rank_c2a: 3 -> 2; ratio20_15: 0.575 -> 0.628; ratio20_30: 0.469 -> 0.482; rel_width: 0.371 -> 0.407; score: 16 -> 15 |
| upwind | Q: 15.1 -> 18.7; a: -0.834 -> -0.946; a_30: -0.393 -> -0.304; b: 0.617 -> 0.628; b_30: 0.454 -> 0.436; boot_hi: 19.2 -> 22.7; boot_lo: 11 -> 14; c1: 0.425 -> 0.419; c2a: 0.427 -> 0.408; c2b: 0.568 -> 0.569; c3: 0.031 -> 0.0443; c4: 213.6 -> 167.5; c5: 14 -> 11.3; c6: 0.544 -> 0.466; fp_median: -0.62 -> -0.886; fp_p95: -0.372 -> 0.695; hite_pct_dm: 86 -> 88.7; implied: 26.2 -> 31.3; implied_30: 34.4 -> 43.4; implied_hi: 28.9 -> 36.1; implied_hi_30: 36.5 -> 53.2; implied_lo: 23.5 -> 26.5; implied_lo_30: 32.2 -> 36.3; pl_all_median: 2.84 -> 3.53; pl_all_p95: 213.6 -> 167.5; pl_dm_median: 1.68 -> 2.92; pl_dm_p95: 73.7 -> 51.4; rank_c2b: 4 -> 3; ratio20_15: 0.573 -> 0.592; ratio20_30: 0.432 -> 0.431; rel_width: 0.544 -> 0.466; score: 23 -> 22 |

**Estimator selection (step 77, test run)**

| row | changed (column: old -> new) |
|---|---|
| crosswind | Q: 11.9 -> 12.3; a: 1.97 -> 2.15; a_30: 2.08 -> 1.95; b: 0.474 -> 0.497; b_30: 0.29 -> 0.296; boot_hi: 14.8 -> 15.8; boot_lo: 7.44 -> 7.96; c1: 0.625 -> 0.61; c2b: 0.556 -> 0.605; c3: 0.1 -> 0.114; c4: 18.2 -> 18; c5: 2 -> 1.02; c6: 0.618 -> 0.639; fp_median: 2 -> 2.28; fp_p95: 2.15 -> 2.62; hite_pct_dm: 98 -> 99; implied: 21.1 -> 20.5; implied_30: 35.2 -> 35.7; implied_hi: 22.3 -> 22.7; implied_hi_30: 40.4 -> 45; implied_lo: 19.9 -> 17.7; implied_lo_30: 30.1 -> 25.2; pl_all_median: 2.43 -> 2.84; pl_all_p95: 18.2 -> 18; pl_dm_median: 0.932 -> 1.06; pl_dm_p95: 9.3 -> 7.2; rank_c2a: 2 -> 3; rank_c2b: 3 -> 4; ratio20_30: 0.444 -> 0.395; rel_width: 0.618 -> 0.639; score: 21 -> 23 |
| gam | Q: 7.15 -> 7.64; a: 2.02 -> 2.24; a_30: 1.79 -> 1.59; b: 0.38 -> 0.366; b_30: 0.212 -> 0.232; boot_hi: 8.72 -> 9.76; boot_lo: 4.76 -> 5.09; c1: 0.721 -> 0.745; c2a: 0.516 -> 0.506; c2b: 0.701 -> 0.687; c3: 0.117 -> 0.122; c4: 8.26 -> 8.37; c6: 0.554 -> 0.611; fp_median: 2.34 -> 2.43; fp_p95: 2.58 -> 2.82; implied: 14.4 -> 14.3; implied_30: 26.7 -> 26.4; implied_hi: 17.5 -> 17; implied_hi_30: 32 -> 32.5; implied_lo: 11.3 -> 9.21; implied_lo_30: 21.4 -> 17.1; pl_all_median: 0.393 -> 0.44; pl_all_p95: 8.26 -> 8.37; pl_dm_median: 0.222 -> 0.313; pl_dm_p95: 3.4 -> 3.46; ratio20_15: 0.484 -> 0.494; ratio20_30: 0.299 -> 0.313; rel_width: 0.554 -> 0.611 |
| q10_6h | Q: 20.7 -> 21.4; a: 6.14 -> 6.43; a_30: 5.77 -> 6.12; b: 0.528 -> 0.547; b_30: 0.38 -> 0.408; boot_hi: 22.4 -> 24.1; boot_lo: 17.8 -> 18.1; c1: 0.779 -> 0.774; c2a: 0.18 -> 0.133; c2b: 0.342 -> 0.303; c3: 0.375 -> 0.389; c4: 37.6 -> 37.5; c5: 2 -> 3.06; c6: 0.225 -> 0.28; fp_median: 7.5 -> 7.78; fp_p95: 8.01 -> 8.13; hite_pct_dm: 98 -> 96.9; implied: 28.4 -> 26.5; implied_30: 40.6 -> 37.9; implied_hi: 33.1 -> 32.8; implied_hi_30: 47.4 -> 44.7; implied_lo: 23.6 -> 22; implied_lo_30: 33.8 -> 28.7; pl_all_p95: 37.6 -> 37.5; pl_dm_median: 8.42 -> 8.69; pl_dm_p95: 17.5 -> 17.6; rank_c5: 3 -> 4; ratio20_15: 0.82 -> 0.867; ratio20_30: 0.658 -> 0.697; rel_width: 0.225 -> 0.28; score: 20 -> 21 |
| q50_24h | a: 2.23 -> 2.28; a_30: 2.07 -> 2.47; b: 0.494 -> 0.514; b_30: 0.374 -> 0.36; boot_hi: 15 -> 15.8; boot_lo: 10.4 -> 10.7; c1: 0.618 -> 0.6; c2a: 0.425 -> 0.372; c2b: 0.531 -> 0.518; c3: 0.179 -> 0.171; c4: 14 -> 14.1; c6: 0.371 -> 0.407; fp_median: 3.58 -> 3.42; fp_p95: 3.6 -> 3.86; implied: 20.9 -> 19.6; implied_30: 28.3 -> 27.6; implied_hi: 23.4 -> 25.3; implied_hi_30: 32.5 -> 33.7; implied_lo: 18.5 -> 16.1; implied_lo_30: 24.1 -> 21.6; pl_all_median: 4.19 -> 4.06; pl_all_p95: 14 -> 14.1; pl_dm_median: -0.00473 -> 0.093; pl_dm_p95: 6.79 -> 6.73; rank_c2a: 3 -> 2; ratio20_15: 0.575 -> 0.628; ratio20_30: 0.469 -> 0.482; rel_width: 0.371 -> 0.407; score: 16 -> 15 |
| upwind | Q: 15.1 -> 18.7; a: -0.834 -> -0.946; a_30: -0.393 -> -0.304; b: 0.617 -> 0.628; b_30: 0.454 -> 0.436; boot_hi: 19.2 -> 22.7; boot_lo: 11 -> 14; c1: 0.425 -> 0.419; c2a: 0.427 -> 0.408; c2b: 0.568 -> 0.569; c3: 0.031 -> 0.0443; c4: 213.6 -> 167.5; c5: 14 -> 11.3; c6: 0.544 -> 0.466; fp_median: -0.62 -> -0.886; fp_p95: -0.372 -> 0.695; hite_pct_dm: 86 -> 88.7; implied: 26.2 -> 31.3; implied_30: 34.4 -> 43.4; implied_hi: 28.9 -> 36.1; implied_hi_30: 36.5 -> 53.2; implied_lo: 23.5 -> 26.5; implied_lo_30: 32.2 -> 36.3; pl_all_median: 2.84 -> 3.53; pl_all_p95: 213.6 -> 167.5; pl_dm_median: 1.68 -> 2.92; pl_dm_p95: 73.7 -> 51.4; rank_c2b: 4 -> 3; ratio20_15: 0.573 -> 0.592; ratio20_30: 0.432 -> 0.431; rel_width: 0.544 -> 0.466; score: 23 -> 22 |

**Estimator selection: real-data placebos (step 77)**

| row | changed (column: old -> new) |
|---|---|
| FALSE / crosswind | Q: 2.05 -> 2.47 |
| FALSE / crosswind #10 | Q: 2.02 -> 1.91 |
| FALSE / crosswind #11 | Q: 3.73 -> 3.61 |
| FALSE / crosswind #12 | Q: 4.05 -> 4.02 |
| FALSE / crosswind #13 | Q: 5.35 -> 5.21 |
| FALSE / crosswind #14 | Q: 2.65 -> 2.82 |
| FALSE / crosswind #15 | Q: 2.79 -> 3.08 |
| FALSE / crosswind #16 | Q: 2.48 -> 2.93 |
| FALSE / crosswind #17 | Q: 2.81 -> 3.34 |
| FALSE / crosswind #18 | Q: 3.85 -> 4.38 |
| FALSE / crosswind #19 | Q: 3.2 -> 3.66 |
| FALSE / crosswind #2 | Q: -0.215 -> -0.00505 |
| FALSE / crosswind #20 | Q: 3.46 -> 3.35 |
| FALSE / crosswind #21 | Q: 4.43 -> 4.32 |
| FALSE / crosswind #22 | Q: 3.05 -> 2.95 |
| FALSE / crosswind #23 | Q: 0.68 -> 1.18 |
| FALSE / crosswind #24 | Q: 3.89 -> 5.53 |
| FALSE / crosswind #25 | Q: 1.88 -> 2.61 |
| FALSE / crosswind #26 | Q: -0.0556 -> 0.0686 |
| FALSE / crosswind #27 | Q: 0.824 -> 1.35 |
| FALSE / crosswind #28 | Q: 7.91 -> 4.25 |
| FALSE / crosswind #29 | Q: 3.95 -> 3.82 |
| FALSE / crosswind #3 | Q: 0.839 -> 1.39 |
| FALSE / crosswind #30 | Q: 2.78 -> 2.79 |
| FALSE / crosswind #31 | Q: 2.19 -> 2.16 |
| FALSE / crosswind #32 | Q: 2.18 -> 2.11 |
| FALSE / crosswind #33 | Q: 2.06 -> 1.96 |
| FALSE / crosswind #34 | Q: 2.73 -> 2.64 |
| FALSE / crosswind #35 | Q: 3.62 -> 3.55 |
| FALSE / crosswind #36 | Q: 4.49 -> 4.26 |
| FALSE / crosswind #37 | Q: 2.65 -> 2.56 |
| FALSE / crosswind #38 | Q: 2.43 -> 2.88 |
| FALSE / crosswind #39 | Q: 2.22 -> 2.5 |
| FALSE / crosswind #4 | Q: 4.72 -> 1.04 |
| FALSE / crosswind #40 | Q: 3.23 -> 3.57 |
| FALSE / crosswind #5 | Q: 4.02 -> 3.89 |
| FALSE / crosswind #6 | Q: 2.79 -> 2.92 |
| FALSE / crosswind #7 | Q: 2.11 -> 2.14 |
| FALSE / crosswind #8 | Q: 2.16 -> 2.09 |
| FALSE / crosswind #9 | Q: 1.94 -> 1.83 |
| FALSE / gam #2 | Q: 6.02 -> 8.95 |
| FALSE / gam #20 | Q: -0.488 -> -0.331 |
| FALSE / gam #21 | Q: -2.99 -> -3.09 |
| FALSE / gam #22 | Q: -3.68 -> -3.95 |
| FALSE / gam #23 | Q: -5.07 -> -5 |
| FALSE / gam #26 | Q: 5.38 -> 8.05 |
| FALSE / gam #27 | Q: 2.65 -> 3.86 |
| FALSE / gam #28 | Q: 3.84 -> 3.98 |
| FALSE / gam #3 | Q: 2.51 -> 4.23 |
| FALSE / gam #30 | Q: -0.129 -> -0.568 |
| FALSE / gam #31 | Q: -5.79 -> -5.21 |
| FALSE / gam #4 | Q: 3.93 -> 4.34 |
| FALSE / gam #7 | Q: -5.08 -> -5.85 |
| FALSE / gam #8 | Q: -7.03 -> -3.42 |
| FALSE / q10_6h | Q: 14 -> 15.4 |
| FALSE / q10_6h #10 | Q: 16 -> 13.3 |
| FALSE / q10_6h #11 | Q: 17.8 -> 17.6 |
| FALSE / q10_6h #12 | Q: 18 -> 19.1 |
| FALSE / q10_6h #13 | Q: 24.3 -> 24.9 |
| FALSE / q10_6h #14 | Q: 18.9 -> 19 |
| FALSE / q10_6h #15 | Q: 17.8 -> 18.8 |
| FALSE / q10_6h #16 | Q: 16.5 -> 16.9 |
| FALSE / q10_6h #17 | Q: 16.1 -> 15.8 |
| FALSE / q10_6h #18 | Q: 16 -> 16.4 |
| FALSE / q10_6h #19 | Q: 16 -> 16.5 |
| FALSE / q10_6h #20 | Q: 16.2 -> 16.3 |
| FALSE / q10_6h #21 | Q: 14.5 -> 14.6 |
| FALSE / q10_6h #22 | Q: 13 -> 13.2 |
| FALSE / q10_6h #23 | Q: 12.1 -> 12.3 |
| FALSE / q10_6h #24 | Q: 15.4 -> 16.7 |
| FALSE / q10_6h #25 | Q: 12.8 -> 13.9 |
| FALSE / q10_6h #28 | Q: 14.6 -> 25 |
| FALSE / q10_6h #33 | Q: 18.2 -> 13.4 |
| FALSE / q10_6h #34 | Q: 16 -> 15.9 |
| FALSE / q10_6h #35 | Q: 16.1 -> 17.1 |
| FALSE / q10_6h #36 | Q: 18.5 -> 19.1 |
| FALSE / q10_6h #37 | Q: 17 -> 17.2 |
| FALSE / q10_6h #38 | Q: 16.4 -> 17.1 |
| FALSE / q10_6h #39 | Q: 14.9 -> 15.4 |
| FALSE / q10_6h #4 | Q: 15.8 -> 15.9 |
| FALSE / q10_6h #40 | Q: 14.6 -> 14.8 |
| FALSE / q50_24h | Q: 8.21 -> 9.35 |
| FALSE / q50_24h #10 | Q: 10.4 -> 8.56 |
| FALSE / q50_24h #12 | Q: 12.8 -> 13.7 |
| FALSE / q50_24h #13 | Q: 14.7 -> 15.2 |
| FALSE / q50_24h #14 | Q: 12 -> 11.9 |
| FALSE / q50_24h #15 | Q: 10.9 -> 11.7 |
| FALSE / q50_24h #16 | Q: 9.17 -> 9.33 |
| FALSE / q50_24h #17 | Q: 8.26 -> 8.02 |
| FALSE / q50_24h #18 | Q: 7.38 -> 7.77 |
| FALSE / q50_24h #19 | Q: 7.86 -> 8.11 |
| FALSE / q50_24h #2 | Q: 11.2 -> 11.6 |
| FALSE / q50_24h #20 | Q: 7.19 -> 7.42 |
| FALSE / q50_24h #21 | Q: 6.72 -> 6.88 |
| FALSE / q50_24h #22 | Q: 4.73 -> 4.85 |
| FALSE / q50_24h #23 | Q: 4.01 -> 4.08 |
| FALSE / q50_24h #24 | Q: 9.42 -> 10.1 |
| FALSE / q50_24h #25 | Q: 7.08 -> 7.9 |
| FALSE / q50_24h #26 | Q: 10.1 -> 10.2 |
| FALSE / q50_24h #28 | Q: 12.7 -> 16.7 |
| FALSE / q50_24h #35 | Q: 11.5 -> 12.2 |
| FALSE / q50_24h #36 | Q: 11.2 -> 11.7 |
| FALSE / q50_24h #37 | Q: 10.8 -> 10.7 |
| FALSE / q50_24h #38 | Q: 9.66 -> 10.2 |
| FALSE / q50_24h #39 | Q: 8.16 -> 8.27 |
| FALSE / q50_24h #4 | Q: 13.3 -> 13.9 |
| FALSE / q50_24h #40 | Q: 6.31 -> 6.48 |
| FALSE / upwind #12 | Q: -1.83 -> -20.9 |
| FALSE / upwind #13 | Q: 0.887 -> 1.93 |
| FALSE / upwind #14 | Q: 116.8 -> 116.5 |
| FALSE / upwind #15 | Q: 20.9 -> 20.8 |
| FALSE / upwind #16 | Q: 19.2 -> 19.1 |
| FALSE / upwind #17 | Q: 9.14 -> 10.2 |
| FALSE / upwind #18 | Q: 2.89 -> 3.34 |
| FALSE / upwind #19 | Q: 5.19 -> 5.34 |
| FALSE / upwind #20 | Q: 2.79 -> 2.91 |
| FALSE / upwind #21 | Q: 1.4 -> 1.21 |
| FALSE / upwind #22 | Q: -6.97 -> -7.42 |
| FALSE / upwind #23 | Q: 3.26 -> 3.52 |
| FALSE / upwind #34 | Q: -50.9 -> -17.2 |
| FALSE / upwind #35 | Q: 1.66 -> -3.21 |
| FALSE / upwind #36 | Q: 1.72 -> 2.3 |
| FALSE / upwind #37 | Q: 47 -> 46.8 |
| FALSE / upwind #38 | Q: 14.2 -> 14.1 |
| FALSE / upwind #39 | Q: 9.51 -> 9.43 |
| FALSE / upwind #40 | Q: 3.46 -> 3.38 |

**Estimator selection: self-subtraction (step 77)**

| row | changed (column: old -> new) |
|---|---|
| crosswind / alt | ctl_mean_hite_ppb: 0.00485 -> 0.00495; ctl_share_gt0.1: 0.0114 -> 0.0105; self_subtraction: 0.00278 -> 0.00248; target_mean_hite_ppb: 0.451 -> 0.443 |
| crosswind / alt #2 | ctl_mean_hite_ppb: 0.00799 -> 0.00809; ctl_share_gt0.1: 0.0175 -> 0.0176; self_subtraction: 0.0174 -> 0.0162; target_mean_hite_ppb: 0.393 -> 0.387 |
| crosswind / alt #3 | ctl_mean_hite_ppb: 0.0155 -> 0.0162; ctl_share_gt0.1: 0.035 -> 0.0356; self_subtraction: 0.0515 -> 0.0533; target_mean_hite_ppb: 0.294 -> 0.291 |
| crosswind / base | ctl_mean_hite_ppb: 3.78e-05 -> 3.62e-05; self_subtraction: 5.86e-05 -> 5.69e-05; target_mean_hite_ppb: 1.45 -> 1.46 |
| crosswind / base #2 | ctl_mean_hite_ppb: 0.00973 -> 0.0121; ctl_share_gt0.1: 0.00674 -> 0.00686; self_subtraction: 0.014 -> 0.0115; target_mean_hite_ppb: 1.14 -> 1.19 |
| crosswind / base #3 | ctl_mean_hite_ppb: 0.037 -> 0.0415; ctl_share_gt0.1: 0.0231 -> 0.0241; self_subtraction: 0.0424 -> 0.0456 |
| crosswind / sigma | ctl_mean_hite_ppb: 0.000542 -> 0.000613; ctl_share_gt0.1: 0.000786 -> 0.0012; self_subtraction: 0.000612 -> 0.000528; target_mean_hite_ppb: 1.15 -> 1.16 |
| crosswind / sigma #2 | ctl_mean_hite_ppb: 0.00935 -> 0.0112; ctl_share_gt0.1: 0.00945 -> 0.00993; self_subtraction: 0.016 -> 0.0138; target_mean_hite_ppb: 0.887 -> 0.907 |
| crosswind / sigma #3 | ctl_mean_hite_ppb: 0.0303 -> 0.034; ctl_share_gt0.1: 0.0268 -> 0.0273; self_subtraction: 0.0538 -> 0.0559; target_mean_hite_ppb: 0.594 -> 0.599 |
| cw_ang30 / alt | ctl_mean_hite_ppb: 0.00164 -> 0.00174; ctl_share_gt0.1: 0.00576 -> 0.00578; self_subtraction: 0.000291 -> 0.000286; target_mean_hite_ppb: 0.494 -> 0.488 |
| cw_ang30 / alt #2 | ctl_mean_hite_ppb: 0.00341 -> 0.00333; ctl_share_gt0.1: 0.00845 -> 0.00848; self_subtraction: 0.00224 -> 0.0019; target_mean_hite_ppb: 0.429 -> 0.424 |
| cw_ang30 / alt #3 | ctl_mean_hite_ppb: 0.00965 -> 0.00982; ctl_share_gt0.1: 0.0239 -> 0.0232; self_subtraction: 0.0228 -> 0.0219 |
| cw_ang30 / base | ctl_mean_hite_ppb: 3.26e-05 -> 5.64e-05; self_subtraction: 1.01e-05 -> 9.92e-06; target_mean_hite_ppb: 1.67 -> 1.69 |
| cw_ang30 / base #2 | ctl_mean_hite_ppb: 0.00147 -> 0.00215; ctl_share_gt0.1: 0.00203 -> 0.00225; self_subtraction: 0.000952 -> 0.000585; target_mean_hite_ppb: 1.22 -> 1.26 |
| cw_ang30 / base #3 | ctl_mean_hite_ppb: 0.0196 -> 0.0214; self_subtraction: 0.0183 -> 0.0158; target_mean_hite_ppb: 0.801 -> 0.804 |
| cw_ang30 / sigma | ctl_mean_hite_ppb: 0.000245 -> 0.000314; ctl_share_gt0.1: 0.000493 -> 0.000961; self_subtraction: 5.73e-05 -> 5.44e-05; target_mean_hite_ppb: 1.29 -> 1.31 |
| cw_ang30 / sigma #2 | ctl_mean_hite_ppb: 0.00196 -> 0.00249; ctl_share_gt0.1: 0.00352 -> 0.00368; self_subtraction: 0.00125 -> 0.000853; target_mean_hite_ppb: 0.949 -> 0.969 |
| cw_ang30 / sigma #3 | ctl_mean_hite_ppb: 0.0165 -> 0.0179; self_subtraction: 0.0241 -> 0.021; target_mean_hite_ppb: 0.63 -> 0.631 |
| cw_ang60 / alt | ctl_mean_hite_ppb: 4.26e-06 -> 4.23e-06; self_subtraction: 6.48e-09 -> 3.13e-07; target_mean_hite_ppb: 0.491 -> 0.481 |
| cw_ang60 / alt #2 | ctl_mean_hite_ppb: 4.23e-05 -> 5.38e-05; ctl_share_gt0.1: 2.72e-05 -> 5.04e-05; self_subtraction: 7.42e-06 -> 1.92e-05; target_mean_hite_ppb: 0.443 -> 0.435 |
| cw_ang60 / alt #3 | ctl_mean_hite_ppb: 0.0013 -> 0.00129; ctl_share_gt0.1: 0.00327 -> 0.00325; self_subtraction: 0.00157 -> 0.00219; target_mean_hite_ppb: 0.336 -> 0.329 |
| cw_ang60 / base | ctl_mean_hite_ppb: 3.42e-12 -> 3.4e-12; target_mean_hite_ppb: 1.53 -> 1.56 |
| cw_ang60 / base #2 | ctl_mean_hite_ppb: 1.33e-06 -> 5.42e-06; ctl_share_gt0.1: 0 -> 3.88e-06; self_subtraction: 4.3e-08 -> 3.71e-07; target_mean_hite_ppb: 1.19 -> 1.26 |
| cw_ang60 / base #3 | ctl_mean_hite_ppb: 0.00171 -> 0.0017; ctl_share_gt0.1: 0.00224 -> 0.00222; self_subtraction: 0.000425 -> 0.000639; target_mean_hite_ppb: 0.763 -> 0.765 |
| cw_ang60 / sigma | ctl_mean_hite_ppb: 7.3e-08 -> 7.22e-08; self_subtraction: 7.86e-14 -> 1.42e-10; target_mean_hite_ppb: 1.18 -> 1.22 |
| cw_ang60 / sigma #2 | ctl_mean_hite_ppb: 1.29e-05 -> 2.24e-05; ctl_share_gt0.1: 3.89e-06 -> 2.33e-05; self_subtraction: 2.11e-06 -> 5.53e-06; target_mean_hite_ppb: 0.916 -> 0.948 |
| cw_ang60 / sigma #3 | ctl_mean_hite_ppb: 0.00172 -> 0.0017; ctl_share_gt0.1: 0.00269 -> 0.00266; self_subtraction: 0.000819 -> 0.00119; target_mean_hite_ppb: 0.598 -> 0.592 |
| cw_ang90 / alt | target_mean_hite_ppb: 0.509 -> 0.515 |
| cw_ang90 / alt #2 | ctl_mean_hite_ppb: 6.74e-07 -> 6.01e-07; self_subtraction: 3.78e-08 -> 1.4e-07; target_mean_hite_ppb: 0.458 -> 0.463 |
| cw_ang90 / alt #3 | ctl_mean_hite_ppb: 0.000165 -> 0.000172; ctl_share_gt0.1: 0.000317 -> 0.000334; self_subtraction: 0.000137 -> 0.000402; target_mean_hite_ppb: 0.344 -> 0.345 |
| cw_ang90 / base | target_mean_hite_ppb: 1.62 -> 1.76 |
| cw_ang90 / base #2 | ctl_mean_hite_ppb: 9.01e-13 -> 7.68e-11; self_subtraction: 3.61e-14 -> 2.72e-11; target_mean_hite_ppb: 1.25 -> 1.4 |
| cw_ang90 / base #3 | ctl_mean_hite_ppb: 4.33e-05 -> 8.56e-05; ctl_share_gt0.1: 0.000106 -> 0.000192; self_subtraction: 1.2e-05 -> 7.16e-05; target_mean_hite_ppb: 0.798 -> 0.838 |
| cw_ang90 / sigma | target_mean_hite_ppb: 1.25 -> 1.36 |
| cw_ang90 / sigma #2 | ctl_mean_hite_ppb: 9.81e-09 -> 5.98e-08; self_subtraction: 2.03e-09 -> 3.14e-08; target_mean_hite_ppb: 0.965 -> 1.05 |
| cw_ang90 / sigma #3 | ctl_mean_hite_ppb: 0.000104 -> 0.00014; ctl_share_gt0.1: 0.000199 -> 0.000235; self_subtraction: 5.44e-05 -> 0.000183; target_mean_hite_ppb: 0.625 -> 0.648 |
| cw_clean / alt | ctl_mean_hite_ppb: 2.72e-05 -> 3.51e-05; self_subtraction: 2.58e-05 -> 6.02e-05; target_mean_hite_ppb: 0.522 -> 0.517 |
| cw_clean / alt #2 | ctl_mean_hite_ppb: 0.000415 -> 0.000526; ctl_share_gt0.1: 0.000784 -> 0.0011; self_subtraction: 0.000652 -> 0.000913; target_mean_hite_ppb: 0.453 -> 0.449 |
| cw_clean / alt #3 | ctl_mean_hite_ppb: 0.00491 -> 0.00542; ctl_share_gt0.1: 0.0127 -> 0.0131; self_subtraction: 0.0176 -> 0.0171; target_mean_hite_ppb: 0.337 -> 0.338 |
| cw_clean / base | ctl_mean_hite_ppb: 7.75e-08 -> 7.73e-08; self_subtraction: 1.36e-09 -> 1.53e-09; target_mean_hite_ppb: 1.77 -> 1.79 |
| cw_clean / base #2 | ctl_mean_hite_ppb: 0.000131 -> 0.000266; ctl_share_gt0.1: 0.000187 -> 0.00027; self_subtraction: 3.95e-05 -> 3.07e-05; target_mean_hite_ppb: 1.29 -> 1.34 |
| cw_clean / base #3 | ctl_mean_hite_ppb: 0.011 -> 0.0126; ctl_share_gt0.1: 0.009 -> 0.00908; self_subtraction: 0.0109 -> 0.0104; target_mean_hite_ppb: 0.843 -> 0.848 |
| cw_clean / sigma | ctl_mean_hite_ppb: 5.03e-06 -> 5.12e-06; self_subtraction: 6.29e-07 -> 9.43e-07; target_mean_hite_ppb: 1.36 -> 1.39 |
| cw_clean / sigma #2 | ctl_mean_hite_ppb: 0.000248 -> 0.000374; ctl_share_gt0.1: 0.000373 -> 0.000543; self_subtraction: 0.000124 -> 0.000167; target_mean_hite_ppb: 1 -> 1.02 |
| cw_clean / sigma #3 | ctl_mean_hite_ppb: 0.0095 -> 0.0107; ctl_share_gt0.1: 0.0105 -> 0.0106; self_subtraction: 0.0163 -> 0.0149; target_mean_hite_ppb: 0.663 -> 0.666 |
| cw_fp0.003 / alt | ctl_mean_hite_ppb: 0.00374 -> 0.00377; ctl_share_gt0.1: 0.00898 -> 0.00838; self_subtraction: 0.00184 -> 0.00188; target_mean_hite_ppb: 0.461 -> 0.454 |
| cw_fp0.003 / alt #2 | ctl_mean_hite_ppb: 0.00671 -> 0.00676; ctl_share_gt0.1: 0.0149 -> 0.0148; self_subtraction: 0.0133 -> 0.0136; target_mean_hite_ppb: 0.402 -> 0.396 |
| cw_fp0.003 / alt #3 | ctl_mean_hite_ppb: 0.0142 -> 0.0148; ctl_share_gt0.1: 0.0324 -> 0.0325; self_subtraction: 0.0455 -> 0.0488; target_mean_hite_ppb: 0.3 -> 0.297 |
| cw_fp0.003 / base | ctl_mean_hite_ppb: 9.65e-06 -> 9.53e-06; self_subtraction: 1.68e-05 -> 1.71e-05 |
| cw_fp0.003 / base #2 | ctl_mean_hite_ppb: 0.00721 -> 0.00933; ctl_share_gt0.1: 0.00544 -> 0.00557; target_mean_hite_ppb: 1.16 -> 1.22 |
| cw_fp0.003 / base #3 | ctl_mean_hite_ppb: 0.0337 -> 0.0379; ctl_share_gt0.1: 0.0212 -> 0.022; self_subtraction: 0.0376 -> 0.0429 |
| cw_fp0.003 / sigma | ctl_mean_hite_ppb: 0.000233 -> 0.000284; ctl_share_gt0.1: 1.4e-05 -> 0.000344; self_subtraction: 0.000336 -> 0.000334; target_mean_hite_ppb: 1.18 -> 1.19 |
| cw_fp0.003 / sigma #2 | ctl_mean_hite_ppb: 0.00712 -> 0.00879; ctl_share_gt0.1: 0.00773 -> 0.00808; self_subtraction: 0.0114 -> 0.0119; target_mean_hite_ppb: 0.909 -> 0.932 |
| cw_fp0.003 / sigma #3 | ctl_mean_hite_ppb: 0.0277 -> 0.0311; ctl_share_gt0.1: 0.0248 -> 0.0249; self_subtraction: 0.0484 -> 0.0522; target_mean_hite_ppb: 0.608 -> 0.616 |
| cw_fp0.03 / alt | ctl_mean_hite_ppb: 0.00692 -> 0.0068; ctl_share_gt0.1: 0.0148 -> 0.0134; self_subtraction: 0.00371 -> 0.00356; target_mean_hite_ppb: 0.437 -> 0.43 |
| cw_fp0.03 / alt #2 | ctl_mean_hite_ppb: 0.0102 -> 0.01; ctl_share_gt0.1: 0.0211 -> 0.021; self_subtraction: 0.0189 -> 0.0181; target_mean_hite_ppb: 0.381 -> 0.376 |
| cw_fp0.03 / alt #3 | ctl_mean_hite_ppb: 0.0175 -> 0.018; ctl_share_gt0.1: 0.0384 -> 0.039; self_subtraction: 0.0543 -> 0.056; target_mean_hite_ppb: 0.286 -> 0.283 |
| cw_fp0.03 / base | ctl_mean_hite_ppb: 0.000131 -> 0.000125; self_subtraction: 0.000207 -> 0.000205 |
| cw_fp0.03 / base #2 | ctl_mean_hite_ppb: 0.0149 -> 0.0165; ctl_share_gt0.1: 0.00863 -> 0.00884; self_subtraction: 0.0134 -> 0.0121; target_mean_hite_ppb: 1.1 -> 1.14 |
| cw_fp0.03 / base #3 | ctl_mean_hite_ppb: 0.0424 -> 0.0463; ctl_share_gt0.1: 0.0254 -> 0.0265; self_subtraction: 0.0429 -> 0.0464; target_mean_hite_ppb: 0.726 -> 0.729 |
| cw_fp0.03 / sigma | ctl_mean_hite_ppb: 0.00122 -> 0.00127; ctl_share_gt0.1: 0.0028 -> 0.00296; self_subtraction: 0.000976 -> 0.00092; target_mean_hite_ppb: 1.1 -> 1.11 |
| cw_fp0.03 / sigma #2 | ctl_mean_hite_ppb: 0.0136 -> 0.0148; ctl_share_gt0.1: 0.0118 -> 0.0123; self_subtraction: 0.016 -> 0.0157; target_mean_hite_ppb: 0.855 -> 0.875 |
| cw_fp0.03 / sigma #3 | ctl_mean_hite_ppb: 0.0345 -> 0.0378; ctl_share_gt0.1: 0.0293 -> 0.0299; self_subtraction: 0.0546 -> 0.0581; target_mean_hite_ppb: 0.573 -> 0.58 |
| cw_fp0.1 / alt | ctl_mean_hite_ppb: 0.0105 -> 0.0102; ctl_share_gt0.1: 0.021 -> 0.0192; self_subtraction: 0.00637 -> 0.00648; target_mean_hite_ppb: 0.421 -> 0.415 |
| cw_fp0.1 / alt #2 | ctl_mean_hite_ppb: 0.0137 -> 0.0135; ctl_share_gt0.1: 0.0275 -> 0.027; self_subtraction: 0.0235 -> 0.0227; target_mean_hite_ppb: 0.367 -> 0.365 |
| cw_fp0.1 / alt #3 | ctl_mean_hite_ppb: 0.0206 -> 0.0208; ctl_share_gt0.1: 0.044 -> 0.0443; self_subtraction: 0.0597 -> 0.0605 |
| cw_fp0.1 / base | ctl_mean_hite_ppb: 0.000568 -> 0.000536; self_subtraction: 0.00072 -> 0.000716; target_mean_hite_ppb: 1.34 -> 1.35 |
| cw_fp0.1 / base #2 | ctl_mean_hite_ppb: 0.0232 -> 0.0249; ctl_share_gt0.1: 0.0127 -> 0.0129; self_subtraction: 0.0162 -> 0.0149; target_mean_hite_ppb: 1.05 -> 1.1 |
| cw_fp0.1 / base #3 | ctl_mean_hite_ppb: 0.0505 -> 0.0534; ctl_share_gt0.1: 0.0295 -> 0.0303; self_subtraction: 0.0475 -> 0.0502; target_mean_hite_ppb: 0.696 -> 0.705 |
| cw_fp0.1 / sigma | ctl_mean_hite_ppb: 0.0029 -> 0.00293; ctl_share_gt0.1: 0.00821 -> 0.0077; self_subtraction: 0.00211 -> 0.0021; target_mean_hite_ppb: 1.05 -> 1.06 |
| cw_fp0.1 / sigma #2 | ctl_mean_hite_ppb: 0.0204 -> 0.0217; ctl_share_gt0.1: 0.0164 -> 0.0167; self_subtraction: 0.0192 -> 0.0182; target_mean_hite_ppb: 0.819 -> 0.843 |
| cw_fp0.1 / sigma #3 | ctl_mean_hite_ppb: 0.0407 -> 0.0433; ctl_share_gt0.1: 0.0336 -> 0.0339; self_subtraction: 0.0594 -> 0.0622; target_mean_hite_ppb: 0.55 -> 0.56 |
| q10_6h / alt | self_subtraction: 0.122 -> 0.13; target_mean_hite_ppb: 0.411 -> 0.406 |
| q10_6h / alt #2 | self_subtraction: 0.103 -> 0.115; target_mean_hite_ppb: 0.359 -> 0.357 |
| q10_6h / alt #3 | self_subtraction: 0.0765 -> 0.088 |
| q10_6h / base | self_subtraction: 0.00983 -> 0.0117; target_mean_hite_ppb: 1.32 -> 1.33 |
| q10_6h / base #2 | self_subtraction: 0.00612 -> 0.00697; target_mean_hite_ppb: 1.03 -> 1.08 |
| q10_6h / base #3 | self_subtraction: 0.00358 -> 0.00347; target_mean_hite_ppb: 0.682 -> 0.688 |
| q10_6h / sigma | self_subtraction: 0.0229 -> 0.0262; target_mean_hite_ppb: 1.03 -> 1.05 |
| q10_6h / sigma #2 | self_subtraction: 0.0185 -> 0.0205; target_mean_hite_ppb: 0.802 -> 0.824 |
| q10_6h / sigma #3 | self_subtraction: 0.0127 -> 0.0147; target_mean_hite_ppb: 0.538 -> 0.545 |
| q50_24h / alt | self_subtraction: 0.178 -> 0.183; target_mean_hite_ppb: 0.403 -> 0.398 |
| q50_24h / alt #2 | self_subtraction: 0.166 -> 0.174; target_mean_hite_ppb: 0.353 -> 0.349 |
| q50_24h / alt #3 | self_subtraction: 0.157 -> 0.168; target_mean_hite_ppb: 0.265 -> 0.263 |
| q50_24h / base | self_subtraction: 0.0126 -> 0.0183; target_mean_hite_ppb: 1.29 -> 1.3 |
| q50_24h / base #2 | self_subtraction: 0.00855 -> 0.0109; target_mean_hite_ppb: 1 -> 1.04 |
| q50_24h / base #3 | self_subtraction: 0.00633 -> 0.00723; target_mean_hite_ppb: 0.667 -> 0.673 |
| q50_24h / sigma | self_subtraction: 0.0298 -> 0.0345; target_mean_hite_ppb: 1.01 -> 1.02 |
| q50_24h / sigma #2 | self_subtraction: 0.0245 -> 0.0311; target_mean_hite_ppb: 0.783 -> 0.795 |
| q50_24h / sigma #3 | self_subtraction: 0.0207 -> 0.0265; target_mean_hite_ppb: 0.527 -> 0.531 |
| upwind / alt | ctl_mean_hite_ppb: 4.55e-12 -> 4.53e-12; self_subtraction: 4.33e-11 -> 4.68e-11; target_mean_hite_ppb: 0.518 -> 0.522 |
| upwind / alt #2 | ctl_mean_hite_ppb: 4.05e-06 -> 4.06e-06; self_subtraction: 2.65e-05 -> 3.62e-05; target_mean_hite_ppb: 0.47 -> 0.473 |
| upwind / alt #3 | ctl_mean_hite_ppb: 0.000267 -> 0.000257; ctl_share_gt0.1: 0.000651 -> 0.000634; self_subtraction: 0.000885 -> 0.00198; target_mean_hite_ppb: 0.354 -> 0.353 |
| upwind / base | target_mean_hite_ppb: 1.72 -> 1.79 |
| upwind / base #2 | ctl_mean_hite_ppb: 3.56e-09 -> 1.58e-08; self_subtraction: 6.2e-09 -> 5.64e-08; target_mean_hite_ppb: 1.31 -> 1.45 |
| upwind / base #3 | ctl_mean_hite_ppb: 6.14e-05 -> 0.000126; ctl_share_gt0.1: 0.000186 -> 0.000263; self_subtraction: 0.000127 -> 0.000428; target_mean_hite_ppb: 0.827 -> 0.851 |
| upwind / sigma | target_mean_hite_ppb: 1.31 -> 1.39 |
| upwind / sigma #2 | ctl_mean_hite_ppb: 3.58e-07 -> 5.55e-07; self_subtraction: 1.22e-06 -> 2.53e-06; target_mean_hite_ppb: 1.01 -> 1.09 |
| upwind / sigma #3 | ctl_mean_hite_ppb: 0.000134 -> 0.000182; ctl_share_gt0.1: 3e-04 -> 0.00037; self_subtraction: 0.000288 -> 0.000755; target_mean_hite_ppb: 0.648 -> 0.67 |

**Event attribution, Q4 2025 (detection + chemistry)**

| row | changed (column: old -> new) |
|---|---|
| Hite-only | frac_co_enh: 0.147 -> 0.123; r_benz: 0.0156 -> 0.00965; r_no2: 0.527 -> 0.502 |
| Refinery-only | frac_co_enh: 0.516 -> 0.457; r_benz: 0.0298 -> 0.0297; r_co: 0.00682 -> 0.00168; r_no2: 1.66 -> 1.47; r_so2: 0.00718 -> 0.00855 |

**H2S estimates table (figure 2 rows)**

| row | changed (column: old -> new) |
|---|---|
| Fixed sites, zeros-retained / 2025, all hours / 95% day-block bootstrap | est: 14 -> 15.1 |
| Fixed sites, zeros-retained / 2025, binned NNLS / 95% day-block bootstrap | est: 11.9 -> 13.6 |
| Fixed sites, zeros-retained / 2025, hourly, AERMOD (harmonised) / 95% day-block bootstrap | est: 14.9 -> 16; hi: 21.8 -> 22.8; lo: 13 -> 14.2 |
| Fixed sites, zeros-retained / 2025, hourly, Gaussian (harmonised) / 95% day-block bootstrap | est: 27.3 -> 27.8; hi: 33.2 -> 33.8; lo: 24.3 -> 25 |
| Fixed sites, zeros-retained / 2025, native 5-min H2S / 95% day-block bootstrap | est: 21.4 -> 21.8; hi: 23.8 -> 25; lo: 18.5 -> 19 |
| Fixed sites, zeros-retained / 2025, transport (primary) / 95% day-block bootstrap | est: 20.7 -> 21.4; hi: 22.5 -> 23.8; lo: 17.8 -> 18.4 |
| Fixed sites, zeros-retained / Q4 2025, Birch wind (CCND sites) / 95% day-block bootstrap | est: 18.7 -> 20; hi: 24.8 -> 26.4; lo: 14.9 -> 15 |
| Peak-selected (not bounds) / Fixed sites, peak 5-min (Q4 2025) | est: 230.2 -> 233.1 |
| Peak-selected (not bounds) / Fixed sites, plume-conditioned (Q4 2025) / per-event IQR | est: 139.6 -> 145.8; hi: 281.9 -> 307.1; lo: 53.3 -> 42.9 |
| Simulation-calibrated / 2025 transport, 15 deg wind error / 5-95% over replicates | est: 24.9 -> 26.3; hi: 31.5 -> 32.6; lo: 20.8 -> 21.9 |
| Simulation-calibrated / 2025 transport, 30 deg wind error / 5-95% over replicates | est: 34 -> 35.8; hi: 40.6 -> 43; lo: 27.2 -> 28.6 |
| Simulation-calibrated / 2025 transport, real share of zeros / 5-95% over replicates | est: 28.2 -> 29.7; hi: 33.3 -> 34.3; lo: 24.8 -> 26.1 |
| Simulation-calibrated / T101 sites, AERMOD, rolling background / 5-95% over replicates | est: 18.5 -> 19.5; hi: 20.1 -> 21.6; lo: 15.7 -> 15.8 |
| Simulation-calibrated / T101 sites, crosswind background / 5-95% over replicates | est: 23.4 -> 25.4; hi: 28 -> 29.3; lo: 21.8 -> 22.6 |
| Simulation-calibrated / T101 sites, joint background model / 5-95% over replicates | est: 16.6 -> 20; hi: 21.5 -> 25.5; lo: 12.1 -> 13.7 |
| Simulation-calibrated / T101 sites, rolling background (preferred) / 5-95% over replicates | est: 21.4 -> 21.5; hi: 25.1 -> 24.5 |

**Harmonised cross-model calibration (step 87)**

| row | changed (column: old -> new) |
|---|---|
| AA / AERMOD truth, AERMOD inversion | Q_true_implied: 15.6 -> 17.1; intercept: 5.24 -> 5.27; p05: 12.4 -> 13.6; p95: 19 -> 21; real_estimate: 14.8 -> 16; slope: 0.613 -> 0.61 |
| AA / AERMOD truth, AERMOD inversion #2 | p05: 1.22 -> 1.25 |
| AA / AERMOD truth, AERMOD inversion #3 | p05: 0.751 -> 0.752; p95: 0.972 -> 1 |
| AA / AERMOD truth, AERMOD inversion #4 | median_ratio: 0.724 -> 0.722; p95: 0.834 -> 0.881 |
| AG / AERMOD truth, Gaussian inversion | Q_true_implied: 55.6 -> 56.1; intercept: 8.06 -> 8.08; p05: 45.9 -> 44.1; p95: 68 -> 70.4; ratio20: 0.721 -> 0.725; real_estimate: 27.3 -> 27.8; slope: 0.363 -> 0.365 |
| AG / AERMOD truth, Gaussian inversion #2 | median_ratio: 2.01 -> 2.02 |
| AG / AERMOD truth, Gaussian inversion #3 | median_ratio: 0.721 -> 0.725; p05: 0.591 -> 0.604; p95: 0.836 -> 0.855 |
| AG / AERMOD truth, Gaussian inversion #4 | median_ratio: 0.507 -> 0.511; p05: 0.45 -> 0.446; p95: 0.582 -> 0.608 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion | Q_true_implied: 27.5 -> 32.3; intercept: 5.78 -> 5.76; p05: 23.6 -> 28.3; p95: 35 -> 39.8; ratio20: 0.588 -> 0.575; real_estimate: 14.8 -> 16; slope: 0.32 -> 0.314 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion #2 | p05: 1.11 -> 1.05 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion #3 | median_ratio: 0.588 -> 0.575; p05: 0.493 -> 0.48; p95: 0.695 -> 0.672 |
| GA0 / Gaussian truth (no wind error), AERMOD inversion #4 | median_ratio: 0.436 -> 0.424; p05: 0.372 -> 0.378; p95: 0.526 -> 0.484 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion | Q_true_implied: 29.2 -> 33.7; intercept: 6.43 -> 6.71; p05: 17.9 -> 21.1; p95: 42.4 -> 48.4; real_estimate: 14.8 -> 16; slope: 0.303 -> 0.3 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion #2 | p05: 1.08 -> 1.06 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion #3 | p05: 0.498 -> 0.497 |
| GA15 / Gaussian truth (15 deg wind error), AERMOD inversion #4 | median_ratio: 0.427 -> 0.416; p05: 0.329 -> 0.328 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion | Q_true_implied: 22.8 -> 23.2; intercept: 8.42 -> 8.62; p05: 20.5 -> 20.9; p95: 27.6 -> 27.5; ratio20: 1.23 -> 1.24; real_estimate: 27.3 -> 27.8; slope: 0.822 -> 0.811 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion #2 | median_ratio: 2.57 -> 2.6 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion #3 | median_ratio: 1.23 -> 1.24; p05: 1.05 -> 1.06 |
| GG0 / Gaussian truth (no wind error), Gaussian inversion #4 | p05: 0.887 -> 0.893; p95: 1.07 -> 1.06 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion | Q_true_implied: 22.9 -> 23; p05: 19.9 -> 20.4; p95: 31.9 -> 32.7; ratio20: 1.24 -> 1.25; real_estimate: 27.3 -> 27.8; slope: 0.703 -> 0.739 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion #2 | p95: 3.08 -> 3.12 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion #3 | median_ratio: 1.24 -> 1.25; p05: 0.945 -> 0.944 |
| GG15 / Gaussian truth (15 deg wind error), Gaussian inversion #4 | median_ratio: 0.93 -> 0.968; p05: 0.774 -> 0.769 |

**Harmonised hourly estimates (step 86)**

| row | changed (column: old -> new) |
|---|---|
| AERMOD | Q: 14.9 -> 16; hi: 21.8 -> 22.8; lo: 13 -> 14.2 |
| alt | Q: 104 -> 107; hi: 128 -> 137; lo: 89.9 -> 87 |
| base | Q: 27.3 -> 27.8; hi: 33.2 -> 33.8; lo: 24.3 -> 25 |

**Hite by site: primary vs Q1 2025 dropped**

| row | changed (column: old -> new) |
|---|---|
| Hite / CM10 | Q1_2025_dropped_all_sites: 14.5 -> 15.7; primary_CM8_Q1_masked: 14 -> 15.2 |
| Hite / CM2 | Q1_2025_dropped_all_sites: 21.8 -> 24.6; primary_CM8_Q1_masked: 20.1 -> 23.4 |

**Hite vs Suncor footprint correlation by site**

| row | changed (column: old -> new) |
|---|---|
| CM10 | r_Hite_Suncor: -0.0323 -> -0.029 |
| CM2 | r_Hite_Suncor: -0.0323 -> -0.0347 |

**Instrument gap by site (step 78)**

| row | changed (column: old -> new) |
|---|---|
| CM1 / T101 | Q_common_strat_crosswind: -23.6 -> -24; Q_common_strat_q10_6h: 18.2 -> 18.1; Q_crosswind: -8.13 -> -8.22; Q_gain1_crosswind: -8.13 -> -8.22; offplume_mean_enh_crosswind: -0.477 -> -0.469 |
| CM10 / T101 | Q_common_crosswind: 12 -> 12.9; Q_common_q10_6h: 14.4 -> 15.6; Q_common_strat_crosswind: 16.8 -> 17.8; Q_common_strat_q10_6h: 21.4 -> 23.6; Q_crosswind: 11.6 -> 12.4; Q_gain1_crosswind: 11.6 -> 12.4; Q_gain1_q10_6h: 14 -> 15.2; Q_q10_6h: 14 -> 15.2; bearing_site_to_hite: 230 -> 231; dist_to_hite_m: 2,057 -> 2,166; hite_downwind_steps: 3,760 -> 3,515; mean_obs_downwind_ppb: 1.52 -> 1.55; median_fp_downwind: 0.487 -> 0.462; offplume_mean_enh_crosswind: 0.129 -> 0.155; offplume_mean_enh_q10: 0.369 -> 0.382 |
| CM2 / T101 | Q_common_crosswind: 24.5 -> 26.9; Q_common_q10_6h: 25.4 -> 27.1; Q_common_strat_crosswind: 20.2 -> 22.7; Q_common_strat_q10_6h: 21.3 -> 23.3; Q_crosswind: 15.5 -> 20.1; Q_gain1_crosswind: 15.5 -> 20.1; Q_gain1_q10_6h: 20.1 -> 23.4; Q_q10_6h: 20.1 -> 23.4; bearing_site_to_hite: 8 -> 0; dist_to_hite_m: 1,350 -> 1,365; hite_downwind_steps: 15,720 -> 15,900; mean_obs_downwind_ppb: 1.85 -> 2.18; median_fp_downwind: 0.877 -> 0.907; offplume_mad_ppb: 0.138 -> 0.118; offplume_mean_enh_crosswind: 0.488 -> 0.352; offplume_mean_enh_q10: 0.714 -> 0.574 |
| CM3 / original | Q_common_strat_crosswind: 5.96 -> 5.9; Q_common_strat_q10_6h: 33.6 -> 33.3 |
| CM4 / original | Q_common_strat_crosswind: 6.92 -> 5.09; Q_common_strat_q10_6h: 28.7 -> 28.8; Q_crosswind: 2.3 -> 2.26; Q_gain1_crosswind: 1.61 -> 1.58; offplume_mean_enh_crosswind: -0.379 -> -0.374 |
| CM5 / original | Q_common_crosswind: -59.5 -> -59.4; Q_common_strat_crosswind: -50 -> -51.9; Q_common_strat_q10_6h: 41.5 -> 42.4; Q_crosswind: -19.4 -> -19.1; Q_gain1_crosswind: -13.6 -> -13.4; offplume_mean_enh_crosswind: 0.0212 -> 0.0222 |
| CM7 / T101 | Q_common_crosswind: 19.8 -> 20; Q_common_strat_crosswind: 21.9 -> 23.3; Q_common_strat_q10_6h: 18.7 -> 19.3; Q_crosswind: 25.3 -> 25.5; Q_gain1_crosswind: 25.3 -> 25.5; offplume_mean_enh_crosswind: 0.0258 -> 0.0338 |
| CM8 / T101 | Q_common_crosswind: 15.4 -> 15.5; Q_common_strat_crosswind: 18.9 -> 19.2; Q_common_strat_q10_6h: 17.7 -> 17.9; offplume_mean_enh_crosswind: 1.73 -> 1.74 |

**Instrument x background x transport factorial (step 78)**

| row | changed (column: old -> new) |
|---|---|
| AERMOD / T101 / crosswind | Q: 35.7 -> 31.4; a: 2.06 -> 0.678; b: 0.82 -> 0.842; cal_p05: 28.7 -> 26; cal_p95: 44.3 -> 42.3; calibrated: 38.8 -> 35.6; fp_median: 3.32 -> 1.34; hi: 64.1 -> 66.2; lo: 14.2 -> 6.55; ratio20: 0.999 -> 0.894 |
| AERMOD / T101 / gam | a: 0.328 -> 0.299; b: 0.573 -> 0.569; cal_p95: 9.73 -> 9.51; calibrated: 7.92 -> 7.65; hi: 7.44 -> 8.46; lo: 2.75 -> 2.42; ratio20: 0.575 -> 0.573 |
| AERMOD / T101 / q10_6h | Q: 14.8 -> 15.4; a: 2.46 -> 2.3; b: 0.678 -> 0.68; cal_p05: 15.7 -> 15.8; cal_p95: 20.1 -> 21.6; calibrated: 18.5 -> 19.5; hi: 18.4 -> 18.5 |
| AERMOD / all / crosswind | Q: 35.7 -> 31.4; a: 2.79 -> 1.78; b: 0.779 -> 0.789; cal_p05: 31.6 -> 28.4; cal_p95: 52.3 -> 48.5; calibrated: 41.9 -> 36.1; fp_median: 2.8 -> 1.82; hi: 69 -> 67.8; lo: 4.41 -> 1.57; ratio20: 0.943 -> 0.861 |
| AERMOD / all / gam | a: 0.245 -> 0.269; cal_p95: 9.21 -> 9.22; calibrated: 7.68 -> 7.46; fp_median: 0.354 -> 0.363; hi: 6.52 -> 8.69; lo: 0.732 -> 1.3; ratio20: 0.571 -> 0.57 |
| AERMOD / all / q10_6h | Q: 16.2 -> 16.6; a: 6.5 -> 6.66; b: 0.608 -> 0.61; cal_p05: 13.6 -> 14; cal_p95: 19.9 -> 20.8; calibrated: 16.3 -> 16.8; hi: 24.2 -> 24.9; lo: 14 -> 14.3 |
| AERMOD / original / crosswind | Q: 126.7 -> 125.6; a: 2.53 -> 2.6; b: 0.563 -> 0.564; cal_p05: -200.9 -> -182; cal_p95: 316.2 -> 312.3; calibrated: 213.8 -> 211.4; fp_median: 2.98 -> 3.06; hi: 293.8 -> 291.9; ratio20: 0.601 -> 0.606 |
| AERMOD / original / gam | hi: 3.63 -> 2.39; lo: -6.94 -> -6.88 |
| Gaussian / Birch / crosswind | b: 0.233 -> 0.232; cal_p05: 28.9 -> 29; cal_p95: 101.7 -> 102.1; calibrated: 63.4 -> 63.5; fp_median: 1.88 -> 1.87; ratio20: 0.334 -> 0.335 |
| Gaussian / Birch / gam | hi: 23 -> 22.7; lo: -8.6 -> -7.84 |
| Gaussian / T101 / crosswind | Q: 15.5 -> 16.3; a: 2.06 -> 2.2; b: 0.566 -> 0.546; cal_p05: 21.8 -> 22.6; cal_p95: 28 -> 29.3; calibrated: 23.4 -> 25.4; fp_median: 2.25 -> 2.4; hi: 17.6 -> 19; lo: 12.1 -> 13.5; ratio20: 0.642 -> 0.638 |
| Gaussian / T101 / gam | Q: 7.67 -> 8.77; a: 1.74 -> 1.65; b: 0.349 -> 0.337; cal_p05: 12.1 -> 13.7; cal_p95: 21.5 -> 25.5; calibrated: 16.6 -> 20; fp_median: 1.96 -> 2.21; hi: 9.35 -> 11; lo: 5.72 -> 6.38; ratio20: 0.451 -> 0.439 |
| Gaussian / T101 / q10_6h | a: 2.99 -> 3.35; b: 0.614 -> 0.603; cal_p95: 25.1 -> 24.5; calibrated: 21.4 -> 21.5; fp_median: 3.89 -> 4.01; hi: 19.7 -> 20; lo: 14.6 -> 14.8; ratio20: 0.776 -> 0.78 |
| Gaussian / all / crosswind | Q: 11.9 -> 12.3; a: 2.09 -> 2.15; b: 0.5 -> 0.497; cal_p05: 17.1 -> 17.7; cal_p95: 22.4 -> 22.7; calibrated: 19.5 -> 20.5; fp_median: 2.19 -> 2.28; hi: 14.7 -> 16; lo: 7.47 -> 7.63; ratio20: 0.609 -> 0.598 |
| Gaussian / all / gam | Q: 7.15 -> 7.7; a: 2.19 -> 2.24; b: 0.378 -> 0.368; cal_p05: 8.23 -> 9.31; cal_p95: 16 -> 17.2; calibrated: 12.7 -> 14.6; fp_median: 2.34 -> 2.4; hi: 8.74 -> 9.86; lo: 4.81 -> 4.93 |
| Gaussian / all / q10_6h | Q: 20.7 -> 21.4; a: 6.33 -> 6.43; b: 0.559 -> 0.547; cal_p05: 20.9 -> 22; cal_p95: 31.7 -> 32.8; calibrated: 25.2 -> 26.5; hi: 22.4 -> 23.8; lo: 17.7 -> 18.1 |
| Gaussian / original / crosswind | Q: 2.3 -> 2.26; a: 1.7 -> 1.73; cal_p05: -0.249 -> -0.44; cal_p95: 3.5 -> 3.1; calibrated: 1.71 -> 1.52; fp_median: 1.93 -> 1.98; hi: 11.1 -> 11.3; lo: -2.95 -> -3; ratio20: 0.465 -> 0.466 |
| Gaussian / original / gam | hi: 8.68 -> 8.62; lo: -4.3 -> -7.47 |

**Instrument-gap regression and groups (step 78)**

| row | changed (column: old -> new) |
|---|---|
| crosswind / T101 | Q: 15.5 -> 16.3; Q_common_steps: 15.4 -> 15.5; Q_common_stratified: 18.9 -> 19.2; Q_gain1: 15.5 -> 16.3 |
| crosswind / all | Q: 11.9 -> 12.3; Q_common_steps: 12.6 -> 13; Q_common_stratified: 11.8 -> 11.9; Q_gain1: 10.1 -> 10.5 |
| crosswind / original | Q: 2.3 -> 2.26; Q_common_stratified: 5.96 -> 5.09; Q_gain1: 1.61 -> 1.58 |
| q10_6h / T101 | Q_common_stratified: 18.7 -> 19.3 |
| q10_6h / all | Q: 20.7 -> 21.4; Q_common_steps: 22.6 -> 23.5; Q_common_stratified: 21.4 -> 23.4; Q_gain1: 18.3 -> 18.9 |
| q10_6h / original | Q_common_stratified: 33.6 -> 33.3 |

**Modelled Hite and observed burden outside 08-18 MST, by site**

| row | changed (column: old -> new) |
|---|---|
| CM10 | hite_share_outside_08_18: 0.816 -> 0.818 |
| CM2 | hite_share_outside_08_18: 0.639 -> 0.614 |
| CM9 | hite_share_outside_08_18: 0.693 -> 0.713 |

**Night mobile: fixed sites same evening and step 52**

| row | changed (column: old -> new) |
|---|---|
| 2025.12.08 / 17:40-22:00 / cm8 / all / CM8,CM10 | hi: 0.07 -> 0.08; network_Q: 0.01 -> 0.02 |
| 2025.12.08 / 17:40-22:00 / cm8 / transport / CM8,CM10 | hi: 0.07 -> 0.08; network_Q: 0.01 -> 0.02 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 18-21 / 2025 CM8 wind, all hours | hi: 19.2 -> 20.2; lo: 12.6 -> 12.8; network_Q: 15.9 -> 17 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 18-21 / 2025 CM8 wind, transport | hi: 26.2 -> 26.1; lo: 15.8 -> 13.9; network_Q: 20.4 -> 21.1 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 18-21 / 2025 CM8 wind, transport, weekdays | hi: 29.4 -> 31.6; lo: 15.5 -> 15.7; network_Q: 23.2 -> 24 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 18-21 / 2025 CM8 wind, transport, weekends | hi: 24.1 -> 24.9; lo: 11.2 -> 10.7 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 21-24 / 2025 CM8 wind, all hours | hi: 18.8 -> 20.2; lo: 12.8 -> 14; network_Q: 15 -> 17.2 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 21-24 / 2025 CM8 wind, transport | hi: 25.7 -> 26.6; lo: 16.5 -> 16.2 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 21-24 / 2025 CM8 wind, transport, weekdays | hi: 28.1 -> 27.1; lo: 16.5 -> 17.2; network_Q: 23.6 -> 23.2 |
| step 52 (all 2025 / Q4 2025-Q2 2026) / 21-24 / 2025 CM8 wind, transport, weekends | hi: 28.2 -> 31.2; lo: 12 -> 11.8; network_Q: 18.7 -> 20.4 |
| step 52, steady-source artefact corrected / 18-21 / 2025 CM8 wind, transport / S5 factor | hi: 38.7 -> 40.9; lo: 23.3 -> 21.8; network_Q: 30.1 -> 33 |
| step 52, steady-source artefact corrected / 21-24 / 2025 CM8 wind, transport / S5 factor | hi: 35.5 -> 40; lo: 22.8 -> 24.4; network_Q: 29 -> 31.8 |

**Night mobile: van vs monitors**

| row | changed (column: old -> new) |
|---|---|
| 2025.12.08 / CCND 5-min (published trailing-hour mean) | cor: -0.2 -> -0.12; median_diff: -1.05 -> -0.82; monitor_mean: 1.27 -> 1.13; passes: 14 -> 16; van_mean: 0.26 -> 0.21 |
| 2026.03.09 / CCND 5-min (published trailing-hour mean) | cor: 0.21 -> 0.26; median_diff: -2.5 -> -2.34; monitor_mean: 4.73 -> 4.69; van_mean: 2.11 -> 2.13 |

**OSSE extended (wind error x Q)**

| row | changed (column: old -> new) |
|---|---|
| S5_w30_Q5 / nnls_transport_2025 | median_Q: 3 -> 3.04; median_ratio: 0.6 -> 0.609; p05: 0.554 -> 0.573; p95: 0.676 -> 0.668 |
| S5_w30_Q5 / peak_based_q4 | median_Q: 15.1 -> 17; median_ratio: 3.01 -> 3.4; p05: 2.13 -> 2.21; p95: 5.39 -> 4.34 |
| S5_w30_Q5 / plume_conditioned_q4 | median_Q: 6.43 -> 6.99; median_ratio: 1.29 -> 1.4; p05: 1.02 -> 1.1; p95: 2.08 -> 1.88 |
| S5_w30_Q5 / ratio_allhours_2025 | median_Q: 5.81 -> 5.82 |
| S5_w30_Q5 / ratio_transport_2025 | p95: 1.9 -> 1.91 |
| S5_w30_Q5 / ratio_transport_q4_birch | median_Q: 8.69 -> 8.93; median_ratio: 1.74 -> 1.79; p05: 1.33 -> 1.34; p95: 2.15 -> 2.4 |
| S5_w30_Q50 / nnls_transport_2025 | median_Q: 14.6 -> 15; median_hite_events: 44 -> 40.5; median_ratio: 0.292 -> 0.3; p05: 0.255 -> 0.265; p95: 0.367 -> 0.345 |
| S5_w30_Q50 / peak_based_q4 | median_Q: 111.1 -> 115; median_hite_events: 44 -> 40.5; median_ratio: 2.22 -> 2.3; p05: 1.62 -> 1.58; p95: 2.86 -> 3.36 |
| S5_w30_Q50 / plume_conditioned_q4 | median_Q: 40.6 -> 41.9; median_hite_events: 44 -> 40.5; median_ratio: 0.811 -> 0.837; p05: 0.547 -> 0.565; p95: 1.18 -> 1.27 |
| S5_w30_Q50 / ratio_allhours_2025 | median_Q: 20.7 -> 21.1; median_hite_events: 44 -> 40.5; median_ratio: 0.415 -> 0.423; p05: 0.381 -> 0.383; p95: 0.458 -> 0.461 |
| S5_w30_Q50 / ratio_transport_2025 | median_Q: 27.5 -> 27.3; median_hite_events: 44 -> 40.5; median_ratio: 0.55 -> 0.546; p05: 0.485 -> 0.482 |
| S5_w30_Q50 / ratio_transport_q4_birch | median_hite_events: 44 -> 40.5; p05: 0.49 -> 0.512; p95: 0.77 -> 0.769 |
| S7_zeros_Q20 / nnls_transport_2025 | median_Q: 8.53 -> 8.65; median_hite_events: 32 -> 29.5; median_ratio: 0.426 -> 0.432; p05: 0.376 -> 0.384; p95: 0.542 -> 0.491 |
| S7_zeros_Q20 / peak_based_q4 | median_Q: 35.6 -> 42.1; median_hite_events: 32 -> 29.5; median_ratio: 1.78 -> 2.1; p05: 1.28 -> 1.56; p95: 2.37 -> 3.68 |
| S7_zeros_Q20 / plume_conditioned_q4 | median_Q: 14.3 -> 16.9; median_hite_events: 32 -> 29.5; median_ratio: 0.716 -> 0.843; p05: 0.574 -> 0.63; p95: 0.951 -> 1.46 |
| S7_zeros_Q20 / ratio_allhours_2025 | median_hite_events: 32 -> 29.5; median_ratio: 0.604 -> 0.603; p05: 0.538 -> 0.535 |
| S7_zeros_Q20 / ratio_transport_2025 | median_hite_events: 32 -> 29.5; median_ratio: 0.76 -> 0.762; p05: 0.677 -> 0.697; p95: 0.897 -> 0.899 |
| S7_zeros_Q20 / ratio_transport_q4_birch | median_Q: 15.9 -> 15.8; median_hite_events: 32 -> 29.5; median_ratio: 0.796 -> 0.788; p05: 0.644 -> 0.669; p95: 0.963 -> 0.949 |
| S7_zeros_Q5 / nnls_transport_2025 | median_Q: 3.12 -> 3.13; median_hite_events: 10.5 -> 10; median_ratio: 0.625 -> 0.626; p05: 0.561 -> 0.573; p95: 0.732 -> 0.677 |
| S7_zeros_Q5 / peak_based_q4 | median_Q: 18.9 -> 18.3; median_hite_events: 10.5 -> 10; median_ratio: 3.77 -> 3.66; p05: 2.31 -> 2.34; p95: 5.52 -> 6.82 |
| S7_zeros_Q5 / plume_conditioned_q4 | median_Q: 7.37 -> 8.02; median_hite_events: 10.5 -> 10; median_ratio: 1.48 -> 1.6; p05: 0.981 -> 1; p95: 1.91 -> 2.11 |
| S7_zeros_Q5 / ratio_allhours_2025 | median_hite_events: 10.5 -> 10 |
| S7_zeros_Q5 / ratio_transport_2025 | median_hite_events: 10.5 -> 10 |
| S7_zeros_Q5 / ratio_transport_q4_birch | median_Q: 7.62 -> 7.95; median_hite_events: 10.5 -> 10; median_ratio: 1.52 -> 1.59; p05: 1.18 -> 1.25; p95: 1.92 -> 1.98 |
| S7_zeros_Q50 / nnls_transport_2025 | median_Q: 19.7 -> 20.1; median_hite_events: 50.5 -> 45.5; median_ratio: 0.394 -> 0.402; p05: 0.348 -> 0.354; p95: 0.511 -> 0.461 |
| S7_zeros_Q50 / peak_based_q4 | median_Q: 95.1 -> 116.2; median_hite_events: 50.5 -> 45.5; median_ratio: 1.9 -> 2.32; p05: 1.34 -> 1.54; p95: 2.64 -> 3.77 |
| S7_zeros_Q50 / plume_conditioned_q4 | median_Q: 39.7 -> 40.4; median_hite_events: 50.5 -> 45.5; median_ratio: 0.794 -> 0.807; p05: 0.496 -> 0.625; p95: 1.09 -> 1.61 |
| S7_zeros_Q50 / ratio_allhours_2025 | median_hite_events: 50.5 -> 45.5; p05: 0.465 -> 0.461; p95: 0.535 -> 0.537 |
| S7_zeros_Q50 / ratio_transport_2025 | median_Q: 33.1 -> 33; median_hite_events: 50.5 -> 45.5; median_ratio: 0.662 -> 0.66; p05: 0.582 -> 0.579; p95: 0.76 -> 0.741 |
| S7_zeros_Q50 / ratio_transport_q4_birch | median_Q: 33.9 -> 34; median_hite_events: 50.5 -> 45.5; median_ratio: 0.677 -> 0.68; p05: 0.551 -> 0.552; p95: 0.856 -> 0.854 |
| S8_area_only_Q20 / nnls_transport_2025 | median_Q: 7.81 -> 7.78; median_hite_events: 32 -> 29.5; median_ratio: 0.391 -> 0.389; p05: 0.353 -> 0.362; p95: 0.452 -> 0.429 |
| S8_area_only_Q20 / peak_based_q4 | median_Q: 19.6 -> 20.1; median_hite_events: 32 -> 29.5; median_ratio: 0.981 -> 1; p05: 0.76 -> 0.795; p95: 1.38 -> 1.36 |
| S8_area_only_Q20 / plume_conditioned_q4 | median_Q: 12.6 -> 13; median_hite_events: 32 -> 29.5; median_ratio: 0.632 -> 0.651; p05: 0.511 -> 0.55; p95: 0.979 -> 0.929 |
| S8_area_only_Q20 / ratio_allhours_2025 | median_hite_events: 32 -> 29.5; median_ratio: 0.614 -> 0.616; p05: 0.558 -> 0.56 |
| S8_area_only_Q20 / ratio_transport_2025 | median_hite_events: 32 -> 29.5 |
| S8_area_only_Q20 / ratio_transport_q4_birch | median_Q: 18.8 -> 19; median_hite_events: 32 -> 29.5; median_ratio: 0.937 -> 0.948; p05: 0.767 -> 0.777; p95: 1.12 -> 1.13 |
| S8_kernel_Q20 / nnls_transport_2025 | median_Q: 2.93 -> 2.91; median_hite_events: 12 -> 10.5; median_ratio: 0.147 -> 0.145; p95: 0.164 -> 0.157 |
| S8_kernel_Q20 / peak_based_q4 | median_Q: 12.3 -> 11.6; median_hite_events: 12 -> 10.5; median_ratio: 0.617 -> 0.58; p05: 0.368 -> 0.34; p95: 1.14 -> 0.956 |
| S8_kernel_Q20 / plume_conditioned_q4 | median_Q: 8.23 -> 8.37; median_hite_events: 12 -> 10.5; median_ratio: 0.412 -> 0.418; p05: 0.272 -> 0.287; p95: 0.82 -> 0.685 |
| S8_kernel_Q20 / ratio_allhours_2025 | median_hite_events: 12 -> 10.5; p05: 0.204 -> 0.205; p95: 0.251 -> 0.252 |
| S8_kernel_Q20 / ratio_transport_2025 | median_Q: 7.69 -> 7.59; median_hite_events: 12 -> 10.5; median_ratio: 0.384 -> 0.38; p05: 0.311 -> 0.307; p95: 0.418 -> 0.412 |
| S8_kernel_Q20 / ratio_transport_q4_birch | median_Q: 7.77 -> 7.87; median_hite_events: 12 -> 10.5; median_ratio: 0.389 -> 0.394; p05: 0.33 -> 0.338; p95: 0.471 -> 0.496 |
| S8_kernel_Q5 / nnls_transport_2025 | median_Q: 1.5 -> 1.51; median_ratio: 0.301 -> 0.302; p05: 0.27 -> 0.271; p95: 0.317 -> 0.316 |
| S8_kernel_Q5 / peak_based_q4 | median_Q: 7.9 -> 6.35; median_ratio: 1.58 -> 1.27; p05: 0.79 -> 0.458; p95: 49 -> 37.8 |
| S8_kernel_Q5 / plume_conditioned_q4 | median_Q: 6.1 -> 4.6; median_ratio: 1.22 -> 0.919; p05: 0.411 -> 0.354; p95: 29.3 -> 24.4 |
| S8_kernel_Q5 / ratio_allhours_2025 | p05: 0.562 -> 0.567 |
| S8_kernel_Q5 / ratio_transport_q4_birch | median_Q: 4.92 -> 5.05; median_ratio: 0.984 -> 1.01; p05: 0.877 -> 0.888; p95: 1.08 -> 1.13 |
| S8_kernel_Q50 / nnls_transport_2025 | median_Q: 6 -> 5.93; median_hite_events: 36 -> 32; median_ratio: 0.12 -> 0.119; p05: 0.109 -> 0.111; p95: 0.138 -> 0.131 |
| S8_kernel_Q50 / peak_based_q4 | median_Q: 18.7 -> 18.9; median_hite_events: 36 -> 32; median_ratio: 0.374 -> 0.377; p05: 0.28 -> 0.287; p95: 0.8 -> 0.732 |
| S8_kernel_Q50 / plume_conditioned_q4 | median_Q: 12.7 -> 13.4; median_hite_events: 36 -> 32; median_ratio: 0.253 -> 0.267; p05: 0.185 -> 0.206; p95: 0.581 -> 0.49 |
| S8_kernel_Q50 / ratio_allhours_2025 | median_Q: 8.75 -> 8.7; median_hite_events: 36 -> 32; median_ratio: 0.175 -> 0.174; p95: 0.181 -> 0.18 |
| S8_kernel_Q50 / ratio_transport_2025 | median_hite_events: 36 -> 32; median_ratio: 0.256 -> 0.255; p05: 0.229 -> 0.224; p95: 0.276 -> 0.274 |
| S8_kernel_Q50 / ratio_transport_q4_birch | median_Q: 14.4 -> 14.3; median_hite_events: 36 -> 32; median_ratio: 0.288 -> 0.286; p05: 0.237 -> 0.239; p95: 0.364 -> 0.361 |
| S8_sigma_only_Q20 / nnls_transport_2025 | median_Q: 6.96 -> 6.82; median_hite_events: 28.5 -> 28; median_ratio: 0.348 -> 0.341; p05: 0.307 -> 0.313; p95: 0.426 -> 0.391 |
| S8_sigma_only_Q20 / peak_based_q4 | median_Q: 23.5 -> 24.3; median_hite_events: 28.5 -> 28; median_ratio: 1.18 -> 1.22; p05: 0.854 -> 0.912; p95: 1.56 -> 1.72 |
| S8_sigma_only_Q20 / plume_conditioned_q4 | median_hite_events: 28.5 -> 28; median_ratio: 0.627 -> 0.63; p05: 0.454 -> 0.518; p95: 0.727 -> 0.892 |
| S8_sigma_only_Q20 / ratio_allhours_2025 | median_hite_events: 28.5 -> 28; median_ratio: 0.514 -> 0.513; p05: 0.464 -> 0.467 |
| S8_sigma_only_Q20 / ratio_transport_2025 | median_hite_events: 28.5 -> 28; median_ratio: 0.713 -> 0.715; p05: 0.602 -> 0.611 |
| S8_sigma_only_Q20 / ratio_transport_q4_birch | median_Q: 15.1 -> 15.4; median_hite_events: 28.5 -> 28; median_ratio: 0.754 -> 0.769; p05: 0.604 -> 0.632; p95: 0.93 -> 0.958 |
| S8_stab_only_Q20 / nnls_transport_2025 | median_Q: 3.95 -> 3.89; median_hite_events: 22 -> 20; median_ratio: 0.197 -> 0.194; p05: 0.177 -> 0.181; p95: 0.237 -> 0.221 |
| S8_stab_only_Q20 / peak_based_q4 | median_Q: 20 -> 22.5; median_hite_events: 22 -> 20; median_ratio: 1 -> 1.13; p05: 0.689 -> 0.624; p95: 2.26 -> 2.52 |
| S8_stab_only_Q20 / plume_conditioned_q4 | median_Q: 11 -> 10.6; median_hite_events: 22 -> 20; median_ratio: 0.551 -> 0.53; p05: 0.354 -> 0.402; p95: 1.41 -> 1.37 |
| S8_stab_only_Q20 / ratio_allhours_2025 | median_Q: 5.97 -> 6.03; median_hite_events: 22 -> 20; median_ratio: 0.298 -> 0.302; p05: 0.268 -> 0.273 |
| S8_stab_only_Q20 / ratio_transport_2025 | median_Q: 9.36 -> 9.26; median_hite_events: 22 -> 20; median_ratio: 0.468 -> 0.463; p05: 0.396 -> 0.391; p95: 0.518 -> 0.512 |
| S8_stab_only_Q20 / ratio_transport_q4_birch | median_Q: 9.22 -> 9.79; median_hite_events: 22 -> 20; median_ratio: 0.461 -> 0.49; p05: 0.392 -> 0.406; p95: 0.564 -> 0.581 |
| S9_realistic_Q20 / nnls_transport_2025 | median_Q: 2.61 -> 2.64; median_hite_events: 11 -> 9; median_ratio: 0.13 -> 0.132; p05: 0.121 -> 0.124; p95: 0.139 -> 0.138 |
| S9_realistic_Q20 / peak_based_q4 | median_Q: 12.9 -> 11; median_hite_events: 11 -> 9; median_ratio: 0.644 -> 0.552; p05: 0.293 -> 0.343; p95: 1.35 -> 3.84 |
| S9_realistic_Q20 / plume_conditioned_q4 | median_Q: 8.34 -> 8.57; median_hite_events: 11 -> 9; median_ratio: 0.417 -> 0.429; p05: 0.222 -> 0.261; p95: 0.836 -> 2.82 |
| S9_realistic_Q20 / ratio_allhours_2025 | median_Q: 3.59 -> 3.62; median_hite_events: 11 -> 9; median_ratio: 0.179 -> 0.181; p05: 0.172 -> 0.173 |
| S9_realistic_Q20 / ratio_transport_2025 | median_Q: 5.26 -> 5.29; median_hite_events: 11 -> 9; median_ratio: 0.263 -> 0.264; p05: 0.252 -> 0.254; p95: 0.283 -> 0.285 |
| S9_realistic_Q20 / ratio_transport_q4_birch | median_hite_events: 11 -> 9; p95: 0.344 -> 0.351 |
| S9_realistic_Q5 / nnls_transport_2025 | median_Q: 1.24 -> 1.26; median_ratio: 0.248 -> 0.251; p05: 0.237 -> 0.242; p95: 0.256 -> 0.26 |
| S9_realistic_Q5 / peak_based_q4 | median_Q: 7.23 -> 7.7; median_ratio: 1.45 -> 1.54; n: 20 -> 19; p05: 0.659 -> 0.664; p95: 38.3 -> 46.1 |
| S9_realistic_Q5 / plume_conditioned_q4 | median_Q: 5.3 -> 5.1; median_ratio: 1.06 -> 1.02; n: 20 -> 19; p05: 0.426 -> 0.431; p95: 25.6 -> 31.9 |
| S9_realistic_Q5 / ratio_transport_q4_birch | p05: 0.629 -> 0.63 |
| S9_realistic_Q50 / nnls_transport_2025 | median_Q: 5.63 -> 5.68; median_hite_events: 31.5 -> 29; median_ratio: 0.113 -> 0.114; p05: 0.104 -> 0.106; p95: 0.122 -> 0.121 |
| S9_realistic_Q50 / peak_based_q4 | median_Q: 19.3 -> 20.6; median_hite_events: 31.5 -> 29; median_ratio: 0.386 -> 0.412; p05: 0.284 -> 0.279; p95: 0.794 -> 0.676 |
| S9_realistic_Q50 / plume_conditioned_q4 | median_Q: 13 -> 14.2; median_hite_events: 31.5 -> 29; median_ratio: 0.259 -> 0.284; p05: 0.19 -> 0.186; p95: 0.5 -> 0.466 |
| S9_realistic_Q50 / ratio_allhours_2025 | median_Q: 7.98 -> 8.01; median_hite_events: 31.5 -> 29; p05: 0.152 -> 0.153; p95: 0.171 -> 0.17 |
| S9_realistic_Q50 / ratio_transport_2025 | median_Q: 10.8 -> 10.7; median_hite_events: 31.5 -> 29; median_ratio: 0.217 -> 0.214; p05: 0.204 -> 0.202; p95: 0.229 -> 0.228 |
| S9_realistic_Q50 / ratio_transport_q4_birch | median_Q: 11.7 -> 11.6; median_hite_events: 31.5 -> 29; median_ratio: 0.233 -> 0.231; p05: 0.191 -> 0.189; p95: 0.287 -> 0.293 |
| S9_realistic_onoff_Q20 / nnls_transport_2025 | median_Q: 2.93 -> 2.98; median_hite_events: 15.5 -> 13.5; median_ratio: 0.146 -> 0.149; p05: 0.133 -> 0.131; p95: 0.173 -> 0.172 |
| S9_realistic_onoff_Q20 / peak_based_q4 | median_Q: 15.3 -> 15; median_hite_events: 15.5 -> 13.5; median_ratio: 0.767 -> 0.753; p05: 0.591 -> 0.482; p95: 2.49 -> 2.41 |
| S9_realistic_onoff_Q20 / plume_conditioned_q4 | median_Q: 11.1 -> 10.5; median_hite_events: 15.5 -> 13.5; median_ratio: 0.555 -> 0.523; p05: 0.372 -> 0.411; p95: 1.69 -> 1.71 |
| S9_realistic_onoff_Q20 / ratio_allhours_2025 | median_Q: 4.12 -> 4.15; median_hite_events: 15.5 -> 13.5; median_ratio: 0.206 -> 0.208; p05: 0.192 -> 0.194; p95: 0.218 -> 0.219 |
| S9_realistic_onoff_Q20 / ratio_transport_2025 | median_Q: 5.96 -> 5.98; median_hite_events: 15.5 -> 13.5; median_ratio: 0.298 -> 0.299; p05: 0.275 -> 0.267; p95: 0.333 -> 0.332 |
| S9_realistic_onoff_Q20 / ratio_transport_q4_birch | median_Q: 6.51 -> 6.44; median_hite_events: 15.5 -> 13.5; median_ratio: 0.325 -> 0.322; p05: 0.262 -> 0.271; p95: 0.428 -> 0.426 |

**OSSE recovery (figure 4 table: all scenarios and estimators)**

| row | changed (column: old -> new) |
|---|---|
| a  Fixed sites (Q = 20 t/yr) / S0_perfect / peak_based_q4 / Peak 5-min | median: 0.82 -> 0.859; p05: 0.82 -> 0.859; p95: 0.82 -> 0.859 |
| a  Fixed sites (Q = 20 t/yr) / S0_perfect / plume_conditioned_q4 / Plume-conditioned | median: 0.821 -> 0.831; p05: 0.821 -> 0.831; p95: 0.821 -> 0.831 |
| a  Fixed sites (Q = 20 t/yr) / S1_noise / peak_based_q4 / Peak 5-min | median: 0.826 -> 0.873; p05: 0.817 -> 0.863; p95: 0.833 -> 0.891 |
| a  Fixed sites (Q = 20 t/yr) / S1_noise / plume_conditioned_q4 / Plume-conditioned | median: 0.858 -> 0.873; p05: 0.835 -> 0.865; p95: 0.896 -> 0.885 |
| a  Fixed sites (Q = 20 t/yr) / S2_instrument / nnls_transport_2025 / Binned NNLS | median: 0.55 -> 0.533; p05: 0.534 -> 0.518; p95: 0.56 -> 0.544 |
| a  Fixed sites (Q = 20 t/yr) / S2_instrument / peak_based_q4 / Peak 5-min | median: 1.06 -> 1.4; p05: 0.973 -> 1.19; p95: 1.22 -> 1.55 |
| a  Fixed sites (Q = 20 t/yr) / S2_instrument / plume_conditioned_q4 / Plume-conditioned | median: 0.523 -> 0.582; p05: 0.485 -> 0.539; p95: 0.586 -> 0.633 |
| a  Fixed sites (Q = 20 t/yr) / S2_instrument / ratio_transport_2025 / Ratio, transport | median: 0.771 -> 0.755; p05: 0.701 -> 0.693; p95: 0.859 -> 0.849 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind15 / nnls_transport_2025 / Binned NNLS | median: 0.407 -> 0.405; p05: 0.385 -> 0.389; p95: 0.449 -> 0.446 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind15 / peak_based_q4 / Peak 5-min | median: 1.18 -> 1.33; p05: 0.908 -> 1.12; p95: 1.39 -> 1.81 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind15 / plume_conditioned_q4 / Plume-conditioned | median: 0.536 -> 0.578; p05: 0.467 -> 0.475; p95: 0.731 -> 0.747 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind15 / ratio_transport_2025 / Ratio, transport | median: 0.723 -> 0.707; p05: 0.643 -> 0.644 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind30 / nnls_transport_2025 / Binned NNLS | median: 0.307 -> 0.309; p05: 0.281 -> 0.288; p95: 0.338 -> 0.336 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind30 / peak_based_q4 / Peak 5-min | p05: 0.911 -> 1.02; p95: 1.6 -> 1.72 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind30 / plume_conditioned_q4 / Plume-conditioned | median: 0.531 -> 0.537; p05: 0.4 -> 0.405; p95: 0.664 -> 0.653 |
| a  Fixed sites (Q = 20 t/yr) / S3_wind30 / ratio_transport_2025 / Ratio, transport | median: 0.578 -> 0.577; p05: 0.52 -> 0.512 |
| a  Fixed sites (Q = 20 t/yr) / S4_lognormal / nnls_transport_2025 / Binned NNLS | median: 0.418 -> 0.417; p05: 0.364 -> 0.375; p95: 0.534 -> 0.489 |
| a  Fixed sites (Q = 20 t/yr) / S4_lognormal / peak_based_q4 / Peak 5-min | median: 1.86 -> 2; p05: 1.3 -> 1.47; p95: 2.66 -> 3.84 |
| a  Fixed sites (Q = 20 t/yr) / S4_lognormal / plume_conditioned_q4 / Plume-conditioned | median: 0.772 -> 0.768; p05: 0.558 -> 0.602; p95: 0.966 -> 1.3 |
| a  Fixed sites (Q = 20 t/yr) / S4_lognormal / ratio_transport_2025 / Ratio, transport | median: 0.758 -> 0.744; p05: 0.628 -> 0.634; p95: 0.881 -> 0.877 |
| a  Fixed sites (Q = 20 t/yr) / S4_onoff20 / nnls_transport_2025 / Binned NNLS | median: 0.427 -> 0.443; p05: 0.374 -> 0.369; p95: 0.563 -> 0.525 |
| a  Fixed sites (Q = 20 t/yr) / S4_onoff20 / peak_based_q4 / Peak 5-min | median: 6.21 -> 6.6; p05: 4.6 -> 4.69; p95: 8.57 -> 9.72 |
| a  Fixed sites (Q = 20 t/yr) / S4_onoff20 / plume_conditioned_q4 / Plume-conditioned | median: 2.74 -> 2.93; p05: 1.85 -> 1.68; p95: 4.62 -> 5.34 |
| a  Fixed sites (Q = 20 t/yr) / S4_onoff20 / ratio_transport_2025 / Ratio, transport | median: 0.822 -> 0.809; p05: 0.616 -> 0.619; p95: 0.941 -> 0.923 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_lognormal / nnls_transport_2025 / Binned NNLS | median: 0.442 -> 0.443; p05: 0.388 -> 0.397; p95: 0.558 -> 0.508 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_lognormal / peak_based_q4 / Peak 5-min | median: 1.77 -> 2.08; p05: 1.33 -> 1.46; p95: 2.52 -> 4.59 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_lognormal / plume_conditioned_q4 / Plume-conditioned | median: 0.757 -> 0.793; p05: 0.606 -> 0.656; p95: 1.02 -> 1.77 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_lognormal / ratio_transport_2025 / Ratio, transport | median: 0.878 -> 0.877; p05: 0.745 -> 0.767 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_onoff20 / nnls_transport_2025 / Binned NNLS | median: 0.454 -> 0.467; p05: 0.401 -> 0.395; p95: 0.588 -> 0.549 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_onoff20 / peak_based_q4 / Peak 5-min | median: 6.42 -> 6.44; p05: 4.26 -> 4.57; p95: 7.84 -> 9.91 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_onoff20 / plume_conditioned_q4 / Plume-conditioned | p05: 1.91 -> 1.8; p95: 4.37 -> 5.28 |
| a  Fixed sites (Q = 20 t/yr) / S5_bg_onoff20 / ratio_transport_2025 / Ratio, transport | median: 0.915 -> 0.918; p05: 0.794 -> 0.776 |
| a  Fixed sites (Q = 20 t/yr) / S7_zeros_Q20 / nnls_transport_2025 / Binned NNLS | median: 0.426 -> 0.432; p05: 0.376 -> 0.384; p95: 0.542 -> 0.491 |
| a  Fixed sites (Q = 20 t/yr) / S7_zeros_Q20 / peak_based_q4 / Peak 5-min | median: 1.78 -> 2.1; p05: 1.28 -> 1.56; p95: 2.37 -> 3.68 |
| a  Fixed sites (Q = 20 t/yr) / S7_zeros_Q20 / plume_conditioned_q4 / Plume-conditioned | median: 0.716 -> 0.843; p05: 0.574 -> 0.63; p95: 0.951 -> 1.46 |
| a  Fixed sites (Q = 20 t/yr) / S7_zeros_Q20 / ratio_transport_2025 / Ratio, transport | median: 0.76 -> 0.762; p05: 0.677 -> 0.697; p95: 0.897 -> 0.899 |
| a  Fixed sites (Q = 20 t/yr) / S8_kernel_Q20 / nnls_transport_2025 / Binned NNLS | median: 0.147 -> 0.145; p95: 0.164 -> 0.157 |
| a  Fixed sites (Q = 20 t/yr) / S8_kernel_Q20 / peak_based_q4 / Peak 5-min | median: 0.617 -> 0.58; p05: 0.368 -> 0.34; p95: 1.14 -> 0.956 |
| a  Fixed sites (Q = 20 t/yr) / S8_kernel_Q20 / plume_conditioned_q4 / Plume-conditioned | median: 0.412 -> 0.418; p05: 0.272 -> 0.287; p95: 0.82 -> 0.685 |
| a  Fixed sites (Q = 20 t/yr) / S8_kernel_Q20 / ratio_transport_2025 / Ratio, transport | median: 0.384 -> 0.38; p05: 0.311 -> 0.307; p95: 0.418 -> 0.412 |
| a  Fixed sites (Q = 20 t/yr) / S9_realistic_Q20 / nnls_transport_2025 / Binned NNLS | median: 0.13 -> 0.132; p05: 0.121 -> 0.124; p95: 0.139 -> 0.138 |
| a  Fixed sites (Q = 20 t/yr) / S9_realistic_Q20 / peak_based_q4 / Peak 5-min | median: 0.644 -> 0.552; p05: 0.293 -> 0.343; p95: 1.35 -> 3.84 |
| a  Fixed sites (Q = 20 t/yr) / S9_realistic_Q20 / plume_conditioned_q4 / Plume-conditioned | median: 0.417 -> 0.429; p05: 0.222 -> 0.261; p95: 0.836 -> 2.82 |
| a  Fixed sites (Q = 20 t/yr) / S9_realistic_Q20 / ratio_transport_2025 / Ratio, transport | median: 0.263 -> 0.264; p05: 0.252 -> 0.254; p95: 0.283 -> 0.285 |

**OSSE summary (step 50)**

| row | changed (column: old -> new) |
|---|---|
| S0_perfect / nnls_transport_2025 | median_hite_events: 40 -> 41 |
| S0_perfect / peak_based_q4 | median_Q: 16.4 -> 17.2; median_hite_events: 40 -> 41; median_ratio: 0.82 -> 0.859; p05: 0.82 -> 0.859; p95: 0.82 -> 0.859 |
| S0_perfect / plume_conditioned_q4 | median_Q: 16.4 -> 16.6; median_hite_events: 40 -> 41; median_ratio: 0.821 -> 0.831; p05: 0.821 -> 0.831; p95: 0.821 -> 0.831 |
| S0_perfect / ratio_allhours_2025 | median_hite_events: 40 -> 41 |
| S0_perfect / ratio_transport_2025 | median_hite_events: 40 -> 41 |
| S0_perfect / ratio_transport_q4_birch | median_hite_events: 40 -> 41 |
| S1_noise / nnls_transport_2025 | median_hite_events: 43 -> 43.5 |
| S1_noise / peak_based_q4 | median_Q: 16.5 -> 17.5; median_hite_events: 43 -> 43.5; median_ratio: 0.826 -> 0.873; p05: 0.817 -> 0.863; p95: 0.833 -> 0.891 |
| S1_noise / plume_conditioned_q4 | median_Q: 17.2 -> 17.5; median_hite_events: 43 -> 43.5; median_ratio: 0.858 -> 0.873; p05: 0.835 -> 0.865; p95: 0.896 -> 0.885 |
| S1_noise / ratio_allhours_2025 | median_hite_events: 43 -> 43.5 |
| S1_noise / ratio_transport_2025 | median_hite_events: 43 -> 43.5 |
| S1_noise / ratio_transport_q4_birch | median_hite_events: 43 -> 43.5; p05: 1.23 -> 1.22 |
| S2_instrument / nnls_transport_2025 | median_Q: 11 -> 10.7; median_hite_events: 40 -> 38; median_ratio: 0.55 -> 0.533; p05: 0.534 -> 0.518; p95: 0.56 -> 0.544 |
| S2_instrument / peak_based_q4 | median_Q: 21.1 -> 28.1; median_hite_events: 40 -> 38; median_ratio: 1.06 -> 1.4; p05: 0.973 -> 1.19; p95: 1.22 -> 1.55 |
| S2_instrument / plume_conditioned_q4 | median_Q: 10.5 -> 11.6; median_hite_events: 40 -> 38; median_ratio: 0.523 -> 0.582; p05: 0.485 -> 0.539; p95: 0.586 -> 0.633 |
| S2_instrument / ratio_allhours_2025 | median_hite_events: 40 -> 38; median_ratio: 0.616 -> 0.613; p05: 0.577 -> 0.574; p95: 0.663 -> 0.654 |
| S2_instrument / ratio_transport_2025 | median_Q: 15.4 -> 15.1; median_hite_events: 40 -> 38; median_ratio: 0.771 -> 0.755; p05: 0.701 -> 0.693; p95: 0.859 -> 0.849 |
| S2_instrument / ratio_transport_q4_birch | median_Q: 16.1 -> 16; median_hite_events: 40 -> 38; median_ratio: 0.806 -> 0.802; p05: 0.723 -> 0.713; p95: 0.88 -> 0.891 |
| S2a_gain_only / nnls_transport_2025 | median_hite_events: 43 -> 41 |
| S2a_gain_only / peak_based_q4 | median_Q: 16.5 -> 17.4; median_hite_events: 43 -> 41; median_ratio: 0.825 -> 0.872; p05: 0.817 -> 0.866; p95: 0.832 -> 0.89 |
| S2a_gain_only / plume_conditioned_q4 | median_Q: 17.4 -> 17.7; median_hite_events: 43 -> 41; median_ratio: 0.872 -> 0.885; p05: 0.839 -> 0.864; p95: 0.914 -> 0.91 |
| S2a_gain_only / ratio_allhours_2025 | median_hite_events: 43 -> 41 |
| S2a_gain_only / ratio_transport_2025 | median_hite_events: 43 -> 41 |
| S2a_gain_only / ratio_transport_q4_birch | median_Q: 27.4 -> 27.5; median_hite_events: 43 -> 41; p95: 1.42 -> 1.41 |
| S2b_gain_floor / nnls_transport_2025 | median_hite_events: 41.5 -> 42; median_ratio: 0.981 -> 0.982; p05: 0.956 -> 0.955 |
| S2b_gain_floor / peak_based_q4 | median_Q: 16.2 -> 17.1; median_hite_events: 41.5 -> 42; median_ratio: 0.809 -> 0.853; p05: 0.792 -> 0.829; p95: 0.825 -> 0.871 |
| S2b_gain_floor / plume_conditioned_q4 | median_Q: 16.4 -> 16.9; median_hite_events: 41.5 -> 42; median_ratio: 0.818 -> 0.846; p05: 0.788 -> 0.814; p95: 0.838 -> 0.866 |
| S2b_gain_floor / ratio_allhours_2025 | median_hite_events: 41.5 -> 42; median_ratio: 0.999 -> 1; p05: 0.965 -> 0.964 |
| S2b_gain_floor / ratio_transport_2025 | median_hite_events: 41.5 -> 42; p05: 0.954 -> 0.955 |
| S2b_gain_floor / ratio_transport_q4_birch | median_hite_events: 41.5 -> 42; p05: 0.925 -> 0.919 |
| S2c_avg_only / nnls_transport_2025 | median_Q: 11.5 -> 11.2; median_hite_events: 42 -> 38; median_ratio: 0.576 -> 0.559; p05: 0.574 -> 0.557; p95: 0.577 -> 0.56 |
| S2c_avg_only / peak_based_q4 | median_Q: 21.8 -> 29.3; median_hite_events: 42 -> 38; median_ratio: 1.09 -> 1.47; p05: 1 -> 1.15; p95: 1.21 -> 1.64 |
| S2c_avg_only / plume_conditioned_q4 | median_Q: 11.7 -> 13; median_hite_events: 42 -> 38; median_ratio: 0.586 -> 0.651; p05: 0.525 -> 0.581; p95: 0.681 -> 0.761 |
| S2c_avg_only / ratio_allhours_2025 | median_Q: 13.5 -> 13.4; median_hite_events: 42 -> 38; median_ratio: 0.674 -> 0.667; p05: 0.669 -> 0.661; p95: 0.677 -> 0.669 |
| S2c_avg_only / ratio_transport_2025 | median_Q: 17.6 -> 17.5; median_hite_events: 42 -> 38; median_ratio: 0.882 -> 0.876; p05: 0.869 -> 0.861; p95: 0.893 -> 0.886 |
| S2c_avg_only / ratio_transport_q4_birch | median_Q: 17.7 -> 17.8; median_hite_events: 42 -> 38; median_ratio: 0.884 -> 0.891; p05: 0.86 -> 0.869; p95: 0.913 -> 0.925 |
| S3_wind15 / nnls_transport_2025 | median_Q: 8.14 -> 8.1; median_hite_events: 33 -> 29; median_ratio: 0.407 -> 0.405; p05: 0.385 -> 0.389; p95: 0.449 -> 0.446 |
| S3_wind15 / peak_based_q4 | median_Q: 23.6 -> 26.6; median_hite_events: 33 -> 29; median_ratio: 1.18 -> 1.33; p05: 0.908 -> 1.12; p95: 1.39 -> 1.81 |
| S3_wind15 / plume_conditioned_q4 | median_Q: 10.7 -> 11.6; median_hite_events: 33 -> 29; median_ratio: 0.536 -> 0.578; p05: 0.467 -> 0.475; p95: 0.731 -> 0.747 |
| S3_wind15 / ratio_allhours_2025 | median_hite_events: 33 -> 29; p05: 0.517 -> 0.52; p95: 0.604 -> 0.609 |
| S3_wind15 / ratio_transport_2025 | median_Q: 14.5 -> 14.1; median_hite_events: 33 -> 29; median_ratio: 0.723 -> 0.707; p05: 0.643 -> 0.644 |
| S3_wind15 / ratio_transport_q4_birch | median_Q: 15.2 -> 15.6; median_hite_events: 33 -> 29; median_ratio: 0.759 -> 0.778; p05: 0.606 -> 0.624; p95: 0.899 -> 0.937 |
| S3_wind30 / nnls_transport_2025 | median_Q: 6.14 -> 6.18; median_hite_events: 28 -> 24; median_ratio: 0.307 -> 0.309; p05: 0.281 -> 0.288; p95: 0.338 -> 0.336 |
| S3_wind30 / peak_based_q4 | median_hite_events: 28 -> 24; p05: 0.911 -> 1.02; p95: 1.6 -> 1.72 |
| S3_wind30 / plume_conditioned_q4 | median_Q: 10.6 -> 10.8; median_hite_events: 28 -> 24; median_ratio: 0.531 -> 0.537; p05: 0.4 -> 0.405; p95: 0.664 -> 0.653 |
| S3_wind30 / ratio_allhours_2025 | median_hite_events: 28 -> 24; p95: 0.496 -> 0.5 |
| S3_wind30 / ratio_transport_2025 | median_Q: 11.6 -> 11.5; median_hite_events: 28 -> 24; median_ratio: 0.578 -> 0.577; p05: 0.52 -> 0.512 |
| S3_wind30 / ratio_transport_q4_birch | median_Q: 13 -> 13.1; median_hite_events: 28 -> 24; median_ratio: 0.648 -> 0.654; p05: 0.481 -> 0.477; p95: 0.803 -> 0.819 |
| S4_lognormal / nnls_transport_2025 | median_Q: 8.36 -> 8.34; median_hite_events: 32.5 -> 29.5; median_ratio: 0.418 -> 0.417; p05: 0.364 -> 0.375; p95: 0.534 -> 0.489 |
| S4_lognormal / peak_based_q4 | median_Q: 37.2 -> 40.1; median_hite_events: 32.5 -> 29.5; median_ratio: 1.86 -> 2; p05: 1.3 -> 1.47; p95: 2.66 -> 3.84 |
| S4_lognormal / plume_conditioned_q4 | median_hite_events: 32.5 -> 29.5; median_ratio: 0.772 -> 0.768; p05: 0.558 -> 0.602; p95: 0.966 -> 1.3 |
| S4_lognormal / ratio_allhours_2025 | median_hite_events: 32.5 -> 29.5; median_ratio: 0.571 -> 0.57; p05: 0.509 -> 0.503; p95: 0.626 -> 0.634 |
| S4_lognormal / ratio_transport_2025 | median_Q: 15.2 -> 14.9; median_hite_events: 32.5 -> 29.5; median_ratio: 0.758 -> 0.744; p05: 0.628 -> 0.634; p95: 0.881 -> 0.877 |
| S4_lognormal / ratio_transport_q4_birch | median_hite_events: 32.5 -> 29.5; p05: 0.575 -> 0.59; p95: 0.996 -> 1.01 |
| S4_onoff20 / nnls_transport_2025 | median_Q: 8.55 -> 8.86; median_hite_events: 24.5 -> 25; median_ratio: 0.427 -> 0.443; p05: 0.374 -> 0.369; p95: 0.563 -> 0.525 |
| S4_onoff20 / peak_based_q4 | median_Q: 124.2 -> 132.1; median_hite_events: 24.5 -> 25; median_ratio: 6.21 -> 6.6; p05: 4.6 -> 4.69; p95: 8.57 -> 9.72 |
| S4_onoff20 / plume_conditioned_q4 | median_Q: 54.8 -> 58.6; median_hite_events: 24.5 -> 25; median_ratio: 2.74 -> 2.93; p05: 1.85 -> 1.68; p95: 4.62 -> 5.34 |
| S4_onoff20 / ratio_allhours_2025 | median_hite_events: 24.5 -> 25; median_ratio: 0.597 -> 0.594; p95: 0.676 -> 0.68 |
| S4_onoff20 / ratio_transport_2025 | median_Q: 16.4 -> 16.2; median_hite_events: 24.5 -> 25; median_ratio: 0.822 -> 0.809; p05: 0.616 -> 0.619; p95: 0.941 -> 0.923 |
| S4_onoff20 / ratio_transport_q4_birch | median_Q: 15.4 -> 16.3; median_hite_events: 24.5 -> 25; median_ratio: 0.772 -> 0.813; p05: 0.61 -> 0.565; p95: 1.12 -> 1.14 |
| S5_bg_lognorm_w30 / nnls_transport_2025 | median_Q: 6.73 -> 6.92; median_hite_events: 29 -> 26.5; median_ratio: 0.337 -> 0.346; p05: 0.302 -> 0.313; p95: 0.413 -> 0.391 |
| S5_bg_lognorm_w30 / peak_based_q4 | median_Q: 38.7 -> 40.9; median_hite_events: 29 -> 26.5; median_ratio: 1.94 -> 2.05; p05: 1.36 -> 1.52; p95: 2.74 -> 3.01 |
| S5_bg_lognorm_w30 / plume_conditioned_q4 | median_Q: 13.7 -> 14.7; median_hite_events: 29 -> 26.5; median_ratio: 0.684 -> 0.735; p05: 0.53 -> 0.576; p95: 1.08 -> 1.06 |
| S5_bg_lognorm_w30 / ratio_allhours_2025 | median_Q: 10.7 -> 10.8; median_hite_events: 29 -> 26.5; median_ratio: 0.536 -> 0.541; p05: 0.483 -> 0.49 |
| S5_bg_lognorm_w30 / ratio_transport_2025 | median_hite_events: 29 -> 26.5 |
| S5_bg_lognorm_w30 / ratio_transport_q4_birch | median_Q: 17.2 -> 17.3; median_hite_events: 29 -> 26.5; median_ratio: 0.861 -> 0.867; p05: 0.66 -> 0.67 |
| S5_bg_lognormal / nnls_transport_2025 | median_Q: 8.84 -> 8.86; median_hite_events: 33.5 -> 29; median_ratio: 0.442 -> 0.443; p05: 0.388 -> 0.397; p95: 0.558 -> 0.508 |
| S5_bg_lognormal / peak_based_q4 | median_Q: 35.3 -> 41.7; median_hite_events: 33.5 -> 29; median_ratio: 1.77 -> 2.08; p05: 1.33 -> 1.46; p95: 2.52 -> 4.59 |
| S5_bg_lognormal / plume_conditioned_q4 | median_Q: 15.1 -> 15.8; median_hite_events: 33.5 -> 29; median_ratio: 0.757 -> 0.793; p05: 0.606 -> 0.656; p95: 1.02 -> 1.77 |
| S5_bg_lognormal / ratio_allhours_2025 | median_Q: 12.8 -> 12.7; median_hite_events: 33.5 -> 29; median_ratio: 0.64 -> 0.635; p05: 0.574 -> 0.588 |
| S5_bg_lognormal / ratio_transport_2025 | median_hite_events: 33.5 -> 29; median_ratio: 0.878 -> 0.877; p05: 0.745 -> 0.767 |
| S5_bg_lognormal / ratio_transport_q4_birch | median_Q: 18.3 -> 19.2; median_hite_events: 33.5 -> 29; median_ratio: 0.914 -> 0.961; p05: 0.752 -> 0.778; p95: 1.13 -> 1.17 |
| S5_bg_onoff20 / nnls_transport_2025 | median_Q: 9.09 -> 9.33; median_hite_events: 24.5 -> 25.5; median_ratio: 0.454 -> 0.467; p05: 0.401 -> 0.395; p95: 0.588 -> 0.549 |
| S5_bg_onoff20 / peak_based_q4 | median_Q: 128.5 -> 128.9; median_hite_events: 24.5 -> 25.5; median_ratio: 6.42 -> 6.44; p05: 4.26 -> 4.57; p95: 7.84 -> 9.91 |
| S5_bg_onoff20 / plume_conditioned_q4 | median_Q: 58.3 -> 58.5; median_hite_events: 24.5 -> 25.5; p05: 1.91 -> 1.8; p95: 4.37 -> 5.28 |
| S5_bg_onoff20 / ratio_allhours_2025 | median_Q: 12.9 -> 13; median_hite_events: 24.5 -> 25.5; median_ratio: 0.646 -> 0.648; p05: 0.573 -> 0.586; p95: 0.729 -> 0.739 |
| S5_bg_onoff20 / ratio_transport_2025 | median_Q: 18.3 -> 18.4; median_hite_events: 24.5 -> 25.5; median_ratio: 0.915 -> 0.918; p05: 0.794 -> 0.776 |
| S5_bg_onoff20 / ratio_transport_q4_birch | median_Q: 18.8 -> 19.4; median_hite_events: 24.5 -> 25.5; median_ratio: 0.94 -> 0.969; p05: 0.734 -> 0.684; p95: 1.31 -> 1.34 |
| S6_Q5 / nnls_transport_2025 | median_Q: 3.35 -> 3.37; median_hite_events: 10.5 -> 11; median_ratio: 0.669 -> 0.674; p05: 0.592 -> 0.623; p95: 0.786 -> 0.743 |
| S6_Q5 / peak_based_q4 | median_Q: 19.1 -> 19.2; median_hite_events: 10.5 -> 11; median_ratio: 3.81 -> 3.84; p05: 2.23 -> 2.37; p95: 5.5 -> 6.63 |
| S6_Q5 / plume_conditioned_q4 | median_Q: 7.05 -> 8.04; median_hite_events: 10.5 -> 11; median_ratio: 1.41 -> 1.61; p05: 1 -> 1.08; p95: 1.99 -> 2.06 |
| S6_Q5 / ratio_allhours_2025 | median_Q: 6.46 -> 6.49; median_hite_events: 10.5 -> 11; median_ratio: 1.29 -> 1.3 |
| S6_Q5 / ratio_transport_2025 | median_hite_events: 10.5 -> 11 |
| S6_Q5 / ratio_transport_q4_birch | median_Q: 8.78 -> 9.12; median_hite_events: 10.5 -> 11; median_ratio: 1.76 -> 1.82; p05: 1.42 -> 1.5; p95: 2.24 -> 2.42 |
| S6_Q50 / nnls_transport_2025 | median_Q: 20.1 -> 20.3; median_hite_events: 52 -> 47.5; median_ratio: 0.401 -> 0.407; p05: 0.353 -> 0.359; p95: 0.518 -> 0.468 |
| S6_Q50 / peak_based_q4 | median_Q: 95.4 -> 118; median_hite_events: 52 -> 47.5; median_ratio: 1.91 -> 2.36; p05: 1.45 -> 1.61; p95: 2.85 -> 3.7 |
| S6_Q50 / plume_conditioned_q4 | median_Q: 42.7 -> 43.6; median_hite_events: 52 -> 47.5; median_ratio: 0.854 -> 0.871; p05: 0.574 -> 0.677; p95: 1.32 -> 1.63 |
| S6_Q50 / ratio_allhours_2025 | median_Q: 25.9 -> 25.6; median_hite_events: 52 -> 47.5; median_ratio: 0.519 -> 0.512; p95: 0.551 -> 0.553 |
| S6_Q50 / ratio_transport_2025 | median_Q: 35.1 -> 34.6; median_hite_events: 52 -> 47.5; median_ratio: 0.703 -> 0.693; p05: 0.596 -> 0.597 |
| S6_Q50 / ratio_transport_q4_birch | median_Q: 36.2 -> 35.9; median_hite_events: 52 -> 47.5; median_ratio: 0.724 -> 0.717; p05: 0.605 -> 0.606; p95: 0.87 -> 0.873 |

**Peak selection at Suncor: inflation (step 85)**

| row | changed (column: old -> new) |
|---|---|
| H2S / peak | inflation_median: 58 -> 67.2; kept_median: 2 -> 2.5; p05: 23 -> 29.5; p95: 152.8 -> 157.2; share_reps_with_value: 1 -> 0.95 |
| H2S / plume_cond | inflation_median: 32.6 -> 34.1; kept_median: 2 -> 2.5; p05: 28.9 -> 29.4; p95: 42 -> 43.1 |
| H2S / zeros | kept_median: 2 -> 2.5; p05: 10.2 -> 10.1 |
| H2S / zeros_offaxis | inflation_median: 1.06 -> 1.03; kept_median: 2 -> 2.5; p05: 0.977 -> 0.742; p95: 1.61 -> 1.57 |
| benzene / peak | inflation_median: 139.1 -> 172.9; kept_median: 19 -> 22.5; p05: 85.6 -> 85.9; p95: 203.3 -> 291.1 |
| benzene / plume_cond | inflation_median: 27.3 -> 31.9; kept_median: 19 -> 22.5; p05: 23.3 -> 22.9; p95: 82.6 -> 56.7 |
| benzene / zeros | inflation_median: 5.71 -> 5.67; kept_median: 19 -> 22.5; p05: 5.16 -> 5.12; p95: 7.95 -> 6.16 |
| benzene / zeros_offaxis | inflation_median: 0.878 -> 0.737; kept_median: 19 -> 22.5; p05: 0.257 -> 0.232; p95: 3.19 -> 1.5 |

**Peak-bias breakdown: factors (step 67)**

| row | changed (column: old -> new) |
|---|---|
| all / chain | median: 24.3 -> 22.8; p05: 10.2 -> 10.7; p95: 58.2 -> 57.3 |
| all / max_in_encounter | median: 6.91 -> 6.84; p05: 6.3 -> 6.35; p95: 7.38 -> 7.34 |
| all / one_s_vs_10min | p05: -256.9 -> -181.8; p95: 552.5 -> 409.2 |
| all / selection | median: 0.657 -> 0.615; p05: 0.268 -> 0.28; p95: 1.62 -> 1.6 |
| background / A_repo | median: 5.23 -> 5.24 |
| background / chain | median: 29 -> 26.8; p05: 18.7 -> 18.8; p95: 40.2 -> 38.8 |
| background / max_in_encounter | p05: 5.68 -> 5.69; p95: 6.57 -> 6.54 |
| background / one_s_vs_10min | median: 9.2 -> 8.89; p95: 11.9 -> 11.8 |
| background / selection | median: 0.757 -> 0.708; p05: 0.494 -> 0.496; p95: 1.01 -> 0.967 |
| background_wind / A_repo | median: 4.95 -> 4.96; p95: 5.14 -> 5.13 |
| background_wind / chain | median: 29.3 -> 28.6; p05: 15.6 -> 15.8; p95: 48.6 -> 46.1 |
| background_wind / max_in_encounter | p05: 5.98 -> 6.02; p95: 6.89 -> 6.85 |
| background_wind / one_s_vs_10min | median: 9.19 -> 8.98; p95: 12 -> 11.9 |
| background_wind / selection | median: 0.757 -> 0.754; p05: 0.396 -> 0.402; p95: 1.2 -> 1.12 |
| rounding / chain | median: 28.5 -> 27.2; p05: 10 -> 6.18; p95: 55.2 -> 55 |
| rounding / max_in_encounter | median: 6.6 -> 6.56; p05: 6.12 -> 6.15; p95: 7.04 -> 7.02 |
| rounding / one_s_vs_10min | p05: 12.5 -> 10.7; p95: 100 -> 83.7 |
| rounding / selection | median: 0.738 -> 0.71; p05: 0.249 -> 0.165; p95: 1.52 -> 1.5 |
| wind / A_repo | median: 0.404 -> 0.416; p05: 0.357 -> 0.358; p95: 0.558 -> 0.547 |
| wind / chain | p05: 2.07 -> 2.16; p95: 7.2 -> 7.15 |
| wind / max_in_encounter | median: 2.76 -> 2.72; p05: 2.15 -> 2.16 |
| wind / one_s_vs_10min | median: 9.44 -> 8.91; p05: 6.14 -> 4.33; p95: 15.8 -> 15.1 |
| wind / selection | p05: 1.62 -> 1.7; p95: 5.32 -> 5.28 |

**Peak-bias breakdown: summary (step 67)**

| row | changed (column: old -> new) |
|---|---|
| all / A_p08 | n: 18 -> 20; p05: 5.31 -> 5.32 |
| all / A_repo | n: 18 -> 20 |
| all / B_max | n: 18 -> 20; p05: 35.8 -> 35.9; p95: 40.8 -> 40.7 |
| all / C_10min | median: 0.789 -> 0.849; n: 14 -> 16; p05: 0.013 -> 0.022; p95: 2.6 -> 2.52 |
| all / C_chain | median: 24.3 -> 22.8; n: 18 -> 20; p05: 10.2 -> 10.7; p95: 58.2 -> 57.3 |
| background / A_p08 | median: 6.23 -> 6.24; n: 18 -> 20; n_kept_median: 8 -> 7.5; p95: 6.43 -> 6.42 |
| background / A_repo | median: 5.23 -> 5.24; n: 18 -> 20; n_kept_median: 8 -> 7.5 |
| background / B_max | n: 18 -> 20; n_kept_median: 8 -> 7.5; p05: 35.3 -> 35.4; p95: 40.6 -> 40.5 |
| background / C_10min | median: 2.97 -> 3; n: 12 -> 13; n_kept_median: 8 -> 7.5; p05: 2.09 -> 2.1; p95: 3.84 -> 3.81 |
| background / C_chain | median: 29 -> 26.8; n: 18 -> 20; n_kept_median: 8 -> 7.5; p05: 18.7 -> 18.8; p95: 40.2 -> 38.8 |
| background_wind / A_p08 | median: 5.9 -> 5.92; n: 18 -> 20; n_enc: 159.5 -> 159; n_kept_median: 8 -> 7.5; p05: 5.74 -> 5.75; p95: 6.12 -> 6.11 |
| background_wind / A_repo | median: 4.95 -> 4.96; n: 18 -> 20; n_enc: 159.5 -> 159; n_kept_median: 8 -> 7.5; p95: 5.14 -> 5.13 |
| background_wind / B_max | n: 18 -> 20; n_enc: 159.5 -> 159; n_kept_median: 8 -> 7.5; p05: 35.7 -> 35.8; p95: 40.3 -> 40.1 |
| background_wind / C_10min | median: 3.13 -> 3.2; n: 12 -> 13; n_enc: 159.5 -> 159; n_kept_median: 8 -> 7.5; p05: 1.82 -> 1.84; p95: 4.98 -> 4.91 |
| background_wind / C_chain | median: 29.3 -> 28.6; n: 18 -> 20; n_enc: 159.5 -> 159; n_kept_median: 8 -> 7.5; p05: 15.6 -> 15.8; p95: 48.6 -> 46.1 |
| rounding / A_p08 | n: 18 -> 20; p05: 5.49 -> 5.5; p95: 6 -> 5.99 |
| rounding / A_repo | n: 18 -> 20 |
| rounding / B_max | median: 37.7 -> 37.5; n: 18 -> 20; p05: 35.5 -> 35.6; p95: 40.7 -> 40.6 |
| rounding / C_10min | median: 0.855 -> 0.823; n: 16 -> 18; p05: 0.136 -> 0.137; p95: 3.27 -> 2.89 |
| rounding / C_chain | median: 28.5 -> 27.2; n: 18 -> 20; p05: 10 -> 6.18; p95: 55.2 -> 55 |
| wind / A_p08 | median: 0.482 -> 0.496; n: 18 -> 20; p05: 0.426 -> 0.427; p95: 0.665 -> 0.652 |
| wind / A_repo | median: 0.404 -> 0.416; n: 18 -> 20; p05: 0.357 -> 0.358; p95: 0.558 -> 0.547 |
| wind / B_max | median: 1.35 -> 1.36; n: 18 -> 20 |
| wind / C_10min | median: 0.372 -> 0.422; n: 11 -> 13; p05: 0.224 -> 0.226; p95: 1.04 -> 1.24 |
| wind / C_chain | n: 18 -> 20; p05: 2.07 -> 2.16; p95: 7.2 -> 7.15 |

**Placebo-source map summary**

| row | changed (column: old -> new) |
|---|---|
| Hite estimate (same code; t/yr) | value: 20.68 -> 21.4 |
| Hite percentile among clean placebos | value: 79.7 -> 80.5 |
| Hite percentile among distance-matched placebos | value: 98 -> 96.9 |
| distance-matched clean nodes (median site distance within 30% of Hite's) | value: 100 -> 98 |
| distance-matched placebo 95th percentile | value: 17.46 -> 17.61 |
| distance-matched placebo median (t/yr) | value: 8.42 -> 8.69 |
| distance-matched share > 10 t/yr (%) | value: 34 -> 35.7 |
| distance-matched share > 5 t/yr (%) | value: 91 -> 92.9 |
| flagged nodes near Hite: median placebo (t/yr) | value: 9.17 -> 9.28 |
| placebo 95th percentile | value: 37.64 -> 37.51 |
| placebo median (t/yr) | value: 11.98 -> 12.03 |
| share of clean placebos > 10 t/yr (%) | value: 61.6 -> 64.6 |
| share of clean placebos > 5 t/yr (%) | value: 95.7 -> 95.9 |
| share of clean placebos >= Hite (%) | value: 20.3 -> 19.5 |

**Plume coverage: Hite-downwind hours in a plume, by month**

| row | changed (column: old -> new) |
|---|---|
| 2025, CM8-scaled wind (step 43 events) / 2025-01 | downwind_h: 79.4 -> 70.5 |
| 2025, CM8-scaled wind (step 43 events) / 2025-02 | downwind_h: 84.6 -> 73.1; frac: 0.0187 -> 0.0137; in_plume_h: 1.6 -> 1 |
| 2025, CM8-scaled wind (step 43 events) / 2025-03 | downwind_h: 162.1 -> 155.9 |
| 2025, CM8-scaled wind (step 43 events) / 2025-04 | downwind_h: 287.3 -> 270.2; frac: 0.0421 -> 0.0481; in_plume_h: 12.1 -> 13 |
| 2025, CM8-scaled wind (step 43 events) / 2025-05 | downwind_h: 258.8 -> 257.2; frac: 0.0254 -> 0.0266; in_plume_h: 6.6 -> 6.8 |
| 2025, CM8-scaled wind (step 43 events) / 2025-06 | downwind_h: 216.8 -> 213.8; frac: 0.0434 -> 0.0437; in_plume_h: 9.4 -> 9.3 |
| 2025, CM8-scaled wind (step 43 events) / 2025-07 | downwind_h: 223.2 -> 227.6; frac: 0.0665 -> 0.0784; in_plume_h: 14.8 -> 17.8 |
| 2025, CM8-scaled wind (step 43 events) / 2025-08 | downwind_h: 225.2 -> 227.6; frac: 0.0211 -> 0.0234; in_plume_h: 4.8 -> 5.3 |
| 2025, CM8-scaled wind (step 43 events) / 2025-09 | downwind_h: 194.4 -> 190.2; frac: 0.0467 -> 0.0798; in_plume_h: 9.1 -> 15.2 |
| 2025, CM8-scaled wind (step 43 events) / 2025-10 | downwind_h: 164.1 -> 163.8; frac: 0.0117 -> 0.0163; in_plume_h: 1.9 -> 2.7 |
| 2025, CM8-scaled wind (step 43 events) / 2025-11 | downwind_h: 192.2 -> 189.2; frac: 0.152 -> 0.162; in_plume_h: 29.2 -> 30.8 |
| 2025, CM8-scaled wind (step 43 events) / 2025-12 | downwind_h: 231.4 -> 228.2; frac: 0.0576 -> 0.0577; in_plume_h: 13.3 -> 13.2 |
| Q4 2025, Birch wind (step 20 events) / 2025-10 | downwind_h: 140 -> 163.4; frac: 0.0542 -> 0.0551; in_plume_h: 7.6 -> 9 |
| Q4 2025, Birch wind (step 20 events) / 2025-11 | downwind_h: 177.2 -> 192.5; frac: 0.113 -> 0.148; in_plume_h: 20 -> 28.6 |
| Q4 2025, Birch wind (step 20 events) / 2025-12 | downwind_h: 238.8 -> 247.7; frac: 0.105 -> 0.104; in_plume_h: 25.2 -> 25.7 |

**Q1 2026 (CCND Q1 2026 workbook)**

| row | changed (column: old -> new) |
|---|---|
| birch / ccnd_birch / all / Hite / CM1,CM2,CM7,CM8,CM10,BIRCH | ci_hi: 12 -> 12.2; ci_lo: 8.87 -> 8.88 |
| birch / ccnd_birch / transport / Hite / CM1,CM2,CM7,CM8,CM10,BIRCH | ci_hi: 18.4 -> 18.5; ci_lo: 13.1 -> 13.4 |
| birch / ccnd_birch_incl_CM6 / all / Hite / CM1,CM2,CM6,CM7,CM8,CM10,BIRCH | Q_tpy: 9.43 -> 9.54; ci_hi: 11.6 -> 11.8; ci_lo: 8.34 -> 8.43 |
| birch / ccnd_birch_incl_CM6 / transport / Hite / CM1,CM2,CM6,CM7,CM8,CM10,BIRCH | ci_hi: 17.8 -> 18; ci_lo: 11.4 -> 11.6 |
| birch / ccnd_only / all / Hite / CM1,CM2,CM7,CM8,CM10 | ci_hi: 12.7 -> 12.9; ci_lo: 9.16 -> 9.17 |
| birch / ccnd_only / transport / Hite / CM1,CM2,CM7,CM8,CM10 | ci_hi: 20.4 -> 20.5; ci_lo: 14.3 -> 14.6 |
| cm8 / ccnd_birch / all / Hite / CM1,CM2,CM7,CM8,CM10,BIRCH | Q_tpy: 13.9 -> 14.6; ci_hi: 15.9 -> 16.4; ci_lo: 12.1 -> 12.4 |
| cm8 / ccnd_birch / transport / Hite / CM1,CM2,CM7,CM8,CM10,BIRCH | ci_hi: 23.6 -> 24.2; ci_lo: 17 -> 17.1 |
| cm8 / ccnd_birch_incl_CM6 / all / Hite / CM1,CM2,CM6,CM7,CM8,CM10,BIRCH | Q_tpy: 13.4 -> 14.4; ci_hi: 15.6 -> 16.2; ci_lo: 11.7 -> 12 |
| cm8 / ccnd_birch_incl_CM6 / transport / Hite / CM1,CM2,CM6,CM7,CM8,CM10,BIRCH | ci_hi: 22.6 -> 23; ci_lo: 16.3 -> 16.4 |
| cm8 / ccnd_only / all / Hite / CM1,CM2,CM7,CM8,CM10 | Q_tpy: 14.4 -> 14.8; ci_hi: 16.5 -> 17; ci_lo: 12 -> 12.4 |
| cm8 / ccnd_only / transport / Hite / CM1,CM2,CM7,CM8,CM10 | ci_hi: 25.6 -> 26.8 |

**Quarterly H2S-rose peak direction per site (move search)**

| row | changed (column: old -> new) |
|---|---|
| CM10 / Q1_2024 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q1_2025 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q2_2024 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q2_2025 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q3_2024 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q3_2025 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q4_2024 | bearing_to_hite_repo: 235 -> 235.8 |
| CM10 / Q4_2025 | bearing_to_hite_repo: 235 -> 235.8 |
| CM2 / Q1_2024 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q1_2025 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q2_2024 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q2_2025 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q3_2024 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q3_2025 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q4_2024 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM2 / Q4_2025 | bearing_to_hite_repo: 5.4 -> 358.7 |
| CM9 / Q1_2024 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q1_2025 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q2_2024 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q2_2025 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q3_2024 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q3_2025 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q4_2024 | bearing_to_hite_repo: 12.1 -> 15.7 |
| CM9 / Q4_2025 | bearing_to_hite_repo: 12.1 -> 15.7 |

**Quarterly single-site Hite rate with each position (move search)**

| row | changed (column: old -> new) |
|---|---|
| CM10 / repo / Q1_2024 | Q_tpy: 3.08 -> 3.3 |
| CM10 / repo / Q1_2025 | Q_tpy: 7.42 -> 7.51; downwind_steps: 19 -> 18 |
| CM10 / repo / Q2_2024 | Q_tpy: 2.04 -> 2.27 |
| CM10 / repo / Q2_2025 | Q_tpy: 9.4 -> 10.2; downwind_steps: 48 -> 45 |
| CM10 / repo / Q3_2024 | Q_tpy: 11.3 -> 13.1 |
| CM10 / repo / Q3_2025 | Q_tpy: 18.5 -> 19.8; downwind_steps: 51 -> 48 |
| CM10 / repo / Q4_2024 | Q_tpy: 6.86 -> 7.14; downwind_steps: 28 -> 25 |
| CM10 / repo / Q4_2025 | Q_tpy: 15.5 -> 16.7; downwind_steps: 43 -> 41 |
| CM2 / repo / Q1_2024 | Q_tpy: 9.66 -> 10.8; downwind_steps: 78 -> 80 |
| CM2 / repo / Q1_2025 | Q_tpy: 6.29 -> 8.32; downwind_steps: 47 -> 45 |
| CM2 / repo / Q2_2024 | Q_tpy: 6.19 -> 6.58 |
| CM2 / repo / Q2_2025 | Q_tpy: 15.8 -> 17.1; downwind_steps: 77 -> 79 |
| CM2 / repo / Q3_2024 | Q_tpy: 22.9 -> 22.7; downwind_steps: 63 -> 62 |
| CM2 / repo / Q3_2025 | Q_tpy: 21.5 -> 25.6; downwind_steps: 80 -> 79 |
| CM2 / repo / Q4_2024 | Q_tpy: 21 -> 19.5; downwind_steps: 69 -> 67 |
| CM2 / repo / Q4_2025 | Q_tpy: 30.7 -> 34 |
| CM9 / repo / Q1_2024 | Q_tpy: 17.6 -> 14.6 |
| CM9 / repo / Q1_2025 | Q_tpy: 35.4 -> 36.8; downwind_steps: 42 -> 43 |
| CM9 / repo / Q2_2024 | Q_tpy: 5.72 -> 4.2; downwind_steps: 55 -> 57 |
| CM9 / repo / Q2_2025 | Q_tpy: 68.2 -> 53.9; downwind_steps: 73 -> 74 |
| CM9 / repo / Q3_2024 | Q_tpy: 34.2 -> 27.6 |
| CM9 / repo / Q3_2025 | Q_tpy: 75.2 -> 55.8; downwind_steps: 72 -> 71 |
| CM9 / repo / Q4_2024 | Q_tpy: 27.5 -> 22.7; downwind_steps: 73 -> 76 |
| CM9 / repo / Q4_2025 | Q_tpy: 118.5 -> 91; downwind_steps: 72 -> 74 |

**Residual grid scan, top nodes**

| row | changed (column: old -> new) |
|---|---|
| all | Q_tpy: 3.19 -> 1.55; dSSE: 86.8 -> 20.3; dSSE_rel: 0.00103 -> 0.000272 |
| all #10 | Q_tpy: 4.39 -> 4.52; dSSE: 3,168.5 -> 3,065.1; dSSE_rel: 0.0376 -> 0.041 |
| all #2 | Q_tpy: 3.52 -> 2.25; dSSE: 130.7 -> 53.2; dSSE_rel: 0.00155 -> 0.000712 |
| all #3 | Q_tpy: 1.8 -> 1.12; dSSE: 43.3 -> 16.7; dSSE_rel: 0.000514 -> 0.000224 |
| all #8 | Q_tpy: 2.33 -> 2.24; dSSE: 347.8 -> 296.4; dSSE_rel: 0.00413 -> 0.00397 |
| all #9 | Q_tpy: 4.69 -> 4.5; dSSE: 2,155.3 -> 1,903; dSSE_rel: 0.0256 -> 0.0255 |

**Same period, Q4 2025 - Q2 2026: mobile lab vs fixed monitors (Hite, t/yr)**

| row | changed (column: old -> new) |
|---|---|
| fixed: CCND + Birch network / zeros-retained ratio, site median, transport (step 61) / Birch / Q1_2026 / 6 sites | hi: 18.4 -> 18.5; lo: 13.1 -> 13.4 |
| fixed: CCND + Birch network / zeros-retained ratio, site median, transport / Birch / Q4_2025 / 9 sites | hi: 24 -> 25.7; lo: 14.9 -> 15.2 |
| fixed: CCND + Birch network / zeros-retained ratio, site median, transport / Birch / pooled_Q4_2025_Q2_2026 / 9 sites | hi: 24.5 -> 25.3; lo: 14.1 -> 14.7 |

**Site coordinates by source**

| row | changed (column: old -> new) |
|---|---|
| CM10 / CCND Summa Canister Q4 2025, Table 1, p. 9 (as relayed) | m_from_repo: 114.6 -> 0 |
| CM10 / CCND Trigger_CM2_20250721, site table p. 7 (as relayed) | m_from_repo: 0 -> 114.6 |
| CM10 / CCND public site table (ccnd-air.com GetCommunitySites), read 17 Dec 2026 | m_from_repo: 1.72 -> 116.3 |
| CM10 / R/config.R (repo, primary) | bearing_to_hite: 235 -> 235.8; km_to_hite: 1.98 -> 2.09 |
| CM2 / CCND Summa Canister Q4 2025, Table 1, p. 9 (as relayed) | m_from_repo: 180.7 -> 0 |
| CM2 / CCND Trigger_CM2_20250721, site table p. 7 (as relayed) | m_from_repo: 0 -> 180.7 |
| CM2 / CCND public site table (ccnd-air.com GetCommunitySites), read 17 Dec 2026 | m_from_repo: 177.2 -> 5.54 |
| CM2 / R/config.R (repo, primary) | bearing_to_hite: 5.39 -> 358.7; km_to_hite: 1.52 -> 1.54 |
| CM9 / CCND Summa Canister Q4 2025, Table 1, p. 9 (as relayed) | m_from_repo: 533 -> 0 |
| CM9 / CCND Trigger_CM2_20250721, site table p. 7 (as relayed) | m_from_repo: 533 -> 0 |
| CM9 / R/config.R (repo, primary) | bearing_to_hite: 12.1 -> 15.7; km_to_hite: 2.88 -> 2.37 |

**Site distances**

| row | changed (column: old -> new) |
|---|---|
| CM10 | bearing_to_Hite: 235 -> 235.8; dist_Hite_point_km: 1.98 -> 2.09; dist_Suncor_km: 2.03 -> 2.11 |
| CM2 | bearing_to_Hite: 5.39 -> 358.7; dist_Hite_point_km: 1.53 -> 1.55; dist_Suncor_km: 1.27 -> 1.15 |
| CM9 | bearing_to_Hite: 12.1 -> 15.7; dist_Hite_point_km: 2.89 -> 2.38; dist_Suncor_km: 2.55 -> 2.16 |

**Stable-class share of transport hours and signal (step 86)**

| row | changed (column: old -> new) |
|---|---|
| share of base-kernel predicted Hite signal (sum over sites) from E-F hours | value: 0.8 -> 0.795 |

**Step 100: cross-attribution (estimate per t/yr of the true single source)**

| row | changed (column: old -> new) |
|---|---|
| hypothetical_only_P3 / dir15 / 20 m / matched / NNLS | Hite: 0.331 -> 0.318; P66: 0.727 -> 0.681; Suncor: 0.536 -> 0.497; Suncor + P66: 1.26 -> 1.17 |
| hypothetical_only_P3 / dir15 / 20 m / repo / NNLS | Hite: 0.377 -> 0.373; P66: 0.809 -> 0.757; Suncor: 0.302 -> 0.289; Suncor + P66: 1.11 -> 1.04 |
| hypothetical_only_P3 / dir15 / 3 m / matched / NNLS | Hite: 0.331 -> 0.318; P66: 0.727 -> 0.681; Suncor: 0.536 -> 0.497; Suncor + P66: 1.26 -> 1.17 |
| hypothetical_only_P3 / dir15 / 3 m / repo / NNLS | Hite: 0.377 -> 0.373; P66: 0.809 -> 0.757; Suncor: 0.302 -> 0.289; Suncor + P66: 1.11 -> 1.04 |
| hypothetical_only_P3 / dir15_nospeed / 3 m / matched / NNLS | Hite: 0.33 -> 0.317; P66: 0.72 -> 0.669; Suncor: 0.53 -> 0.491; Suncor + P66: 1.24 -> 1.16 |
| hypothetical_only_P3 / dir15_nospeed / 3 m / repo / NNLS | Hite: 0.375 -> 0.373; P66: 0.802 -> 0.746; Suncor: 0.298 -> 0.284; Suncor + P66: 1.1 -> 1.03 |
| hypothetical_only_P3 / dir15_nospeed / 3 m / repo / zeros-retained | Suncor: 0.579 -> 0.577 |
| hypothetical_only_P3 / dir30 / 3 m / matched / NNLS | Hite: 0.333 -> 0.32; P66: 0.617 -> 0.566; Suncor: 0.565 -> 0.529; Suncor + P66: 1.18 -> 1.1 |
| hypothetical_only_P3 / dir30 / 3 m / repo / NNLS | Hite: 0.381 -> 0.379; P66: 0.709 -> 0.647; Suncor: 0.304 -> 0.295; Suncor + P66: 1.02 -> 0.949 |
| hypothetical_only_P3 / dir30 / 3 m / repo / zeros-retained | Suncor: 0.548 -> 0.542 |
| hypothetical_only_P3 / perfect / 3 m / matched / NNLS | Hite: 0.316 -> 0.306; P66: 0.886 -> 0.839; Suncor: 0.465 -> 0.438; Suncor + P66: 1.35 -> 1.27 |
| hypothetical_only_P3 / perfect / 3 m / repo / NNLS | P66: 0.959 -> 0.907; Suncor: 0.265 -> 0.258; Suncor + P66: 1.22 -> 1.16 |
| hypothetical_only_P3 / perfect / 3 m / repo / zeros-retained | P66: 1.54 -> 1.53 |
| hypothetical_only_P3 / speed_only / 3 m / matched / NNLS | Hite: 0.316 -> 0.309; P66: 0.902 -> 0.854; Suncor: 0.471 -> 0.442; Suncor + P66: 1.37 -> 1.29 |
| hypothetical_only_P3 / speed_only / 3 m / repo / NNLS | Hite: 0.355 -> 0.357; P66: 0.972 -> 0.921; Suncor: 0.27 -> 0.261; Suncor + P66: 1.24 -> 1.18 |
| hypothetical_only_P3 / speed_only / 3 m / repo / zeros-retained | Suncor: 0.58 -> 0.576 |
| only_H20 / dir15 / 20 m / matched / NNLS | Hite: 0.393 -> 0.387; P66: 0.0523 -> 0.0505; Suncor: 0.287 -> 0.262; Suncor + P66: 0.339 -> 0.308 |
| only_H20 / dir15 / 20 m / matched / zeros-retained | Hite: 0.787 -> 0.772; Suncor: 0.329 -> 0.32 |
| only_H20 / dir15 / 20 m / repo / NNLS | Hite: 0.418 -> 0.419; P66: 0.113 -> 0.103; Suncor: 0.116 -> 0.105; Suncor + P66: 0.23 -> 0.207 |
| only_H20 / dir15 / 20 m / repo / zeros-retained | Hite: 0.779 -> 0.768; Suncor: 0.207 -> 0.195 |
| only_H20 / dir15 / 3 m / matched / NNLS | Hite: 0.393 -> 0.387; P66: 0.0523 -> 0.0505; Suncor: 0.287 -> 0.262; Suncor + P66: 0.339 -> 0.308 |
| only_H20 / dir15 / 3 m / matched / zeros-retained | Hite: 0.787 -> 0.772; Suncor: 0.329 -> 0.32 |
| only_H20 / dir15 / 3 m / repo / NNLS | Hite: 0.418 -> 0.419; P66: 0.113 -> 0.103; Suncor: 0.116 -> 0.105; Suncor + P66: 0.23 -> 0.207 |
| only_H20 / dir15 / 3 m / repo / zeros-retained | Hite: 0.779 -> 0.768; Suncor: 0.207 -> 0.195 |
| only_H20 / dir15_nospeed / 3 m / matched / NNLS | Hite: 0.386 -> 0.372; P66: 0.0544 -> 0.0503; Suncor: 0.277 -> 0.257; Suncor + P66: 0.331 -> 0.304 |
| only_H20 / dir15_nospeed / 3 m / matched / zeros-retained | Hite: 0.746 -> 0.73; Suncor + P66: 0.258 -> 0.257 |
| only_H20 / dir15_nospeed / 3 m / repo / NNLS | Hite: 0.41 -> 0.403; P66: 0.114 -> 0.102; Suncor: 0.113 -> 0.102; Suncor + P66: 0.227 -> 0.204 |
| only_H20 / dir15_nospeed / 3 m / repo / zeros-retained | Hite: 0.753 -> 0.741; Suncor: 0.202 -> 0.19 |
| only_H20 / dir30 / 3 m / matched / NNLS | Hite: 0.277 -> 0.273; P66: 0.0921 -> 0.0848; Suncor: 0.345 -> 0.313; Suncor + P66: 0.432 -> 0.396 |
| only_H20 / dir30 / 3 m / matched / zeros-retained | Hite: 0.61 -> 0.612; Suncor: 0.328 -> 0.31; Suncor + P66: 0.293 -> 0.292 |
| only_H20 / dir30 / 3 m / repo / NNLS | Hite: 0.304 -> 0.31; P66: 0.157 -> 0.139; Suncor: 0.158 -> 0.151; Suncor + P66: 0.316 -> 0.288 |
| only_H20 / dir30 / 3 m / repo / zeros-retained | P66: 0.303 -> 0.304; Suncor: 0.214 -> 0.202 |
| only_H20 / perfect / 3 m / matched / NNLS | Hite: 0.558 -> 0.55; P66: 0.0535 -> 0.0472; Suncor: 0.183 -> 0.169; Suncor + P66: 0.239 -> 0.218 |
| only_H20 / perfect / 3 m / matched / zeros-retained | Hite: 0.885 -> 0.875; Suncor: 0.255 -> 0.254; Suncor + P66: 0.216 -> 0.215 |
| only_H20 / perfect / 3 m / repo / NNLS | Hite: 0.574 -> 0.573; P66: 0.0953 -> 0.0817; Suncor: 0.0722 -> 0.0686; Suncor + P66: 0.166 -> 0.15 |
| only_H20 / perfect / 3 m / repo / zeros-retained | Hite: 0.873 -> 0.864; Suncor: 0.187 -> 0.183 |
| only_H20 / speed_only / 3 m / matched / NNLS | Hite: 0.582 -> 0.568; P66: 0.0536 -> 0.0462; Suncor: 0.185 -> 0.174; Suncor + P66: 0.241 -> 0.219 |
| only_H20 / speed_only / 3 m / matched / zeros-retained | Hite: 0.921 -> 0.906; Suncor + P66: 0.222 -> 0.218 |
| only_H20 / speed_only / 3 m / repo / NNLS | Hite: 0.6 -> 0.59; P66: 0.095 -> 0.0815; Suncor: 0.0725 -> 0.0692; Suncor + P66: 0.167 -> 0.15 |
| only_H20 / speed_only / 3 m / repo / zeros-retained | Hite: 0.894 -> 0.897; Suncor: 0.188 -> 0.181 |
| only_S7 / dir15 / 20 m / matched / NNLS | Hite: 0.236 -> 0.242; P66: 0.294 -> 0.251; Suncor: 0.635 -> 0.647; Suncor + P66: 0.929 -> 0.892 |
| only_S7 / dir15 / 20 m / matched / zeros-retained | Suncor: 0.649 -> 0.648; Suncor + P66: 0.659 -> 0.654 |
| only_S7 / dir15 / 20 m / repo / NNLS | Hite: 0.292 -> 0.315; P66: 0.405 -> 0.36; Suncor: 0.323 -> 0.332; Suncor + P66: 0.729 -> 0.694 |
| only_S7 / dir15 / 20 m / repo / zeros-retained | Suncor + P66: 0.678 -> 0.671 |
| only_S7 / dir15 / 3 m / matched / NNLS | Hite: 0.245 -> 0.256; P66: 0.297 -> 0.253; Suncor: 0.672 -> 0.703; Suncor + P66: 0.969 -> 0.95 |
| only_S7 / dir15 / 3 m / repo / NNLS | Hite: 0.303 -> 0.335; P66: 0.415 -> 0.373; Suncor: 0.34 -> 0.354; Suncor + P66: 0.756 -> 0.731 |
| only_S7 / dir15 / 3 m / repo / zeros-retained | Suncor + P66: 0.696 -> 0.693 |
| only_S7 / dir15_nospeed / 3 m / matched / NNLS | Hite: 0.24 -> 0.254; P66: 0.291 -> 0.249; Suncor: 0.648 -> 0.68; Suncor + P66: 0.941 -> 0.924 |
| only_S7 / dir15_nospeed / 3 m / repo / NNLS | Hite: 0.297 -> 0.329; P66: 0.406 -> 0.366; Suncor: 0.328 -> 0.342; Suncor + P66: 0.736 -> 0.713 |
| only_S7 / dir15_nospeed / 3 m / repo / zeros-retained | Suncor + P66: 0.686 -> 0.681 |
| only_S7 / dir30 / 3 m / matched / NNLS | Hite: 0.261 -> 0.275; P66: 0.313 -> 0.271; Suncor: 0.541 -> 0.571; Suncor + P66: 0.851 -> 0.841 |
| only_S7 / dir30 / 3 m / matched / zeros-retained | Suncor + P66: 0.623 -> 0.621 |
| only_S7 / dir30 / 3 m / repo / NNLS | Hite: 0.306 -> 0.339; P66: 0.409 -> 0.373; Suncor: 0.27 -> 0.285; Suncor + P66: 0.678 -> 0.654 |
| only_S7 / dir30 / 3 m / repo / zeros-retained | Hite: 1.01 -> 1.02; Suncor + P66: 0.637 -> 0.643 |
| only_S7 / perfect / 3 m / matched / NNLS | Hite: 0.198 -> 0.211; P66: 0.244 -> 0.21; Suncor: 0.767 -> 0.781; Suncor + P66: 1.01 -> 0.988 |
| only_S7 / perfect / 3 m / matched / zeros-retained | Suncor + P66: 0.669 -> 0.665 |
| only_S7 / perfect / 3 m / repo / NNLS | Hite: 0.264 -> 0.298; P66: 0.376 -> 0.345; Suncor: 0.395 -> 0.398; Suncor + P66: 0.77 -> 0.742 |
| only_S7 / perfect / 3 m / repo / zeros-retained | Suncor + P66: 0.697 -> 0.687 |
| only_S7 / speed_only / 3 m / matched / NNLS | Hite: 0.202 -> 0.214; P66: 0.244 -> 0.211; Suncor: 0.793 -> 0.806; Suncor + P66: 1.04 -> 1.02 |
| only_S7 / speed_only / 3 m / matched / zeros-retained | Suncor + P66: 0.697 -> 0.691 |
| only_S7 / speed_only / 3 m / repo / NNLS | Hite: 0.269 -> 0.304; P66: 0.382 -> 0.35; Suncor: 0.407 -> 0.411; Suncor + P66: 0.789 -> 0.762 |
| only_S7 / speed_only / 3 m / repo / zeros-retained | Suncor + P66: 0.723 -> 0.713 |

**Step 100: dominant source identified**

| row | changed (column: old -> new) |
|---|---|
| H20_S7_P0 / dir15 / 20 m / matched / NNLS / Hite | share_correct: 0.433 -> 0.5 |
| H20_S7_P0 / dir15_nospeed / 3 m / matched / NNLS / Hite | share_correct: 0.333 -> 0.4 |
| H5_S20_P0 / dir15 / 20 m / repo / NNLS / Suncor | share_correct: 0.5 -> 0.167 |
| H5_S20_P0 / dir15 / 3 m / repo / NNLS / Suncor | share_correct: 0.533 -> 0.267 |
| H5_S20_P0 / dir15_nospeed / 3 m / repo / NNLS / Suncor | share_correct: 0.6 -> 0.233 |
| H5_S20_P0 / speed_only / 3 m / matched / zeros-retained / Suncor | share_correct: 0.6 -> 0.567 |
| hypothetical_H20_S7_P3 / dir15 / 20 m / matched / NNLS / Hite | share_correct: 0.4 -> 0.5 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / matched / NNLS / Hite | share_correct: 0.3 -> 0.4 |
| hypothetical_H20_S7_P3 / dir15_nospeed / 3 m / matched / NNLS / Hite | share_correct: 0.233 -> 0.3 |
| hypothetical_only_P3 / dir30 / 3 m / matched / NNLS / P66 | share_correct: 0.933 -> 0.867 |
| only_H20 / dir15 / 20 m / matched / NNLS / Hite | share_correct: 0.967 -> 1 |
| only_H20 / dir15 / 3 m / matched / NNLS / Hite | share_correct: 0.967 -> 1 |
| only_H20 / dir15_nospeed / 3 m / matched / NNLS / Hite | share_correct: 0.967 -> 1 |
| only_H20 / dir30 / 3 m / matched / NNLS / Hite | share_correct: 0.0667 -> 0.2 |
| only_S7 / dir15 / 3 m / repo / NNLS / Suncor | share_correct: 0 -> 0.167 |
| only_S7 / dir15_nospeed / 3 m / repo / NNLS / Suncor | share_correct: 0 -> 0.0667 |
| only_S7 / perfect / 3 m / repo / NNLS / Suncor | share_correct: 0.867 -> 1 |
| only_S7 / speed_only / 3 m / repo / NNLS / Suncor | share_correct: 0.867 -> 1 |

**Step 100: known-source H2S simulation, summary (repo geometry, 3 m Suncor truth)**

| row | changed (column: old -> new) |
|---|---|
| H20_S7_P0 / dir15 / 3 m / repo / NNLS / Hite | est_median: 9.2 -> 9.39; est_p05: 8.1 -> 8.54; est_p95: 11.5 -> 10.7; ratio_median: 0.46 -> 0.47; within_50pct: 0.2 -> 0.233 |
| H20_S7_P0 / dir15 / 3 m / repo / NNLS / P66 | est_median: 3.53 -> 3.24; est_p05: 3.25 -> 2.94; est_p95: 3.96 -> 3.56 |
| H20_S7_P0 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 3.85 -> 3.76; est_p05: 3.56 -> 3.5; est_p95: 4.36 -> 4.19; ratio_median: 0.55 -> 0.538; within_50pct: 0.967 -> 0.933 |
| H20_S7_P0 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 7.4 -> 7; est_p05: 6.95 -> 6.54; est_p95: 8.03 -> 7.55; ratio_median: 1.06 -> 1 |
| H20_S7_P0 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 5 -> 5.03; est_p05: 15.3 -> 15.6; ratio_median: 0.88 -> 0.878 |
| H20_S7_P0 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.87 -> 1.92 |
| H20_S7_P0 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.62 -> 1.64; est_p05: 5 -> 5.02 |
| H20_S7_P0 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.28 -> 1.27; est_median: 6.93 -> 6.67; est_p05: 6.13 -> 5.93; est_p95: 7.41 -> 7.35; ratio_median: 0.99 -> 0.953 |
| H20_S7_P0 / dir30 / 3 m / repo / NNLS / Hite | est_median: 7.04 -> 7.33; est_p05: 6.2 -> 6.65; est_p95: 8.6 -> 8.32; ratio_median: 0.352 -> 0.366 |
| H20_S7_P0 / dir30 / 3 m / repo / NNLS / P66 | est_median: 4.3 -> 3.92; est_p05: 3.94 -> 3.57; est_p95: 4.71 -> 4.24 |
| H20_S7_P0 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 4.2 -> 4.16; est_p05: 3.52 -> 3.54; est_p95: 4.71 -> 4.52; ratio_median: 0.601 -> 0.594 |
| H20_S7_P0 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_median: 8.57 -> 8.05; est_p05: 7.69 -> 7.27; est_p95: 9.38 -> 8.68; ratio_median: 1.22 -> 1.15 |
| H20_S7_P0 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 4.25 -> 4.46; coverage: 0.0667 -> 0.0333; est_p05: 12.7 -> 12.6; ratio_median: 0.725 -> 0.726 |
| H20_S7_P0 / dir30 / 3 m / repo / zeros-retained / P66 | ci_width_median: 2.13 -> 2.14; est_median: 7.68 -> 7.71; est_p95: 8.6 -> 8.61 |
| H20_S7_P0 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.52 -> 1.54; est_median: 5.21 -> 5.18; est_p05: 4.31 -> 4.27; ratio_median: 0.745 -> 0.74 |
| H20_S7_P0 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.37 -> 1.4; est_median: 6.97 -> 6.79; est_p05: 6.23 -> 6.16; est_p95: 7.54 -> 7.45; ratio_median: 0.996 -> 0.97 |
| H20_S7_P0 / perfect / 3 m / repo / NNLS / Hite | est_median: 12 -> 12.2; est_p95: 13.7 -> 13.2; ratio_median: 0.602 -> 0.611 |
| H20_S7_P0 / perfect / 3 m / repo / NNLS / P66 | est_median: 2.92 -> 2.63; est_p05: 2.74 -> 2.47; est_p95: 3.1 -> 2.77 |
| H20_S7_P0 / perfect / 3 m / repo / NNLS / Suncor | est_median: 3.36 -> 3.37; est_p05: 3.25 -> 3.28; est_p95: 3.49 -> 3.5; ratio_median: 0.48 -> 0.482; within_50pct: 0.0333 -> 0.0667 |
| H20_S7_P0 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 6.27 -> 6; est_p05: 6.11 -> 5.84; est_p95: 6.52 -> 6.22; ratio_median: 0.896 -> 0.857 |
| H20_S7_P0 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 4.3 -> 4.51; est_median: 19.1 -> 19.2; est_p95: 20.5 -> 20.4; ratio_median: 0.953 -> 0.96 |
| H20_S7_P0 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.34 -> 1.37 |
| H20_S7_P0 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.23 -> 1.28; coverage: 0.0333 -> 0.0667 |
| H20_S7_P0 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.967 -> 0.874; coverage: 0.133 -> 0.0333; est_median: 6.08 -> 5.88; est_p05: 5.49 -> 5.37; est_p95: 6.79 -> 6.45; ratio_median: 0.869 -> 0.84 |
| H20_S7_P0 / speed_only / 3 m / repo / NNLS / Hite | est_p05: 11.5 -> 11.6; est_p95: 14.1 -> 13.4 |
| H20_S7_P0 / speed_only / 3 m / repo / NNLS / P66 | est_median: 2.96 -> 2.66; est_p05: 2.78 -> 2.49; est_p95: 3.12 -> 2.84 |
| H20_S7_P0 / speed_only / 3 m / repo / NNLS / Suncor | est_p05: 3.35 -> 3.32; est_p95: 3.62 -> 3.65; ratio_median: 0.494 -> 0.495 |
| H20_S7_P0 / speed_only / 3 m / repo / NNLS / Suncor + P66 | est_median: 6.41 -> 6.14; est_p05: 6.21 -> 5.92; est_p95: 6.74 -> 6.45; ratio_median: 0.916 -> 0.877 |
| H20_S7_P0 / speed_only / 3 m / repo / zeros-retained / Hite | ci_width_median: 5.06 -> 5.16; est_median: 19.8 -> 19.9; est_p05: 17.6 -> 17.7; est_p95: 21.6 -> 21.4; ratio_median: 0.992 -> 0.996 |
| H20_S7_P0 / speed_only / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.36 -> 1.39 |
| H20_S7_P0 / speed_only / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.985 -> 0.91; coverage: 0.2 -> 0.1; est_median: 6.25 -> 6.06; est_p05: 5.51 -> 5.34; est_p95: 6.85 -> 6.6; ratio_median: 0.893 -> 0.866 |
| H5_S20_P0 / dir15 / 3 m / repo / NNLS / Hite | est_median: 6.04 -> 6.75; est_p05: 5.63 -> 6.42; est_p95: 6.5 -> 7.15; ratio_median: 1.21 -> 1.35 |
| H5_S20_P0 / dir15 / 3 m / repo / NNLS / P66 | est_median: 5.99 -> 5.55; est_p05: 5.72 -> 5.28; est_p95: 6.58 -> 6.03 |
| H5_S20_P0 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 6.27 -> 6.55; est_p05: 6.02 -> 6.29; est_p95: 6.56 -> 6.89; ratio_median: 0.314 -> 0.328 |
| H5_S20_P0 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 12.3 -> 12.1; est_p05: 11.8 -> 11.7; est_p95: 12.9 -> 12.7; ratio_median: 0.617 -> 0.606 |
| H5_S20_P0 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 3.64 -> 3.69; est_median: 14.1 -> 14.7; est_p05: 12.7 -> 13.1; est_p95: 15.6 -> 16.3; ratio_median: 2.82 -> 2.94 |
| H5_S20_P0 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.88 -> 1.87; est_median: 9.67 -> 9.63; est_p05: 9.02 -> 8.99 |
| H5_S20_P0 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.3 -> 1.26; est_median: 6.89 -> 6.9; est_p05: 6.27 -> 6.23; est_p95: 7.3 -> 7.32 |
| H5_S20_P0 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.24 -> 1.3 |
| H5_S20_P0 / dir30 / 3 m / repo / NNLS / Hite | est_median: 5.68 -> 6.44; est_p05: 5.3 -> 6.03; est_p95: 6.08 -> 6.88; ratio_median: 1.14 -> 1.29 |
| H5_S20_P0 / dir30 / 3 m / repo / NNLS / P66 | est_median: 5.91 -> 5.54; est_p05: 5.55 -> 5.16; est_p95: 6.59 -> 6.13 |
| H5_S20_P0 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 4.94 -> 5.2; est_p05: 4.53 -> 4.85; est_p95: 5.29 -> 5.6; ratio_median: 0.247 -> 0.26 |
| H5_S20_P0 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_p95: 11.6 -> 11.5; ratio_median: 0.543 -> 0.537 |
| H5_S20_P0 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 3.28 -> 3.4; est_median: 12.8 -> 13.6; est_p05: 11.3 -> 12.1; est_p95: 14.4 -> 15.4; ratio_median: 2.56 -> 2.73 |
| H5_S20_P0 / dir30 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.94 -> 1.96; est_median: 9.32 -> 9.29; est_p95: 10.1 -> 10 |
| H5_S20_P0 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.1 -> 1.08; est_median: 5.26 -> 5.24; est_p05: 4.69 -> 4.67; est_p95: 5.65 -> 5.63; ratio_median: 0.263 -> 0.262 |
| H5_S20_P0 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.2 -> 1.24 |
| H5_S20_P0 / perfect / 3 m / repo / NNLS / Hite | est_median: 6.07 -> 6.75; est_p05: 5.78 -> 6.42; est_p95: 6.45 -> 6.99; ratio_median: 1.21 -> 1.35 |
| H5_S20_P0 / perfect / 3 m / repo / NNLS / P66 | est_median: 5.24 -> 4.94; est_p05: 5.07 -> 4.79; est_p95: 5.4 -> 5.08 |
| H5_S20_P0 / perfect / 3 m / repo / NNLS / Suncor | est_median: 7.19 -> 7.31; est_p05: 7.13 -> 7.25; est_p95: 7.26 -> 7.38; ratio_median: 0.36 -> 0.365 |
| H5_S20_P0 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 12.4 -> 12.2; est_p05: 12.2 -> 12.1; est_p95: 12.7 -> 12.5; ratio_median: 0.62 -> 0.611 |
| H5_S20_P0 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 2.9 -> 3.08; est_median: 13.6 -> 13.7; est_p05: 11.8 -> 12.1; est_p95: 14.2 -> 14.4; ratio_median: 2.73 -> 2.74 |
| H5_S20_P0 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.37 -> 1.36; est_median: 8.52 -> 8.48; est_p95: 9.1 -> 9.03 |
| H5_S20_P0 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.36 -> 1.34; est_median: 8.67 -> 8.71; est_p05: 8.05 -> 8.07; ratio_median: 0.434 -> 0.436 |
| H5_S20_P0 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.996 -> 0.91 |
| H5_S20_P0 / speed_only / 3 m / repo / NNLS / Hite | est_median: 6.25 -> 6.93; est_p05: 5.96 -> 6.59; est_p95: 6.6 -> 7.23; ratio_median: 1.25 -> 1.38 |
| H5_S20_P0 / speed_only / 3 m / repo / NNLS / P66 | est_median: 5.34 -> 5.05; est_p05: 5.12 -> 4.82; est_p95: 5.63 -> 5.32 |
| H5_S20_P0 / speed_only / 3 m / repo / NNLS / Suncor | est_median: 7.49 -> 7.62; est_p05: 7.18 -> 7.26; est_p95: 7.7 -> 7.78; ratio_median: 0.374 -> 0.381 |
| H5_S20_P0 / speed_only / 3 m / repo / NNLS / Suncor + P66 | est_median: 12.8 -> 12.6; est_p05: 12.4 -> 12.2; est_p95: 13.4 -> 13.1; ratio_median: 0.641 -> 0.63 |
| H5_S20_P0 / speed_only / 3 m / repo / zeros-retained / Hite | ci_width_median: 3.24 -> 3.28; est_median: 14 -> 14.2; est_p05: 12 -> 12.2; est_p95: 14.9 -> 15; ratio_median: 2.8 -> 2.84 |
| H5_S20_P0 / speed_only / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.43 -> 1.47; est_p05: 7.97 -> 7.96; est_p95: 9.41 -> 9.37 |
| H5_S20_P0 / speed_only / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.62 -> 1.61; est_median: 9.07 -> 9.1; est_p05: 8.36 -> 8.33; ratio_median: 0.454 -> 0.455 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / NNLS / Hite | est_median: 9.21 -> 9.39; est_p05: 8.1 -> 8.54; est_p95: 11.5 -> 10.7; ratio_median: 0.46 -> 0.47; within_50pct: 0.2 -> 0.233 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / NNLS / P66 | est_median: 4.35 -> 4.06; est_p05: 3.97 -> 3.68; est_p95: 4.72 -> 4.36; ratio_median: 1.45 -> 1.36; within_50pct: 0.767 -> 0.967 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 4.02 -> 3.91; est_p05: 3.71 -> 3.63; est_p95: 4.49 -> 4.3; ratio_median: 0.574 -> 0.558 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 8.37 -> 7.97; est_p05: 7.91 -> 7.54; est_p95: 8.95 -> 8.47; ratio_median: 0.837 -> 0.797 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 5.23 -> 5.26; est_median: 17.9 -> 17.8; est_p05: 15.4 -> 15.9 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.86 -> 1.92 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.62 -> 1.6; coverage: 0.467 -> 0.4; est_p05: 5.29 -> 5.31 |
| hypothetical_H20_S7_P3 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | est_median: 7.62 -> 7.44; est_p05: 6.88 -> 6.65; est_p95: 8.12 -> 8.07; ratio_median: 0.762 -> 0.744 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / NNLS / Hite | est_median: 7.09 -> 7.38; est_p05: 6.26 -> 6.71; est_p95: 8.65 -> 8.37; ratio_median: 0.355 -> 0.369 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / NNLS / P66 | est_median: 4.8 -> 4.4; est_p05: 4.4 -> 4.08; est_p95: 5.18 -> 4.71; ratio_median: 1.6 -> 1.47; within_50pct: 0.233 -> 0.667 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 4.36 -> 4.33; est_p05: 3.7 -> 3.71; est_p95: 4.88 -> 4.66; ratio_median: 0.624 -> 0.619; within_50pct: 1 -> 0.967 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_median: 9.19 -> 8.71; est_p05: 8.3 -> 7.88; est_p95: 10 -> 9.32; ratio_median: 0.919 -> 0.871 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 4.48 -> 4.59; coverage: 0.167 -> 0.2 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / zeros-retained / P66 | ci_width_median: 2.2 -> 2.24; est_p05: 7.6 -> 7.56 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.52 -> 1.51; coverage: 0.0333 -> 0; est_median: 5.42 -> 5.37; est_p05: 4.54 -> 4.5; ratio_median: 0.775 -> 0.767 |
| hypothetical_H20_S7_P3 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.34 -> 1.41; est_median: 7.54 -> 7.31; est_p05: 6.72 -> 6.67; est_p95: 8.05 -> 7.95; ratio_median: 0.754 -> 0.731 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / NNLS / Hite | est_median: 12 -> 12.2; est_p95: 13.6 -> 13.2; ratio_median: 0.6 -> 0.61 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / NNLS / P66 | est_median: 4.18 -> 3.91; est_p05: 4 -> 3.75; est_p95: 4.35 -> 4.06; ratio_median: 1.39 -> 1.3; within_50pct: 0.967 -> 1 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / NNLS / Suncor | est_median: 3.41 -> 3.42; est_p05: 3.3 -> 3.33; est_p95: 3.55 -> 3.54; ratio_median: 0.488 -> 0.489; within_50pct: 0.167 -> 0.233 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 7.57 -> 7.32; est_p05: 7.43 -> 7.18; est_p95: 7.85 -> 7.57; ratio_median: 0.757 -> 0.732 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 4.46 -> 4.64; est_median: 19.2 -> 19.3; est_p05: 17.2 -> 17.3; ratio_median: 0.96 -> 0.966 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.31 -> 1.33; est_p05: 6.44 -> 6.43 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.27 -> 1.26; coverage: 0.133 -> 0.1 |
| hypothetical_H20_S7_P3 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.92 -> 0.821; est_median: 6.91 -> 6.76; est_p05: 6.32 -> 6.14; est_p95: 7.39 -> 7.1; ratio_median: 0.691 -> 0.676 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / NNLS / Hite | est_p95: 14.1 -> 13.4 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / NNLS / P66 | est_median: 4.28 -> 4.01; est_p05: 4.09 -> 3.83; est_p95: 4.46 -> 4.21; ratio_median: 1.43 -> 1.34; within_50pct: 0.967 -> 1 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / NNLS / Suncor | est_median: 3.52 -> 3.53; est_p05: 3.41 -> 3.38; est_p95: 3.7 -> 3.71; ratio_median: 0.503 -> 0.504 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / NNLS / Suncor + P66 | est_median: 7.78 -> 7.53; est_p05: 7.55 -> 7.28; est_p95: 8.15 -> 7.86; ratio_median: 0.778 -> 0.753 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / zeros-retained / Hite | ci_width_median: 5.12 -> 5.15; coverage: 0.933 -> 0.967; est_p05: 17.7 -> 17.8; est_p95: 21.8 -> 21.6; ratio_median: 0.998 -> 1 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.34 -> 1.37; est_p05: 6.54 -> 6.49 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.37 -> 1.35; coverage: 0.367 -> 0.267 |
| hypothetical_H20_S7_P3 / speed_only / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.993 -> 0.924; est_median: 7.11 -> 6.99; est_p05: 6.42 -> 6.25; est_p95: 7.49 -> 7.29; ratio_median: 0.711 -> 0.699 |
| hypothetical_only_P3 / dir15 / 3 m / repo / NNLS / Hite | est_median: 1.13 -> 1.12; est_p05: 1.01 -> 0.996; est_p95: 1.24 -> 1.23 |
| hypothetical_only_P3 / dir15 / 3 m / repo / NNLS / P66 | est_median: 2.43 -> 2.27; est_p05: 2.19 -> 2.05; est_p95: 2.67 -> 2.48; ratio_median: 0.809 -> 0.757 |
| hypothetical_only_P3 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 0.907 -> 0.868; est_p05: 0.794 -> 0.77; est_p95: 0.954 -> 0.91 |
| hypothetical_only_P3 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 3.34 -> 3.13; est_p05: 3.06 -> 2.84; est_p95: 3.59 -> 3.37; ratio_median: 1.11 -> 1.04 |
| hypothetical_only_P3 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.57 -> 1.67 |
| hypothetical_only_P3 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.01 -> 1 |
| hypothetical_only_P3 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.496 -> 0.501; est_p05: 1.56 -> 1.5 |
| hypothetical_only_P3 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.707 -> 0.693; est_p05: 3.04 -> 3.01 |
| hypothetical_only_P3 / dir30 / 3 m / repo / NNLS / Hite | est_p05: 1.04 -> 1.03 |
| hypothetical_only_P3 / dir30 / 3 m / repo / NNLS / P66 | est_median: 2.13 -> 1.94; est_p05: 1.91 -> 1.77; est_p95: 2.31 -> 2.13; ratio_median: 0.709 -> 0.648 |
| hypothetical_only_P3 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 0.911 -> 0.886; est_p05: 0.839 -> 0.816; est_p95: 0.981 -> 0.957 |
| hypothetical_only_P3 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_median: 3.06 -> 2.85; est_p05: 2.8 -> 2.6; est_p95: 3.26 -> 3.06; ratio_median: 1.02 -> 0.949 |
| hypothetical_only_P3 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.61 -> 1.64 |
| hypothetical_only_P3 / dir30 / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.966 -> 0.977 |
| hypothetical_only_P3 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.437 -> 0.434; est_median: 1.64 -> 1.63 |
| hypothetical_only_P3 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.748 -> 0.729; coverage: 0.3 -> 0.267; est_p05: 2.87 -> 2.83 |
| hypothetical_only_P3 / perfect / 3 m / repo / NNLS / Hite | est_p05: 0.948 -> 0.938 |
| hypothetical_only_P3 / perfect / 3 m / repo / NNLS / P66 | est_median: 2.88 -> 2.72; est_p05: 2.67 -> 2.54; est_p95: 3.06 -> 2.88; ratio_median: 0.959 -> 0.907 |
| hypothetical_only_P3 / perfect / 3 m / repo / NNLS / Suncor | est_median: 0.795 -> 0.774; est_p05: 0.729 -> 0.706; est_p95: 0.842 -> 0.82 |
| hypothetical_only_P3 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 3.66 -> 3.48; est_p05: 3.45 -> 3.29; est_p95: 3.88 -> 3.68; ratio_median: 1.22 -> 1.16 |
| hypothetical_only_P3 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.54 -> 1.63 |
| hypothetical_only_P3 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.848 -> 0.896; est_median: 4.61 -> 4.59; ratio_median: 1.54 -> 1.53 |
| hypothetical_only_P3 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.485 -> 0.496; est_p05: 1.53 -> 1.5 |
| hypothetical_only_P3 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.675 -> 0.646; est_p05: 3.16 -> 3.13 |
| only_H20 / dir15 / 3 m / repo / NNLS / Hite | est_median: 8.36 -> 8.38; est_p05: 7.38 -> 7.48; est_p95: 10.7 -> 9.75; ratio_median: 0.418 -> 0.419; within_50pct: 0.1 -> 0.0333 |
| only_H20 / dir15 / 3 m / repo / NNLS / P66 | est_median: 2.27 -> 2.06; est_p05: 2 -> 1.8; est_p95: 2.67 -> 2.34 |
| only_H20 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 2.32 -> 2.09; est_p05: 2.03 -> 1.85; est_p95: 2.88 -> 2.55 |
| only_H20 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 4.6 -> 4.14; est_p05: 4.16 -> 3.71; est_p95: 5.2 -> 4.73 |
| only_H20 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 4.52 -> 4.71; est_median: 15.6 -> 15.4; ratio_median: 0.779 -> 0.768 |
| only_H20 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.56 -> 1.67 |
| only_H20 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.36 -> 1.34; est_median: 4.14 -> 3.9; est_p05: 3.43 -> 3.27; est_p95: 4.7 -> 4.58 |
| only_H20 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.31 -> 1.34 |
| only_H20 / dir30 / 3 m / repo / NNLS / Hite | est_median: 6.08 -> 6.2; est_p05: 5.31 -> 5.49; est_p95: 7.6 -> 7.2; ratio_median: 0.304 -> 0.31 |
| only_H20 / dir30 / 3 m / repo / NNLS / P66 | est_median: 3.14 -> 2.78; est_p05: 2.77 -> 2.44; est_p95: 3.52 -> 3.14 |
| only_H20 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 3.17 -> 3.02; est_p05: 2.52 -> 2.34; est_p95: 3.67 -> 3.34 |
| only_H20 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_median: 6.33 -> 5.76; est_p05: 5.51 -> 4.94; est_p95: 7.14 -> 6.33 |
| only_H20 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 3.9 -> 4.07; est_p05: 11.1 -> 10.8; within_50pct: 0.967 -> 1 |
| only_H20 / dir30 / 3 m / repo / zeros-retained / P66 | est_median: 6.06 -> 6.08; est_p05: 5.3 -> 5.28; est_p95: 6.71 -> 6.74 |
| only_H20 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1.35 -> 1.29; est_median: 4.27 -> 4.04; est_p05: 3.41 -> 3.34; est_p95: 5 -> 4.95 |
| only_H20 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 1.44 -> 1.54; est_p05: 4.73 -> 4.74 |
| only_H20 / perfect / 3 m / repo / NNLS / Hite | est_p05: 10.6 -> 10.5; est_p95: 13.1 -> 12.5; ratio_median: 0.574 -> 0.573 |
| only_H20 / perfect / 3 m / repo / NNLS / P66 | est_median: 1.91 -> 1.63; est_p05: 1.7 -> 1.47; est_p95: 2.07 -> 1.77 |
| only_H20 / perfect / 3 m / repo / NNLS / Suncor | est_median: 1.44 -> 1.37; est_p05: 1.32 -> 1.28; est_p95: 1.58 -> 1.5 |
| only_H20 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 3.33 -> 3; est_p05: 3.19 -> 2.84; est_p95: 3.56 -> 3.2 |
| only_H20 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 4.04 -> 4.25; coverage: 0.433 -> 0.467; est_median: 17.5 -> 17.3; est_p05: 15.9 -> 15.7; est_p95: 18.7 -> 18.5; ratio_median: 0.873 -> 0.864 |
| only_H20 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.16 -> 1.24 |
| only_H20 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 1 -> 1.07; est_median: 3.74 -> 3.67; est_p05: 3.32 -> 3.04 |
| only_H20 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.871 -> 0.862; est_p05: 3.42 -> 3.21 |
| only_S7 / dir15 / 3 m / repo / NNLS / Hite | est_median: 2.12 -> 2.35; est_p05: 1.98 -> 2.2; est_p95: 2.2 -> 2.5 |
| only_S7 / dir15 / 3 m / repo / NNLS / P66 | est_median: 2.91 -> 2.61; est_p05: 2.71 -> 2.46; est_p95: 3.18 -> 2.86 |
| only_S7 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 2.38 -> 2.48; est_p05: 2.26 -> 2.35; est_p95: 2.5 -> 2.6; ratio_median: 0.34 -> 0.354 |
| only_S7 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 5.3 -> 5.12; est_p05: 5.04 -> 4.9; est_p95: 5.6 -> 5.38; ratio_median: 0.756 -> 0.731 |
| only_S7 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.88 -> 1.98 |
| only_S7 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.08 -> 1.12; est_p05: 4.52 -> 4.49 |
| only_S7 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.639 -> 0.626; est_p05: 2.73 -> 2.72 |
| only_S7 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.697 -> 0.65; est_median: 4.87 -> 4.85; est_p05: 4.13 -> 4.12; est_p95: 5.22 -> 5.19; ratio_median: 0.696 -> 0.693 |
| only_S7 / dir30 / 3 m / repo / NNLS / Hite | est_median: 2.14 -> 2.37; est_p05: 2.02 -> 2.22; est_p95: 2.32 -> 2.58 |
| only_S7 / dir30 / 3 m / repo / NNLS / P66 | est_median: 2.87 -> 2.61; est_p05: 2.63 -> 2.4; est_p95: 3.12 -> 2.87 |
| only_S7 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 1.89 -> 2; est_p05: 1.76 -> 1.85; est_p95: 2.01 -> 2.12; ratio_median: 0.27 -> 0.285 |
| only_S7 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_median: 4.75 -> 4.58; est_p05: 4.46 -> 4.35; est_p95: 5.05 -> 4.9; ratio_median: 0.678 -> 0.654 |
| only_S7 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.77 -> 1.86; est_median: 7.1 -> 7.15 |
| only_S7 / dir30 / 3 m / repo / zeros-retained / P66 | ci_width_median: 1.08 -> 1.11 |
| only_S7 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.588 -> 0.592; est_p05: 2.27 -> 2.26 |
| only_S7 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.697 -> 0.703; est_median: 4.46 -> 4.5; est_p95: 4.9 -> 4.91; ratio_median: 0.637 -> 0.642 |
| only_S7 / perfect / 3 m / repo / NNLS / Hite | est_median: 1.85 -> 2.09; est_p05: 1.72 -> 1.94; est_p95: 1.93 -> 2.16 |
| only_S7 / perfect / 3 m / repo / NNLS / P66 | est_median: 2.63 -> 2.42; est_p05: 2.45 -> 2.25; est_p95: 2.81 -> 2.56 |
| only_S7 / perfect / 3 m / repo / NNLS / Suncor | est_median: 2.76 -> 2.78; est_p05: 2.67 -> 2.69; est_p95: 2.82 -> 2.85; ratio_median: 0.395 -> 0.398 |
| only_S7 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 5.39 -> 5.2; est_p05: 5.16 -> 4.98; est_p95: 5.59 -> 5.38; ratio_median: 0.77 -> 0.742 |
| only_S7 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.77 -> 1.93 |
| only_S7 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.872 -> 0.865; est_p05: 4.13 -> 4.09 |
| only_S7 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.629 -> 0.655 |
| only_S7 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.619 -> 0.611; est_median: 4.88 -> 4.81; est_p05: 4.19 -> 4.18; est_p95: 5.44 -> 5.33; ratio_median: 0.697 -> 0.687 |
| placebo_0_0_0 / dir15 / 3 m / repo / NNLS / Hite | est_median: 1.1 -> 1.09; est_p05: 0.981 -> 0.964 |
| placebo_0_0_0 / dir15 / 3 m / repo / NNLS / P66 | est_median: 1.62 -> 1.42; est_p05: 1.44 -> 1.26; est_p95: 1.8 -> 1.57 |
| placebo_0_0_0 / dir15 / 3 m / repo / NNLS / Suncor | est_median: 0.682 -> 0.661; est_p05: 0.599 -> 0.579; est_p95: 0.733 -> 0.709 |
| placebo_0_0_0 / dir15 / 3 m / repo / NNLS / Suncor + P66 | est_median: 2.3 -> 2.07; est_p05: 2.1 -> 1.91; est_p95: 2.5 -> 2.25 |
| placebo_0_0_0 / dir15 / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.52 -> 1.54 |
| placebo_0_0_0 / dir15 / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.898 -> 0.879 |
| placebo_0_0_0 / dir15 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.442 -> 0.437; est_median: 1.43 -> 1.42; est_p05: 1.25 -> 1.23 |
| placebo_0_0_0 / dir15 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.727 -> 0.739; est_p05: 2.3 -> 2.26 |
| placebo_0_0_0 / dir30 / 3 m / repo / NNLS / Hite | est_p05: 0.961 -> 0.946 |
| placebo_0_0_0 / dir30 / 3 m / repo / NNLS / P66 | est_median: 1.64 -> 1.44; est_p05: 1.47 -> 1.29; est_p95: 1.81 -> 1.58 |
| placebo_0_0_0 / dir30 / 3 m / repo / NNLS / Suncor | est_median: 0.719 -> 0.689; est_p05: 0.656 -> 0.622; est_p95: 0.792 -> 0.754 |
| placebo_0_0_0 / dir30 / 3 m / repo / NNLS / Suncor + P66 | est_median: 2.39 -> 2.15; est_p05: 2.17 -> 1.97; est_p95: 2.56 -> 2.3 |
| placebo_0_0_0 / dir30 / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.49 -> 1.55 |
| placebo_0_0_0 / dir30 / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.918 -> 0.893 |
| placebo_0_0_0 / dir30 / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.384 -> 0.404; est_median: 1.34 -> 1.31; est_p05: 1.18 -> 1.17; est_p95: 1.53 -> 1.52 |
| placebo_0_0_0 / dir30 / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.765 -> 0.805; est_p05: 2.31 -> 2.27 |
| placebo_0_0_0 / perfect / 3 m / repo / NNLS / Hite | est_median: 1.06 -> 1.05; est_p05: 0.938 -> 0.924; est_p95: 1.15 -> 1.14 |
| placebo_0_0_0 / perfect / 3 m / repo / NNLS / P66 | est_median: 1.59 -> 1.39; est_p05: 1.4 -> 1.22; est_p95: 1.75 -> 1.53 |
| placebo_0_0_0 / perfect / 3 m / repo / NNLS / Suncor | est_median: 0.662 -> 0.643; est_p05: 0.587 -> 0.568; est_p95: 0.713 -> 0.693 |
| placebo_0_0_0 / perfect / 3 m / repo / NNLS / Suncor + P66 | est_median: 2.25 -> 2.02; est_p05: 2.04 -> 1.85; est_p95: 2.44 -> 2.2 |
| placebo_0_0_0 / perfect / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.49 -> 1.56 |
| placebo_0_0_0 / perfect / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.852 -> 0.836 |
| placebo_0_0_0 / perfect / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.434 -> 0.454; est_median: 1.52 -> 1.5 |
| placebo_0_0_0 / perfect / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.717 -> 0.744; est_p05: 2.28 -> 2.23 |
| placebo_0_0_0 / speed_only / 3 m / repo / NNLS / Hite | est_median: 1.06 -> 1.05; est_p05: 0.941 -> 0.926 |
| placebo_0_0_0 / speed_only / 3 m / repo / NNLS / P66 | est_median: 1.59 -> 1.39; est_p05: 1.4 -> 1.22; est_p95: 1.75 -> 1.53 |
| placebo_0_0_0 / speed_only / 3 m / repo / NNLS / Suncor | est_median: 0.663 -> 0.644; est_p05: 0.588 -> 0.569; est_p95: 0.714 -> 0.694 |
| placebo_0_0_0 / speed_only / 3 m / repo / NNLS / Suncor + P66 | est_median: 2.25 -> 2.03; est_p05: 2.05 -> 1.85; est_p95: 2.44 -> 2.2 |
| placebo_0_0_0 / speed_only / 3 m / repo / zeros-retained / Hite | ci_width_median: 1.53 -> 1.56 |
| placebo_0_0_0 / speed_only / 3 m / repo / zeros-retained / P66 | ci_width_median: 0.852 -> 0.834 |
| placebo_0_0_0 / speed_only / 3 m / repo / zeros-retained / Suncor | ci_width_median: 0.438 -> 0.447; est_median: 1.53 -> 1.52 |
| placebo_0_0_0 / speed_only / 3 m / repo / zeros-retained / Suncor + P66 | ci_width_median: 0.727 -> 0.753; est_p05: 2.28 -> 2.24 |

**Step 100: real 2025 estimates with P66 as its own source (repo and matched Suncor geometry)**

| row | changed (column: old -> new) |
|---|---|
| matched / NNLS / Asphalt | Q_tpy: 20.9 -> 20.8 |
| matched / NNLS / Hite | Q_tpy: 11.5 -> 13 |
| matched / NNLS / P66 | Q_tpy: 4.36 -> 3.54 |
| matched / NNLS / Suncor | Q_tpy: 5.77 -> 5.82 |
| matched / NNLS / Suncor + P66 | Q_tpy: 10.1 -> 9.36 |
| matched / zeros-retained (median over sites) / Hite | CM2: 19.6 -> 22.8; Q_tpy: 19.6 -> 21.1; hi: 23.3 -> 24.6; lo: 18.1 -> 19.4 |
| matched / zeros-retained (median over sites) / P66 | CM2: 1.25 -> 1.13; Q_tpy: 8.87 -> 9.01; hi: 11 -> 11.3; lo: 7.58 -> 7.86 |
| matched / zeros-retained (median over sites) / Suncor | CM2: 5.48 -> 5.38; hi: 12.1 -> 12; lo: 6.76 -> 6.67 |
| matched / zeros-retained (median over sites) / Suncor + P66 | CM2: 3.9 -> 3.88; Q_tpy: 6.98 -> 7.16; hi: 8.26 -> 8.48; lo: 6.01 -> 6.18 |
| repo / NNLS / Asphalt | Q_tpy: 21.2 -> 20.9 |
| repo / NNLS / Hite | Q_tpy: 12 -> 13.6 |
| repo / NNLS / P66 | Q_tpy: 5.3 -> 4.51 |
| repo / NNLS / Suncor | Q_tpy: 3.16 -> 3.14 |
| repo / NNLS / Suncor + P66 | Q_tpy: 8.45 -> 7.65 |
| repo / zeros-retained (median over sites) / Hite | CM2: 20.1 -> 23.4; Q_tpy: 20.7 -> 21.4; hi: 22.5 -> 23.7; lo: 17.8 -> 18.4 |
| repo / zeros-retained (median over sites) / P66 | CM2: 1.9 -> 1.78; Q_tpy: 7.58 -> 7.9; hi: 9.71 -> 9.6; lo: 6.65 -> 6.8 |
| repo / zeros-retained (median over sites) / Suncor | CM2: 5.04 -> 5.07; Q_tpy: 5.32 -> 5.33; hi: 6.47 -> 6.39; lo: 4.53 -> 4.5 |
| repo / zeros-retained (median over sites) / Suncor + P66 | CM2: 3.81 -> 3.74; hi: 9.17 -> 9.28; lo: 6.66 -> 6.54 |

**Step 102: H2S scenarios A-E fitted at CM2**

| row | changed (column: old -> new) |
|---|---|
| A_Suncor_only | Q_refinery_tpy: 5.62 -> 5.39; Q_tpy_Suncor: 5.62 -> 5.39; cm2_R2: 0.105 -> 0.136; cm2_cor: 0.333 -> 0.371; cm2_pred_over_obs: 0.839 -> 0.91; cm2_sector_hours: 1,091 -> 1,254; fit_hours: 1,091 -> 1,254 |
| A_Suncor_only_suncor_centroid20m | Q_refinery_tpy: 4.18 -> 4.24; Q_tpy_Suncor_c20: 4.18 -> 4.24; cm2_R2: -0.0343 -> 0.000345; cm2_cor: 0.187 -> 0.242; cm2_pred_over_obs: 0.374 -> 0.418; cm2_sector_hours: 1,091 -> 1,254; fit_hours: 1,091 -> 1,254 |
| B_P66_tanks_only | Q_refinery_tpy: 1.13 -> 0.948; Q_tpy_P66_tanks: 1.13 -> 0.948; cm2_R2: -0.136 -> -0.135; cm2_cor: -0.0536 -> -0.05; cm2_pred_over_obs: 0.0863 -> 0.0802; cm2_sector_hours: 1,091 -> 1,254; fit_hours: 1,091 -> 1,254 |
| C_P66_rack_fugitives_only | Q_refinery_tpy: 2.03 -> 1.85; Q_tpy_P66_rack: 2.03 -> 1.85; cm2_R2: -0.132 -> -0.131; cm2_cor: -0.0314 -> -0.0292; cm2_pred_over_obs: 0.106 -> 0.0964; cm2_sector_hours: 1,091 -> 1,254; fit_hours: 1,091 -> 1,254 |
| D_Suncor_P66 | Q_refinery_tpy: 5.62 -> 5.39; Q_tpy_Suncor: 5.62 -> 5.39; cm2_R2: 0.105 -> 0.136; cm2_cor: 0.333 -> 0.371; cm2_pred_over_obs: 0.839 -> 0.91; cm2_sector_hours: 1,091 -> 1,254; fit_hours: 1,091 -> 1,254 |
| D_Suncor_P66_suncor_centroid20m | Q_refinery_tpy: 5.64 -> 5.53; Q_tpy_P66_rack: 1.49 -> 1.24; Q_tpy_P66_tanks: 0.0474 -> 0.104; Q_tpy_Suncor_c20: 4.1 -> 4.18; cm2_R2: -0.0273 -> 0.00638; cm2_cor: 0.176 -> 0.234; cm2_pred_over_obs: 0.448 -> 0.486; cm2_sector_hours: 1,091 -> 1,254; fit_hours: 1,091 -> 1,254 |
| E_Hite_Suncor_P66 | Q_refinery_tpy: 4.86 -> 4.71; Q_tpy_Asphalt: 9.21 -> 9.33; Q_tpy_Hite: 11.1 -> 14; Q_tpy_P66_tanks: 0.0563 -> 0; Q_tpy_Suncor: 4.8 -> 4.71; cm2_R2: 0.131 -> 0.194; cm2_cor: 0.369 -> 0.443; cm2_pred_over_obs: 0.908 -> 0.991; cm2_sector_hours: 1,091 -> 1,254 |
| E_Hite_Suncor_P66_suncor_centroid20m | Q_refinery_tpy: 5.42 -> 4.96; Q_tpy_Asphalt: 9.21 -> 9.34; Q_tpy_Hite: 11.5 -> 14.8; Q_tpy_P66_rack: 1.32 -> 1.37; Q_tpy_P66_tanks: 0.164 -> 0.0226; Q_tpy_Suncor_c20: 3.93 -> 3.57; cm2_R2: 0.0424 -> 0.106; cm2_cor: 0.271 -> 0.362; cm2_pred_over_obs: 0.628 -> 0.632; cm2_sector_hours: 1,091 -> 1,254 |

**Step 102: day-block cross-validation at CM2**

| row | changed (column: old -> new) |
|---|---|
| A_Suncor_only | cv_R2: 0.0957 -> 0.12; cv_cor: 0.322 -> 0.352; cv_pred_over_obs: 0.84 -> 0.908; cv_rmse_ppb: 1.59 -> 1.7 |
| A_Suncor_only_suncor_centroid20m | cv_R2: -0.0411 -> -0.00708; cv_cor: 0.179 -> 0.231; cv_pred_over_obs: 0.377 -> 0.417; cv_rmse_ppb: 1.71 -> 1.82 |
| B_P66_tanks_only | cv_R2: -0.137 -> -0.135; cv_cor: -0.0535 -> -0.0497; cv_pred_over_obs: 0.0868 -> 0.0808; cv_rmse_ppb: 1.79 -> 1.94 |
| C_P66_rack_fugitives_only | cv_R2: -0.133 -> -0.132; cv_cor: -0.0316 -> -0.0296; cv_pred_over_obs: 0.107 -> 0.0977; cv_rmse_ppb: 1.78 -> 1.93 |
| D_Suncor_P66 | cv_R2: 0.0957 -> 0.12; cv_cor: 0.322 -> 0.351; cv_pred_over_obs: 0.84 -> 0.909; cv_rmse_ppb: 1.59 -> 1.7 |
| D_Suncor_P66_suncor_centroid20m | cv_R2: -0.0347 -> -0.00234; cv_cor: 0.167 -> 0.222; cv_pred_over_obs: 0.453 -> 0.486; cv_rmse_ppb: 1.7 -> 1.82 |
| E_Hite_Suncor_P66 | cv_R2: 0.118 -> 0.182; cv_cor: 0.354 -> 0.432; cv_pred_over_obs: 0.91 -> 0.995; cv_rmse_ppb: 1.57 -> 1.64 |
| E_Hite_Suncor_P66_suncor_centroid20m | cv_R2: 0.0343 -> 0.1; cv_cor: 0.262 -> 0.357; cv_pred_over_obs: 0.633 -> 0.636; cv_rmse_ppb: 1.65 -> 1.72 |

**Step 102: footprint correlations (refinery-sector hours)**

| row | changed (column: old -> new) |
|---|---|
| CM10 / P66_tanks~P66_rack | r: 0.452 -> 0.456 |
| CM10 / Suncor_c20~P66_tanks | r: 0.2 -> 0.178 |
| CM10 / Suncor~Hite | r: -0.0122 -> 0.014 |
| CM10 / Suncor~P66_rack | r: -0.205 -> -0.2 |
| CM10 / Suncor~P66_tanks | r: 0.296 -> 0.319 |
| CM2 / P66_tanks~P66_rack | r: 0.832 -> 0.826 |
| CM2 / Suncor_c20~P66_tanks | r: -0.126 -> -0.118 |
| CM2 / Suncor~Hite | r: 0.111 -> 0.131 |
| CM2 / Suncor~P66_rack | r: 0.0762 -> 0.0433 |
| CM2 / Suncor~P66_tanks | r: -0.0448 -> -0.0703 |

**Step 102: predicted/observed in each site's refinery-sector hours**

| row | changed (column: old -> new) |
|---|---|
| CM1 / A_Suncor_only | pred_mean_ppb: 0.0717 -> 0.0688; pred_over_obs: 0.16 -> 0.153 |
| CM1 / A_Suncor_only_suncor_centroid20m | pred_mean_ppb: 0.055 -> 0.0558; pred_over_obs: 0.122 -> 0.124 |
| CM1 / B_P66_tanks_only | pred_mean_ppb: 0.0179 -> 0.015; pred_over_obs: 0.0398 -> 0.0335 |
| CM1 / C_P66_rack_fugitives_only | pred_mean_ppb: 0.041 -> 0.0374; pred_over_obs: 0.0911 -> 0.0832 |
| CM1 / D_Suncor_P66 | pred_mean_ppb: 0.0717 -> 0.0688; pred_over_obs: 0.16 -> 0.153 |
| CM1 / D_Suncor_P66_suncor_centroid20m | cor: 0.383 -> 0.384; pred_mean_ppb: 0.0848 -> 0.0817; pred_over_obs: 0.189 -> 0.182 |
| CM1 / E_Hite_Suncor_P66 | cor: 0.397 -> 0.392; pred_mean_ppb: 0.188 -> 0.211; pred_over_obs: 0.419 -> 0.47 |
| CM1 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.403 -> 0.399; pred_mean_ppb: 0.211 -> 0.232; pred_over_obs: 0.47 -> 0.517 |
| CM10 / A_Suncor_only | cor: 0.0673 -> 0.0714; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.389 -> 0.328; pred_over_obs: 0.374 -> 0.312; sector_hours: 962 -> 967 |
| CM10 / A_Suncor_only_suncor_centroid20m | cor: -0.0103 -> 0.000806; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.363 -> 0.31; pred_over_obs: 0.349 -> 0.295; sector_hours: 962 -> 967 |
| CM10 / B_P66_tanks_only | cor: 0.0541 -> 0.03; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.0734 -> 0.0606; pred_over_obs: 0.0706 -> 0.0576; sector_hours: 962 -> 967 |
| CM10 / C_P66_rack_fugitives_only | cor: 0.111 -> 0.0933; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.119 -> 0.115; pred_over_obs: 0.114 -> 0.11; sector_hours: 962 -> 967 |
| CM10 / D_Suncor_P66 | cor: 0.0673 -> 0.0714; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.389 -> 0.328; pred_over_obs: 0.374 -> 0.312; sector_hours: 962 -> 967 |
| CM10 / D_Suncor_P66_suncor_centroid20m | cor: 0.019 -> 0.0233; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.446 -> 0.39; pred_over_obs: 0.429 -> 0.37; sector_hours: 962 -> 967 |
| CM10 / E_Hite_Suncor_P66 | cor: 0.276 -> 0.263; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.546 -> 0.533; pred_over_obs: 0.525 -> 0.507; sector_hours: 962 -> 967 |
| CM10 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.257 -> 0.261; obs_mean_ppb: 1.04 -> 1.05; pred_mean_ppb: 0.648 -> 0.607; pred_over_obs: 0.622 -> 0.577; sector_hours: 962 -> 967 |
| CM2 / A_Suncor_only | cor: 0.333 -> 0.371; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.534 -> 0.623; pred_over_obs: 0.839 -> 0.91; sector_hours: 1,091 -> 1,254 |
| CM2 / A_Suncor_only_suncor_centroid20m | cor: 0.187 -> 0.242; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.238 -> 0.286; pred_over_obs: 0.374 -> 0.418; sector_hours: 1,091 -> 1,254 |
| CM2 / B_P66_tanks_only | cor: -0.0536 -> -0.05; obs_mean_ppb: 0.636 -> 0.685; pred_over_obs: 0.0863 -> 0.0802; sector_hours: 1,091 -> 1,254 |
| CM2 / C_P66_rack_fugitives_only | cor: -0.0314 -> -0.0292; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.0673 -> 0.066; pred_over_obs: 0.106 -> 0.0964; sector_hours: 1,091 -> 1,254 |
| CM2 / D_Suncor_P66 | cor: 0.333 -> 0.371; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.534 -> 0.623; pred_over_obs: 0.839 -> 0.91; sector_hours: 1,091 -> 1,254 |
| CM2 / D_Suncor_P66_suncor_centroid20m | cor: 0.176 -> 0.234; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.285 -> 0.333; pred_over_obs: 0.448 -> 0.486; sector_hours: 1,091 -> 1,254 |
| CM2 / E_Hite_Suncor_P66 | cor: 0.369 -> 0.443; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.578 -> 0.679; pred_over_obs: 0.908 -> 0.991; sector_hours: 1,091 -> 1,254 |
| CM2 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.271 -> 0.362; obs_mean_ppb: 0.636 -> 0.685; pred_mean_ppb: 0.4 -> 0.433; pred_over_obs: 0.628 -> 0.632; sector_hours: 1,091 -> 1,254 |
| CM3 / A_Suncor_only | pred_mean_ppb: 0.0441 -> 0.0423; pred_over_obs: 0.032 -> 0.0307 |
| CM3 / A_Suncor_only_suncor_centroid20m | pred_mean_ppb: 0.0336 -> 0.0341; pred_over_obs: 0.0243 -> 0.0247 |
| CM3 / B_P66_tanks_only | pred_mean_ppb: 0.0121 -> 0.0102; pred_over_obs: 0.00874 -> 0.00736 |
| CM3 / C_P66_rack_fugitives_only | pred_mean_ppb: 0.0258 -> 0.0236; pred_over_obs: 0.0187 -> 0.0171 |
| CM3 / D_Suncor_P66 | pred_mean_ppb: 0.0441 -> 0.0423; pred_over_obs: 0.032 -> 0.0307 |
| CM3 / D_Suncor_P66_suncor_centroid20m | cor: 0.0616 -> 0.0611; pred_mean_ppb: 0.0524 -> 0.0505; pred_over_obs: 0.038 -> 0.0366 |
| CM3 / E_Hite_Suncor_P66 | cor: 0.0468 -> 0.0445; pred_mean_ppb: 0.116 -> 0.13; pred_over_obs: 0.0839 -> 0.0942 |
| CM3 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.0494 -> 0.0462; pred_mean_ppb: 0.13 -> 0.143; pred_over_obs: 0.0942 -> 0.104 |
| CM4 / A_Suncor_only | pred_mean_ppb: 0.23 -> 0.22; pred_over_obs: 0.14 -> 0.134 |
| CM4 / A_Suncor_only_suncor_centroid20m | pred_mean_ppb: 0.202 -> 0.206; pred_over_obs: 0.124 -> 0.126 |
| CM4 / B_P66_tanks_only | pred_mean_ppb: 0.0398 -> 0.0335; pred_over_obs: 0.0243 -> 0.0205 |
| CM4 / C_P66_rack_fugitives_only | pred_mean_ppb: 0.068 -> 0.0621; pred_over_obs: 0.0415 -> 0.0379 |
| CM4 / D_Suncor_P66 | pred_mean_ppb: 0.23 -> 0.22; pred_over_obs: 0.14 -> 0.134 |
| CM4 / D_Suncor_P66_suncor_centroid20m | cor: 0.151 -> 0.145; pred_mean_ppb: 0.25 -> 0.248; pred_over_obs: 0.153 -> 0.151 |
| CM4 / E_Hite_Suncor_P66 | cor: 0.325 -> 0.318; pred_mean_ppb: 0.418 -> 0.466; pred_over_obs: 0.255 -> 0.285 |
| CM4 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.338 -> 0.332; pred_mean_ppb: 0.468 -> 0.507; pred_over_obs: 0.286 -> 0.31 |
| CM5 / A_Suncor_only | pred_mean_ppb: 0.0947 -> 0.0909; pred_over_obs: 0.0504 -> 0.0484 |
| CM5 / A_Suncor_only_suncor_centroid20m | pred_mean_ppb: 0.0693 -> 0.0703; pred_over_obs: 0.0369 -> 0.0374 |
| CM5 / B_P66_tanks_only | pred_mean_ppb: 0.0297 -> 0.025; pred_over_obs: 0.0158 -> 0.0133 |
| CM5 / C_P66_rack_fugitives_only | pred_mean_ppb: 0.0779 -> 0.0711; pred_over_obs: 0.0414 -> 0.0378 |
| CM5 / D_Suncor_P66 | pred_mean_ppb: 0.0947 -> 0.0909; pred_over_obs: 0.0504 -> 0.0484 |
| CM5 / D_Suncor_P66_suncor_centroid20m | cor: 0.0434 -> 0.0448; pred_mean_ppb: 0.126 -> 0.12; pred_over_obs: 0.0672 -> 0.0637 |
| CM5 / E_Hite_Suncor_P66 | cor: 0.0691 -> 0.0678; pred_mean_ppb: 0.206 -> 0.23; pred_over_obs: 0.11 -> 0.122 |
| CM5 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.0694 -> 0.0683; pred_mean_ppb: 0.248 -> 0.27; pred_over_obs: 0.132 -> 0.144 |
| CM7 / A_Suncor_only | pred_mean_ppb: 0.0903 -> 0.0866; pred_over_obs: 0.171 -> 0.164 |
| CM7 / A_Suncor_only_suncor_centroid20m | pred_mean_ppb: 0.0708 -> 0.0719; pred_over_obs: 0.134 -> 0.136 |
| CM7 / B_P66_tanks_only | pred_mean_ppb: 0.0228 -> 0.0192; pred_over_obs: 0.0431 -> 0.0363 |
| CM7 / C_P66_rack_fugitives_only | pred_mean_ppb: 0.0557 -> 0.0509; pred_over_obs: 0.106 -> 0.0964 |
| CM7 / D_Suncor_P66 | pred_mean_ppb: 0.0903 -> 0.0866; pred_over_obs: 0.171 -> 0.164 |
| CM7 / D_Suncor_P66_suncor_centroid20m | cor: 0.259 -> 0.263; pred_mean_ppb: 0.111 -> 0.107; pred_over_obs: 0.211 -> 0.203 |
| CM7 / E_Hite_Suncor_P66 | cor: 0.319 -> 0.314; pred_mean_ppb: 0.228 -> 0.256; pred_over_obs: 0.432 -> 0.486 |
| CM7 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.32 -> 0.316; pred_mean_ppb: 0.26 -> 0.287; pred_over_obs: 0.494 -> 0.545 |
| CM8 / A_Suncor_only | pred_mean_ppb: 0.808 -> 0.775; pred_over_obs: 0.648 -> 0.621 |
| CM8 / A_Suncor_only_suncor_centroid20m | pred_mean_ppb: 0.632 -> 0.642; pred_over_obs: 0.507 -> 0.514 |
| CM8 / B_P66_tanks_only | pred_mean_ppb: 0.0626 -> 0.0527; pred_over_obs: 0.0502 -> 0.0422 |
| CM8 / C_P66_rack_fugitives_only | pred_mean_ppb: 0.082 -> 0.0749; pred_over_obs: 0.0658 -> 0.0601 |
| CM8 / D_Suncor_P66 | pred_mean_ppb: 0.808 -> 0.775; pred_over_obs: 0.648 -> 0.621 |
| CM8 / D_Suncor_P66_suncor_centroid20m | cor: 0.109 -> 0.11; pred_mean_ppb: 0.682 -> 0.688; pred_over_obs: 0.547 -> 0.552 |
| CM8 / E_Hite_Suncor_P66 | cor: 0.304 -> 0.299; pred_mean_ppb: 0.97 -> 1.03; pred_over_obs: 0.778 -> 0.824 |
| CM8 / E_Hite_Suncor_P66_suncor_centroid20m | cor: 0.288 -> 0.295; pred_mean_ppb: 0.945 -> 0.967; pred_over_obs: 0.758 -> 0.775 |

**Step 102: wind-direction profile scores**

| row | changed (column: old -> new) |
|---|---|
| A_Suncor_only / CM1 | profile_nrmse: 0.94 -> 0.946 |
| A_Suncor_only / CM10 | bins: 13 -> 12; profile_cor: 0.351 -> 0.307; profile_nrmse: 0.969 -> 0.942 |
| A_Suncor_only / CM2 | bins: 12 -> 13; profile_cor: 0.614 -> 0.426; profile_nrmse: 0.571 -> 0.71 |
| A_Suncor_only / CM4 | profile_nrmse: 0.987 -> 0.99 |
| A_Suncor_only / CM5 | profile_nrmse: 0.962 -> 0.964 |
| A_Suncor_only / CM7 | profile_nrmse: 0.96 -> 0.968 |
| A_Suncor_only_suncor_centroid20m / CM1 | profile_nrmse: 0.974 -> 0.972 |
| A_Suncor_only_suncor_centroid20m / CM10 | bins: 13 -> 12; profile_cor: 0.111 -> 0.0761; profile_nrmse: 1.05 -> 1 |
| A_Suncor_only_suncor_centroid20m / CM2 | bins: 12 -> 13; profile_cor: 0.521 -> 0.338; profile_nrmse: 0.839 -> 0.957 |
| A_Suncor_only_suncor_centroid20m / CM5 | profile_nrmse: 0.975 -> 0.974 |
| B_P66_tanks_only / CM10 | bins: 13 -> 12; profile_cor: 0.0903 -> -0.0353; profile_nrmse: 1.14 -> 1.1 |
| B_P66_tanks_only / CM2 | bins: 12 -> 13; profile_cor: -0.495 -> -0.47; profile_nrmse: 1.11 -> 1.17 |
| B_P66_tanks_only / CM4 | profile_nrmse: 1.06 -> 1.07 |
| C_P66_rack_fugitives_only / CM1 | profile_nrmse: 1 -> 1.01 |
| C_P66_rack_fugitives_only / CM10 | bins: 13 -> 12; profile_cor: 0.0843 -> 0.00835; profile_nrmse: 1.12 -> 1.08 |
| C_P66_rack_fugitives_only / CM2 | bins: 12 -> 13; profile_cor: -0.319 -> -0.338; profile_nrmse: 1.09 -> 1.16 |
| C_P66_rack_fugitives_only / CM4 | profile_nrmse: 1.05 -> 1.06 |
| C_P66_rack_fugitives_only / CM5 | profile_nrmse: 0.992 -> 0.995 |
| C_P66_rack_fugitives_only / CM7 | profile_nrmse: 1.08 -> 1.09 |
| D_Suncor_P66 / CM1 | profile_nrmse: 0.94 -> 0.946 |
| D_Suncor_P66 / CM10 | bins: 13 -> 12; profile_cor: 0.351 -> 0.307; profile_nrmse: 0.969 -> 0.942 |
| D_Suncor_P66 / CM2 | bins: 12 -> 13; profile_cor: 0.614 -> 0.426; profile_nrmse: 0.571 -> 0.71 |
| D_Suncor_P66 / CM4 | profile_nrmse: 0.987 -> 0.99 |
| D_Suncor_P66 / CM5 | profile_nrmse: 0.962 -> 0.964 |
| D_Suncor_P66 / CM7 | profile_nrmse: 0.96 -> 0.968 |
| D_Suncor_P66_suncor_centroid20m / CM1 | profile_cor: 0.963 -> 0.962; profile_nrmse: 0.909 -> 0.915 |
| D_Suncor_P66_suncor_centroid20m / CM10 | bins: 13 -> 12; profile_cor: 0.129 -> 0.0761; profile_nrmse: 1.02 -> 0.973 |
| D_Suncor_P66_suncor_centroid20m / CM2 | bins: 12 -> 13; profile_cor: 0.428 -> 0.242; profile_nrmse: 0.789 -> 0.922 |
| D_Suncor_P66_suncor_centroid20m / CM3 | profile_cor: -0.186 -> -0.188 |
| D_Suncor_P66_suncor_centroid20m / CM4 | profile_cor: 0.446 -> 0.442; profile_nrmse: 0.993 -> 0.994 |
| D_Suncor_P66_suncor_centroid20m / CM5 | profile_cor: 0.457 -> 0.466; profile_nrmse: 0.954 -> 0.956 |
| D_Suncor_P66_suncor_centroid20m / CM7 | profile_cor: 0.773 -> 0.786; profile_nrmse: 0.93 -> 0.936 |
| D_Suncor_P66_suncor_centroid20m / CM8 | profile_cor: -0.193 -> -0.186 |
| E_Hite_Suncor_P66 / CM1 | profile_cor: 0.9 -> 0.877; profile_nrmse: 0.733 -> 0.703 |
| E_Hite_Suncor_P66 / CM10 | bins: 13 -> 12; profile_cor: 0.847 -> 0.84; profile_nrmse: 0.526 -> 0.535 |
| E_Hite_Suncor_P66 / CM2 | bins: 12 -> 13; profile_cor: 0.844 -> 0.959; profile_nrmse: 0.407 -> 0.208 |
| E_Hite_Suncor_P66 / CM3 | profile_cor: -0.254 -> -0.257 |
| E_Hite_Suncor_P66 / CM4 | profile_cor: 0.861 -> 0.847; profile_nrmse: 0.787 -> 0.752 |
| E_Hite_Suncor_P66 / CM5 | profile_cor: 0.37 -> 0.347; profile_nrmse: 0.896 -> 0.884 |
| E_Hite_Suncor_P66 / CM7 | profile_cor: 0.902 -> 0.899; profile_nrmse: 0.68 -> 0.635 |
| E_Hite_Suncor_P66 / CM8 | profile_cor: 0.847 -> 0.849; profile_nrmse: 0.587 -> 0.542 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM1 | profile_cor: 0.928 -> 0.906; profile_nrmse: 0.689 -> 0.662 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM10 | bins: 13 -> 12; profile_nrmse: 0.503 -> 0.508 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM2 | bins: 12 -> 13; profile_cor: 0.736 -> 0.948; profile_nrmse: 0.519 -> 0.38 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM3 | profile_cor: -0.26 -> -0.263; profile_nrmse: 1.05 -> 1.04 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM4 | profile_cor: 0.9 -> 0.878; profile_nrmse: 0.771 -> 0.734 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM5 | profile_cor: 0.397 -> 0.364; profile_nrmse: 0.879 -> 0.868 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM7 | profile_cor: 0.916 -> 0.919; profile_nrmse: 0.619 -> 0.575 |
| E_Hite_Suncor_P66_suncor_centroid20m / CM8 | profile_cor: 0.844 -> 0.856; profile_nrmse: 0.594 -> 0.538 |

**Step 103: benzene cross-attribution**

| row | changed (column: old -> new) |
|---|---|
| 6 CCND BTEX sites / NuStar_only | NuStar: 0.0431 -> 0.51; P66: 6.31 -> 5.49; Suncor_uniform: 3.51 -> 3.09 |
| 6 CCND BTEX sites / NuStar_only #2 | NuStar: 0 -> 0.296; P66: 6.1 -> 5.45; Suncor_uniform: 3.48 -> 3.12 |
| 6 CCND BTEX sites / P66_NEI_only | NuStar: 0 -> 0.142; P66: 2.75 -> 2.49; Suncor_uniform: 1.36 -> 1.19 |
| 6 CCND BTEX sites / P66_NEI_only #2 | NuStar: 0 -> 0.116; P66: 2.5 -> 2.26; Suncor_uniform: 1.37 -> 1.22 |
| 6 CCND BTEX sites / Suncor_south_only | NuStar: 0.0484 -> 0.206; P66: 1.91 -> 1.58; Suncor_south: 0.203 -> 0.314; Suncor_uniform: 1.67 -> 1.5 |
| 6 CCND BTEX sites / Suncor_south_only #2 | NuStar: 0 -> 0.145; P66: 2.13 -> 1.77; Suncor_south: 0 -> 0.0617; Suncor_uniform: 1.56 -> 1.54 |

**Step 103: footprint correlations (H2S sites, BTEX sites, samplers)**

| row | changed (column: old -> new) |
|---|---|
| CM10 / BTEX+H2S | r_P66_NuStar: 0.841 -> 0.827; r_Suncor_south_NuStar: 0.0868 -> 0.119; r_Suncor_south_P66: -0.14 -> -0.128; r_Suncor_uniform_P66: 0.121 -> 0.132; sector_hours: 1,070 -> 1,060 |
| CM2 / BTEX+H2S | r_P66_NuStar: 0.344 -> 0.239; r_Suncor_south_NuStar: 0.295 -> 0.0902; r_Suncor_south_P66: -0.158 -> -0.205; r_Suncor_uniform_P66: -0.0895 -> -0.115; sector_hours: 744 -> 892 |

**Step 103: known-source benzene simulation, summary**

| row | changed (column: old -> new) |
|---|---|
| 6 CCND BTEX sites / NuStar_only / NuStar / NuStar | est_median: 0.0211 -> 0.25; est_p05: 0 -> 0.0974; est_p95: 0.181 -> 0.385; ratio_median: 0.0431 -> 0.51 |
| 6 CCND BTEX sites / NuStar_only / NuStar / NuStar #2 | est_median: 0 -> 0.145; est_p95: 0.0853 -> 0.267; ratio_median: 0 -> 0.296 |
| 6 CCND BTEX sites / NuStar_only / NuStar / P66 | est_median: 3.09 -> 2.69; est_p05: 2.62 -> 2.28; est_p95: 3.52 -> 3.02 |
| 6 CCND BTEX sites / NuStar_only / NuStar / P66 #2 | est_median: 2.99 -> 2.67; est_p05: 2.46 -> 2.26; est_p95: 3.31 -> 2.95 |
| 6 CCND BTEX sites / NuStar_only / NuStar / Suncor_south | est_p95: 0.00324 -> 0 |
| 6 CCND BTEX sites / NuStar_only / NuStar / Suncor_south #2 | est_p95: 0.00128 -> 0 |
| 6 CCND BTEX sites / NuStar_only / NuStar / Suncor_uniform | est_median: 1.72 -> 1.51; est_p05: 1.54 -> 1.4; est_p95: 1.83 -> 1.65 |
| 6 CCND BTEX sites / NuStar_only / NuStar / Suncor_uniform #2 | est_median: 1.7 -> 1.53; est_p05: 1.57 -> 1.42; est_p95: 1.83 -> 1.65 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / NuStar | est_median: 0 -> 0.177; est_p05: 0 -> 0.0585; est_p95: 0.144 -> 0.301 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / NuStar #2 | est_median: 0 -> 0.144; est_p05: 0 -> 0.00736; est_p95: 0.0644 -> 0.25 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / P66 | est_median: 3.43 -> 3.1; est_p05: 2.88 -> 2.63; est_p95: 3.77 -> 3.42; ratio_median: 2.75 -> 2.49 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / P66 #2 | est_median: 3.12 -> 2.81; est_p05: 2.58 -> 2.33; est_p95: 3.46 -> 3.16; ratio_median: 2.5 -> 2.26 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / Suncor_south | est_p95: 0.00311 -> 0 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / Suncor_south #2 | est_p95: 0.000883 -> 0 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / Suncor_uniform | est_median: 1.69 -> 1.48; est_p05: 1.52 -> 1.38; est_p95: 1.83 -> 1.62 |
| 6 CCND BTEX sites / P66_NEI_only / P66 / Suncor_uniform #2 | est_median: 1.71 -> 1.52; est_p05: 1.6 -> 1.43; est_p95: 1.84 -> 1.67 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / NuStar | est_median: 0.0726 -> 0.309; est_p05: 0 -> 0.0372; est_p95: 0.383 -> 0.566 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / NuStar #2 | est_median: 0 -> 0.217; est_p95: 0.174 -> 0.449 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / P66 | est_median: 2.86 -> 2.37; est_p05: 2.38 -> 1.91; est_p95: 3.39 -> 2.91 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / P66 #2 | est_median: 3.19 -> 2.65; est_p05: 2.69 -> 2.19; est_p95: 3.72 -> 3.26 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / Suncor_south | est_median: 0.304 -> 0.471; est_p05: 0.0367 -> 0.285; est_p95: 0.616 -> 0.732; ratio_median: 0.203 -> 0.314 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / Suncor_south #2 | est_median: 0 -> 0.0926; est_p95: 0.339 -> 0.329; ratio_median: 0 -> 0.0617 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / Suncor_uniform | est_median: 2.51 -> 2.26; est_p05: 2.09 -> 1.79; est_p95: 2.86 -> 2.62 |
| 6 CCND BTEX sites / Suncor_south_only / Suncor_south / Suncor_uniform #2 | est_median: 2.34 -> 2.3; est_p05: 2.03 -> 1.86; est_p95: 2.46 -> 2.48 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / NuStar | est_median: 0.0518 -> 0.282; est_p05: 0 -> 0.117; est_p95: 0.197 -> 0.436; ratio_median: 0.106 -> 0.577 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / NuStar #2 | est_median: 0 -> 0.157; est_p95: 0.0562 -> 0.316; ratio_median: 0 -> 0.322 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / P66 | est_median: 3.32 -> 2.9; est_p05: 2.89 -> 2.49; est_p95: 3.79 -> 3.29; ratio_median: 13.1 -> 11.4 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / P66 #2 | est_median: 3.24 -> 2.87; est_p05: 2.72 -> 2.49; est_p95: 3.58 -> 3.23; ratio_median: 12.8 -> 11.3 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / Suncor_south | est_p95: 0.00397 -> 0 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / Suncor_south #2 | est_p95: 0.00245 -> 0 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / Suncor_uniform | est_median: 2.32 -> 2.14; est_p05: 2.13 -> 2.01; est_p95: 2.44 -> 2.24; ratio_median: 3.18 -> 2.93 |
| 6 CCND BTEX sites / Suncor_uniform_mix / Suncor_uniform / Suncor_uniform #2 | est_median: 2.14 -> 1.98; est_p05: 1.97 -> 1.87; est_p95: 2.24 -> 2.09; ratio_median: 2.93 -> 2.71 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / NuStar | est_median: 0.13 -> 0.332; est_p05: 0 -> 0.129; est_p95: 0.292 -> 0.494; ratio_median: 0.265 -> 0.678 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / NuStar #2 | est_median: 0 -> 0.185; est_p05: 0 -> 0.000384; est_p95: 0.112 -> 0.343; ratio_median: 0 -> 0.378 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / P66 | est_median: 3.2 -> 2.71; est_p05: 2.77 -> 2.29; est_p95: 3.73 -> 3.18; ratio_median: 12.6 -> 10.7 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / P66 #2 | est_median: 3.22 -> 2.77; est_p05: 2.71 -> 2.36; est_p95: 3.59 -> 3.19; ratio_median: 12.7 -> 10.9 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / Suncor_south | est_p95: 0.217 -> 0.222 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / Suncor_south #2 | est_p95: 0.0663 -> 0.0626 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / Suncor_uniform | est_median: 2.21 -> 2.14; est_p05: 1.82 -> 1.74; est_p95: 2.35 -> 2.26 |
| 6 CCND BTEX sites / inventory_mix / Suncor_south / Suncor_uniform #2 | est_median: 2.07 -> 1.96; est_p05: 1.88 -> 1.77; est_p95: 2.16 -> 2.05 |

**Step 103: real CCND benzene, NNLS with day-block CV**

| row | changed (column: old -> new) |
|---|---|
| NuStar | Q_tpy_NuStar: 2.24 -> 1.93; cv_R2: -0.221 -> -0.239; cv_cor: 0.0724 -> 0.0609; sector_hours: 4,876 -> 4,995 |
| P66 | Q_tpy_P66: 4.32 -> 3.84; cv_R2: -0.22 -> -0.234; cv_cor: 0.051 -> 0.0403; sector_hours: 4,876 -> 4,995 |
| Suncor_south | Q_tpy_Suncor_south: 1.51 -> 1.13; cv_R2: -0.231 -> -0.25; cv_cor: 0.0459 -> 0.0393; sector_hours: 4,876 -> 4,995 |
| Suncor_south_NuStar | Q_tpy_NuStar: 1.68 -> 1.54; Q_tpy_Suncor_south: 1.07 -> 0.859; cv_R2: -0.18 -> -0.196; cv_cor: 0.0769 -> 0.0672; sector_hours: 4,876 -> 4,995 |
| Suncor_south_P66 | Q_tpy_P66: 3.63 -> 3.37; Q_tpy_Suncor_south: 1.23 -> 0.964; cv_R2: -0.158 -> -0.176; cv_cor: 0.0697 -> 0.0582; sector_hours: 4,876 -> 4,995 |
| Suncor_uniform | Q_tpy_Suncor_uniform: 2.44 -> 2.17; cv_R2: -0.163 -> -0.182; cv_cor: 0.0826 -> 0.0661; sector_hours: 4,876 -> 4,995 |
| all4 | Q_tpy_NuStar: 0.0317 -> 0.181; Q_tpy_P66: 2.64 -> 2.31; Q_tpy_Suncor_uniform: 1.96 -> 1.73; cv_R2: -0.128 -> -0.144; cv_cor: 0.0916 -> 0.0751; sector_hours: 4,876 -> 4,995 |

**Step 103: real CCND benzene, directional profile correlation by shape**

| row | changed (column: old -> new) |
|---|---|
| CM10 / NuStar | bins: 13 -> 12; profile_cor: 0.387 -> 0.256 |
| CM10 / P66 | bins: 13 -> 12; profile_cor: 0.486 -> 0.421 |
| CM10 / Suncor_south | bins: 13 -> 12; profile_cor: -0.0197 -> -0.18 |
| CM10 / Suncor_uniform | bins: 13 -> 12; profile_cor: 0.05 -> -0.15 |
| CM2 / NuStar | profile_cor: -0.204 -> 0.0115 |
| CM2 / P66 | profile_cor: -0.583 -> -0.441 |
| CM2 / Suncor_south | profile_cor: 0.403 -> 0.838 |
| CM2 / Suncor_uniform | profile_cor: 0.721 -> 0.898 |

**Step 103: real CCND benzene, sector means vs inventories (ppb)**

| row | changed (column: old -> new) |
|---|---|
| CM10 | NuStar: 0.0166 -> 0.0163; P66_NEI_scaled: 0.0224 -> 0.023; P66_TRI: 0.00455 -> 0.00468; Suncor_south_0.60: 0.0139 -> 0.0121; Suncor_uniform_0.73: 0.0211 -> 0.0188; obs_mean_enh_ppb: 0.277 -> 0.28; sector_hours: 996 -> 987 |
| CM2 | NuStar: 0.0125 -> 0.0134; P66_NEI_scaled: 0.0186 -> 0.0196; P66_TRI: 0.00378 -> 0.00399; Suncor_south_0.60: 0.0386 -> 0.0521; Suncor_uniform_0.73: 0.0325 -> 0.0396; obs_mean_enh_ppb: 0.116 -> 0.12; sector_hours: 652 -> 780 |

**Step 105: P66 H2S fixed at 0-7 t/yr, joint NNLS and day-block CV**

| row | changed (column: old -> new) |
|---|---|
| fence_3m / Q1_2025_dropped / rack / FALSE | Q_hite: 12.5 -> 14.2; Q_suncor: 7.11 -> 6.73; suncor_hi: 8.39 -> 7.93; suncor_lo: 6.23 -> 5.86 |
| fence_3m / Q1_2025_dropped / rack / FALSE #2 | Q_hite: 12.5 -> 14.2; Q_suncor: 7.01 -> 6.64; cm2_sector_cv_sse_change_pct: 0.25 -> 0.207; cv_sse_change_pct: -0.151 -> -0.158; suncor_hi: 8.28 -> 7.83; suncor_lo: 6.12 -> 5.76 |
| fence_3m / Q1_2025_dropped / rack / FALSE #3 | Q_hite: 12.6 -> 14.2; Q_suncor: 6.69 -> 6.35; cm2_sector_cv_sse_change_pct: 1.82 -> 1.77; cv_sse_change_pct: -0.512 -> -0.53; suncor_hi: 7.98 -> 7.54; suncor_lo: 5.79 -> 5.5 |
| fence_3m / Q1_2025_dropped / rack / FALSE #4 | Q_hite: 12.7 -> 14.4; Q_suncor: 6.05 -> 5.78; cm2_sector_cv_sse_change_pct: 8.68 -> 9.11; cv_sse_change_pct: -0.827 -> -0.812; suncor_hi: 7.3 -> 6.98; suncor_lo: 5.15 -> 4.91 |
| fence_3m / Q1_2025_dropped / rack / FALSE #5 | Q_hite: 12.7 -> 14.4; Q_suncor: 5.63 -> 5.4; cm2_sector_cv_sse_change_pct: 16 -> 17.1; cv_sse_change_pct: -0.735 -> -0.66; suncor_hi: 6.85 -> 6.59; suncor_lo: 4.71 -> 4.47 |
| fence_3m / Q1_2025_dropped / split / FALSE | Q_hite: 12.5 -> 14.2; Q_suncor: 7.11 -> 6.73; suncor_hi: 8.39 -> 7.93; suncor_lo: 6.23 -> 5.86 |
| fence_3m / Q1_2025_dropped / split / FALSE #2 | Q_hite: 12.5 -> 14.2; Q_suncor: 6.97 -> 6.6; cm2_sector_cv_sse_change_pct: 0.15 -> 0.136; cv_sse_change_pct: -0.128 -> -0.133; suncor_hi: 8.25 -> 7.79; suncor_lo: 6.08 -> 5.73 |
| fence_3m / Q1_2025_dropped / split / FALSE #3 | Q_hite: 12.6 -> 14.3; Q_suncor: 6.53 -> 6.21; cm2_sector_cv_sse_change_pct: 1.89 -> 2.19; suncor_hi: 7.83 -> 7.42; suncor_lo: 5.64 -> 5.34 |
| fence_3m / Q1_2025_dropped / split / FALSE #4 | Q_hite: 12.7 -> 14.4; Q_suncor: 5.65 -> 5.44; cm2_sector_cv_sse_change_pct: 11.2 -> 13.7; cv_sse_change_pct: -0.683 -> -0.577; suncor_hi: 6.89 -> 6.57; suncor_lo: 4.75 -> 4.56 |
| fence_3m / Q1_2025_dropped / split / FALSE #5 | Q_hite: 12.8 -> 14.5; Q_suncor: 5.07 -> 4.92; cm2_sector_cv_sse_change_pct: 21.7 -> 26.9; cv_sse_change_pct: -0.586 -> -0.34; suncor_hi: 6.29 -> 5.99; suncor_lo: 4.15 -> 3.99 |
| fence_3m / Q1_2025_dropped / split / TRUE | Q_hite: 13.7 -> 15.5; cm2_sector_cv_sse_change_pct: 32 -> 40.7; cv_sse_change_pct: 0.712 -> 1.16 |
| fence_3m / Q1_2025_dropped / tanks / FALSE | Q_hite: 12.5 -> 14.2; Q_suncor: 7.11 -> 6.73; suncor_hi: 8.39 -> 7.93; suncor_lo: 6.23 -> 5.86 |
| fence_3m / Q1_2025_dropped / tanks / FALSE #2 | Q_hite: 12.5 -> 14.2; Q_suncor: 6.92 -> 6.57; cm2_sector_cv_sse_change_pct: 0.0787 -> 0.108; cv_sse_change_pct: -0.102 -> -0.105; suncor_hi: 8.21 -> 7.76; suncor_lo: 6.05 -> 5.69 |
| fence_3m / Q1_2025_dropped / tanks / FALSE #3 | Q_hite: 12.6 -> 14.3; Q_suncor: 6.37 -> 6.08; cm2_sector_cv_sse_change_pct: 2.41 -> 3.3; cv_sse_change_pct: -0.313 -> -0.285; suncor_hi: 7.67 -> 7.27; suncor_lo: 5.47 -> 5.19 |
| fence_3m / Q1_2025_dropped / tanks / FALSE #4 | Q_hite: 12.8 -> 14.5; Q_suncor: 5.25 -> 5.1; cm2_sector_cv_sse_change_pct: 16.5 -> 22.6; cv_sse_change_pct: -0.305 -> -0.0412; suncor_hi: 6.52 -> 6.16; suncor_lo: 4.32 -> 4.18 |
| fence_3m / Q1_2025_dropped / tanks / FALSE #5 | Q_hite: 12.9 -> 14.6; Q_suncor: 4.5 -> 4.44; cm2_sector_cv_sse_change_pct: 32.9 -> 45.1; cv_sse_change_pct: 0.0195 -> 0.568; suncor_hi: 5.72 -> 5.49; suncor_lo: 3.55 -> 3.51 |
| fence_3m / primary / rack / FALSE | Q_hite: 11.9 -> 13.6; Q_suncor: 6.95 -> 6.47; suncor_hi: 8.03 -> 7.43; suncor_lo: 5.97 -> 5.6 |
| fence_3m / primary / rack / FALSE #2 | Q_hite: 11.9 -> 13.7; Q_suncor: 6.84 -> 6.38; cm2_sector_cv_sse_change_pct: 0.121 -> 0.103; cv_sse_change_pct: -0.05 -> -0.0513; suncor_hi: 7.93 -> 7.34; suncor_lo: 5.86 -> 5.5 |
| fence_3m / primary / rack / FALSE #3 | Q_hite: 11.9 -> 13.7; Q_suncor: 6.52 -> 6.09; cm2_sector_cv_sse_change_pct: 1.38 -> 1.48; cv_sse_change_pct: -0.171 -> -0.172; suncor_hi: 7.6 -> 7.05; suncor_lo: 5.54 -> 5.19 |
| fence_3m / primary / rack / FALSE #4 | Q_hite: 12 -> 13.8; Q_suncor: 5.88 -> 5.5; cm2_sector_cv_sse_change_pct: 7.9 -> 9.02; cv_sse_change_pct: -0.278 -> -0.264; suncor_hi: 6.95 -> 6.47; suncor_lo: 4.86 -> 4.58 |
| fence_3m / primary / rack / FALSE #5 | Q_hite: 12.1 -> 13.9; Q_suncor: 5.46 -> 5.11; cm2_sector_cv_sse_change_pct: 15.2 -> 17.6; cv_sse_change_pct: -0.252 -> -0.214; suncor_hi: 6.51 -> 6.09; suncor_lo: 4.45 -> 4.2 |
| fence_3m / primary / split / FALSE | Q_hite: 11.9 -> 13.6; Q_suncor: 6.95 -> 6.47; suncor_hi: 8.03 -> 7.43; suncor_lo: 5.97 -> 5.6 |
| fence_3m / primary / split / FALSE #2 | Q_hite: 11.9 -> 13.7; Q_suncor: 6.81 -> 6.35; cm2_sector_cv_sse_change_pct: -0.0241 -> -0.00727; cv_sse_change_pct: -0.0427 -> -0.0438; suncor_hi: 7.88 -> 7.31; suncor_lo: 5.83 -> 5.47 |
| fence_3m / primary / split / FALSE #3 | Q_hite: 12 -> 13.7; Q_suncor: 6.38 -> 5.96; cm2_sector_cv_sse_change_pct: 1.22 -> 1.71; cv_sse_change_pct: -0.145 -> -0.143; suncor_hi: 7.43 -> 6.92; suncor_lo: 5.4 -> 5.08 |
| fence_3m / primary / split / FALSE #4 | Q_hite: 12.1 -> 13.9; Q_suncor: 5.52 -> 5.2; cm2_sector_cv_sse_change_pct: 9.63 -> 13; cv_sse_change_pct: -0.235 -> -0.195; suncor_hi: 6.53 -> 6.14; suncor_lo: 4.51 -> 4.29 |
| fence_3m / primary / split / FALSE #5 | Q_hite: 12.2 -> 14; Q_suncor: 4.94 -> 4.69; cm2_sector_cv_sse_change_pct: 19.6 -> 26.3; cv_sse_change_pct: -0.209 -> -0.122; suncor_hi: 5.95 -> 5.62; suncor_lo: 3.94 -> 3.75 |
| fence_3m / primary / split / TRUE | Q_hite: 13 -> 15; cm2_sector_cv_sse_change_pct: 28.7 -> 38.3; cv_sse_change_pct: 0.197 -> 0.321 |
| fence_3m / primary / tanks / FALSE | Q_hite: 11.9 -> 13.6; Q_suncor: 6.95 -> 6.47; suncor_hi: 8.03 -> 7.43; suncor_lo: 5.97 -> 5.6 |
| fence_3m / primary / tanks / FALSE #2 | Q_hite: 11.9 -> 13.7; Q_suncor: 6.77 -> 6.32; cm2_sector_cv_sse_change_pct: -0.141 -> -0.0756; cv_sse_change_pct: -0.0347 -> -0.0354; suncor_hi: 7.84 -> 7.27; suncor_lo: 5.8 -> 5.44 |
| fence_3m / primary / tanks / FALSE #3 | Q_hite: 12 -> 13.8; Q_suncor: 6.23 -> 5.84; cm2_sector_cv_sse_change_pct: 1.51 -> 2.62; cv_sse_change_pct: -0.108 -> -0.0988; suncor_hi: 7.26 -> 6.79; suncor_lo: 5.26 -> 4.97 |
| fence_3m / primary / tanks / FALSE #4 | Q_hite: 12.1 -> 13.9; Q_suncor: 5.15 -> 4.89; cm2_sector_cv_sse_change_pct: 14.2 -> 21.2; cv_sse_change_pct: -0.117 -> -0.0335; suncor_hi: 6.14 -> 5.81; suncor_lo: 4.17 -> 3.99 |
| fence_3m / primary / tanks / FALSE #5 | Q_hite: 12.2 -> 14.1; Q_suncor: 4.43 -> 4.26; cm2_sector_cv_sse_change_pct: 29.6 -> 43.2; cv_sse_change_pct: -0.0202 -> 0.152; suncor_hi: 5.44 -> 5.19; suncor_lo: 3.46 -> 3.35 |
| repo_centroid_20m / Q1_2025_dropped / rack / FALSE | Q_hite: 13.4 -> 15.3; Q_suncor: 4.63 -> 4.52; suncor_hi: 5.52 -> 5.32; suncor_lo: 3.88 -> 3.81 |
| repo_centroid_20m / Q1_2025_dropped / rack / FALSE #2 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.59 -> 4.48; cm2_sector_cv_sse_change_pct: -0.229 -> -0.265; cv_sse_change_pct: -0.19 -> -0.2; suncor_hi: 5.48 -> 5.28; suncor_lo: 3.83 -> 3.77 |
| repo_centroid_20m / Q1_2025_dropped / rack / FALSE #3 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.45 -> 4.35; cm2_sector_cv_sse_change_pct: -0.0843 -> -0.153; cv_sse_change_pct: -0.664 -> -0.693; suncor_hi: 5.35 -> 5.14; suncor_lo: 3.69 -> 3.65 |
| repo_centroid_20m / Q1_2025_dropped / rack / FALSE #4 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.18 -> 4.1; cm2_sector_cv_sse_change_pct: 3.95 -> 4.16; cv_sse_change_pct: -1.19 -> -1.2; suncor_hi: 5.07 -> 4.88; suncor_lo: 3.43 -> 3.4 |
| repo_centroid_20m / Q1_2025_dropped / rack / FALSE #5 | Q_hite: 13.4 -> 15.3; Q_suncor: 3.99 -> 3.93; cm2_sector_cv_sse_change_pct: 9.42 -> 10.1; cv_sse_change_pct: -1.22 -> -1.19; suncor_hi: 4.86 -> 4.7 |
| repo_centroid_20m / Q1_2025_dropped / split / FALSE | Q_hite: 13.4 -> 15.3; Q_suncor: 4.63 -> 4.52; suncor_hi: 5.52 -> 5.32; suncor_lo: 3.88 -> 3.81 |
| repo_centroid_20m / Q1_2025_dropped / split / FALSE #2 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.54 -> 4.44; cm2_sector_cv_sse_change_pct: -0.273 -> -0.334; cv_sse_change_pct: -0.156 -> -0.165; suncor_hi: 5.42 -> 5.23; suncor_lo: 3.78 -> 3.72 |
| repo_centroid_20m / Q1_2025_dropped / split / FALSE #3 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.25 -> 4.18; cm2_sector_cv_sse_change_pct: 0.19 -> 0.248; cv_sse_change_pct: -0.542 -> -0.558; suncor_hi: 5.13 -> 4.96; suncor_lo: 3.49 -> 3.47 |
| repo_centroid_20m / Q1_2025_dropped / split / FALSE #4 | Q_hite: 13.4 -> 15.3; Q_suncor: 3.68 -> 3.65; cm2_sector_cv_sse_change_pct: 6.89 -> 8.54; cv_sse_change_pct: -0.944 -> -0.879; suncor_hi: 4.54 -> 4.42; suncor_lo: 2.94 -> 2.96 |
| repo_centroid_20m / Q1_2025_dropped / split / FALSE #5 | Q_hite: 13.5 -> 15.3; Q_suncor: 3.29 -> 3.31; cm2_sector_cv_sse_change_pct: 15.6 -> 19.3; cv_sse_change_pct: -0.938 -> -0.749; suncor_hi: 4.14 -> 4.08; suncor_lo: 2.58 -> 2.59 |
| repo_centroid_20m / Q1_2025_dropped / split / TRUE | Q_hite: 13.7 -> 15.5; cm2_sector_cv_sse_change_pct: 23.9 -> 29.1; cv_sse_change_pct: -0.0177 -> 0.266 |
| repo_centroid_20m / Q1_2025_dropped / tanks / FALSE | Q_hite: 13.4 -> 15.3; Q_suncor: 4.63 -> 4.52; suncor_hi: 5.52 -> 5.32; suncor_lo: 3.88 -> 3.81 |
| repo_centroid_20m / Q1_2025_dropped / tanks / FALSE #2 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.49 -> 4.39; cm2_sector_cv_sse_change_pct: -0.29 -> -0.362; cv_sse_change_pct: -0.12 -> -0.128; suncor_hi: 5.37 -> 5.19; suncor_lo: 3.73 -> 3.68 |
| repo_centroid_20m / Q1_2025_dropped / tanks / FALSE #3 | Q_hite: 13.4 -> 15.3; Q_suncor: 4.05 -> 4; cm2_sector_cv_sse_change_pct: 0.907 -> 1.3; cv_sse_change_pct: -0.387 -> -0.38; suncor_hi: 4.91 -> 4.77; suncor_lo: 3.3 -> 3.29 |
| repo_centroid_20m / Q1_2025_dropped / tanks / FALSE #4 | Q_hite: 13.5 -> 15.3; Q_suncor: 3.18 -> 3.21; cm2_sector_cv_sse_change_pct: 12.6 -> 17; cv_sse_change_pct: -0.497 -> -0.283; suncor_hi: 4.02 -> 3.98; suncor_lo: 2.47 -> 2.49 |
| repo_centroid_20m / Q1_2025_dropped / tanks / FALSE #5 | Q_hite: 13.5 -> 15.3; Q_suncor: 2.59 -> 2.68; cm2_sector_cv_sse_change_pct: 27.3 -> 36.6; cv_sse_change_pct: -0.256 -> 0.227; suncor_lo: 1.91 -> 1.98 |
| repo_centroid_20m / primary / rack / FALSE | Q_hite: 12.8 -> 14.7; Q_suncor: 4.59 -> 4.49; suncor_hi: 5.38 -> 5.11; suncor_lo: 3.83 -> 3.81 |
| repo_centroid_20m / primary / rack / FALSE #2 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.55 -> 4.45; cm2_sector_cv_sse_change_pct: -0.397 -> -0.419; cv_sse_change_pct: -0.0632 -> -0.0651; suncor_hi: 5.34 -> 5.07; suncor_lo: 3.78 -> 3.77 |
| repo_centroid_20m / primary / rack / FALSE #3 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.41 -> 4.32; cm2_sector_cv_sse_change_pct: -0.682 -> -0.628; cv_sse_change_pct: -0.222 -> -0.226; suncor_hi: 5.2 -> 4.93 |
| repo_centroid_20m / primary / rack / FALSE #4 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.14 -> 4.06; cm2_sector_cv_sse_change_pct: 2.83 -> 3.66; cv_sse_change_pct: -0.399 -> -0.391; suncor_hi: 4.93 -> 4.67; suncor_lo: 3.37 -> 3.39 |
| repo_centroid_20m / primary / rack / FALSE #5 | Q_hite: 12.8 -> 14.7; Q_suncor: 3.96 -> 3.89; cm2_sector_cv_sse_change_pct: 8.19 -> 10; cv_sse_change_pct: -0.413 -> -0.385; suncor_hi: 4.75 -> 4.5; suncor_lo: 3.19 -> 3.23 |
| repo_centroid_20m / primary / split / FALSE | Q_hite: 12.8 -> 14.7; Q_suncor: 4.59 -> 4.49; suncor_hi: 5.38 -> 5.11; suncor_lo: 3.83 -> 3.81 |
| repo_centroid_20m / primary / split / FALSE #2 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.5 -> 4.4; cm2_sector_cv_sse_change_pct: -0.474 -> -0.514; cv_sse_change_pct: -0.0523 -> -0.0544; suncor_hi: 5.29 -> 5.02; suncor_lo: 3.74 -> 3.73 |
| repo_centroid_20m / primary / split / FALSE #3 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.22 -> 4.15; cm2_sector_cv_sse_change_pct: -0.58 -> -0.364; cv_sse_change_pct: -0.182 -> -0.184; suncor_hi: 5.01 -> 4.76; suncor_lo: 3.45 -> 3.47 |
| repo_centroid_20m / primary / split / FALSE #4 | Q_hite: 12.8 -> 14.7; Q_suncor: 3.66 -> 3.64; cm2_sector_cv_sse_change_pct: 5.13 -> 7.54; cv_sse_change_pct: -0.322 -> -0.292; suncor_hi: 4.45 -> 4.27; suncor_lo: 2.87 -> 2.95 |
| repo_centroid_20m / primary / split / FALSE #5 | Q_hite: 12.8 -> 14.8; cm2_sector_cv_sse_change_pct: 13.3 -> 18.5; cv_sse_change_pct: -0.325 -> -0.251; suncor_hi: 4.08 -> 3.95; suncor_lo: 2.51 -> 2.61 |
| repo_centroid_20m / primary / split / TRUE | Q_hite: 13 -> 15; cm2_sector_cv_sse_change_pct: 20.7 -> 27.8; cv_sse_change_pct: -0.0323 -> 0.0662 |
| repo_centroid_20m / primary / tanks / FALSE | Q_hite: 12.8 -> 14.7; Q_suncor: 4.59 -> 4.49; suncor_hi: 5.38 -> 5.11; suncor_lo: 3.83 -> 3.81 |
| repo_centroid_20m / primary / tanks / FALSE #2 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.45 -> 4.36; cm2_sector_cv_sse_change_pct: -0.523 -> -0.568; cv_sse_change_pct: -0.0408 -> -0.0428; suncor_hi: 5.24 -> 4.98; suncor_lo: 3.69 -> 3.68 |
| repo_centroid_20m / primary / tanks / FALSE #3 | Q_hite: 12.8 -> 14.7; Q_suncor: 4.03 -> 3.98; cm2_sector_cv_sse_change_pct: -0.0367 -> 0.552; cv_sse_change_pct: -0.133 -> -0.128; suncor_hi: 4.82 -> 4.6; suncor_lo: 3.25 -> 3.3 |
| repo_centroid_20m / primary / tanks / FALSE #4 | Q_hite: 12.8 -> 14.8; Q_suncor: 3.18 -> 3.21; cm2_sector_cv_sse_change_pct: 10.2 -> 15.5; cv_sse_change_pct: -0.179 -> -0.107; suncor_hi: 3.96 -> 3.9; suncor_lo: 2.42 -> 2.52 |
| repo_centroid_20m / primary / tanks / FALSE #5 | Q_hite: 12.8 -> 14.8; Q_suncor: 2.62 -> 2.7; cm2_sector_cv_sse_change_pct: 23.8 -> 34.9; cv_sse_change_pct: -0.108 -> 0.0512; suncor_hi: 3.4 -> 3.42; suncor_lo: 1.89 -> 2.04 |

**Step 105: P66 H2S fixed at 0-7 t/yr, step-30 estimator (hypothetical P66 rates)**

| row | changed (column: old -> new) |
|---|---|
| fence_3m / primary / rack / FALSE / Hite | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / rack / FALSE / Hite #2 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / rack / FALSE / Hite #3 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / rack / FALSE / Hite #4 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / rack / FALSE / Hite #5 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / rack / FALSE / Suncor | CM2: 5.51 -> 5.37; ci_hi: 20 -> 20.1; ci_lo: 13.5 -> 13.8; site_median: 17.3 -> 17.8 |
| fence_3m / primary / rack / FALSE / Suncor #2 | CM2: 5.33 -> 5.22; ci_hi: 19.1 -> 19.4; site_median: 15.5 -> 15.9 |
| fence_3m / primary / rack / FALSE / Suncor #3 | CM2: 4.81 -> 4.76; ci_hi: 14.8 -> 15.1; ci_lo: 7.5 -> 7.54; site_median: 9.96 -> 10.3 |
| fence_3m / primary / rack / FALSE / Suncor #4 | CM2: 3.76 -> 3.85; ci_hi: 7.54 -> 7.92; ci_lo: 5.09 -> 5.14; site_median: 6.1 -> 6.18 |
| fence_3m / primary / rack / FALSE / Suncor #5 | CM2: 3.06 -> 3.24; ci_hi: 6.34 -> 6.33; ci_lo: 3.85 -> 3.99; site_median: 4.87 -> 4.77 |
| fence_3m / primary / split / FALSE / Hite | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / split / FALSE / Hite #2 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / split / FALSE / Hite #3 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / split / FALSE / Hite #4 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / split / FALSE / Hite #5 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / split / FALSE / Suncor | CM2: 5.51 -> 5.37; ci_hi: 20 -> 20.1; ci_lo: 13.5 -> 13.8; site_median: 17.3 -> 17.8 |
| fence_3m / primary / split / FALSE / Suncor #2 | CM2: 5.29 -> 5.17; ci_hi: 19.1 -> 19.4; site_median: 15.6 -> 16.1 |
| fence_3m / primary / split / FALSE / Suncor #3 | CM2: 4.64 -> 4.57; ci_hi: 15.4 -> 15.8; ci_lo: 7.76 -> 7.83; site_median: 10.5 -> 10.9 |
| fence_3m / primary / split / FALSE / Suncor #4 | CM2: 3.34 -> 3.38; ci_hi: 7.67 -> 8.07; ci_lo: 5.11 -> 5.19; site_median: 6.31 -> 6.45 |
| fence_3m / primary / split / FALSE / Suncor #5 | CM2: 2.47 -> 2.58; ci_hi: 6.45 -> 6.62; ci_lo: 3.88 -> 3.96; site_median: 5.07 -> 5.05 |
| fence_3m / primary / split / TRUE / Hite | CM2: 20.3 -> 23.6; ci_lo: 19.6 -> 21.2; site_median: 22.4 -> 23.2 |
| fence_3m / primary / tanks / FALSE / Hite | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / tanks / FALSE / Hite #2 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / tanks / FALSE / Hite #3 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / tanks / FALSE / Hite #4 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / tanks / FALSE / Hite #5 | CM2: 19.6 -> 22.8; ci_hi: 23.3 -> 24.6; ci_lo: 18.1 -> 19.4; site_median: 19.6 -> 21.1 |
| fence_3m / primary / tanks / FALSE / Suncor | CM2: 5.51 -> 5.37; ci_hi: 20 -> 20.1; ci_lo: 13.5 -> 13.8; site_median: 17.3 -> 17.8 |
| fence_3m / primary / tanks / FALSE / Suncor #2 | CM2: 5.25 -> 5.12; ci_hi: 19.2 -> 19.4; site_median: 15.8 -> 16.2 |
| fence_3m / primary / tanks / FALSE / Suncor #3 | CM2: 4.47 -> 4.38; ci_hi: 15.9 -> 16.4; ci_lo: 8.16 -> 8.04; site_median: 11.1 -> 11.5 |
| fence_3m / primary / tanks / FALSE / Suncor #4 | CM2: 2.92 -> 2.9; ci_hi: 7.97 -> 8.42; ci_lo: 5.15 -> 5.34; site_median: 6.53 -> 6.72 |
| fence_3m / primary / tanks / FALSE / Suncor #5 | CM2: 1.88 -> 1.92; ci_hi: 6.74 -> 7.04; ci_lo: 4.16 -> 4.22; site_median: 5.37 -> 5.44 |
| repo_centroid_20m / primary / rack / FALSE / Hite | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / rack / FALSE / Hite #2 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / rack / FALSE / Hite #3 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / rack / FALSE / Hite #4 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / rack / FALSE / Hite #5 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / rack / FALSE / Suncor | CM2: 5.22 -> 5.14; ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7 |
| repo_centroid_20m / primary / rack / FALSE / Suncor #2 | CM2: 5.21 -> 5.13; ci_hi: 8.88 -> 9.05; ci_lo: 6.16 -> 6.43; site_median: 7.2 -> 7.57 |
| repo_centroid_20m / primary / rack / FALSE / Suncor #3 | CM2: 5.17 -> 5.1; ci_hi: 8.55 -> 8.66; ci_lo: 5.86 -> 6.05; site_median: 6.86 -> 7.2 |
| repo_centroid_20m / primary / rack / FALSE / Suncor #4 | CM2: 5.09 -> 5.04; ci_hi: 7.84 -> 7.89; ci_lo: 5.41 -> 5.42; site_median: 6.19 -> 6.44 |
| repo_centroid_20m / primary / rack / FALSE / Suncor #5 | CM2: 5.04 -> 4.99; ci_hi: 7.42 -> 7.41; ci_lo: 5.01 -> 5.12; site_median: 5.92 -> 5.94 |
| repo_centroid_20m / primary / split / FALSE / Hite | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / split / FALSE / Hite #2 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / split / FALSE / Hite #3 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / split / FALSE / Hite #4 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / split / FALSE / Hite #5 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / split / FALSE / Suncor | CM2: 5.22 -> 5.14; ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7 |
| repo_centroid_20m / primary / split / FALSE / Suncor #2 | CM2: 5.2 -> 5.13; ci_hi: 8.9 -> 9.04; ci_lo: 6.15 -> 6.38; site_median: 7.23 -> 7.53 |
| repo_centroid_20m / primary / split / FALSE / Suncor #3 | CM2: 5.16 -> 5.09; ci_hi: 8.64 -> 8.66; ci_lo: 5.9 -> 5.95; site_median: 6.95 -> 7.04 |
| repo_centroid_20m / primary / split / FALSE / Suncor #4 | CM2: 5.07 -> 5.01; ci_hi: 8.07 -> 8.08; ci_lo: 5.38 -> 5.37 |
| repo_centroid_20m / primary / split / FALSE / Suncor #5 | CM2: 5.01 -> 4.96; ci_hi: 7.73 -> 7.72; ci_lo: 5.15 -> 5.13; site_median: 6.19 -> 6.17 |
| repo_centroid_20m / primary / split / TRUE / Hite | CM2: 20.3 -> 23.6; ci_lo: 19.6 -> 21.2; site_median: 22.4 -> 23.2 |
| repo_centroid_20m / primary / tanks / FALSE / Hite | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / tanks / FALSE / Hite #2 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / tanks / FALSE / Hite #3 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / tanks / FALSE / Hite #4 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / tanks / FALSE / Hite #5 | CM2: 20.1 -> 23.4; ci_hi: 22.5 -> 23.8; ci_lo: 17.8 -> 18.4; site_median: 20.7 -> 21.4 |
| repo_centroid_20m / primary / tanks / FALSE / Suncor | CM2: 5.22 -> 5.14; ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7 |
| repo_centroid_20m / primary / tanks / FALSE / Suncor #2 | CM2: 5.2 -> 5.12; ci_hi: 8.93 -> 9.02; ci_lo: 6.13 -> 6.37; site_median: 7.25 -> 7.49 |
| repo_centroid_20m / primary / tanks / FALSE / Suncor #3 | CM2: 5.15 -> 5.08; ci_hi: 8.74 -> 8.76; ci_lo: 5.95 -> 5.91 |
| repo_centroid_20m / primary / tanks / FALSE / Suncor #4 | CM2: 5.05 -> 4.99; ci_hi: 8.3 -> 8.31; ci_lo: 5.62 -> 5.51 |
| repo_centroid_20m / primary / tanks / FALSE / Suncor #5 | CM2: 4.99 -> 4.93; ci_hi: 7.96 -> 8.03; ci_lo: 5.42 -> 5.34; site_median: 6.47 -> 6.44 |

**Step 107: Suncor geometry (point vs fence area, 20 vs 3 m)**

| row | changed (column: old -> new) |
|---|---|
| fence_20m | ci_hi: 20.5 -> 20.4; ci_lo: 13.8 -> 14; site_median: 17.7 -> 18.2 |
| fence_3m | ci_hi: 20 -> 20.1; ci_lo: 13.5 -> 13.8; site_median: 17.3 -> 17.8 |
| point_20m | ci_hi: 8.99 -> 9.18; ci_lo: 6.27 -> 6.55; site_median: 7.32 -> 7.7 |
| point_3m | ci_hi: 8.64 -> 8.89; ci_lo: 6.04 -> 6.34; site_median: 7.12 -> 7.49 |

**Step 107: Suncor rate by site and geometry**

| row | changed (column: old -> new) |
|---|---|
| fence_20m / CM10 | Q_tpy: 11.3 -> 12.3; d_suncor_m: 2,022 -> 2,101; sum_fp_gs: 23,150 -> 20,310; sum_obs: 8,299 -> 7,921 |
| fence_20m / CM2 | Q_tpy: 6.03 -> 6.04; d_suncor_m: 1,268 -> 1,150; sum_fp_gs: 35,010 -> 47,500; sum_obs: 6,696 -> 9,104 |
| fence_3m / CM10 | Q_tpy: 11 -> 12; d_suncor_m: 2,022 -> 2,101; sum_fp_gs: 23,840 -> 20,890; sum_obs: 8,318 -> 7,969 |
| fence_3m / CM2 | Q_tpy: 5.51 -> 5.37; d_suncor_m: 1,268 -> 1,150; sum_fp_gs: 38,410 -> 53,990; sum_obs: 6,710 -> 9,192 |
| point_20m / CM10 | Q_tpy: 6.08 -> 6.85; d_suncor_m: 2,022 -> 2,101; sum_fp_gs: 31,380 -> 26,390; sum_obs: 6,055 -> 5,729 |
| point_20m / CM2 | Q_tpy: 5.22 -> 5.14; d_suncor_m: 1,268 -> 1,150; sum_fp_gs: 23,930 -> 31,350; sum_obs: 3,960 -> 5,110 |
| point_3m / CM10 | Q_tpy: 5.92 -> 6.66; d_suncor_m: 2,022 -> 2,101; sum_fp_gs: 32,330 -> 27,140; sum_obs: 6,065 -> 5,737 |
| point_3m / CM2 | Q_tpy: 4.98 -> 4.91; d_suncor_m: 1,268 -> 1,150; sum_fp_gs: 25,120 -> 33,090; sum_obs: 3,967 -> 5,148 |

**Step 108: stagnation thresholds, pooled**

| row | changed (column: old -> new) |
|---|---|
| all hours / 8 primary sites | hours: 62,767 -> 62,028; share_missing_wind: 0.112 -> 0.108; share_of_enh: 0.332 -> 0.348; share_of_top1: 0.483 -> 0.462; share_of_top5: 0.438 -> 0.453 |
| all hours / 8 primary sites #2 | hours: 62,767 -> 62,028; share_missing_wind: 0.112 -> 0.108; share_of_enh: 0.484 -> 0.504; share_of_hours: 0.296 -> 0.297; share_of_top1: 0.662 -> 0.624; share_of_top5: 0.579 -> 0.595 |
| all hours / 8 primary sites #3 | hours: 62,767 -> 62,028; share_missing_wind: 0.112 -> 0.108; share_of_enh: 0.544 -> 0.569; share_of_hours: 0.363 -> 0.364; share_of_top1: 0.713 -> 0.674; share_of_top5: 0.632 -> 0.649 |
| all hours / 8 primary sites #4 | hours: 62,767 -> 62,028; share_missing_wind: 0.112 -> 0.108; share_of_enh: 0.656 -> 0.679; share_of_hours: 0.512 -> 0.514; share_of_top1: 0.79 -> 0.738; share_of_top5: 0.717 -> 0.728 |
| all hours / original sensors (CM3, CM4, CM5) | hours: 25,987 -> 25,248; share_missing_wind: 0.119 -> 0.111; share_of_enh: 0.271 -> 0.284; share_of_top1: 0.345 -> 0.291; share_of_top5: 0.354 -> 0.388 |
| all hours / original sensors (CM3, CM4, CM5) #2 | hours: 25,987 -> 25,248; share_missing_wind: 0.119 -> 0.111; share_of_enh: 0.409 -> 0.427; share_of_hours: 0.284 -> 0.285; share_of_top1: 0.525 -> 0.429; share_of_top5: 0.465 -> 0.501 |
| all hours / original sensors (CM3, CM4, CM5) #3 | hours: 25,987 -> 25,248; share_missing_wind: 0.119 -> 0.111; share_of_enh: 0.465 -> 0.488; share_of_hours: 0.348 -> 0.35; share_of_top1: 0.571 -> 0.472; share_of_top5: 0.502 -> 0.54 |
| all hours / original sensors (CM3, CM4, CM5) #4 | hours: 25,987 -> 25,248; share_missing_wind: 0.119 -> 0.111; share_of_enh: 0.581 -> 0.604; share_of_hours: 0.495 -> 0.499; share_of_top1: 0.667 -> 0.535; share_of_top5: 0.566 -> 0.589 |
| night / 8 primary sites | hours: 37,182 -> 36,748; share_missing_wind: 0.174 -> 0.167; share_of_enh: 0.368 -> 0.386; share_of_hours: 0.22 -> 0.221; share_of_top1: 0.532 -> 0.478; share_of_top5: 0.466 -> 0.473 |
| night / 8 primary sites #2 | hours: 37,182 -> 36,748; share_missing_wind: 0.174 -> 0.167; share_of_enh: 0.531 -> 0.556; share_of_hours: 0.352 -> 0.354; share_of_top1: 0.726 -> 0.648; share_of_top5: 0.614 -> 0.619 |
| night / 8 primary sites #3 | hours: 37,182 -> 36,748; share_missing_wind: 0.174 -> 0.167; share_of_enh: 0.592 -> 0.621; share_of_hours: 0.417 -> 0.42; share_of_top1: 0.777 -> 0.698; share_of_top5: 0.665 -> 0.672 |
| night / 8 primary sites #4 | hours: 37,182 -> 36,748; share_missing_wind: 0.174 -> 0.167; share_of_enh: 0.684 -> 0.717; share_of_hours: 0.546 -> 0.55; share_of_top1: 0.826 -> 0.745; share_of_top5: 0.729 -> 0.734 |
| night / original sensors (CM3, CM4, CM5) | hours: 15,236 -> 14,802; share_missing_wind: 0.189 -> 0.174; share_of_enh: 0.293 -> 0.316; share_of_hours: 0.208 -> 0.211; share_of_top1: 0.443 -> 0.332; share_of_top5: 0.383 -> 0.409 |
| night / original sensors (CM3, CM4, CM5) #2 | hours: 15,236 -> 14,802; share_missing_wind: 0.189 -> 0.174; share_of_enh: 0.441 -> 0.475; share_of_hours: 0.333 -> 0.339; share_of_top1: 0.658 -> 0.481; share_of_top5: 0.502 -> 0.529 |
| night / original sensors (CM3, CM4, CM5) #3 | hours: 15,236 -> 14,802; share_missing_wind: 0.189 -> 0.174; share_of_enh: 0.5 -> 0.54; share_of_hours: 0.396 -> 0.404; share_of_top1: 0.711 -> 0.529; share_of_top5: 0.533 -> 0.568 |
| night / original sensors (CM3, CM4, CM5) #4 | hours: 15,236 -> 14,802; share_missing_wind: 0.189 -> 0.174; share_of_enh: 0.597 -> 0.645; share_of_hours: 0.521 -> 0.531; share_of_top1: 0.745 -> 0.562; share_of_top5: 0.575 -> 0.608 |

**Step 109: reconciliation, H2S**

| row | changed (column: old -> new) |
|---|---|
| Suncor + P66 combined, P66 as its own source (step 100, real data) / t/yr / zeros-retained ratio, dominance tested against Hite, asphalt and P66; median over 8 sites / 2025 transport / Suncor point 20 m (repo); P66 50% tanks + 50% rack / CM8-scaled regional / rolling 10th percentile / 8 CCND sites / results/three_facility_osse/real_2025.csv / Adding P66 to the dominance test removes hours where P66 could contribute; the combined complex is well recovered in simulation (step 100), the split is not. | hi: 9.17 -> 9.28; lo: 6.66 -> 6.54 |
| fence area 3 m, near sites only (CM2, CM8) / t/yr (range) / as above, per site / as above / as above / as above / CM2, CM8 (1.3-1.4 km) / results/suncor_geometry/by_site.csv / At the sites that see the refinery best the geometries agree. | lo: 5.51 -> 5.37 |
| same, matched geometry / t/yr / as above / as above / Suncor fence area 3 m; P66 as above / as above / as above / as above / results/three_facility_osse/real_2025.csv / Matched geometry gives the same combined rate within its interval. | hi: 8.26 -> 8.48; lo: 6.01 -> 6.18; value: 6.98 -> 7.16 |

**Step 111: P66 sensitivity, CV and bootstrap**

| row | changed (column: old -> new) |
|---|---|
| fence_3m / rack / FALSE #2 | cm2_hi: 0.448 -> 0.432; cm2_lo: -0.262 -> -0.281; cm2_p_worse: 0.782 -> 0.727; cm2_sector_change_pct: 0.121 -> 0.103; cv_sse_change_pct: -0.05 -> -0.0513; hi: -0.0324 -> -0.0331; lo: -0.0801 -> -0.082 |
| fence_3m / rack / FALSE #3 | cm2_hi: 3.12 -> 3.2; cm2_lo: -0.0542 -> -0.0397; cm2_sector_change_pct: 1.38 -> 1.48; cv_sse_change_pct: -0.171 -> -0.172; lo: -0.275 -> -0.28 |
| fence_3m / rack / FALSE #4 | cm2_hi: 15.5 -> 16; cm2_lo: 3.62 -> 4.26; cm2_sector_change_pct: 7.9 -> 9.02; cv_sse_change_pct: -0.278 -> -0.264; hi: -0.16 -> -0.139; lo: -0.486 -> -0.466 |
| fence_3m / rack / FALSE #5 | cm2_hi: 28.6 -> 30.5; cm2_lo: 7.91 -> 9.83; cm2_sector_change_pct: 15.2 -> 17.6; cv_sse_change_pct: -0.252 -> -0.214; hi: -0.103 -> -0.0548; lo: -0.493 -> -0.464; p_worse: 0.001 -> 0.002 |
| fence_3m / split / FALSE | cm2_hi: 0.341 -> 0.387; cm2_lo: -0.563 -> -0.507; cm2_p_worse: 0.445 -> 0.494; cm2_sector_change_pct: -0.0241 -> -0.00727; cv_sse_change_pct: -0.0427 -> -0.0438; hi: -0.0279 -> -0.0283; lo: -0.068 -> -0.0699 |
| fence_3m / split / FALSE #2 | cm2_hi: 3.07 -> 3.77; cm2_lo: -0.664 -> -0.252; cm2_p_worse: 0.906 -> 0.949; cm2_sector_change_pct: 1.22 -> 1.71; cv_sse_change_pct: -0.145 -> -0.143; hi: -0.0923 -> -0.0899 |
| fence_3m / split / FALSE #3 | cm2_hi: 18.5 -> 22.3; cm2_lo: 4.46 -> 6.73; cm2_sector_change_pct: 9.63 -> 13; cv_sse_change_pct: -0.235 -> -0.195; hi: -0.131 -> -0.0866; lo: -0.408 -> -0.365 |
| fence_3m / split / FALSE #4 | cm2_hi: 36.5 -> 44.5; cm2_lo: 10.8 -> 15.4; cm2_sector_change_pct: 19.6 -> 26.3; cv_sse_change_pct: -0.209 -> -0.122; hi: -0.076 -> 0.0446; lo: -0.417 -> -0.33; p_worse: 0.001 -> 0.08 |
| fence_3m / split / TRUE | cm2_hi: 45.4 -> 55; cm2_lo: 16.2 -> 23.8; cm2_sector_change_pct: 28.7 -> 38.3; cv_sse_change_pct: 0.197 -> 0.321; hi: 0.435 -> 0.652; lo: 0.0312 -> 0.116; p_worse: 0.989 -> 1 |
| fence_3m / tanks / FALSE #2 | cm2_hi: 0.31 -> 0.407; cm2_lo: -0.835 -> -0.696; cm2_p_worse: 0.258 -> 0.383; cm2_sector_change_pct: -0.141 -> -0.0756; cv_sse_change_pct: -0.0347 -> -0.0354; hi: -0.0223 -> -0.0229; lo: -0.055 -> -0.0562 |
| fence_3m / tanks / FALSE #3 | cm2_hi: 3.75 -> 5.36; cm2_lo: -0.712 -> 0.208; cm2_p_worse: 0.909 -> 0.983; cm2_sector_change_pct: 1.51 -> 2.62; cv_sse_change_pct: -0.108 -> -0.0988; hi: -0.0665 -> -0.0559; lo: -0.178 -> -0.17 |
| fence_3m / tanks / FALSE #4 | cm2_hi: 26.9 -> 35.7; cm2_lo: 7.4 -> 12; cm2_sector_change_pct: 14.2 -> 21.2; cv_sse_change_pct: -0.117 -> -0.0335; hi: -0.0255 -> 0.0963; lo: -0.247 -> -0.167; p_worse: 0.004 -> 0.283 |
| fence_3m / tanks / FALSE #5 | cm2_hi: 53.7 -> 72.5; cm2_lo: 17.1 -> 26; cm2_sector_change_pct: 29.6 -> 43.2; cv_sse_change_pct: -0.0202 -> 0.152; hi: 0.121 -> 0.407; lo: -0.183 -> -0.0431; p_worse: 0.376 -> 0.944 |
| repo_centroid_20m / rack / FALSE #2 | cm2_hi: -0.202 -> -0.231; cm2_lo: -0.82 -> -0.752; cm2_sector_change_pct: -0.397 -> -0.419; cv_sse_change_pct: -0.0632 -> -0.0651; hi: -0.0417 -> -0.0432; lo: -0.0989 -> -0.102 |
| repo_centroid_20m / rack / FALSE #3 | cm2_hi: 0.0553 -> 0.181; cm2_lo: -1.75 -> -1.62; cm2_p_worse: 0.036 -> 0.064; cm2_sector_change_pct: -0.682 -> -0.628; cv_sse_change_pct: -0.222 -> -0.226; hi: -0.144 -> -0.147; lo: -0.35 -> -0.359 |
| repo_centroid_20m / rack / FALSE #4 | cm2_hi: 7.21 -> 8.68; cm2_lo: 0.123 -> 0.559; cm2_p_worse: 0.98 -> 0.993; cm2_sector_change_pct: 2.83 -> 3.66; cv_sse_change_pct: -0.399 -> -0.391; hi: -0.25 -> -0.242; lo: -0.653 -> -0.648 |
| repo_centroid_20m / rack / FALSE #5 | cm2_hi: 17.9 -> 20.5; cm2_lo: 2.99 -> 4.28; cm2_sector_change_pct: 8.19 -> 10; cv_sse_change_pct: -0.413 -> -0.385; hi: -0.239 -> -0.207; lo: -0.707 -> -0.682 |
| repo_centroid_20m / split / FALSE | cm2_hi: -0.216 -> -0.24; cm2_lo: -1.01 -> -0.986; cm2_sector_change_pct: -0.474 -> -0.514; cv_sse_change_pct: -0.0523 -> -0.0544; hi: -0.0347 -> -0.0361; lo: -0.0813 -> -0.0844 |
| repo_centroid_20m / split / FALSE #2 | cm2_hi: 0.39 -> 0.749; cm2_lo: -2.07 -> -1.63; cm2_p_worse: 0.118 -> 0.26; cm2_sector_change_pct: -0.58 -> -0.364; cv_sse_change_pct: -0.182 -> -0.184; hi: -0.119 -> -0.12; lo: -0.289 -> -0.291 |
| repo_centroid_20m / split / FALSE #3 | cm2_hi: 11.6 -> 15.7; cm2_lo: 1.48 -> 2.78; cm2_sector_change_pct: 5.13 -> 7.54; cv_sse_change_pct: -0.322 -> -0.292; hi: -0.202 -> -0.174; lo: -0.528 -> -0.496 |
| repo_centroid_20m / split / FALSE #4 | cm2_hi: 27.1 -> 36.2; cm2_lo: 6.12 -> 9.23; cm2_sector_change_pct: 13.3 -> 18.5; cv_sse_change_pct: -0.325 -> -0.251; hi: -0.182 -> -0.102; lo: -0.571 -> -0.486 |
| repo_centroid_20m / split / TRUE | cm2_hi: 39.7 -> 49.5; cm2_lo: 10.6 -> 15; cm2_sector_change_pct: 20.7 -> 27.8; cv_sse_change_pct: -0.0323 -> 0.0662; hi: 0.102 -> 0.253; lo: -0.177 -> -0.0836; p_worse: 0.298 -> 0.779 |
| repo_centroid_20m / tanks / FALSE #2 | cm2_hi: -0.182 -> -0.201; cm2_lo: -1.19 -> -1.16; cm2_sector_change_pct: -0.523 -> -0.568; cv_sse_change_pct: -0.0408 -> -0.0428; hi: -0.0271 -> -0.0283; lo: -0.0645 -> -0.0671 |
| repo_centroid_20m / tanks / FALSE #3 | cm2_hi: 1.39 -> 2.43; cm2_lo: -1.76 -> -1.13; cm2_p_worse: 0.493 -> 0.749; cm2_sector_change_pct: -0.0367 -> 0.552; cv_sse_change_pct: -0.133 -> -0.128; hi: -0.0858 -> -0.082; lo: -0.211 -> -0.208 |
| repo_centroid_20m / tanks / FALSE #4 | cm2_hi: 20.9 -> 30; cm2_lo: 4.5 -> 7.57; cm2_sector_change_pct: 10.2 -> 15.5; cv_sse_change_pct: -0.179 -> -0.107; hi: -0.0916 -> -0.000224; lo: -0.319 -> -0.239; p_worse: 0 -> 0.025 |
| repo_centroid_20m / tanks / FALSE #5 | cm2_hi: 47.8 -> 66.1; cm2_lo: 12.3 -> 19.3; cm2_sector_change_pct: 23.8 -> 34.9; cv_sse_change_pct: -0.108 -> 0.0512; hi: 0.0137 -> 0.262; lo: -0.275 -> -0.132; p_worse: 0.052 -> 0.702 |

**Step 113: reverse dominance (H5/S20) vs observations**

| row | changed (column: old -> new) |
|---|---|
| fence_3m / CM1 | dcor_hi: 0.0243 -> 0.0286; dcor_lo: -0.0148 -> -0.0167; dcor_reverse_minus_fitted: 0.00349 -> 0.00602; profile_cor_fitted: 0.924 -> 0.921; profile_cor_step30: 0.887 -> 0.884; sse_ratio_reverse_vs_fitted: 1.07 -> 1.08; sse_reverse: 929 -> 932; sse_step30: 886 -> 892 |
| fence_3m / CM10 | dcor_hi: 0.00295 -> 0.0324; dcor_lo: -0.204 -> -0.187; dcor_reverse_minus_fitted: -0.119 -> -0.0941; profile_cor_fitted: 0.871 -> 0.855; profile_cor_reverse: 0.752 -> 0.761; profile_cor_step30: 0.883 -> 0.87; ratio_hi: 1.43 -> 1.33; ratio_lo: 1.15 -> 1.1; sse_fitted: 5,170 -> 5,240; sse_ratio_reverse_vs_fitted: 1.27 -> 1.2; sse_reverse: 6,560 -> 6,280; sse_step30: 5,440 -> 5,420 |
| fence_3m / CM2 | dcor_hi: -0.168 -> -0.326; dcor_lo: -0.297 -> -0.459; dcor_reverse_minus_fitted: -0.238 -> -0.407; profile_cor_fitted: 0.293 -> 0.56; profile_cor_reverse: 0.0548 -> 0.153; profile_cor_step30: 0.388 -> 0.637; ratio_hi: 1.24 -> 1.44; ratio_lo: 1.12 -> 1.24; sse_fitted: 34,700 -> 31,600; sse_ratio_reverse_vs_fitted: 1.17 -> 1.32; sse_reverse: 40,500 -> 41,700; sse_step30: 37,300 -> 33,500 |
| fence_3m / CM3 | dcor_hi: 0.0401 -> 0.0437; dcor_lo: -0.0218 -> -0.0236; dcor_reverse_minus_fitted: 0.0108 -> 0.0117; profile_cor_fitted: -0.167 -> -0.168 |
| fence_3m / CM4 | dcor_hi: 0.0565 -> 0.0608; dcor_lo: -0.116 -> -0.113; dcor_reverse_minus_fitted: -0.0349 -> -0.0312; profile_cor_fitted: 0.593 -> 0.591; profile_cor_reverse: 0.558 -> 0.559; profile_cor_step30: 0.591 -> 0.592; ratio_hi: 0.995 -> 0.996; sse_ratio_reverse_vs_fitted: 0.983 -> 0.984; sse_step30: 29,100 -> 29,000 |
| fence_3m / CM5 | dcor_hi: 0.0881 -> 0.103; dcor_lo: -0.0545 -> -0.0577; dcor_reverse_minus_fitted: 0.0318 -> 0.0386; profile_cor_fitted: 0.321 -> 0.314; profile_cor_step30: 0.299 -> 0.3; sse_fitted: 93,900 -> 93,800 |
| fence_3m / CM7 | dcor_hi: -0.00513 -> -0.00442; dcor_lo: -0.0667 -> -0.0799; dcor_reverse_minus_fitted: -0.0373 -> -0.0442; profile_cor_fitted: 0.884 -> 0.89; profile_cor_reverse: 0.847 -> 0.846; profile_cor_step30: 0.901 -> 0.902; ratio_hi: 1.18 -> 1.19; sse_ratio_reverse_vs_fitted: 1.11 -> 1.12; sse_reverse: 1,700 -> 1,710; sse_step30: 1,560 -> 1,570 |
| fence_3m / CM8 | dcor_hi: -0.245 -> -0.237; dcor_lo: -0.397 -> -0.402; dcor_reverse_minus_fitted: -0.337 -> -0.334; profile_cor_fitted: 0.861 -> 0.863; profile_cor_reverse: 0.524 -> 0.529; profile_cor_step30: 0.835 -> 0.833; ratio_hi: 1.56 -> 1.55; sse_fitted: 15,200 -> 15,300; sse_ratio_reverse_vs_fitted: 1.33 -> 1.32; sse_step30: 16,400 -> 16,700 |
| repo_point_20m / CM1 | dcor_hi: 0.0385 -> 0.0388; dcor_lo: -0.0411 -> -0.0335; dcor_reverse_minus_fitted: -0.00381 -> 0.00259; profile_cor_fitted: 0.923 -> 0.918; profile_cor_reverse: 0.919 -> 0.92; profile_cor_step30: 0.876 -> 0.873; sse_fitted: 861 -> 863; sse_reverse: 957 -> 959; sse_step30: 897 -> 904 |
| repo_point_20m / CM10 | dcor_hi: -0.148 -> -0.102; dcor_lo: -0.388 -> -0.359; dcor_reverse_minus_fitted: -0.297 -> -0.258; profile_cor_fitted: 0.839 -> 0.829; profile_cor_reverse: 0.542 -> 0.571; profile_cor_step30: 0.858 -> 0.846; ratio_hi: 2.57 -> 2.18; ratio_lo: 1.74 -> 1.53; sse_fitted: 5,370 -> 5,400; sse_ratio_reverse_vs_fitted: 2.09 -> 1.81; sse_reverse: 11,200 -> 9,800; sse_step30: 5,870 -> 5,790 |
| repo_point_20m / CM2 | dcor_hi: -0.181 -> -0.389; dcor_lo: -0.358 -> -0.573; dcor_reverse_minus_fitted: -0.28 -> -0.498; profile_cor_fitted: 0.372 -> 0.666; profile_cor_reverse: 0.0915 -> 0.169; profile_cor_step30: 0.426 -> 0.689; ratio_hi: 1.26 -> 1.48; ratio_lo: 1.11 -> 1.25; sse_fitted: 34,800 -> 31,900; sse_ratio_reverse_vs_fitted: 1.17 -> 1.35; sse_reverse: 40,800 -> 43,100; sse_step30: 37,200 -> 33,600 |
| repo_point_20m / CM3 | dcor_hi: 0.0525 -> 0.0542; dcor_lo: -0.0284 -> -0.0299; dcor_reverse_minus_fitted: 0.0138 -> 0.0146; profile_cor_fitted: -0.167 -> -0.168; profile_cor_reverse: -0.153 -> -0.154 |
| repo_point_20m / CM4 | dcor_hi: 0.0396 -> 0.0409; dcor_lo: -0.218 -> -0.214; dcor_reverse_minus_fitted: -0.106 -> -0.104; profile_cor_fitted: 0.582 -> 0.583; profile_cor_reverse: 0.476 -> 0.478; ratio_lo: 0.994 -> 0.997; sse_fitted: 29,600 -> 29,500 |
| repo_point_20m / CM5 | dcor_hi: 0.126 -> 0.137; dcor_lo: -0.0774 -> -0.0811; dcor_reverse_minus_fitted: 0.0377 -> 0.0435; profile_cor_fitted: 0.311 -> 0.305; profile_cor_step30: 0.306 -> 0.307 |
| repo_point_20m / CM7 | dcor_hi: -0.0212 -> -0.0191; dcor_lo: -0.1 -> -0.114; dcor_reverse_minus_fitted: -0.0623 -> -0.0693; profile_cor_fitted: 0.876 -> 0.882; profile_cor_reverse: 0.814 -> 0.813; profile_cor_step30: 0.888 -> 0.889; ratio_hi: 1.35 -> 1.36; ratio_lo: 1.11 -> 1.12; sse_fitted: 1,530 -> 1,540; sse_reverse: 1,880 -> 1,890; sse_step30: 1,590 -> 1,600 |
| repo_point_20m / CM8 | dcor_hi: -0.395 -> -0.381; dcor_lo: -0.58 -> -0.578; dcor_reverse_minus_fitted: -0.521 -> -0.514; profile_cor_fitted: 0.874 -> 0.871; profile_cor_reverse: 0.352 -> 0.357; profile_cor_step30: 0.83 -> 0.827; ratio_hi: 2.47 -> 2.46; sse_step30: 17,000 -> 17,400 |

**Suncor peak-selection test (step 85), inflation over truth**

| row | changed (column: old -> new) |
|---|---|
| Background q10_6h real (= primary) / key_numbers background_methods / ok | file_value: 20.7 -> 21.4; other_value: 20.7 -> 21.4 |
| CH4:H2S molar ratio, van CH4 / fixed-site H2S / methane/methane_ch4_h2s_ratio.csv (scripts/60); README_methane gives 75-155 across CH4 variants 750-1,500 t/yr | value: 154 -> 148 |
| H2S / peak | inflation_median: 58 -> 67.2; kept_median: 2 -> 2.5; p05: 23 -> 29.5; p95: 152.8 -> 157.2; share_reps_with_value: 1 -> 0.95 |
| H2S / plume_cond | inflation_median: 32.6 -> 34.1; kept_median: 2 -> 2.5; p05: 28.9 -> 29.4; p95: 42 -> 43.1 |
| H2S / zeros | kept_median: 2 -> 2.5; p05: 10.2 -> 10.1 |
| H2S / zeros_offaxis | inflation_median: 1.06 -> 1.03; kept_median: 2 -> 2.5; p05: 0.977 -> 0.742; p95: 1.61 -> 1.57 |
| Log spread of site rates 2025 (SD of ln site Q) / computed here from 2025_Hite_by_site_transport.csv (scripts/30) | value: 0.443 -> 0.429 |
| Primary 2025 transport Hite / fig2_estimates.csv / ok | file_value: 20.7 -> 21.4; other_value: 20.7 -> 21.4 |
| Primary 2025 transport Hite / key_numbers invert_2024_2025 / ok | file_value: 20.7 -> 21.4; other_value: 20.7 -> 21.4 |
| benzene / peak | inflation_median: 139.1 -> 172.9; kept_median: 19 -> 22.5; p05: 85.6 -> 85.9; p95: 203.3 -> 291.1 |
| benzene / plume_cond | inflation_median: 27.3 -> 31.9; kept_median: 19 -> 22.5; p05: 23.3 -> 22.9; p95: 82.6 -> 56.7 |
| benzene / zeros | inflation_median: 5.71 -> 5.67; kept_median: 19 -> 22.5; p05: 5.16 -> 5.12; p95: 7.95 -> 6.16 |
| benzene / zeros_offaxis | inflation_median: 0.878 -> 0.737; kept_median: 19 -> 22.5; p05: 0.257 -> 0.232; p95: 3.19 -> 1.5 |

**Transport plausibility scores (step 86)**

| row | changed (column: old -> new) |
|---|---|
| AERMOD | Q_all: 14.9 -> 16; dist_slope: 0.77 -> 0.733; night_over_day: 2.07 -> 1.95; rmse_log_all_strata: 0.473 -> 0.468; rmse_log_hour: 0.306 -> 0.367; rmse_log_site: 0.724 -> 0.693; rmse_log_stab: 0.301 -> 0.243; rmse_log_ws: 0.209 -> 0.228; site_spread_sd_log: 0.699 -> 0.69 |
| alt | Q_all: 104 -> 107; dist_slope: 0.776 -> 0.769; night_over_day: 1.26 -> 1.15; rmse_log_hour: 0.433 -> 0.43; rmse_log_site: 0.523 -> 0.513; rmse_log_stab: 0.376 -> 0.397; rmse_log_ws: 0.108 -> 0.125; site_spread_sd_log: 0.549 -> 0.541 |
| base | Q_all: 27.3 -> 27.8; dist_slope: 0.921 -> 0.855; night_over_day: 1.22 -> 1.29; rmse_log_all_strata: 0.501 -> 0.491; rmse_log_hour: 0.389 -> 0.354; rmse_log_site: 0.643 -> 0.631; rmse_log_stab: 0.472 -> 0.502; rmse_log_ws: 0.344 -> 0.339; site_spread_sd_log: 0.659 -> 0.643 |

**Virtual campaigns: days for 90% within +/-50% (step 75)**

| row | changed (column: old -> new) |
|---|---|
| half_duty / daytime / hybrid | days_for_90pct_within_50pct: 180 -> 90 |
| real / seasonal / zr | days_for_90pct_within_50pct: 20 -> 10 |
| steady / daytime / hybrid | days_for_90pct_within_50pct: 60 -> 90 |
| steady / daytime / zr | days_for_90pct_within_50pct: 20 -> 30 |
| steady / random / pc | days_for_90pct_within_50pct: 10 -> 20 |
| steady / triggered / pc | days_for_90pct_within_50pct: 60 -> Inf |
| steady / triggered / zr | days_for_90pct_within_50pct: 30 -> 60 |

**Virtual campaigns: summary by design, duration and estimator (step 75)**

| row | changed (column: old -> new) |
|---|---|
| real / daytime / hybrid | cv: 3.01 -> 1.46; median_ratio: 0.972 -> 1.09; n_valid: 463 -> 457; over10: 0.039 -> 0.028; over2: 0.166 -> 0.179; over5: 0.06 -> 0.055; p05: 0.498 -> 0.564; p95: 5.11 -> 5.15; share_no_estimate: 0.074 -> 0.086; under2: 0.058 -> 0.009; within_50pct: 0.734 -> 0.746 |
| real / daytime / hybrid #2 | cv: 1.64 -> 1.71; median_ratio: 0.972 -> 1.09; n_valid: 488 -> 477; over10: 0.051 -> 0.042; over2: 0.178 -> 0.17; over5: 0.066 -> 0.071; p05: 0.486 -> 0.558; p95: 9.65 -> 9.32; share_no_estimate: 0.024 -> 0.046; under2: 0.064 -> 0.025; within_50pct: 0.713 -> 0.751 |
| real / daytime / hybrid #3 | cv: 0.901 -> 0.862; median_ratio: 0.972 -> 1.09; n_valid: 500 -> 490; over2: 0.11 -> 0.106; p05: 0.501 -> 0.516; p95: 2.97 -> 3.02; share_no_estimate: 0 -> 0.02; under2: 0.044 -> 0.043; under5: 0.006 -> 0; within_50pct: 0.788 -> 0.804 |
| real / daytime / hybrid #4 | cv: 0.728 -> 0.66; median_ratio: 1.01 -> 1.09; over2: 0.188 -> 0.19; over5: 0.032 -> 0.002; p05: 0.405 -> 0.472; p95: 3.32 -> 3.37; within_50pct: 0.67 -> 0.682 |
| real / daytime / hybrid #5 | cv: 0.521 -> 0.519; median_ratio: 1.34 -> 1.27; over2: 0.278 -> 0.266; p05: 0.788 -> 0.784; p95: 3.33 -> 3.4; within_50pct: 0.596 -> 0.638 |
| real / daytime / hybrid #6 | cv: 0.375 -> 0.381; median_ratio: 1.44 -> 1.39; over2: 0.17 -> 0.134; p05: 0.874 -> 0.742; p95: 2.78 -> 2.68; within_50pct: 0.524 -> 0.582 |
| real / daytime / hybrid #7 | cv: 0.235 -> 0.181; median_ratio: 1.19 -> 1.26; p05: 0.915 -> 0.992; p95: 1.8 -> 1.74 |
| real / daytime / pc | cv: 1.03 -> 1.09; median_ratio: 5.78 -> 4.5; over10: 0.36 -> 0.24; over2: 0.849 -> 0.807; over5: 0.551 -> 0.457; p05: 1.06 -> 1.4; p95: 25.4 -> 23.5; under5: 0.01 -> 0; within_50pct: 0.112 -> 0.057 |
| real / daytime / pc #2 | cv: 1.01 -> 0.955; median_ratio: 5 -> 4.22; over10: 0.26 -> 0.227; over2: 0.811 -> 0.88; over5: 0.513 -> 0.4; p05: 1.28 -> 1.65; p95: 25.8 -> 20.7; under5: 0.002 -> 0; within_50pct: 0.091 -> 0.018 |
| real / daytime / pc #3 | cv: 0.995 -> 0.895; median_ratio: 3.51 -> 3.2; over10: 0.174 -> 0.212; over2: 0.866 -> 0.864; over5: 0.33 -> 0.362; p05: 1.69 -> 1.7; p95: 19.9 -> 14.9; within_50pct: 0.05 -> 0.014 |
| real / daytime / pc #4 | cv: 0.923 -> 0.812; median_ratio: 3.1 -> 3.06; over10: 0.186 -> 0.256; over2: 0.906 -> 0.922; over5: 0.3 -> 0.396; p05: 1.9 -> 1.89; p95: 18.6 -> 15; within_50pct: 0.046 -> 0 |
| real / daytime / pc #5 | cv: 0.788 -> 0.787; median_ratio: 3.17 -> 2.99; over2: 0.99 -> 0.948; over5: 0.288 -> 0.306; p05: 2.22 -> 1.99; p95: 14.9 -> 14.7 |
| real / daytime / pc #6 | cv: 0.68 -> 0.703; median_ratio: 2.8 -> 2.56; p05: 2.39 -> 2.31; p95: 10.5 -> 10.1 |
| real / daytime / pc #7 | cv: 0.107 -> 0.106; median_ratio: 3.06 -> 2.96; p05: 2.39 -> 2.31; p95: 3.74 -> 3.61 |
| real / daytime / peak | cv: 1.77 -> 1.93; median_ratio: 13.8 -> 12.9; n_valid: 480 -> 476; over10: 0.629 -> 0.574; over2: 0.838 -> 0.842; over5: 0.733 -> 0.75; p05: 0.249 -> 0.371; p95: 152.8 -> 165.4; share_no_estimate: 0.04 -> 0.048; under10: 0.023 -> 0.019; under2: 0.085 -> 0.055; under5: 0.046 -> 0.019; within_50pct: 0.056 -> 0.076 |
| real / daytime / peak #2 | cv: 1.56 -> 1.41; median_ratio: 16.1 -> 12; over10: 0.586 -> 0.531; over5: 0.73 -> 0.721; p05: 0.439 -> 0.371; p95: 117 -> 83.8; under2: 0.051 -> 0.057; under5: 0.002 -> 0; within_50pct: 0.047 -> 0.029 |
| real / daytime / peak #3 | cv: 1.46 -> 1.09; median_ratio: 14.3 -> 9.47; over10: 0.56 -> 0.484; over2: 0.902 -> 0.912; over5: 0.704 -> 0.752; p05: 0.543 -> 1.81; p95: 93.2 -> 52.7; within_50pct: 0.004 -> 0 |
| real / daytime / peak #4 | cv: 1.08 -> 1; median_ratio: 8.78 -> 7.66; over10: 0.416 -> 0.384; over2: 0.98 -> 0.946; over5: 0.686 -> 0.758; p05: 2.72 -> 1.75; p95: 46.1 -> 35.1 |
| real / daytime / peak #5 | cv: 0.749 -> 0.705; median_ratio: 6.44 -> 6.8; over10: 0.392 -> 0.432; over5: 0.688 -> 0.704; p05: 3.34 -> 3.54; p95: 26.6 -> 26.7 |
| real / daytime / peak #6 | cv: 0.8 -> 0.587; median_ratio: 3.99 -> 3.86; over10: 0.182 -> 0.152; over5: 0.41 -> 0.414; p05: 2.61 -> 2.52; p95: 20.4 -> 13.3 |
| real / daytime / peak #7 | cv: 0.629 -> 0.61; median_ratio: 3.96 -> 3.83; p05: 3.32 -> 3.51; p95: 12.1 -> 11.7 |
| real / daytime / zr | cv: 1.28 -> 1.24; median_ratio: 0.741 -> 0.762; n_valid: 480 -> 477; over2: 0.206 -> 0.2; over5: 0.027 -> 0.025; p05: 0.114 -> 0.116; p95: 4.41 -> 3.96; share_no_estimate: 0.04 -> 0.046; under2: 0.348 -> 0.294; under5: 0.119 -> 0.097; within_50pct: 0.356 -> 0.424 |
| real / daytime / zr #2 | cv: 1.63 -> 1.59; median_ratio: 0.682 -> 0.736; over10: 0.051 -> 0.043; over2: 0.156 -> 0.176; over5: 0.055 -> 0.051; p05: 0.189 -> 0.187; p95: 8.41 -> 8.14; under10: 0.014 -> 0.016; under5: 0.059 -> 0.055; within_50pct: 0.486 -> 0.5 |
| real / daytime / zr #3 | cv: 1.01 -> 1.02; median_ratio: 0.682 -> 0.683; over2: 0.156 -> 0.166; p05: 0.234 -> 0.245; p95: 2.88 -> 2.83; under2: 0.308 -> 0.318; under5: 0.02 -> 0.014; within_50pct: 0.478 -> 0.466 |
| real / daytime / zr #4 | cv: 0.642 -> 0.626; median_ratio: 0.768 -> 0.724; over2: 0.062 -> 0.046; p05: 0.285 -> 0.297; p95: 2.05 -> 1.9; under2: 0.26 -> 0.244; within_50pct: 0.566 -> 0.586 |
| real / daytime / zr #5 | cv: 0.321 -> 0.32; median_ratio: 0.946 -> 0.898; p05: 0.526 -> 0.51; p95: 1.49 -> 1.44; under2: 0.012 -> 0.004; within_50pct: 0.94 -> 0.96 |
| real / daytime / zr #6 | cv: 0.224 -> 0.229; median_ratio: 0.872 -> 0.825; p05: 0.696 -> 0.681; p95: 1.37 -> 1.32; within_50pct: 0.992 -> 1 |
| real / daytime / zr #7 | cv: 0.05 -> 0.047; median_ratio: 0.919 -> 0.916; p05: 0.833 -> 0.842 |
| real / night / pc | cv: 1.05 -> 1.08; median_ratio: 1.88 -> 1.86; n_valid: 393 -> 390; over10: 0.023 -> 0.044; over2: 0.43 -> 0.431; over5: 0.13 -> 0.121; p05: 0.826 -> 0.702; p95: 7.22 -> 8.5; share_no_estimate: 0.214 -> 0.22; within_50pct: 0.328 -> 0.323 |
| real / night / pc #2 | cv: 1.23 -> 1.28; median_ratio: 1.75 -> 1.76; n_valid: 430 -> 424; over10: 0.047 -> 0.068; over2: 0.388 -> 0.325; over5: 0.14 -> 0.132; p05: 1.04 -> 1.02; p95: 7.62 -> 12.2; share_no_estimate: 0.14 -> 0.152; within_50pct: 0.27 -> 0.302 |
| real / night / pc #3 | cv: 1.25 -> 1.3; median_ratio: 1.82 -> 1.76; over10: 0.043 -> 0.079; over2: 0.408 -> 0.336; over5: 0.126 -> 0.119; p05: 1.38 -> 1.3; p95: 7.19 -> 12.2; within_50pct: 0.09 -> 0.101 |
| real / night / pc #4 | cv: 1.09 -> 1.17; median_ratio: 1.88 -> 1.84; over10: 0.045 -> 0.087; over2: 0.458 -> 0.38; over5: 0.132 -> 0.115; p05: 1.45 -> 1.41; p95: 7.27 -> 12.2; within_50pct: 0.124 -> 0.139 |
| real / night / pc #5 | cv: 0.698 -> 0.936; median_ratio: 2.12 -> 2.02; over10: 0.006 -> 0.048; over2: 0.574 -> 0.536; over5: 0.106 -> 0.076; p05: 1.5 -> 1.49; p95: 6.76 -> 7.5; within_50pct: 0.058 -> 0.078 |
| real / night / pc #6 | cv: 0.299 -> 0.291; over5: 0.036 -> 0.012; p05: 1.53 -> 1.61; p95: 2.61 -> 2.34; within_50pct: 0.012 -> 0 |
| real / night / pc #7 | cv: 0.065 -> 0.062; median_ratio: 2.16 -> 2.05; over2: 0.814 -> 0.654; p05: 1.96 -> 1.82; p95: 2.4 -> 2.21 |
| real / night / peak | cv: 2.5 -> 2.62; median_ratio: 3.68 -> 4.59; n_valid: 399 -> 381; over10: 0.246 -> 0.273; over2: 0.739 -> 0.832; over5: 0.409 -> 0.467; p05: 0.59 -> 0.908; p95: 209.9 -> 137.9; share_no_estimate: 0.202 -> 0.238; under10: 0.008 -> 0; under2: 0.04 -> 0.008; under5: 0.03 -> 0 |
| real / night / peak #2 | cv: 3.3 -> 2.9; median_ratio: 3.1 -> 3.53; n_valid: 464 -> 458; over10: 0.194 -> 0.175; over2: 0.705 -> 0.812; over5: 0.341 -> 0.323; p05: 0.385 -> 0.977; p95: 275.2 -> 20.3; share_no_estimate: 0.072 -> 0.084; under10: 0.002 -> 0; under2: 0.054 -> 0.024; under5: 0.028 -> 0.009; within_50pct: 0.134 -> 0.105 |
| real / night / peak #3 | cv: 3.86 -> 0.844; median_ratio: 3.34 -> 3.92; n_valid: 491 -> 483; over10: 0.151 -> 0.139; over2: 0.886 -> 0.915; over5: 0.299 -> 0.29; p05: 0.918 -> 0.908; p95: 76.2 -> 14.8; share_no_estimate: 0.018 -> 0.034; under10: 0.002 -> 0; under2: 0.033 -> 0.031; under5: 0.018 -> 0.017; within_50pct: 0.055 -> 0.035 |
| real / night / peak #4 | cv: 4.17 -> 0.736; median_ratio: 4.05 -> 4.27; n_valid: 500 -> 499; over10: 0.126 -> 0.098; over2: 0.874 -> 0.932; over5: 0.338 -> 0.431; p05: 0.675 -> 0.652; p95: 21 -> 14.8; share_no_estimate: 0 -> 0.002; within_50pct: 0.064 -> 0.032 |
| real / night / peak #5 | cv: 0.728 -> 0.529; median_ratio: 5.83 -> 5.65; over2: 0.958 -> 0.988; over5: 0.574 -> 0.672; p05: 2.05 -> 2.55; p95: 13 -> 14.4; within_50pct: 0.038 -> 0 |
| real / night / peak #6 | cv: 0.614 -> 0.423; median_ratio: 6.03 -> 6.48; over5: 0.656 -> 0.866; p05: 3.05 -> 4.66; p95: 11.8 -> 14.4 |
| real / night / peak #7 | cv: 0.295 -> 0.253; median_ratio: 6.91 -> 6.89; over5: 0.944 -> 1; p05: 3.62 -> 5.84; p95: 11.8 -> 12.1 |
| real / night / zr | cv: 0.697 -> 0.686; median_ratio: 0.964 -> 1.1; n_valid: 399 -> 381; over2: 0.07 -> 0.113; p05: 0.326 -> 0.382; p95: 2.38 -> 3.18; share_no_estimate: 0.202 -> 0.238; under10: 0.01 -> 0.013; under2: 0.133 -> 0.097; under5: 0.033 -> 0.024; within_50pct: 0.684 -> 0.682 |
| real / night / zr #2 | cv: 0.579 -> 0.544; median_ratio: 0.956 -> 1.01; n_valid: 464 -> 458; over2: 0.088 -> 0.039; over5: 0 -> 0.002; p05: 0.269 -> 0.26; p95: 2.38 -> 1.99; share_no_estimate: 0.072 -> 0.084; under10: 0.026 -> 0.007; under2: 0.142 -> 0.096; under5: 0.032 -> 0.044; within_50pct: 0.737 -> 0.749 |
| real / night / zr #3 | cv: 0.44 -> 0.408; median_ratio: 0.967 -> 0.968; n_valid: 491 -> 483; over2: 0.031 -> 0.01; p05: 0.265 -> 0.188; p95: 1.73 -> 1.66; share_no_estimate: 0.018 -> 0.034; under2: 0.145 -> 0.12; under5: 0.018 -> 0.064; within_50pct: 0.772 -> 0.781 |
| real / night / zr #4 | cv: 0.396 -> 0.37; median_ratio: 0.916 -> 0.925; n_valid: 500 -> 499; over2: 0.016 -> 0; p05: 0.282 -> 0.284; p95: 1.53 -> 1.54; share_no_estimate: 0 -> 0.002; under10: 0 -> 0.004; under2: 0.144 -> 0.13; under5: 0.012 -> 0.034; within_50pct: 0.802 -> 0.792 |
| real / night / zr #5 | cv: 0.211 -> 0.225; median_ratio: 1 -> 1.01; p05: 0.533 -> 0.515; p95: 1.38 -> 1.33; within_50pct: 0.964 -> 0.942 |
| real / night / zr #6 | cv: 0.098 -> 0.103; median_ratio: 1 -> 1.01; p05: 0.917 -> 0.883 |
| real / night / zr #7 | cv: 0.056 -> 0.069; median_ratio: 1.08 -> 1.14; p05: 0.926 -> 0.969; p95: 1.13 -> 1.21 |
| real / random / pc | cv: 0.774 -> 0.785; median_ratio: 1.99 -> 1.97; over10: 0.01 -> 0.014; over2: 0.494 -> 0.488; over5: 0.046 -> 0.032; p05: 1.09 -> 1.08; p95: 4.88 -> 4.42; within_50pct: 0.24 -> 0.252 |
| real / random / pc #2 | cv: 0.358 -> 0.347; median_ratio: 2.02 -> 1.92; over2: 0.51 -> 0.436; p05: 1.22 -> 1.17; p95: 3.61 -> 3.28; within_50pct: 0.188 -> 0.22 |
| real / random / pc #3 | cv: 0.253 -> 0.234; median_ratio: 2.03 -> 1.93; over2: 0.524 -> 0.444; p05: 1.37 -> 1.33; p95: 3.07 -> 2.85; within_50pct: 0.11 -> 0.124 |
| real / random / pc #4 | cv: 0.219 -> 0.207; median_ratio: 2.1 -> 1.98; over2: 0.59 -> 0.474; p05: 1.47 -> 1.45; p95: 2.96 -> 2.7; within_50pct: 0.062 -> 0.076 |
| real / random / pc #5 | cv: 0.188 -> 0.171; median_ratio: 2.16 -> 2.03; over2: 0.71 -> 0.55; p05: 1.59 -> 1.56; p95: 2.89 -> 2.7; within_50pct: 0.028 -> 0.034 |
| real / random / pc #6 | cv: 0.137 -> 0.124; median_ratio: 2.16 -> 2.03; over2: 0.732 -> 0.548; p05: 1.68 -> 1.63; p95: 2.69 -> 2.48 |
| real / random / pc #7 | cv: 0.075 -> 0.074; median_ratio: 2.19 -> 2.02; over2: 0.922 -> 0.6; p05: 1.96 -> 1.84; p95: 2.5 -> 2.34 |
| real / random / peak | cv: 1.87 -> 2.46; median_ratio: 4.24 -> 4.06; over10: 0.226 -> 0.194; over2: 0.824 -> 0.826; over5: 0.424 -> 0.412; p05: 1.29 -> 1.15; p95: 40.5 -> 34; within_50pct: 0.082 -> 0.1 |
| real / random / peak #2 | cv: 1.45 -> 1.31; median_ratio: 4.32 -> 4.13; over10: 0.142 -> 0.118; over2: 0.902 -> 0.896; over5: 0.42 -> 0.374; p05: 1.53 -> 1.61; p95: 20.9 -> 16.6; within_50pct: 0.04 -> 0.036 |
| real / random / peak #3 | cv: 1.14 -> 1.07; median_ratio: 5.41 -> 5.11; over10: 0.17 -> 0.14; over2: 0.972 -> 0.978; over5: 0.55 -> 0.526; p05: 2.34 -> 2.4; p95: 22 -> 18.6; within_50pct: 0.006 -> 0.002 |
| real / random / peak #4 | cv: 1.19 -> 1.1; median_ratio: 5.5 -> 5.39; over10: 0.188 -> 0.138; over2: 0.998 -> 0.996; over5: 0.59 -> 0.56; p05: 2.79 -> 2.84; p95: 29.1 -> 18.8; within_50pct: 0 -> 0.002 |
| real / random / peak #5 | cv: 1.1 -> 0.859; median_ratio: 7.22 -> 6.54; over10: 0.294 -> 0.234; over5: 0.812 -> 0.748; p05: 3.74 -> 3.62; p95: 38.1 -> 20.9 |
| real / random / peak #6 | cv: 0.931 -> 0.545; median_ratio: 7.87 -> 6.89; over10: 0.318 -> 0.256; over5: 0.886 -> 0.834; p05: 4.46 -> 4.08; p95: 31.9 -> 17.4 |
| real / random / peak #7 | cv: 0.649 -> 0.248; median_ratio: 8.81 -> 8.51; over10: 0.29 -> 0.236; over5: 0.982 -> 0.974; p05: 5.62 -> 5.43; p95: 23.5 -> 12.4 |
| real / random / zr | cv: 0.427 -> 0.402; median_ratio: 0.948 -> 0.957; over2: 0.042 -> 0.034; p05: 0.501 -> 0.518; p95: 1.84 -> 1.86; under2: 0.05 -> 0.048; under5: 0.004 -> 0.002; within_50pct: 0.836 -> 0.84 |
| real / random / zr #2 | cv: 0.262 -> 0.259; median_ratio: 0.937 -> 0.942; p05: 0.633 -> 0.647; p95: 1.43 -> 1.44; within_50pct: 0.956 -> 0.95 |
| real / random / zr #3 | cv: 0.19 -> 0.183; median_ratio: 0.961 -> 0.968; p05: 0.708 -> 0.714; p95: 1.31 -> 1.29; within_50pct: 0.994 -> 0.996 |
| real / random / zr #4 | cv: 0.153 -> 0.154; median_ratio: 0.968 -> 0.974; p05: 0.744 -> 0.752; p95: 1.21 -> 1.22; within_50pct: 0.994 -> 0.996 |
| real / random / zr #5 | cv: 0.105 -> 0.104; median_ratio: 0.969 -> 0.984; p05: 0.818 -> 0.82; p95: 1.14 -> 1.16 |
| real / random / zr #6 | cv: 0.085 -> 0.092; median_ratio: 0.954 -> 0.974; p05: 0.829 -> 0.821; p95: 1.1 -> 1.13 |
| real / random / zr #7 | cv: 0.052 -> 0.058; median_ratio: 0.973 -> 0.987; p05: 0.89 -> 0.888; p95: 1.06 -> 1.08 |
| real / seasonal / pc | cv: 0.618 -> 0.577; median_ratio: 2.02 -> 1.93; over10: 0.008 -> 0.004; over2: 0.512 -> 0.462; over5: 0.04 -> 0.03; p05: 1.06 -> 0.985; p95: 4.32 -> 4.07; within_50pct: 0.22 -> 0.25 |
| real / seasonal / pc #2 | cv: 0.404 -> 0.388; median_ratio: 1.95 -> 1.84; over2: 0.448 -> 0.374; over5: 0.014 -> 0.006; p05: 1.12 -> 1.09; p95: 3.72 -> 3.5; within_50pct: 0.204 -> 0.244 |
| real / seasonal / pc #3 | cv: 0.391 -> 0.396; median_ratio: 2.1 -> 1.98; over2: 0.552 -> 0.492; p05: 1.38 -> 1.3; p95: 3.79 -> 3.49; within_50pct: 0.086 -> 0.122 |
| real / seasonal / pc #4 | cv: 0.279 -> 0.262; median_ratio: 2.1 -> 1.96; over2: 0.566 -> 0.472; over5: 0.002 -> 0; p05: 1.45 -> 1.4; p95: 3.37 -> 3.17; within_50pct: 0.066 -> 0.088 |
| real / seasonal / pc #5 | cv: 0.205 -> 0.194; median_ratio: 2.18 -> 2.01; over2: 0.622 -> 0.508; p05: 1.56 -> 1.51; p95: 2.88 -> 2.72; within_50pct: 0.036 -> 0.044 |
| real / seasonal / pc #6 | cv: 0.169 -> 0.167; median_ratio: 2.21 -> 2.04; over2: 0.7 -> 0.544; p05: 1.6 -> 1.55; p95: 2.76 -> 2.58; within_50pct: 0.016 -> 0.026 |
| real / seasonal / pc #7 | cv: 0.065 -> 0.072; median_ratio: 2.26 -> 2.05; over2: 0.918 -> 0.602; p05: 1.96 -> 1.74; p95: 2.44 -> 2.18 |
| real / seasonal / peak | cv: 3.06 -> 3.58; median_ratio: 4.03 -> 4.07; over10: 0.194 -> 0.166; over2: 0.802 -> 0.81; over5: 0.4 -> 0.372; p05: 1.41 -> 1.2; p95: 65.5 -> 28.8; under2: 0 -> 0.002; within_50pct: 0.07 -> 0.082 |
| real / seasonal / peak #2 | cv: 2.51 -> 2.99; median_ratio: 4.04 -> 4.14; over10: 0.17 -> 0.162; over2: 0.846 -> 0.872; over5: 0.37 -> 0.378; p05: 1.58 -> 1.48; p95: 29.9 -> 21.9; within_50pct: 0.042 -> 0.052 |
| real / seasonal / peak #3 | cv: 0.97 -> 0.919; median_ratio: 4.32 -> 4.4; over10: 0.138 -> 0.162; over2: 0.952 -> 0.948; over5: 0.39 -> 0.426; p05: 2.02 -> 2; p95: 19.1 -> 18.2 |
| real / seasonal / peak #4 | cv: 0.955 -> 0.801; median_ratio: 5.51 -> 5.83; over10: 0.214 -> 0.212; over2: 0.982 -> 0.976; over5: 0.556 -> 0.592; p05: 2.58 -> 2.44; p95: 23.9 -> 19.4; within_50pct: 0.002 -> 0 |
| real / seasonal / peak #5 | cv: 0.974 -> 0.538; median_ratio: 7.87 -> 7.3; over10: 0.304 -> 0.258; over2: 1 -> 0.994; over5: 0.762 -> 0.798; p05: 3.29 -> 3.75; p95: 29.2 -> 18 |
| real / seasonal / peak #6 | cv: 1.01 -> 0.456; median_ratio: 8.81 -> 8.7; over10: 0.428 -> 0.38; over5: 0.868 -> 0.916; p05: 3.59 -> 4.67; p95: 31.8 -> 18 |
| real / seasonal / peak #7 | cv: 0.556 -> 0.286; median_ratio: 8.81 -> 8.7; over10: 0.36 -> 0.288; p05: 5.8 -> 7.17; p95: 26.1 -> 18.2 |
| real / seasonal / zr | cv: 0.568 -> 0.545; median_ratio: 0.903 -> 0.923; p05: 0.409 -> 0.428; p95: 1.75 -> 1.69; under2: 0.098 -> 0.09; within_50pct: 0.788 -> 0.818 |
| real / seasonal / zr #2 | cv: 0.329 -> 0.322; median_ratio: 0.91 -> 0.918; p05: 0.481 -> 0.495; p95: 1.49 -> 1.5; under2: 0.064 -> 0.052; within_50pct: 0.886 -> 0.9 |
| real / seasonal / zr #3 | cv: 0.262 -> 0.256; median_ratio: 0.94 -> 0.954; p05: 0.574 -> 0.567; p95: 1.4 -> 1.41; within_50pct: 0.956 -> 0.962 |
| real / seasonal / zr #4 | cv: 0.201 -> 0.202; median_ratio: 0.955 -> 0.96; p05: 0.665 -> 0.651; p95: 1.29 -> 1.28; under2: 0.004 -> 0.01; within_50pct: 0.99 -> 0.984 |
| real / seasonal / zr #5 | cv: 0.152 -> 0.161; median_ratio: 0.961 -> 0.959; p05: 0.732 -> 0.717; p95: 1.2 -> 1.24 |
| real / seasonal / zr #6 | cv: 0.142 -> 0.157; median_ratio: 0.943 -> 0.946; p05: 0.755 -> 0.735; p95: 1.19 -> 1.23 |
| real / seasonal / zr #7 | cv: 0.097 -> 0.118; median_ratio: 0.975 -> 0.988; p05: 0.805 -> 0.778; p95: 1.1 -> 1.12 |
| real / triggered / pc | cv: 1.39 -> 1.11; median_ratio: 2.65 -> 2.56; n_valid: 466 -> 456; over10: 0.099 -> 0.066; over2: 0.648 -> 0.682; over5: 0.234 -> 0.143; p05: 0.916 -> 0.986; p95: 16.8 -> 11.8; share_no_estimate: 0.068 -> 0.088; within_50pct: 0.23 -> 0.178 |
| real / triggered / pc #2 | cv: 1.6 -> 1.25; median_ratio: 2.27 -> 2.32; n_valid: 477 -> 472; over10: 0.044 -> 0.049; over2: 0.623 -> 0.644; over5: 0.195 -> 0.119; p05: 1.08 -> 1.19; p95: 8.05 -> 8.03; share_no_estimate: 0.046 -> 0.056; within_50pct: 0.14 -> 0.127 |
| real / triggered / pc #3 | cv: 0.936 -> 0.469; median_ratio: 2.18 -> 2.17; over10: 0.052 -> 0; over2: 0.609 -> 0.601; over5: 0.121 -> 0.054; p05: 1.17 -> 1.44; p95: 10 -> 5.38; within_50pct: 0.125 -> 0.083 |
| real / triggered / pc #4 | cv: 0.735 -> 0.385; median_ratio: 2.17 -> 2.13; over10: 0.032 -> 0; over2: 0.604 -> 0.578; over5: 0.048 -> 0.028; p05: 1.52 -> 1.47; p95: 4.7 -> 4.05; within_50pct: 0.032 -> 0.07 |
| real / triggered / pc #5 | cv: 0.221 -> 0.219; median_ratio: 1.98 -> 1.99; over2: 0.484 -> 0.462; p05: 1.57 -> 1.63; p95: 3 -> 2.92 |
| real / triggered / pc #6 | cv: 0.173 -> 0.161; median_ratio: 2.23 -> 2.2; over2: 0.78 -> 0.738; p05: 1.71 -> 1.68; p95: 2.89 -> 2.84; within_50pct: 0.004 -> 0 |
| real / triggered / pc #7 | cv: 0.096 -> 0.08; median_ratio: 2.49 -> 2.43; over2: 0.988 -> 0.96; p05: 2.04 -> 2.01; p95: 2.74 -> 2.62 |
| real / triggered / peak | cv: 2.06 -> 2.36; median_ratio: 7 -> 7.98; n_valid: 410 -> 414; over10: 0.432 -> 0.454; over2: 0.807 -> 0.857; over5: 0.588 -> 0.606; p05: 0.923 -> 0.726; p95: 346.6 -> 300.9; share_no_estimate: 0.18 -> 0.172; under10: 0.01 -> 0; under2: 0.015 -> 0.007; under5: 0.01 -> 0; within_50pct: 0.12 -> 0.111 |
| real / triggered / peak #2 | cv: 2.28 -> 2.74; median_ratio: 5.64 -> 6.21; n_valid: 479 -> 477; over10: 0.426 -> 0.407; over2: 0.864 -> 0.91; over5: 0.545 -> 0.562; p05: 1.09 -> 1.43; p95: 614.5 -> 50.9; share_no_estimate: 0.042 -> 0.046; under2: 0 -> 0.002; within_50pct: 0.075 -> 0.052 |
| real / triggered / peak #3 | cv: 3.08 -> 2.28; median_ratio: 4.73 -> 5.45; over10: 0.265 -> 0.187; over2: 0.918 -> 0.982; over5: 0.462 -> 0.53; p05: 1.39 -> 2.23; p95: 176.6 -> 16.2; within_50pct: 0.056 -> 0.008 |
| real / triggered / peak #4 | cv: 3.04 -> 0.807; median_ratio: 5.38 -> 5.83; over10: 0.238 -> 0.184; over2: 0.936 -> 0.958; over5: 0.562 -> 0.546; p05: 1.88 -> 2.35; p95: 167 -> 17.9; within_50pct: 0.012 -> 0 |
| real / triggered / peak #5 | cv: 0.714 -> 0.454; median_ratio: 6.52 -> 6.96; over10: 0.348 -> 0.326; over5: 0.654 -> 0.774; p05: 2.87 -> 2.82; p95: 15.5 -> 14.4 |
| real / triggered / peak #6 | cv: 0.813 -> 0.381; median_ratio: 8.81 -> 10.4; over10: 0.412 -> 0.524; over5: 0.814 -> 0.878; p05: 2.91 -> 4.19 |
| real / triggered / peak #7 | cv: 0.374 -> 0.35; median_ratio: 8.81 -> 8.7; over5: 0.94 -> 1; p05: 3.62 -> 5.84 |
| real / triggered / zr | cv: 1.33 -> 0.918; median_ratio: 1.49 -> 1.51; n_valid: 410 -> 414; over10: 0.024 -> 0.01; over2: 0.346 -> 0.377; over5: 0.054 -> 0.043; p05: 0.287 -> 0.363; p95: 5 -> 4.48; share_no_estimate: 0.18 -> 0.172; under10: 0.017 -> 0.014; under2: 0.163 -> 0.087; under5: 0.02 -> 0.019; within_50pct: 0.339 -> 0.403 |
| real / triggered / zr #2 | cv: 0.799 -> 0.644; median_ratio: 1.49 -> 1.44; n_valid: 479 -> 477; over2: 0.263 -> 0.312; over5: 0.052 -> 0.034; p05: 0.35 -> 0.487; p95: 5.02 -> 4.01; share_no_estimate: 0.042 -> 0.046; under2: 0.125 -> 0.055; within_50pct: 0.384 -> 0.465 |
| real / triggered / zr #3 | cv: 0.539 -> 0.403; median_ratio: 1.35 -> 1.36; over2: 0.076 -> 0.092; p05: 0.49 -> 0.596; p95: 2.74 -> 2.47; under2: 0.056 -> 0.034; under5: 0 -> 0.008; within_50pct: 0.618 -> 0.62 |
| real / triggered / zr #4 | cv: 0.358 -> 0.3; median_ratio: 1.45 -> 1.47; over2: 0.12 -> 0.084; p05: 0.725 -> 0.814; p95: 2.41 -> 2.2; under2: 0.022 -> 0; within_50pct: 0.556 -> 0.568 |
| real / triggered / zr #5 | cv: 0.188 -> 0.192; over2: 0.042 -> 0.056; p05: 1.05 -> 0.943; p95: 1.95 -> 2.01; within_50pct: 0.6 -> 0.606 |
| real / triggered / zr #6 | cv: 0.181 -> 0.171; median_ratio: 1.36 -> 1.31; over2: 0.078 -> 0; p05: 1.11 -> 1.13; p95: 2.03 -> 1.96; within_50pct: 0.722 -> 0.788 |
| real / triggered / zr #7 | cv: 0.084 -> 0.093; median_ratio: 1.42 -> 1.38; p05: 1.17 -> 1.16; p95: 1.54 -> 1.56; within_50pct: 0.842 -> 0.83 |

**Virtual campaigns: virtual_campaigns/days_needed.csv**

| row | changed (column: old -> new) |
|---|---|
| half_duty / daytime / hybrid | days_for_90pct_within_50pct: 180 -> 90 |
| real / seasonal / zr | days_for_90pct_within_50pct: 20 -> 10 |
| steady / daytime / hybrid | days_for_90pct_within_50pct: 60 -> 90 |
| steady / daytime / zr | days_for_90pct_within_50pct: 20 -> 30 |
| steady / random / pc | days_for_90pct_within_50pct: 10 -> 20 |
| steady / triggered / pc | days_for_90pct_within_50pct: 60 -> Inf |
| steady / triggered / zr | days_for_90pct_within_50pct: 30 -> 60 |

**Virtual campaigns: virtual_campaigns/episode_capture.csv**

| row | changed (column: old -> new) |
|---|---|
| daytime | burden_per_time: 0.619 -> 0.629; burden_share: 0.184 -> 0.187; episodes10_share: 0.126 -> 0.141; episodes5_share: 0.138 -> 0.153 |
| night | burden_per_time: 1.28 -> 1.27; burden_share: 0.64 -> 0.637; episodes10_share: 0.791 -> 0.778; episodes5_share: 0.708 -> 0.695; hite_dominated_step_share: 0.377 -> 0.371 |
| triggered | burden_per_time: 2.12 -> 2.11; burden_share: 0.697 -> 0.707; hite_dominated_step_share: 0.246 -> 0.252; time_share: 0.329 -> 0.334 |

## Tables added

- Methane figure panel b
- Methane figure panel c
- Methane figure panel d
- Methane figure panel e
- Methane figure panel a (wind rose, survey intervals)
- H2S hourly by site, instrument segment and year
- H2S Theil-Sen trends within segments (deseasonalised monthly)
- H2S by regional wind sector (30 deg; calm < 0.8 m/s as NA)
- Fenceline open-path benzene, hourly, by path and year
- Mobile surveys summary (per survey day statistics)
- Car transects by drive
- Benchmarks (primary sources)
- Measured values against benchmarks (like averaging times only)
- H2S by site and year vs benchmarks (as reported and gain-corrected)
- Suncor Method 325 sampler annual means vs chronic benchmarks; implied lifetime risk (fenceline, not residential)
- Suncor Method 325 delta-c vs the 9 ug/m3 action level (not health-based)
- CCND benzene by site and year
- Open-path fenceline benzene by path
- Hite car transects: Weller 2019 and Tettenborn 2025 street-leak algorithms beside step 71's mass balance
- Context: both algorithms over car plumes narrower than 160 m (no source attribution)
- Site positions and instruments by date
- Step 126: held values in the native 5-min H2S (T101 alternates H2S/SO2 about every 10 min and holds the last H2S value)
- Step 126: Hite ratio estimate (step 30 Part C) with trailing 10-min / 1-h concentration means
- Step 126: CM8 conditional probability (T101 era) at 5 min, 10 min, 1 h

## Tables removed

- 

## Rows added to existing tables

- Placebo-source map summary: Hite 95% day-bootstrap / 18.4-23.8
- Source configurations (step 81): C6_plant_delgany / 39.4-50.8
- Source configurations (step 81): C2_main_north / 34.3-56.1
- Source configurations (step 81): C1_uniform / 33.7-41.1
- Source configurations (step 81): C3_headworks_liquid / 36.5-45.8
- Source configurations (step 81): C5_digesters_liquid / 35.3-43.5
- Source configurations (step 81): C0_point_pair / 29.1-35.5
- Source configurations (step 81): C4_digesters_solids / 29.4-36.6
- Step 109: reconciliation, benzene: Suncor benzene, Method 325 temporal fit (primary in suncor/08) / t/yr / two-way FE (sampler + period) regression of 2-week sampler values on modelled footprint, NNLS; period-block bootstrap / 815 samples, 51 two-week periods (fence Met 1 wind era); record: WebFIRE reports 2022 Q3-2025 Q4, EIP copies 2018-2022 and Jan-Sep 2026 (primary by the owner's decision, 18 Dec 2026) / Suncor uniform over fence polygon, 3 m / Suncor fence Met 1 / sampler and period fixed effects / 16 Method 325 samplers / suncor/results/method325_suncor_benzene_rate_H3_fence_twoway_combined.csv / Uses period-to-period changes at each sampler as the fence wind shifts; the uniform-fence geometry spreads the source over 1.5 km, so it measures the whole facility's average, not the south hotspot.
- Step 109: reconciliation, benzene: same, with P66 and Hite as competing sources / t/yr / as above / as above / as above; P66 0, Hite 0 t/yr fitted / as above / as above / as above / suncor/results/method325_suncor_benzene_rate_H3_fence_twoway_combined.csv / P66 and Hite take nothing, so the Suncor rate is unchanged.
- Step 109: reconciliation, benzene: same, Suncor at 20 m / t/yr / as above / as above / Suncor uniform over fence polygon, 20 m / as above / as above / as above / suncor/results/method325_suncor_benzene_rate_H20_fence_twoway_combined.csv / A 20 m release puts less at the samplers per g/s, so a larger rate is needed; the interval is wide.
- Step 109: reconciliation, benzene: same, WebFIRE 2026 Q1-Q3 reports in place of the EIP 2026 copies (sensitivity) / t/yr / as above / 815 samples, 51 periods / as above / as above / as above / as above / suncor/results/method325_suncor_benzene_rate_H3_fence_twoway_combined_webfire2026.csv / Same periods; the WebFIRE and EIP copies of 2026 differ slightly, and the rate moves within its interval.
- Step 109: reconciliation, benzene: same, periods to 31 Dec 2025 only (sensitivity) / t/yr / as above / 512 samples, 32 periods / as above / as above / as above / as above / suncor/results/method325_suncor_benzene_rate_H3_fence_twoway_combined_to2025-12-31.csv / Fewer periods (2026 dropped), so a wider interval; still above the shuffled-period p95.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R fugitive air, reporting year 2022 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1322221083278/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R stack air, reporting year 2022 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1322221083278/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R total air (fugitive + stack), reporting year 2022 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1322221083278/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R fugitive air, reporting year 2023 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1323221917608/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R stack air, reporting year 2023 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1323221917608/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R total air (fugitive + stack), reporting year 2023 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1323221917608/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R fugitive air, reporting year 2024 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1324222953275/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R stack air, reporting year 2024 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1324222953275/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, benzene: Suncor benzene, TRI Form R total air (fugitive + stack), reporting year 2024 / t/yr / inventory (TRI Form R, facility estimate) / EPA Envirofacts TRI, TRIFID 80022CNCDN5801B: https://data.epa.gov/efservice/tri.tri_release_qty/doc_ctrl_num/equals/1324222953275/JSON / Facility-reported estimate (basis code O, other approaches); not a measurement.
- Step 109: reconciliation, H2S: Suncor H2S, primary (step 30) / t/yr / zeros-retained ratio sum(enh)/sum(footprint) on Suncor-dominant transport steps (dominance 0.3), median over 8 sites; day-block bootstrap / 2025 transport hours, 1401 site-days with dominant steps / point at SOURCES$Suncor, 20 m / CM8-scaled regional / centred 6-h rolling 10th percentile / 8 CCND sites / results/estimates.csv / Paper primary; same estimator and geometry convention as Hite.
- Step 109: reconciliation, H2S: same, point at 3 m / t/yr / as above / 1402 site-days / point, 3 m / as above / as above / as above / results/suncor_geometry/summary.csv / Release height matters little (-3%).
- Step 109: reconciliation, H2S: same, uniform over the fence polygon at 3 m / t/yr / as above / 1524 site-days / 75 points over the fence polygon, 3 m / as above / as above / as above / results/suncor_geometry/summary.csv / Spreading the source widens the angular sector where Suncor 'dominates' at far sites; more observed enhancement (other sources in that sector) is admitted while the modelled footprint barely grows, so far-site ratios inflate and the 8-site median rises 2.4x.
- Step 109: reconciliation, H2S: Suncor H2S at CM2 only (suncor/05) / t/yr / zeros-retained ratio on steps where Suncor >= 80% of Suncor + Hite + P66 footprint; week-block bootstrap / 14752 5-min steps, 2025, ws >= 0.5 m/s / fence area, 3 m / CM2's own vane / CM2 rolling 10th percentile / CM2 / suncor/results/cm2_suncor_rates_H3_roll.csv / Single near-field site with its own wind; agrees with the near-site values.
- Step 109: reconciliation, H2S: same, 20 m / t/yr / as above / 14675 steps / fence area, 20 m / as above / as above / CM2 / suncor/results/cm2_suncor_rates_H20_roll.csv / Height sensitivity at CM2.
- Step 109: reconciliation, H2S: Suncor H2S, CM2 sector NNLS (step 102 scenario A) / t/yr / NNLS of CM2 hourly enhancement on footprints (Hite, Suncor, asphalt) over all CM2 transport hours / 1254 CM2 sector hours / fence area, 3 m / CM8-scaled regional / rolling 10th percentile / CM2 / results/refinery_scenarios/fits.csv / Uses all CM2 transport hours rather than dominant steps only.
- Suncor peak-selection test (step 85), inflation over truth: Step 67 product of factors / interaction / 22.8 / 0.69 / key_numbers peak_bias; peak_bias/peak_bias_factors.csv (scripts/67)
- Suncor peak-selection test (step 85), inflation over truth: Modelled Hite share outside 08-18 MST / 0.614-0.838 (median 0.793) / computed here from burden_hite_by_hour.csv (scripts/68)
- Suncor peak-selection test (step 85), inflation over truth: Step 78 regression: original-sensor sites vs T101 (x, p); distance slope (p); n sites / x1.82 (p = 0.0676); slope 0.112 (p = 0.688); n = 8 / computed here, same lm as scripts/78 line 117, on instrument_gap_by_site.csv
- Suncor peak-selection test (step 85), inflation over truth: Residual scan peak / 8.51 t/yr (CM6, CM9 excluded); README: 550 m W of Hite centre, 9-12 t/yr. 'Site total about 30' = 20.7 + 9.8, not computed by any script / key_numbers unknown_source_2025 (scripts/44)
- Suncor peak-selection test (step 85), inflation over truth: Discussion / Refinery plume-conditioned vs zeros-retained / Q4 2025 plume-conditioned median 19.5 t/yr vs Q4 zeros-retained 10.1; 2025 zeros-retained  7.7. The draft's 26-29 has no code / key_numbers invert_q4_2025, invert_2024_2025 (scripts/30)
- Suncor peak-selection test (step 85), inflation over truth: Suncor / Step 85 units and truth / real-data values are t/yr (H2S peak 260.2, zeros off-axis 6.85; benzene 756.7, 20.0); truth H2S 7.32 t/yr (network estimate), benzene 5 t/yr; 20 replicates / suncor_peak/*.csv (scripts/85)

## Rows removed from existing tables

- Placebo-source map summary: Hite 95% day-bootstrap / 17.8-22.5
- Source configurations (step 81): C6_plant_delgany / 43.3-54.9
- Source configurations (step 81): C2_main_north / 35.4-59.1
- Source configurations (step 81): C1_uniform / 33.7-41.4
- Source configurations (step 81): C3_headworks_liquid / 38.3-49.3
- Source configurations (step 81): C5_digesters_liquid / 36.2-45.6
- Source configurations (step 81): C4_digesters_solids / 29.8-38.1
- Source configurations (step 81): C0_point_pair / 28.0-34.7
- Data coverage: mobile labs by year: AERMOD real-data Hite / hourly AERMOD steps only (hour-ending match), CM8 met, step 52/30 frame / paper_figs/fig2_estimates.csv (step 56)
- Data coverage: mobile labs by year: AERMOD real-data Hite / hourly AERMOD steps only (hour-ending match), CM8 met, step 52/30 frame / paper_figs/fig2_estimates.csv (step 56) #2
- Data coverage: mobile labs by year: AERMOD real-data Hite / 5-min grid, each 5-min step given its hour's AERMOD footprint (step 63) / key_numbers aermod_osse
- Data coverage: mobile labs by year: Gaussian real-data Hite (step 63 frame) / same as primary / key_numbers aermod_osse
- Data coverage: mobile labs by year: Birch-wind Q4 2025 Hite / network 18.9; Birch receptor 16.4 / wind birch, receptors ccnd_birch (CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH) / birch_wind/birch_wind_rerun.csv (step 53)
- Data coverage: mobile labs by year: Birch-wind Q4 2025 Hite / network 16.4; Birch receptor 16.4 / wind birch, receptors birch_only (BIRCH) / birch_wind/birch_wind_rerun.csv (step 53)
- Data coverage: mobile labs by year: Birch-wind Q4 2025 Hite / network 21.6; Birch receptor 21.6 / wind cm8, receptors ccnd_birch (CM1,CM2,CM3,CM4,CM5,CM7,CM8,CM10,BIRCH) / birch_wind/birch_wind_rerun.csv (step 53)
- Data coverage: mobile labs by year: Birch-wind Q4 2025 Hite / network 21.6; Birch receptor 21.6 / wind cm8, receptors birch_only (BIRCH) / birch_wind/birch_wind_rerun.csv (step 53)
- Data coverage: mobile labs by year: Mobile-lab H2S mean excess / 14.4 (12-16.5) / step 54: all points 0.2-2 km on the modelled plume axis, mean minus off-axis mean, / model ppb per t/yr; mean and range over HRRR/CM8 wind and 2 kernels (= fig 2) / mobile_check/mobile_43ppb_check.csv
- Data coverage: mobile labs by year: Mobile-lab H2S mean excess / 8.94 (95% -1.23 to 20.1) / step 60 sector estimator, 5-s bins, Hite-only axis 0.3-3 km vs control > 60 deg, HRRR wind, hotspots + WNW masked / methane/methane_hite_emission.csv
- Data coverage: mobile labs by year: Mobile-lab H2S mean excess / 16.1 (95% -2.51 to 34.9) / step 60 sector estimator, 5-s bins, Hite-only axis 0.3-3 km vs control > 60 deg, CCND wind, hotspots + WNW masked / methane/methane_hite_emission.csv
- Step 109: reconciliation, benzene: Suncor benzene, Method 325 temporal fit (primary in suncor/08) / t/yr / two-way FE (sampler + period) regression of 2-week sampler values on modelled footprint, NNLS; period-block bootstrap / 815 samples, 51 two-week periods (fence Met 1 wind era) / Suncor uniform over fence polygon, 3 m / Suncor fence Met 1 / sampler and period fixed effects / 16 Method 325 samplers / origin/suncor-import:suncor/results/method325_suncor_benzene_rate_H3_fence_twoway_combined.csv / Uses period-to-period changes at each sampler as the fence wind shifts; the uniform-fence geometry spreads the source over 1.5 km, so it measures the whole facility's average, not the south hotspot.
- Step 109: reconciliation, benzene: same, with P66 and Hite as competing sources / t/yr / as above / as above / as above; P66 0, Hite 0 t/yr fitted / as above / as above / as above / origin/suncor-import:suncor/results/method325_suncor_benzene_rate_H3_fence_twoway_combined.csv / P66 and Hite take nothing, so the Suncor rate is unchanged.
- Step 109: reconciliation, benzene: same, Suncor at 20 m / t/yr / as above / as above / Suncor uniform over fence polygon, 20 m / as above / as above / as above / origin/suncor-import:suncor/results/method325_suncor_benzene_rate_H20_fence_twoway_combined.csv / A 20 m release puts less at the samplers per g/s, so a larger rate is needed; the interval is wide.
- Step 109: reconciliation, H2S: Suncor H2S, primary (step 30) / t/yr / zeros-retained ratio sum(enh)/sum(footprint) on Suncor-dominant transport steps (dominance 0.3), median over 8 sites; day-block bootstrap / 2025 transport hours, 1392 site-days with dominant steps / point at SOURCES$Suncor, 20 m / CM8-scaled regional / centred 6-h rolling 10th percentile / 8 CCND sites / results/estimates.csv / Paper primary; same estimator and geometry convention as Hite.
- Step 109: reconciliation, H2S: same, point at 3 m / t/yr / as above / 1393 site-days / point, 3 m / as above / as above / as above / results/suncor_geometry/summary.csv / Release height matters little (-3%).
- Step 109: reconciliation, H2S: same, uniform over the fence polygon at 3 m / t/yr / as above / 1511 site-days / 75 points over the fence polygon, 3 m / as above / as above / as above / results/suncor_geometry/summary.csv / Spreading the source widens the angular sector where Suncor 'dominates' at far sites; more observed enhancement (other sources in that sector) is admitted while the modelled footprint barely grows, so far-site ratios inflate and the 8-site median rises 2.4x.
- Step 109: reconciliation, H2S: Suncor H2S at CM2 only (suncor/05) / t/yr / zeros-retained ratio on steps where Suncor >= 80% of Suncor + Hite + P66 footprint; week-block bootstrap / 14752 5-min steps, 2025, ws >= 0.5 m/s / fence area, 3 m / CM2's own vane / CM2 rolling 10th percentile / CM2 / origin/suncor-import:suncor/results/cm2_suncor_rates_H3_roll.csv / Single near-field site with its own wind; agrees with the near-site values.
- Step 109: reconciliation, H2S: same, 20 m / t/yr / as above / 14675 steps / fence area, 20 m / as above / as above / CM2 / origin/suncor-import:suncor/results/cm2_suncor_rates_H20_roll.csv / Height sensitivity at CM2.
- Step 109: reconciliation, H2S: Suncor H2S, CM2 sector NNLS (step 102 scenario A) / t/yr / NNLS of CM2 hourly enhancement on footprints (Hite, Suncor, asphalt) over all CM2 transport hours / 1091 CM2 sector hours / fence area, 3 m / CM8-scaled regional / rolling 10th percentile / CM2 / results/refinery_scenarios/fits.csv / Uses all CM2 transport hours rather than dominant steps only.
- Suncor peak-selection test (step 85), inflation over truth: Step 67 product of factors / interaction / 24.3 / 0.7 / key_numbers peak_bias; peak_bias/peak_bias_factors.csv (scripts/67)
- Suncor peak-selection test (step 85), inflation over truth: Modelled Hite share outside 08-18 MST / 0.639-0.838 (median 0.793) / computed here from burden_hite_by_hour.csv (scripts/68)
- Suncor peak-selection test (step 85), inflation over truth: Step 78 regression: original-sensor sites vs T101 (x, p); distance slope (p); n sites / x1.85 (p = 0.053); slope 0.168 (p = 0.526); n = 8 / computed here, same lm as scripts/78 line 117, on instrument_gap_by_site.csv
- Suncor peak-selection test (step 85), inflation over truth: Residual scan peak / 9.8 t/yr (CM6, CM9 excluded); README: 550 m W of Hite centre, 9-12 t/yr. 'Site total about 30' = 20.7 + 9.8, not computed by any script / key_numbers unknown_source_2025 (scripts/44)
- Suncor peak-selection test (step 85), inflation over truth: Discussion / Refinery plume-conditioned vs zeros-retained / Q4 2025 plume-conditioned median 19.5 t/yr vs Q4 zeros-retained 10.1; 2025 zeros-retained 7.32. The draft's 26-29 has no code / key_numbers invert_q4_2025, invert_2024_2025 (scripts/30)
- Suncor peak-selection test (step 85), inflation over truth: Suncor / Step 85 units and truth / real-data values are t/yr (H2S peak 260.2, zeros off-axis 6.85; benzene 756.7, 20.0); truth H2S 7.32 t/yr (network estimate), benzene 5 t/yr; 10 replicates / suncor_peak/*.csv (scripts/85)

## key_numbers.json values changed, added or removed (section / name)

- aermod_osse / ag_implied: 47.6 -> 52.1
- aermod_osse / ag_implied_p05: 37.8 -> 41.8
- aermod_osse / ag_implied_p95: 56.5 -> 63.8
- aermod_osse / ag_intercept: 5.19 -> 5.25
- aermod_osse / ag_ratio_q20: 0.575 -> 0.555
- aermod_osse / ag_slope: 0.331 -> 0.314
- aermod_osse / ga0_implied: 29.4 -> 30.9
- aermod_osse / ga0_intercept: 7.43 -> 7.67
- aermod_osse / ga0_ratio_q20: 0.65 -> 0.644
- aermod_osse / ga0_slope: 0.304 -> 0.291
- aermod_osse / ga15_implied: 27.7 -> 28.1
- aermod_osse / gg0_ratio_q20: 0.942 -> 0.943
- aermod_osse / gg15_implied: 24.9 -> 26.3
- aermod_osse / gg15_intercept: 6.59 -> 6.62
- aermod_osse / gg15_slope: 0.577 -> 0.56
- aermod_osse / real_gaussian_transport: 20.7 -> 21.4
- aermod_osse_harmonised / aa_implied: 15.6 -> 17.1
- aermod_osse_harmonised / aa_slope: 0.613 -> 0.61
- aermod_osse_harmonised / ag_implied: 55.5 -> 56.1
- aermod_osse_harmonised / ag_ratio20: 0.721 -> 0.725
- aermod_osse_harmonised / ag_slope: 0.363 -> 0.365
- aermod_osse_harmonised / ga0_implied: 27.5 -> 32.3
- aermod_osse_harmonised / ga0_ratio20: 0.588 -> 0.575
- aermod_osse_harmonised / ga0_slope: 0.319 -> 0.314
- aermod_osse_harmonised / gg15_implied: 22.9 -> 23
- aermod_osse_harmonised / gg15_slope: 0.703 -> 0.739
- aermod_osse_harmonised / real_aermod: 14.9 -> 16
- aermod_osse_harmonised / real_gaussian: 27.3 -> 27.8
- car_leak_algorithms / n_transects: (new) -> 4
- car_leak_algorithms / plumes_in_file: (new) -> 853
- car_leak_algorithms / tettenborn_lpm_hite_range: (new) -> 1.26-431
- car_leak_algorithms / tettenborn_plume_median_lpm: (new) -> 2.03
- car_leak_algorithms / weller_lpm_hite_range: (new) -> NA-NA
- car_leak_algorithms / weller_plume_median_lpm: (new) -> 0.886
- community_burden / birch_hite_share: 0.015 -> 0.0156
- community_burden / cm8_hite_share: 0.0845 -> 0.0874
- descriptive / ccnd_h2s_2025_network_mean: 2.07 -> 1.92
- descriptive / ccnd_h2s_2025_network_p99: 17.4 -> 15.9
- descriptive_openair / birch_h2s_hours: (new) -> 5,158
- descriptive_openair / birch_h2s_max: (new) -> 35.2
- descriptive_openair / birch_h2s_p99_2025: (new) -> 18.6
- descriptive_openair / ccnd_share_exact_zero_ramp_2024_median: (new) -> 0.724
- descriptive_openair / ccnd_share_exact_zero_t101_2025_median: (new) -> 0.278
- descriptive_openair / theilsen_segments_fitted: (new) -> 15
- descriptive_openair / theilsen_segments_p_lt_0.05: (new) -> 12
- detect_q4_2025 / chem_agree: 0.721 -> 0.674
- detect_q4_2025 / n_Hite: 34 -> 36
- detect_q4_2025 / n_Refinery: 11 -> 13
- detect_q4_2025 / n_ambiguous: 74 -> 70
- estimator_selection / ctl_suncor_diff: 0.196 -> 0.235
- estimator_selection / cw_Q: 11.9 -> 12.3
- estimator_selection / cw_clean_Q: 11 -> 10.6
- estimator_selection / cw_implied: 21.1 -> 20.5
- estimator_selection / cw_selfsub_base15: 0.014 -> 0.0115
- estimator_selection / nrep: 2 -> 20
- estimator_selection / q10_Q: 20.7 -> 21.4
- estimator_selection / q10_implied: 28.4 -> 26.5
- estimator_selection / q10_selfsub_base15: 0.00612 -> 0.00697
- estimator_selection / ranking: q50_24h>q10_6h>crosswind>gam>upwind -> q50_24h>q10_6h>upwind>crosswind>gam
- health_benchmarks / birch_hours_gt_oehha_acute: (new) -> 4
- health_benchmarks / birch_share_hours_gt_who_odour: (new) -> 0.0935
- health_benchmarks / cm8_2025_hours_gt_oehha_acute: (new) -> 57
- health_benchmarks / cm8_2025_share_hours_gt_who_odour: (new) -> 0.161
- health_benchmarks / m325_max_risk_high: (new) -> 2.8e-05
- health_benchmarks / m325_max_sampler_year_ug: (new) -> 3.65
- health_benchmarks / m325_rolling_deltac_max_ug: (new) -> 3.51
- health_benchmarks / m325_sampler_years: (new) -> 144
- health_benchmarks / m325_sampler_years_gt_colorado_cancer: (new) -> 144
- health_benchmarks / methane_max_over_lel: (new) -> 0.000597
- health_benchmarks / sites_2025_mean_gt_iris_rfc: (new) -> 7
- instrument_gap / all_q10_cal: 25.2 -> 26.5
- instrument_gap / orig_common_strat: 33.6 -> 33.3
- instrument_gap / orig_cw: 2.3 -> 2.26
- instrument_gap / t101_common_strat: 18.7 -> 19.3
- instrument_gap / t101_cw: 15.5 -> 16.3
- instrument_gap / t101_cw_cal: 23.4 -> 25.4
- instrument_gap / t101_gam_cal: 16.6 -> 20
- instrument_gap / t101_q10_aermod: 14.8 -> 15.4
- instrument_gap / t101_q10_aermod_cal: 18.5 -> 19.5
- instrument_gap / t101_q10_cal: 21.4 -> 21.5
- invert_2024_2025 / hite_2025_all: 14 -> 15.1
- invert_2024_2025 / hite_2025_transport: 20.7 -> 21.4
- invert_2024_2025 / hite_2025_transport_uniformgain: 26.2 -> 27
- invert_2024_2025 / refinery_2025_transport: 7.32 -> 7.7
- invert_2024_2025 / refinery_2025_transport_uniformgain: 10.5 -> 11
- invert_2024_2025 / suncor_2025_transport: 7.32 -> 7.7
- invert_native5 / hite_2025_transport: 21.4 -> 21.8
- invert_native5 / refinery_2025_transport: 8.16 -> 8.55
- invert_q4_2025 / hite_downwind_frac: 0.252 -> 0.273
- invert_q4_2025 / hite_event_coverage: 0.0949 -> 0.105
- invert_q4_2025 / hite_split_all: 12.7 -> 13.1
- invert_q4_2025 / hite_split_transport: 18.7 -> 20
- invert_q4_2025 / hite_split_transport_uniformgain: 26.7 -> 28.5
- invert_q4_2025 / plumecond_Hite_boot_hi: 585 -> 454.9
- invert_q4_2025 / plumecond_Hite_boot_lo: 148 -> 148.1
- invert_q4_2025 / plumecond_Hite_mean: 325.9 -> 274.8
- invert_q4_2025 / plumecond_Hite_median: 139.6 -> 145.8
- invert_q4_2025 / plumecond_Hite_n_events: 30 -> 33
- invert_q4_2025 / plumecond_Hite_n_obs: 58 -> 64
- invert_q4_2025 / plumecond_Refinery_boot_hi: 243.5 -> 206.4
- invert_q4_2025 / plumecond_Refinery_boot_lo: 17.9 -> 16.2
- invert_q4_2025 / plumecond_Refinery_mean: 99.4 -> 84.7
- invert_q4_2025 / plumecond_Refinery_n_events: 11 -> 13
- invert_q4_2025 / plumecond_Refinery_n_obs: 28 -> 30
- invert_q4_2025 / spread_north: 0.731 -> 0.788
- invert_q4_2025 / spread_split: 0.32 -> 0.341
- methane_figure / car_median_kg_h: (new) -> 435
- methane_figure / cm_scenes: (new) -> 13
- methane_figure / map_cells: (new) -> 856
- methane_figure / van_all_kg_h: (new) -> 170.7
- multipollutant_2025 / h2s_null_median: 6.92 -> 6.85
- multipollutant_2025 / highways_h2s: 136.4 -> 121.2
- multipollutant_2025 / hite_h2s: 14.7 -> 16.9
- multipollutant_2025 / hite_h2s_nnls: 8.22 -> 10
- multipollutant_2025 / hite_no2: 83.2 -> 84.4
- multipollutant_2025 / hite_so2: 4.39 -> 4.43
- multipollutant_2025 / refinery_benz_plume: 0.881 -> 0.9
- multipollutant_2025 / refinery_h2s: 5.58 -> 5.76
- placebo_map / dm_fp_gt10: 34 -> 35.7
- placebo_map / dm_fp_gt5: 91 -> 92.9
- placebo_map / dm_hite_percentile: 98 -> 96.9
- placebo_map / dm_median: 8.42 -> 8.69
- placebo_map / dm_n: 100 -> 98
- placebo_map / dm_p95: 17.5 -> 17.6
- placebo_map / fp_rate_gt10: 61.6 -> 64.6
- placebo_map / fp_rate_gt5: 95.7 -> 95.9
- placebo_map / hite_percentile: 79.7 -> 80.5
- placebo_map / hite_q: 20.7 -> 21.4
- placebo_map / placebo_p95: 37.6 -> 37.5
- placebo_map / share_ge_hite: 20.3 -> 19.5
- plume_chemistry_2025 / hite_co: 136.2 -> 134.1
- plume_chemistry_2025 / hite_so2: 3.57 -> 3.67
- plume_chemistry_2025 / hite_traffic: 20.1 -> 20.8
- plume_chemistry_2025 / hite_tvoc: 40 -> 38.6
- plume_chemistry_2025 / n_hite_final: 68 -> 75
- plume_chemistry_2025 / n_hite_geom_transport: 65 -> 71
- plume_chemistry_2025 / n_refinery_final: 16 -> 15
- plume_chemistry_2025 / null_median_none: 8.38 -> 8.42
- plume_chemistry_2025 / null_median_traffic: 6.52 -> 6.53
- plume_chemistry_2025 / refinery_benz: 0.936 -> 0.984
- plume_chemistry_2025 / refinery_tol: 1.46 -> 1.53
- suncor_peak / bz_peak_inflation: 139.1 -> 172.9
- suncor_peak / h2s_peak_inflation: 58 -> 67.2
- suncor_peak / h2s_plumecond_inflation: 32.6 -> 34.1
- suncor_peak / nrep: 10 -> 20
- unknown_source_2025 / peak_q_no_cm6_cm9: 9.8 -> 8.51
