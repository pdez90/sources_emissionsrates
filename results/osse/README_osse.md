# OSSE: how well do the Hite H2S estimators recover a known emission?

Code: `scripts/50_osse.R` (driver) and `R/osse.R` (synthetic data, peak-based estimator). Run:
`OSSE_NREP=30 OSSE_CORES=10 Rscript scripts/50_osse.R` (6.5 min on 10 cores; 30 replicates, fixed seeds 20261216 + replicate).
Nothing in the existing `R/` or `scripts/` files was changed. The estimators are the repo's own functions, called unchanged:
`ratio_by_site`, `binned_nnls`, `detect_events` + `chemistry`, `plume_conditioned` (and `footprints`/`footprint` to make the truth).

## Real-data check
Fed the real data, the harness gives exactly the repo's numbers (`osse_real_data_check.csv`): 2025 ratio transport 20.68,
all hours 14.01, NNLS 11.93, Q4 Birch-wind ratio 18.70, plume-conditioned median 139.6 t/yr. The new peak-based
estimator gives **230 t/yr** on the real Q4 2025 data (native 5-min H2S).

## Design
**Frame (real).** 2025 5-min grid; CCND site coordinates; per-site availability masks from the published H2S; regional wind
= CM8 x 1/0.37, trailing-hour vector mean (`regional_wind`). Sites as in the primary run (Part B of `30_invert.R`):
CM6 and CM9 excluded, CM8 masked in Q1 2025. A second frame, Q4 2025, uses Birch wind where available, all 10 CCND sites + Birch
(1-min) for detection, and the Part A site set (CM6 excluded, CM9 dropped from the median). The real co-pollutants are kept
in the Q4 frame so that the chemistry step runs as in the real pipeline.

**Truth.** Hite 20 t/yr (area split 0.79 main / 0.21 north), Suncor 7 t/yr, asphalt plants 9.3 t/yr (CDPHE TAC 2024,
split 5.44/3.86). Concentrations = Q x `footprint()` evaluated with the *truth* wind. The estimators always use the model wind.

**Scenario ladder** (common random numbers: one draw of every random component per replicate, shared by all scenarios):

