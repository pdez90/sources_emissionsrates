# Methane fingerprint of Hite vs Suncor (step 60)

## Data
- CDPHE mobile labs: Picarro CH4 at 5-s resolution, joined to the van's H2S, benzene, toluene and HCN in 5-s bins.
  - 456k bins, Feb 2023 to Jun 2025; positions agree to a median of 12 m.
  - Every tracer's excess is measured over a 20-min rolling 10th-percentile baseline within each lab-day.
  - The CDPHE CH4 is not formally calibrated (one check recovered ~97% of a standard), so only enhancements and ratios are reported.
- CCND measures no CH4. It enters this analysis through its regional wind (CM8-scaled) and its 2025 event attribution.

## Sectors
Bins are classed by wind, 0.3–3 km from each source:
- **Hite only:** within 20° downwind of Hite and more than 30° off the Suncor axis.
- **Suncor only:** the mirror case.
- **Both:** within 20° downwind of both sources.
- **Control:** more than 60° off both axes.

## Screens
- Masked within 500 m:
  - the CDPHE CH4 hotspot at 39.823 N, 104.974 W;
  - the two persistent CH4 clusters of the Toxics methane module.
- Masked: the ethane-free WNW stretch near 104.978 W (about ±300 m, 39.805–39.835 N).
- Masked: a rail/river corridor west of 104.965 W.
- Masks cannot remove plumes from those sources once they have crossed Hite. A further variant therefore drops every bin within 20° downwind of the NW hotspot or the WNW stretch.

## Files

| File | Contents |
|---|---|
| methane_sector_excess.csv | Tracer excess by sector, mask, distance band and wind rotation (±15°), with 95% day-block bootstrap |
| methane_contrast_vs_control.csv | CH4 excess minus control |
| methane_ccnd_triangulation.csv | Same comparison in the CCND wind frame, and with CCND event labels |
| methane_ratios_by_label.csv | ΔCH4/ΔH2S and ΔCH4/Δbenzene by sector |
| methane_hite_emission.csv | Zeros-retained mean excess on the Hite axis minus the off-axis (control) mean, divided by the repo Gaussian kernel (area split); converted with CH4 molar mass. A recovery-corrected range uses the mobile simulation's 0.62–0.82. |
| methane_ch4_h2s_ratio.csv | Emission ratios |
| methane_reference_values.csv | Cited comparison values |
| ../paper_figs/fig5_methane_signature.png and .csv | Figure 5 |

## Results

**CH4 excess over the control**

| Case | Hite only | Suncor only |
|---|---|---|
| HRRR wind, masked | +52 ppb (22 to 95), 40 days | +6 ppb (−3 to 16), not significant |
| Plus bins downwind of the NW hotspot or WNW stretch dropped | +41 ppb (15 to 118), 19 days | — |
| CCND wind | 48 vs 24 ppb control | 31 ppb |

- With the extra drop, the Hite signal survives but rests on fewer days.
- With wind rotated ±15°, Hite stays at +46 to +49 ppb.

**By distance band (Hite only)**
- 0.3–1 km: no van bins.
- 1–2 km: 138 ppb.
- 2–3 km: 18 ppb, no excess over the control.

**Co-tracers**
- H2S excess barely separates the sectors: integer-ppb rounding swamps it.
- Benzene and toluene run slightly higher in both source sectors than in the control. Traffic on I-25 and I-270 is a likely confounder.
- HCN does not mark Hite.

**Excess ratios (ppb/ppb)**

| Ratio | Hite | Suncor | Control |
|---|---|---|---|
| ΔCH4/ΔH2S | 38 | 15 | 14 |
| ΔCH4/Δbenzene | 243 | 105 | 132 |

**CCND event labels:** none of the 42 van days in 2025 fell inside a CCND Hite or Refinery event window, so this test is empty.

**Hite CH4 emission estimate (t/yr)**

| Variant | Estimate (95% range) |
|---|---|
| HRRR wind, masked | 1,500 (750–2,400) |
| Recovery-corrected | 1,800–2,400 |
| CCND wind | 870 (380–1,380) |
| Bins downwind of the NW hotspot or WNW stretch dropped | 750 (340–1,810) |

**Emission ratios**
- Against the fixed-site H2S of 20.7 t/yr: CH4:H2S mass ratio ~72, molar ratio ~154.
- Molar ratios of about 75–155 across these variants (CH4 750–1,500 t/yr against H2S 20.7 t/yr) sit at the H2S-rich end of digester biogas (~55–7,000), or match a headworks/sewer-gas mix.

**Comparison with a car-based survey**
- A car-based CH4 survey value of ~500 kg/h (~4,400 t/yr) is cited for comparison only and was not reanalysed.
- This estimate is ~2–6 times lower. Possible reasons: the vans sample in daytime, the kernel's area split, and the off-axis background.

# Steps 70-73: satellites, car transects, bottom-up (added 2026-12-17)

Ported from Methane_AMMBEC/satellite scripts 06-10. Hite geometry: the repo's area split (main 0.79, north 0.21); the satellite
scripts' single point (EPA RMP, 39.8111, -104.9536) is kept as a comparison column or variant. Summary and caveats in the main README.

| File | Step | Contents |
|---|---|---|
| methane_cm_scene_pod.csv | 70 | Carbon Mapper scenes covering each Hite part: instrument, cloud, 10/50/90% POD rates, Burr fit (k, Q0), fit check |
| methane_cm_detectability.csv | 70 | P(at least one detection) for 300/600/1000 kg/h spread over 1-12 sources, split and point |
| methane_cm_max_hidden_rate.csv | 70 | Total rate the record had a 50% / 95% chance of detecting, by arrangement |
| methane_car_flux_transects.csv | 71 | One row per downwind transect and variant (geometry, wind source, minimum wind): wind, distance, CY, stability, Q and its one-class bracket, C2H6:CH4 slope |
| methane_car_flux_summary.csv | 71 | Median and range by variant and subset (all, ethane-free, no other facility upwind, crossing the axis) |
| methane_car_pass_status.csv | 71 | Passes by outcome (transect, too light, not downwind, ...) per variant |
| methane_peak_summary.csv | 72 | Peaks, drives, repeating road cells and road cells covered, by gas (ethane-free / fossil) and position (beside Hite / Suncor / Cherokee / neither), split and point |
| methane_peaks_by_drive.csv | 72 | Peak counts per drive by gas and position (split) |
| methane_car_approach.csv | 72 | Per drive: seconds within 3 km, valley-wide CH4 blanket, closest approach to each footprint edge |
| methane_bottom_up.csv | 73 | Routes A (IPCC), B (measured US factors), C (digester gas loss), A + C; kg CH4/h |
| methane_bottom_up_implied.csv | 73 | Emission factor, g per m3 and share of digester CH4 implied by the aircraft, car (step 71) and mobile-lab (step 60) rates |
| methane_bottom_up_context.csv | 73 | BOD load and digester CH4 used, literature ranges |
