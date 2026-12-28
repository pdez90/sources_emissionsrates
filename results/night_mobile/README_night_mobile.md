# CDPHE night mobile surveys (step 69, scripts/69_night_mobile.R)

**Input.** CDPHE "2025_2026_CommerceCityNight.xlsx", read from NIGHT_XLSX (default `<project>/cdphe_evening_deployments/`). It is not committed. Only aggregates are written here.

| Night | Van | Resolution | Time (MST, as stamped -0700) |
|---|---|---|---|
| 8 Dec 2025 | EMU | 1 s | 17:43–00:04 (GPS ends ~22:00) |
| 9 Mar 2026 | CAT | 2 s | 18:55–22:15 (= 19:55–23:15 MDT) |

**Variables.** H2S, HCN, benzene, toluene, xylenes, trimethylbenzene (ppb); CH4 (ppm); GPS; van met; CDPHE flags.
- **No methanethiol and no ethane** (item 4 cannot be done).
- H2S is integer ppb. Values under 3 ppb are flagged MD; 3,199 Dec 8 values are nulled (BR).
- The van baseline sits near −1 ppb.

**Wind.** The van anemometer reads apparent wind while driving. Its correlation with van speed is 0.68 (Dec 8) and 0.94 (Mar 9). CDPHE flags 85% of Dec 8 wind QW. While the van is parked on Dec 8 it reads about 0, and Mar 9 has no van wind after 20:07 MST. All estimates therefore use Birch St 1-min wind (10-min centred vector mean). The CM8-scaled regional wind is a sensitivity.

## Hite H2S, 8 Dec 2025 (t/yr)

| Estimator | Estimate |
|---|---|
| Zeros-retained sectors (step 60; 5 s; Hite-only axis vs off-axis control), Birch wind | **56 (31–126)** |
| Same, CM8-scaled wind | 36 (18–76) |
| Mean plume, off-axis corrected (step 55), Birch wind | 56 (32–125); raw 76 |
| Peak chain (step 55 / Toxics), as written | 0 plumes |
| Peak chain, D–F stability allowed and baseline offset removed | 4 plumes, mean 122 (59–248) |
| Fixed sites, same evening, Birch wind, 17:40–22:00 | 23 (16–35); CM3, CM5, CM8 |
| Fixed sites, same evening, Birch wind, 17:00–24:00 | 45 (27–66) |
| Fixed sites, same evening, CM8 wind, 17:40–22:00 | ~0 (CM8, CM10 only) |
| Fixed sites, same evening, CM8 wind, 17:00–24:00 | 26 (15–42) |
| Step 52, 2025 18–21 / 21–24 MST | 20.4 / 21.1 |
| Step 52, steady-source artefact corrected, 18–21 / 21–24 MST | 30 / 29 |

- **The peak chain as written keeps nothing.** P07 requires a baseline ≥ 0, and the night stability classes (E/F) fail its B–D gate.
- **Step-55 simulation on this night's route and Birch wind** (25 t/yr, 30 replicates), peak chain with the night gate:
  - median peak-mean ÷ truth: ×2.9 (noise only), ×4.3 (filaments), ×5.5 (lognormal hourly emission; 5–95%: 2.4–13);
  - no plume is kept in 20–23% of replicates;
  - the mean plume recovers ×0.74–0.84 of the truth (5–95% roughly 0–2.4).
  - The real peak/mean-plume ratio of 2.2 is within that inflation.
- **Single night, so this is indicative.** Dec 8 is above the annual evening rate, but its interval overlaps step 52's corrected evening values and the fixed sites' 17–24 h estimate.
- **9 Mar 2026:** zeros-retained 6 (−0.1–14), mean plume 1; the route crossed few Hite-only axis points; 1 candidate plume, none kept.

## Van against fixed monitors (passes ≥ 10 s within 300 m)

