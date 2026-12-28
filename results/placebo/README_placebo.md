# Placebo-source map (step 64, scripts/64_placebo_map.R)

A fictitious 3 m point source at each node of a 500 m grid (437 nodes, 39.765-39.850 N, 105.005-104.875 W), estimated exactly
as Hite's primary number: real 2025 H2S, CM8-scaled wind, transport hours, sites CM1-5/7/8/10 (CM8 masked Q1), instrument gain,
zeros-retained ratio with the same dominance filter against the modelled Hite, Suncor and asphalt footprints, site median, 300-draw
day bootstrap. Nodes within 1 km of a known source or 300 m of a monitor are flagged and left out of the statistics. The same code
gives Hite 20.68 t/yr (95% 17.8-22.5), identical to step 30.

| | All clean nodes (n = 370) | Distance-matched (n = 100) |
|---|---|---|
| Placebo median (t/yr) | 12.0 | 8.4 |
| 95th / 99th percentile | 37.6 / 49.4 | 17.5 / - |
| Share > 5 t/yr | 96% | 91% |
| Share > 10 t/yr | 62% | 34% |
| Hite's percentile | 80th | **98th** |

Distance-matched = median distance to the eight sites within +/-30% of Hite's (2.9 km). Every placebo's 95% interval excludes 0.

Reading:
- A placebo estimate is not zero anywhere: the zeros-retained ratio turns any unexplained enhancement (noise above the 10th-percentile
  baseline, unmodelled sources, model error) into a positive emission. That floor grows with distance from the monitors, because
  the same residual is divided by a smaller footprint: median placebo 5 t/yr at 1.5-2 km median site distance, 7 at 2-3 km, 10 at
  3-4 km, 13 at 4-6 km, 16 beyond 6 km. Over the whole grid Hite is therefore only at the 80th percentile.
- Among nodes placed like Hite relative to the monitors, Hite is at the 98th percentile and 2.5x the placebo median. The ~8 t/yr
  floor agrees with the OSSE intercept (6.6 t/yr) and the earlier null-source test (5-14).
- The highest placebos form a band to the W and NW (20-54 t/yr, 4-6 km from the sites). This is the same direction as the
  unexplained NNW signal of step 44, so it may contain a real unmodelled source as well as the distance effect.
- Implication: Hite's 20.7 t/yr is about 12 t/yr above the floor for its geometry; with the OSSE slope (0.3-0.6) that is
  consistent with a true rate of a few tens of t/yr, and it is not distinguishable from zero by magnitude alone without the
  geometry matching.
Figure data: `results/paper_figs/placebo_map.csv` (the script draws the map). Grid: `placebo_grid.csv`; summary: `placebo_summary.csv`.
