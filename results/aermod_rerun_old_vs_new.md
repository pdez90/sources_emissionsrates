# AERMOD-dependent numbers before and after the weather rebuild

Written by `scripts/146_aermod_old_vs_new.R`. Old = the 19 Dec full rerun (280d56a), or for files made later, as just before the first commit after the weather rebuild (d925989) that rewrote them; new = current. Paper = as quoted in the draft (20 Dec 2026). Step 66 does not use AERMOD. Pending: the step 78 rerun with repeatable gam intervals.

| Quantity | Step | Paper | Old | New | Key | Note |
|---|---|---|---|---|---|---|
| Hite, AERMOD hourly (harmonised), t/yr | 86 | 16.0 (14.2-22.8) | 16.0 (14.2-22.8) | 20.7 (17.2-25.3) | `transport_plausibility/transport_harmonised_estimates.csv: AERMOD` |  |
| Hite, AERMOD on the 5-min grid, t/yr | 63 | 16.6 | 16.6 | 20.0 | `key_numbers aermod_osse.real_aermod_transport` |  |
| Hite, Gaussian hourly (harmonised), t/yr | 86 |  | 29.0 (24.0-35.5) | 27.7 (25.2-32.9) | `transport_plausibility/transport_harmonised_estimates.csv: base` |  |
| Harmonised calibration: self-calibrated, Gaussian (implied true) t/yr | 87 | 23.0 (20.4-32.7) | 23.0 (20.4-32.7) | 23.0 (20.4-32.7) | `osse/aermod_osse_harmonised_calibration.csv: GG15` |  |
| Harmonised calibration: self-calibrated, AERMOD (implied true) t/yr | 87 | 17.1 (13.6-21.0) | 17.1 (13.7-20.9) | 20.7 (17.7-24.9) | `osse/aermod_osse_harmonised_calibration.csv: AA` |  |
| Harmonised calibration: AERMOD truth, Gaussian estimate (implied true) t/yr | 87 | 56.1 (44.1-70.4) | 56.1 (44.1-70.4) | 25.9 (20.9-29.3) | `osse/aermod_osse_harmonised_calibration.csv: AG` |  |
| Harmonised calibration: Gaussian truth, AERMOD estimate, no wind error (implied true) t/yr | 87 | 32.3 | 32.3 (28.3-39.8) | 32.2 (29.9-40.9) | `osse/aermod_osse_harmonised_calibration.csv: GA0` |  |
| Harmonised calibration: Gaussian truth, AERMOD estimate, 15 deg wind error (implied true) t/yr | 87 | 33.7 | 33.7 (21.1-48.4) | 34.1 (27.3-44.0) | `osse/aermod_osse_harmonised_calibration.csv: GA15` |  |
| Harmonised calibration slope, AG | 87 | 0.37 | 0.37 | 0.81 | `osse/aermod_osse_harmonised_calibration.csv: AG slope` |  |
| Harmonised calibration recovery at 20 t/yr, AG | 87 | 0.73 | 0.72 | 1.14 | `osse/aermod_osse_harmonised_calibration.csv: AG ratio20` |  |
| Harmonised calibration slope, GA0 | 87 | 0.31 | 0.31 | 0.38 | `osse/aermod_osse_harmonised_calibration.csv: GA0 slope` |  |
| Harmonised calibration recovery at 20 t/yr, GA0 | 87 | about 0.6 | 0.57 | 0.74 | `osse/aermod_osse_harmonised_calibration.csv: GA0 ratio20` |  |
| Harmonised calibration slope, GA15 | 87 | 0.30 | 0.30 | 0.37 | `osse/aermod_osse_harmonised_calibration.csv: GA15 slope` |  |
| Harmonised calibration recovery at 20 t/yr, GA15 | 87 | about 0.6 | 0.60 | 0.78 | `osse/aermod_osse_harmonised_calibration.csv: GA15 ratio20` |  |
| Transport structure: range of the harmonised AERMOD estimate and implied true rates, t/yr | 87 | 16-56 | 16.0-56.1 | 20.7-34.1 | `osse/aermod_osse_harmonised_calibration.csv: min(real AERMOD), max(implied)` |  |
| AERMOD truth, Gaussian 5-min estimate: calibration line and implied true rate | 63 | 5.3 + 0.31 x true; 52 (42-64) | 5.2 + 0.33 x true; from 21.4 -> 50.5 (40.3-60.6) | 5.0 + 0.68 x true; from 21.4 -> 24.0 (20.8-27.1) | `osse/aermod_osse_calibration.csv: AG ratio_transport_2025` |  |
| AERMOD truth, Gaussian 5-min estimate: recovery at 20 t/yr | 63 | 0.56 | 0.57 | 0.93 | `key_numbers aermod_osse.ag_ratio_q20` |  |
| Gaussian truth, AERMOD 5-min estimate: calibration line and implied true rate | 63 | 7.7 + 0.29 x true; from 16.2 -> 31 (26-39) | 7.7 + 0.29 x true; from 16.6 -> 32.2 (27.2-39.0) | 8.8 + 0.40 x true; from 19.9 -> 27.0 (23.0-30.8) | `osse/aermod_osse_calibration.csv: GA0 ratio_transport_2025` |  |
| AERMOD single-value variant (step 52 configuration), t/yr | 86 | 23.4 | 23.4 | 24.2 | `key_numbers transport_plausibility.aermod_step52_config` |  |
| Consistency: log-ratio RMSE over all strata (base / alt / AERMOD) | 86 | 0.42-0.50 | 0.71 / 0.78 / 0.46 | 0.49 / 0.42 / 0.48 | `transport_plausibility/transport_scores.csv: rmse_log_all_strata` |  |
| Consistency: distance slope (base / alt / AERMOD) | 86 | 0.77-0.92 | 0.96 / 0.76 / 0.73 | 0.86 / 0.77 / 0.44 | `transport_plausibility/transport_scores.csv: dist_slope` | slope of log site estimate on log distance; 0 = no drift with distance |
| AERMET night transport hours: stable / slightly stable / near-neutral (share; hours) | 88 | 35% / 49% / 15% of 2,007 | 35% / 49% / 15% of 2,007 | 36% / 50% / 13% of 2,993 | `transport_plausibility/night_stability_evidence.csv: AERMET, night, transport hours` |  |
| Every night neutral ('alt' kernel), t/yr | 86 | about 100 | 92.1 (75.6-123.0) | 107.0 (87.4-134.0) | `transport_plausibility/transport_harmonised_estimates.csv: alt` | Gaussian classes; does not use AERMET. Changes only through the set of hours with AERMOD weather |
| SI plume table, AERMOD column, Hite: plumes with a rate; median (IQR) kg/h | 136 |  | 19 of 75; 3.34 (1.12-7.57) | 61 of 75; 5.77 (1.89-13.00) | `si/plume_rate_summary.csv: aermod` |  |
| SI plume table, AERMOD column, refinery (Suncor): plumes with a rate; median (IQR) kg/h | 136 |  | 6 of 15; 4.18 (3.53-5.86) | 15 of 15; 4.79 (3.07-8.24) | `si/plume_rate_summary.csv: aermod` |  |
| SI plume table, AERMOD column: plumes whose AERMOD rate changed | 136 |  |  | 66 of 1048 events (newly computed 51, no longer computed 0) | `si/table_S_plumes_2025.csv: aermod_kg_h` |  |