| Night | Monitor | Passes | Van mean (ppb) | Monitor mean (ppb) | Median van − monitor (ppb) |
|---|---|---|---|---|---|
| Dec 8 | Birch, 1 min | 6 | 0.15 | 0.51 | −0.47 |
| Mar 9 | Birch, 1 min | 8 | 0.85 | 0.53 | +0.15 |
| Dec 8 | CCND, trailing hour | 14 | 0.26 | 1.27 | −1.05 |
| Mar 9 | CCND, trailing hour | 8 | 2.11 | 4.73 | −2.5 |

- Everything is close to the van's 3 ppb MDL.
- The van agrees with Birch within about ±0.5 ppb.
- CCND's published values run 1–2.5 ppb above the van. Part of this is the van's −1 ppb offset; the rest is the trailing-hour averaging.

## CH4 at night

**Sector excess over the 20-min 10th percentile** (step-60 bins, Birch wind):

| Night | Hite only (ppb) | Suncor only (ppb) | Control (ppb) | Hite − control | Suncor − control |
|---|---|---|---|---|---|
| Dec 8 | 198 | 229 | 40 | +159 | +190 |
| Mar 9 | 250 | 200 | 134 | +117 | +66 |

Suncor sectors have only 30–35 five-second bins (2 blocks).

**Co-location.** CH4 and H2S are only weakly co-located (Spearman 0.15 / 0.12 at 5 s).
- 32% (Dec 8) and 58% (Mar 9) of the top-1% CH4 bins have H2S ≥ 3 ppb.
- Only 7% of H2S ≥ 3 ppb bins carry top-5% CH4.

**CH4 peaks** (runs ≥ 500 ppb above baseline):

| Night | Beside Suncor (≤ 1 km) | Beside Hite | Other |
|---|---|---|---|
| Dec 8 | 7, max 9.2 ppm, 71% with H2S ≥ 5 | 4, max 2.9 | 10 |
| Mar 9 | 16, max 7.0, all with H2S ≥ 5 | 14, max 11.3 ppm, 0.66 km NW of the Hite point | 10 |

- **The 29.87 ppm Mar 9 peak:**
  - Location: 20:24:50 MST (21:24:50 MDT) at 39.8292 N, 104.9578 W, on the northern road 1.7 km N of Hite north and 2.1 km N of the Hite point.
  - Relative to the other CH4 sources: 1.5 km E of the CDPHE NW hotspot and 1.7 km E of the ethane-free WNW stretch.
  - Duration and co-pollutants: 5 s, H2S ≤ 5 ppb, benzene 0.3 ppb.
  - Wind: Birch from 279° at 2.1 m/s, so it is not downwind of Hite, the hotspot or Suncor within 20°.
  - The CDPHE report's van wind at that time is kriged ASOS (approximate); Birch is measured.
  - A short, isolated spike beside the road. It points to a small local source, not a Hite plume.
- **Neither route came within 1.1 km of the NW hotspot.** Dec 8 crossed the WNW stretch (22 bins, max +126 ppb, no peak); Mar 9 did not.

## Audit factors (sensitivity)

**H2S recovery 0.63–1.03** (estimates ÷ recovery):
- Dec 8 zeros-retained 50–82 t/yr; mean plume 51–83.

**MDL censoring** (values below the MDL set to 0):

| MDL | Dec 8 zeros-retained | Peak chain |
|---|---|---|
| 3 ppb | 51 | 112 (4 plumes) |
| 5 ppb | 49 | — |
| 8 ppb | 36 | — |

Mar 9 stays at about 6 t/yr.

**CH4 recovery 1.08:** CH4 excesses fall by 7% (Dec 8 Hite-only 183 ppb) and the 29.87 ppm peak becomes 27.7 ppm.

## Files

- night_inventory.csv
- night_wind_check.csv
- night_hite_estimates.csv
- night_peak_chain(_plumes).csv
- night_mobile_osse_{reps,summary}.csv
- night_fixed_sites.csv
- night_van_vs_monitors(_summary).csv
- night_sector_excess.csv
- night_ch4_h2s_colocation.csv
- night_ch4_peaks(_by_location).csv
- night_audit_sensitivity.csv
- night_ch4_recovery.csv
- Figure: night_mobile_map.png in results/paper_figs (not committed; the script draws it)
