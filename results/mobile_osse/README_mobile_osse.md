# Mobile-route simulation (step 55)

**Question.** How large is the effect of the limitations the Toxics paper itself notes for its mobile plume-encounter value (1,036 t/yr from 4 short daytime plumes) when a source of about 20–30 t/yr is sampled along the same routes? This simulation quantifies those stated caveats. It does not revise that paper, and no Toxics file was changed; its scripts were only read.

## Design

**Routes and wind**
- Real CDPHE van positions and times, 1 Hz, 2023-02 to 2025-06; 202 day-groups pass within 5 km of the WWTF.
- HRRR wind and PBL height from the same record.
- Private point-level data stay local. Only aggregates are written here.

**Truth**
- Hite emits Q = 25 t/yr, split 52/66 main and 14/66 north.
- Concentrations use the repo Gaussian kernel at 3 m, with the repo stability scheme (`fp_points`, R/mobile_osse.R).

**Scenario ladder** (each adds to the one before)

| Scenario | What it adds |
|---|---|
| M0 | Perfect: noise-free, the estimator's own wind |
| M1 | Real background: the van's own H2S record at that site-day, circularly shifted by ≥ 30 min, with the signal added and rounded to integer ppb. This keeps the instrument's offset, noise and quantisation. |
| M2 | True wind ≠ HRRR: AR(1) direction error with SD 15° at hourly scale, plus 10° meander on a 5-min scale; log speed error SD 0.3 |
| M3 | Sub-10-min filaments: intermittency (on 60% of the time, 10-s correlation) × lognormal 1-s multiplier, normalised to mean 1. Realised ratios are in the CSV (F_p99, F_max10 = mean of 10-min maxima). |
| M4 | Hourly lognormal emission, σ = 1 |
| M5 | 20% on/off hourly emission (Markov chain) |

**Estimators**
1. **Toxics peak chain**, reimplemented faithfully in R/mobile_osse.R:
   - script 10: ±600 s q20 baseline and SD, plume where x ≥ b + 3 SD;
   - P06: 0.5–5 km, ≤ 10° off axis, daytime stability from P00 (sourced read-only);
   - P07: segment at 120 s gaps or an asset change, at least 3 points; peak ≥ 1 ppb, rise and fall ≥ 0.3, prominence ≥ 0.2, duration 10–180 s, wind SD ≤ 15°, class B–D;
   - P08 baseline Gaussian inversion at each plume's peak point, then the mean over plumes.
   - Validation on the real data: 37 candidate plumes, **4 kept, mean 1,036 t/yr**, matching the paper exactly with the stored baseline. With the baseline recomputed, flags agree on 99.8% of points and the mean is 1,083.
2. **Mean plume**: Σ(x − baseline) / Σ model × 31.536 over every point 0.4–4 km from the WWTF and within 20° of the HRRR axis. It is reported raw (q20 baseline) and corrected by subtracting the mean excess at points more than 45° off axis.

Outputs: mobile_real_data_check.csv, mobile_osse_recovery.csv (per replicate) and mobile_osse_summary.csv.

## Results (30 replicates; M0 is deterministic, so it has 1 replicate)

Estimate ÷ truth, median (5–95%). The truth is Q = 25 t/yr.

| Scenario | Plumes kept, median (5–95%) | Peak chain | Peak chain (t/yr) | Share of replicates ≥ 1,036 | Mean plume, q20 baseline | Mean plume, off-axis corrected |
|---|---|---|---|---|---|---|
| M0 perfect | 5 | 3.9 | 99 | 0 | 0.91 | 0.91 |
| M1 noise and quantisation | 3 (1–6) | 26 (12–73) | 654 (289–1,828) | 0.20 | 4.3 | 0.76 (0.65–1.00) |
| M2 + wind error and meander | 3 (1–6) | 28 (11–69) | 691 (275–1,713) | 0.31 | 4.2 | 0.62 (0.42–0.90) |
| M3 + filaments | 4 (1–7) | 27 (14–63) | 670 (339–1,584) | 0.23 | 4.3 | 0.74 (0.52–1.01) |
| M4 + lognormal hourly | 4 (1–7) | 32 (14–82) | 789 (347–2,060) | 0.30 | 4.3 | 0.78 (0.45–1.31) |
| M5 + 20% on/off | 4 (2–9) | 36 (20–59) | 888 (503–1,480) | 0.30 | 4.4 | 0.82 (0.44–1.51) |

Realised filament statistics: the 99th percentile of the 1-s multiplier is 5.0, and the mean of 10-minute maxima is 7.6 times the mean.

**Reading**
- With realistic data, the peak chain keeps 3–4 plumes, as the paper's 4 did. It returns 26–36 times the truth, with no single dominant cause:
  - Even with perfect data it is 3.9×. It selects the 1-s maximum near the axis, and its P-G daytime classes differ from the transport kernel.
  - Adding the real instrument background raises the factor to about 26×. Noise and quantisation peaks that pass the P07 filters are read as plume centrelines.
- From a 25 t/yr source, 20–31% of replicates give a mean of 1,036 t/yr or more, and 73–97% give 471 or more (the paper's lower CI).
- So the paper's value is reproducible from a source of tens of t/yr. Scaling 1,036 by the M2–M5 median factors (27–36) gives about 29–38 t/yr. The 5–95% factors give about 13–95 t/yr.
- The raw mean-plume ratio is biased about 4×, because the q20 baseline sits below the mean background. The off-axis correction removes that bias and leaves a modest low bias of 0.6–0.8.
- On the real data, the off-axis-corrected mean plume gives 4.6 t/yr, which implies about 6–7 t/yr after dividing by 0.62–0.82. This is lower than the step-54 check of 12–17 t/yr at 0.2–2 km. The difference may come from geometry and wind source: 0.4–4 km against 0.2–2 km, and HRRR wind here. The vans also sample in the daytime, when AERMOD-based rates are lower (7–12 t/yr).
