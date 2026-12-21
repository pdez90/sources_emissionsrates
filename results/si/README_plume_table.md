# SI plume table

`table_S_plumes_2025.csv` (an `.xlsx` copy is written next to it but is not tracked in git): one row per H2S plume found at the ten community sites in 2025 (1,048 plumes). Written by `scripts/136_si_plume_table_and_figures.R`.

A plume is H2S more than 3 sigma and 2 ppb above a 6-hour rolling 10th percentile for at least 15 minutes; plumes at different sites within 45 minutes are one event.

## Read this before using the rates

- **Every rate here is the rate while a plume was seen, not an annual average.** Detection and attribution pick the hours with high concentrations, so all five columns are biased high.
- The centreline and 5-minute-peak rates are biased most: they use the largest value and assume the monitor was on the plume axis.
- `zeros_retained_event` keeps downwind sites without a plume, but still only inside detected events. It is not the annual zeros-retained estimate.
- Only the annual zeros-retained estimate, over all downwind hours, is comparable with an inventory: Hite 21.4 t/yr (2.44 kg/h), Suncor 7.7 t/yr (0.879 kg/h).
- No rate is given for stagnant air (the plume model does not apply), for plumes without an identified source, or without wind data.
- 13 plumes were seen only at CM3 in the period excluded as a suspected sensor fault; 346 only at original RAMP sensors.
- 1 kg/h sustained for a year is 8.76 t.

## Median rates (kg/h)

| Source | Approach | Plumes with a rate | Median | Middle half | 5th-95th percentile |
|---|---|---|---|---|---|
| Hite | centreline | 74 of 75 | 10.90 | 2.390-24.40 | 0.816-78.3 |
| refinery (Suncor) | centreline | 15 of 15 | 1.16 | 0.905-3.21 | 0.349-13.6 |
| Hite | peak_5min | 73 of 75 | 21.30 | 5.470-57.40 | 1.690-196.0 |
| refinery (Suncor) | peak_5min | 15 of 15 | 3.23 | 1.820-5.61 | 0.665-30.1 |
| Hite | zeros_retained | 64 of 75 | 6.03 | 1.510-11.90 | 0.730-37.2 |
| refinery (Suncor) | zeros_retained | 15 of 15 | 2.42 | 0.984-3.66 | 0.286-22.1 |
| Hite | aermod | 61 of 75 | 5.77 | 1.890-13.00 | 0.566-33.2 |
| refinery (Suncor) | aermod | 15 of 15 | 4.79 | 3.070-8.24 | 2.260-52.7 |
| Hite | joint_fit | 71 of 75 | 5.67 | 1.670-11.00 | 0.646-31.1 |
| refinery (Suncor) | joint_fit | 15 of 15 | 1.04 | 0.702-2.76 | 0.315-19.2 |

## Columns

| Column | Meaning |
|---|---|
| `plume` | running number, by start time |
| `event_id` | event id in results/events_2025.csv |
| `start_mst` | start (MST, UTC-7 all year) |
| `end_mst` | end |
| `duration_min` | duration including the last 5-min step; 1-h trailing means lengthen it by up to about 1 h |
| `quarter` | quarter of the start |
| `day_night` | day: start 08:00-17:59; night: otherwise |
| `n_sites` | sites with a plume |
| `sites` | sites, in the order of their peaks |
| `peak_enhancement_ppb` | largest site peak above the rolling 10th-percentile baseline, RAMP values divided by 0.70 |
| `peak_enhancement_as_reported_ppb` | the same peak as reported |
| `peak_site` | site of the largest gain-corrected peak |
| `peak_instrument` | instrument at that site then |
| `peak_time_mst` | time of that peak |
| `wind_speed_ms` | regional wind speed (CM8 x 1/0.37, 1-h mean) at the peak |
| `wind_from_deg` | direction the wind blew from |
| `regime` | transport or stagnation (whole event) |
| `hourly_regime_at_peak` | transport, variable or stagnation in the peak hour at the peak site |
| `boundary_layer_m` | HRRR boundary-layer height at the peak site and hour |
| `attribution` | final attribution: wind geometry and co-pollutants; no wind data = cannot be attributed |
| `attribution_probability` | probability of the attributed class; blank for stagnation and ambiguous |
| `p_hite` | probability that the plume is Hite's |
| `p_suncor` | probability that it is Suncor's |
| `p_other` | probability of another source (geometry only) |
| `centreline_kg_h` | peak of the smoothed series x Gaussian centreline factor, median over sites within 30 degrees, kg/h (x 8.76 = t/yr) |
| `centreline_status` | ok, or why the rate to the left is missing |
| `peak_5min_kg_h` | largest native 5-min enhancement x centreline factor, kg/h |
| `peak_5min_status` | ok, or why the rate to the left is missing |
| `zeros_retained_event_kg_h` | sum observed / sum modelled over the event, downwind sites without a plume kept, kg/h |
| `zeros_retained_event_status` | ok, or why the rate to the left is missing |
| `aermod_kg_h` | the same with hourly AERMOD footprints, kg/h |
| `aermod_status` | ok, or why the rate to the left is missing |
| `joint_fit_kg_h` | joint fit of Hite, Suncor and the asphalt plants to the event, kg/h; 0 = given to another source |
| `joint_fit_status` | ok, or why the rate to the left is missing |
| `overlaps_q4_plume_conditioned_estimate` | overlaps a Q4 2025 (Birch Street) event used in the published plume-conditioned estimate |
| `only_ramp_sensors` | every site with a plume had an original RAMP sensor (unresolved offsets) |
| `only_excluded_sensor_period` | every site with a plume was in a period excluded as a suspected sensor fault (CM3, 30 Dec 2024 - 31 Jan 2025) |

## Status codes

`ok`; `not_estimable_stagnation`; `no_attributed_source`; `no_wind`; `wind_below_0.8` (m/s); `no_plume_site_within_30deg`; `no_native_5min_data`; `no_site_downwind`; `other_source_overlaps`; `no_site_downwind_or_overlap`; `no_footprint`.
