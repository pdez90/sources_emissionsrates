# Is Hite's H2S emission episodic? (step 62)

**Question.** Step 55 showed that peak-based mobile estimates read high even for a steady source, so they cannot tell us whether emissions are episodic. This step tests that directly with the fixed sites, using the whole downwind record (zeros included) rather than peaks.

## Design

**Data**
- CM8, native 5-min (T101), 2025-04 to 2025-12. CM8 Q1 2025 is excluded, as elsewhere in the repo. Wind: CM8-scaled regional wind, trailing hour.
- Birch, 1-min, Q4 2025 to Q2 2026. Wind: Birch (trailing hour).
- Each record is also analysed at hourly resolution (clock-hour means, at least 75% valid).

**Selection** (the zeros-retained estimator's downwind set)
- Transport wind of at least 0.8 m/s.
- Hite footprint above 0.05 ppb per g/s, with other modelled sources below 0.3 times Hite.
- The statistics use the upper half of the Hite footprint ("substantial footprint").

**Implied rate.** q = enhancement / Hite footprint, with enhancement = value minus the centred 6-h 10th percentile.

**"On" and "off"**
- A period is "on" if its enhancement is at or above the 95th percentile of the real enhancement in well-ventilated (at least 1.5 m/s) periods upwind of every modelled source, with a floor of 0.5 ppb.
- The thresholds are CM8 1.0 ppb (5-min) and 0.86 ppb (hourly), and Birch 1.2 ppb (1-min).
- Each threshold is fixed from the real record and reused unchanged for every synthetic record.

**Statistics**
- CV of q, p95/mean and p99/mean, and the Hill tail index (top 5%).
- Share of "off" periods.
- Lag-1 autocorrelation of "on" and mean on-run length, over consecutive selected periods.
- Day-to-day CV of the daily zeros-retained ratio, over days with at least 2 h downwind.

**Nulls** (R/episodic.R; same periods, wind and availability)
- Built with the OSSE machinery: noise model, zeros shift and flooring (CM8), background, and Suncor 7 and asphalt 9.3 t/yr.
- Main family ("realistic", 200 replicates): the truth uses the alternative kernel (enlarged area, wider sigmas, no night E-F class) with the measured CM8-vs-Birch wind error (16°, 5° bias, 1-h autocorrelation 0.44). This is S9 in step 51.
- Sensitivity family ("base", 60 replicates): repo kernel with 15° wind error.
- Hite source models:
  - steady;
  - hourly lognormal (σ = 1);
  - 20% on/off (Markov, mean on-spell 2 h);
  - 50% on/off (mean on- and off-spells 2 h).
- Hite Q is calibrated per site so that the steady null reproduces the real zeros-retained ratio (episodic_calibration.csv).

**Combined test.** For each model, the sum of squared z-scores over all statistics, real against the replicates (episodic_verdict.csv).

## Sample size
- **CM8:** 1,558 selected 5-min periods (about 130 h); 163 selected hours; 76 days.
- **Birch:** only 980 selected 1-min periods (about 16 h) and 15 hours. Suncor lies almost in line with Hite from Birch, so few periods pass the Hite-dominance filter. Birch hourly and day-level statistics are not computed (fewer than 40 periods), so Birch is the weaker test.

## Results (realistic family; null median and 5–95% range)

| Statistic | Real | Steady | Lognormal | 50% on/off | 20% on/off |
|---|---|---|---|---|---|
| CM8 hourly, share off | **0.48** | 0.12 (0.09–0.15) | 0.32 (0.26–0.36) | 0.51 (0.44–0.56) | 0.79 (0.72–0.84) |
| CM8 hourly, CV of q | **1.63** | 0.99 (0.85–1.19) | 1.77 (1.35–2.53) | 1.62 (1.38–1.93) | 2.57 (2.05–3.52) |
| CM8 hourly, day-to-day CV | **1.15** | 0.80 (0.63–1.45) | 1.22 (0.91–2.16) | 1.04 (0.87–1.74) | 1.75 (1.40–2.68) |
| CM8 5-min, share off | **0.60** | 0.20 (0.18–0.23) | 0.38 (0.34–0.43) | 0.52 (0.47–0.57) | 0.79 (0.73–0.84) |
| CM8 5-min, day-to-day CV | **1.02** | 0.71 (0.59–0.83) | 0.92 (0.68–1.46) | 0.84 (0.68–1.07) | 1.38 (1.09–1.83) |
| CM8 5-min, p99/mean | **13.2** | 6.0 (5.4–6.7) | 9.8 (8.1–12.7) | 8.7 (7.6–10.0) | 14.2 (11.8–17.4) |
| Birch 1-min, share off | **0.55** | 0.35 (0.26–0.42) | 0.51 (0.43–0.60) | 0.53 (0.45–0.64) | 0.73 (0.65–0.81) |
| Birch 1-min, CV of q | **1.56** | 0.58 (0.51–0.65) | 0.97 (0.76–1.62) | 0.93 (0.82–1.08) | 1.55 (1.31–1.82) |
| Birch 1-min, p99/mean | **7.9** | 2.7 (2.3–3.1) | 4.8 (3.6–8.1) | 4.0 (3.3–4.9) | 7.2 (5.5–10.1) |

The full table, including both families, is in episodic_stats_vs_null.csv. The figure is ../paper_figs/episodic_test.png and its data ../paper_figs/episodic_test.csv.

**Combined test** (p-value; the smallest possible with 200 replicates is 0.005)

| Site | Steady | Lognormal | 50% on/off | 20% on/off |
|---|---|---|---|---|
| CM8, realistic | 0.005 | 0.005 | 0.005 | 0.005 |
| CM8, base | 0.016 | 0.016 | 0.016 | 0.016 |
| Birch, realistic | 0.005 | 0.035 | 0.005 | 0.05 |
| Birch, base | 0.016 | 0.016 | 0.15 | 0.05 |

**When "off" periods occur** (CM8 hourly; off share against the steady null)
- **Time of day:** off is raised in every 3-h bin, 0.32–0.68 against 0.06–0.17 for steady. The spread across bins is not unusual (p = 0.26).
- **Day of week:** weekday 0.48 and weekend 0.50; the difference is not significant (p = 0.59).
- **Wind direction:** off is highest when the wind is more than 10° off the site–Hite axis (0.42 and 0.64, against 0.03 and 0.24 for steady). It is still about 4 times steady within 10° of the axis (0.29 against 0.07). The spread across direction bins is larger than the steady null (p = 0.045), so part of the "off" signal is geometry.

## Reading
1. **A steady Hite source is rejected at both sites, in both null families.**
   - CM8 is downwind of Hite with little or no enhancement about half the time, against 12–20% expected from a steady source with realistic noise, dispersion error and wind error.
   - Implied rates are more variable and heavier-tailed than a steady source can produce.
2. **At CM8 hourly, a source that is on about half the time fits every statistic.** This is the 50% on/off model with spells of hours. Lognormal σ = 1 gives too few off hours, and 20% on/off gives too many. The 5-min statistics have heavier tails (p99/mean 13) than any of the four models. This points to additional sub-hourly variability, either bursts in emission or plume filaments, which the fixed-site null does not include.
3. **No single idealised model passes the combined test at CM8.** The models bracket the data rather than reproduce it. Birch, with about 16 h of usable data, rejects steady and is most consistent with the on/off models.
4. **Off periods are spread across all hours and days of the week.** The data show no daytime or weekday operating pattern. Within the downwind sector the off share depends on wind direction, which shows that geometry (where on the site the H2S comes from) contributes.

## Caveats
- **Dispersion error.** Intermittency inferred this way is confounded with dispersion-model error larger than the simulated range. Examples are emissions concentrated in a sub-area of the plant, which narrows the directions in which CM8 is hit, and building wake. The direction dependence above shows that some of this is present.
- **Other sources.** Unmodelled or episodic other sources in the Hite sector could also contribute, including Suncor upsets and sewer-line H2S.
- **Not tested here.**
  - The verdict concerns hour-scale intermittency.
  - Day-to-day spread alone does not separate the models at CM8 hourly; the steady 95% bound is 1.45.
- **The annual mean is not affected.** Steps 50 and 51 show the zeros-retained ratio recovers the mean under the lognormal and on/off sources.

Suggested wording: "Fixed-site records are inconsistent with a steady Hite source: CM8 sees no enhancement in about half of its Hite-downwind hours (12% expected for steady emission). They are consistent with hour-scale intermittent emission, although dispersion-geometry error cannot be fully excluded."