| Scenario | Adds |
|---|---|
| S0_perfect | truth wind = model wind, steady emissions, no noise, gain 1, no flooring, no hourly averaging (1 replicate; deterministic) |
| S1_noise | AR(1) noise per site (5-min sigma 0.18-0.89 ppb and lag-1 r 0.53-0.91 from the native 2025 data; CM6/7/9, which are mostly zeros, take their instrument type's median), site offsets N(0, 0.3 ppb); Birch 1-min sigma 0.43 |
| S2a / S2b / S2c | decomposition of S2: gain only / gain + flooring / trailing-hour mean only |
| S2_instrument | gain 0.70 at CM3, CM4, CM5, CM9 (original sensors), 1.0 at T101 sites and Birch; 5-min values floored at 0; published = trailing 12-point mean (min 9). Birch not floored, as in the real record. Estimator assumes 0.70 (from S2 on; 1.0 before) |
| S3_wind15 / S3_wind30 | AR(1) wind-direction error, SD 15 or 30 deg, hourly autocorrelation 0.8; speed x lognormal (log-SD 0.3, AR(1) same correlation) |
| S4_lognormal / S4_onoff20 | (with 15 deg) hourly Hite variability: lognormal sigma 1, or on/off Markov chain with 20% duty and 2-h mean on-spell; both rescaled to an annual mean of exactly 1 |
| S5_bg_lognormal / S5_bg_onoff20 / S5_bg_lognorm_w30 | + background: 0.6 + 0.4 cos(2 pi (h - 4)/24) ppb plus a slow AR(1) regional term (SD 0.3 ppb, 1-day e-folding), floored at 0, multiplied by the instrument gain |
| S6_Q5 / S6_Q50 | S5_bg_lognormal with Q_true = 5 and 50 t/yr |

**Estimators.** (1) zeros-retained ratio, 2025, transport hours, site median; (2) same, all hours; (3) binned NNLS, 2025,
transport, Hite term; (4) Q4 2025 Birch-wind ratio with the event mask from detection on the synthetic data; (5) plume-
conditioned (`plume_conditioned`, per-event median) on the synthetic detections; (6) **peak-based** (new, `peak_based` in
`R/osse.R`): for each detected Hite event, the largest native 5-min enhancement (6-h q10 baseline, gain-corrected) at any site
that passes the same angle (<= 30 deg) and wind (>= 0.8 m/s) filters, from 1 h before the event start to its end, inverted with
`centerline_factor`; median over events.

## Outputs
- `osse_recovery.csv`: scenario, estimator, replicate, Q_est, Q_true, ratio
- `osse_summary.csv`: median and 5-95% range of Q_est/Q_true, median Q_est and median number of detected Hite events
- `osse_recovery.png`: ratio (log axis) by scenario and estimator, line at 1
- `osse_calibration_S5.csv`: per-replicate linear fit Q_est = a + b Q_true over S5_bg_lognormal, S6_Q5, S6_Q50, inverted for the real estimates
- `osse_event_counts.csv`, `osse_real_data_check.csv`, `osse_runtime.txt`

## Main results (median ratio, 5-95% over 30 replicates)

| Scenario | ratio transport 2025 | all hours | NNLS | Q4 Birch ratio | plume-cond. | peak-based |
|---|---|---|---|---|---|---|
| S0 perfect | 1.00 | 1.01 | 0.99 | 1.01 | 0.82 | 0.82 |
| S1 noise | 1.28 | 1.15 | 1.03 | 1.29 | 0.86 | 0.83 |
| S2 instrument | 0.77 (0.70-0.86) | 0.62 | 0.55 | 0.81 | 0.52 | 1.06 |
| S3 wind 15 deg | 0.72 (0.64-0.84) | 0.55 | 0.41 | 0.76 | 0.54 | 1.18 |
| S3 wind 30 deg | 0.58 (0.52-0.69) | 0.46 | 0.31 | 0.65 | 0.53 | 1.33 |
| S4 lognormal | 0.76 (0.63-0.88) | 0.57 | 0.42 | 0.78 | 0.77 | 1.86 |
| S4 on/off 20% | 0.82 (0.62-0.94) | 0.60 | 0.43 | 0.77 | 2.74 (1.85-4.62) | 6.21 (4.60-8.57) |
| **S5 bg, lognormal** | **0.88 (0.75-1.01)** | 0.64 | 0.44 | 0.91 (0.75-1.13) | 0.76 (0.61-1.02) | 1.77 (1.33-2.52) |
| S5 bg, on/off 20% | 0.92 (0.79-1.05) | 0.65 | 0.45 | 0.94 | 2.92 (1.91-4.37) | 6.43 (4.26-7.84) |
| S5 bg, lognormal, 30 deg | 0.73 (0.63-0.84) | 0.54 | 0.34 | 0.86 | 0.68 | 1.94 |
| S6 Q = 5 | 1.92 (1.67-2.09) | 1.29 | 0.67 | 1.76 | 1.41 | 3.81 |
| S6 Q = 50 | 0.70 (0.60-0.79) | 0.52 | 0.40 | 0.72 | 0.85 | 1.91 |

## Interpretation
- **Noise and the rolling baseline add a positive, roughly constant amount.** The 6-h 10th-percentile baseline sits below the
  mean of noisy data, so every downwind step carries a small positive "enhancement" (S1: +28%). Flooring at zero happens to
  cancel this when there is no background (S2b), but with a realistic background it returns. Across Q = 5/20/50 (S5/S6) the ratio
  estimator behaves like **Q_est = 6.6 + 0.58 Q_true** (t/yr). The ~6 t/yr intercept matches the real-data null-source test
  (5-14 t/yr at fictitious sources).
- **Smoothing, wind error and the baseline remove a proportional part.** The trailing-hour mean costs 12% (S2c); wind direction
  error costs 6% (15 deg) to 25% (30 deg); hourly averaging hurts NNLS most (0.58 in S2c).
- **Intermittency barely matters for the integrating estimators** (S4 vs S3), but dominates the plume-selected ones.
- **NNLS and all-hours are biased low relative to the transport ratio by the same factor seen in the real data** (OSSE S5: NNLS/ratio 0.50,
  all/transport 0.73; real: 0.58 and 0.68). Calibrated with the S5/S6 lines, the four integrating estimators imply similar true values:
  transport ratio 25 (21-32), all hours 23 (21-25), NNLS 28 (21-33), Q4 Birch ratio 21 (16-27) t/yr. The spread among the real
  estimates (12-21 t/yr) is what the estimators would produce from one true value near 21-28 t/yr.
- **Plume-conditioned and peak-based estimates depend on the intermittency, which is unknown.** With steady or lognormal hourly
  emissions the plume-conditioned median is *low* (0.76x); with 20% on/off emissions it is 2.9x (1.9-4.4). The peak-based
  estimate is 1.8x (lognormal) to 6.4x (on/off). The real values (140 and 230 t/yr, 6.7x and 11x the ratio estimate) exceed
  every Q = 20 scenario here, so they need burstier emissions than a 20% duty cycle, a source closer to the monitors than the
  modelled Hite centroids (the centreline factor then overstates Q), or both.

## Limitations
- The truth uses the same Gaussian kernel as the estimators (only the wind differs), so kernel error (urban dispersion, building
  wake, area-source extent, near-field sources such as the west-edge interceptors) is not tested. Real recovery is probably worse.
- Noise is Gaussian AR(1). The real 2025 native record has 42% exact zeros (Onterris removes negatives), which this does not
  reproduce; the additive term (~6 t/yr) depends on the noise model.
- Where the model wind is missing, the truth is missing too (treated as a data gap).
- The two frames (2025 CM8 wind; Q4 Birch wind) are generated separately; they are not one consistent concentration field in Q4.
- S0/S1 skip the hourly averaging of the Birch column that `panel_q4` applies; from S2 on it is applied as `panel_q4` does.
- The calibration line is fitted only for 15 deg wind error. With 30 deg the slope is lower (about 0.44 at Q = 20), which would
  raise the implied true value to about 34 t/yr.

## Extension (scripts/51_osse_ext.R; 30 replicates, 16 min on 12 cores)
`R/osse.R` was extended backwards-compatibly (new random draws appended after the old ones; re-running replicate 2 of S1 and
S5 reproduces `osse_recovery.csv` exactly). New outputs: `osse_ext_recovery.csv`, `osse_ext_summary.csv`,
`osse_ext_event_counts.csv`, `osse_ext_recovery.png`, `osse_calibration_all.csv`, `osse_wind_error_cm8_vs_birch.csv`.

**Measured wind error.** CM8 x 1/0.37 against Birch (trailing-hour vector means, Q4 2025, both >= 0.8 m/s, n = 13,686):
direction difference median +4.9 deg, SD 15.8 deg (robust 13.5), hourly autocorrelation 0.44; log speed ratio SD 0.31.
The 15-deg base case is therefore realistic (with less persistence than the 0.8 assumed); 30 deg is pessimistic.

**New cases** (all on S5_bg_lognormal):
- S5_w30 at Q = 5 and 50 t/yr (the 30-deg calibration).
- S7_zeros: native 5-min values shifted per site so that the share of exact zeros equals the real 2025 share (11-61%).
- S8_kernel: truth from a different dispersion setup: Hite as an enlarged area (main 5 x 5 points over 1000 x 800 m, north
  3 x 3 over 500 x 400 m), sigma_y x 1.5, sigma_z x 1.25, and no night E-F class (-> D). Decomposed at Q = 20 (area only,
  sigma only, night stability only).
- S9_realistic: zeros + S8 kernel + the measured wind error (SD 16 deg, bias +5 deg, hourly r 0.44), Q = 5/20/50, and on/off.

| Scenario (Q = 20) | ratio transport | all hours | NNLS | Q4 Birch | plume-cond. | peak |
|---|---|---|---|---|---|---|
| S7 zeros | 0.76 (0.68-0.90) | 0.60 | 0.43 | 0.80 | 0.72 | 1.78 |
| S8 kernel, all three changes | 0.38 (0.31-0.42) | 0.24 | 0.15 | 0.39 | 0.41 | 0.62 |
| S8 area only | 0.87 | 0.61 | 0.39 | 0.94 | 0.63 | 0.98 |
| S8 sigma only | 0.71 | 0.51 | 0.35 | 0.75 | 0.63 | 1.18 |
| S8 night stability only | 0.47 | 0.30 | 0.20 | 0.46 | 0.55 | 1.00 |
| S9 realistic | 0.26 (0.25-0.28) | 0.18 | 0.13 | 0.29 | 0.42 | 0.64 |

**Implied true Hite emission (transport ratio, real 20.7 t/yr; per-replicate line over Q = 5/20/50):**
15 deg 24.9 (20.8-31.5); 30 deg 34.0 (27.2-40.6); zeros noise 28.2 (24.8-33.3); different kernel 102 (89-118);
S9 115 (105-128).

**Reading the kernel cases.** The estimate scales with the dilution the model assumes. The S8 kernel dilutes 2.6x more
than the estimator's kernel, mostly by removing the stable night class, so a truth from it is recovered at 0.38x. The
magnitude is set by the chosen perturbation, not measured. The one independent dispersion model available, AERMOD (CM8
met, 2025; scripts/52_diurnal.R), gives 23.4 t/yr from the real data against 20.7 with the Gaussian kernel, i.e. 13%
higher, not 2.6x. With that as the evidence on kernel error, the implied range moves from 21-34 to about 25-40 t/yr; the
S8/S9 values (~100 t/yr) show what a much more dilutive atmosphere would imply and are not a central estimate.

## Independent transport (scripts/63_aermod_truth_osse.R; 30 replicates, 2.4 min on 12 cores)
Answers the "inverse crime" concern: truth and inversion from different dispersion models. AERMOD footprints (CM8 met, 2025,
hourly, HMAIN/HNORTH/SUNCOR at the CCND sites; `../aermod_package`) are spread over their twelve 5-min steps. Everything else is
S5_bg_lognormal (same seeds), Q_Hite = 5/20/50 t/yr. Only the 2025 frame (AERMOD has no Birch receptor); the asphalt plants
always use the Gaussian kernel. AERMOD truth carries no added wind error (its met is fixed); Gaussian truth is run with none
and with 15 deg. Outputs: `aermod_osse_recovery.csv`, `aermod_osse_summary.csv`, `aermod_osse_calibration.csv`, `aermod_osse.png`.

Real data, transport ratio 2025: Gaussian 20.7 t/yr; AERMOD footprints on the 5-min grid 16.2 (step 52's 23.4 used the hourly
steps only, a different subset and weighting).

| Truth -> inversion (transport ratio) | Q_est/Q_true at Q = 20 (5-95%) | Q_est = a + b Q | Implied true from the real value |
|---|---|---|---|
| Gaussian (15 deg) -> Gaussian (= S5) | 0.88 (0.75-1.01) | 6.6 + 0.58 Q | 24.9 (20.8-31.5) from 20.7 |
| Gaussian (no wind error) -> Gaussian | 0.94 (0.84-1.01) | 5.5 + 0.69 Q | 21.9 (20.3-26.4) from 20.7 |
| **AERMOD -> Gaussian** | **0.58 (0.50-0.66)** | **5.2 + 0.33 Q** | **47.6 (37.8-56.5) from 20.7** |
| Gaussian (no wind error) -> AERMOD | 0.65 (0.58-0.72) | 7.4 + 0.30 Q | 29.4 (25.4-36.8) from 16.2 |
| Gaussian (15 deg) -> AERMOD | 0.67 (0.55-0.80) | 7.6 + 0.30 Q | 27.7 (19.7-40.2) from 16.2 |
| AERMOD -> AERMOD | 0.89 (0.77-1.01) | 6.5 + 0.62 Q | 16.3 (13.2-19.7) from 16.2 |

Reading: when the inversion model is not the truth model, either way round, the slope falls from ~0.6-0.7 to ~0.3 and the
additive ~5-7 t/yr stays. The same-kernel calibration (21-34 t/yr) is therefore optimistic: with AERMOD as the atmosphere the
Gaussian 20.7 implies ~48 t/yr (38-57), and with the Gaussian as the atmosphere the AERMOD 16.2 implies ~28-29 (20-40). The two
cross pairings bracket the true rate at roughly 25-55 t/yr, i.e. tens of t/yr, with the model choice now the largest uncertainty.
Not tested: a third, observation-based transport (e.g. a tracer release), which is what would decide between the kernels.
