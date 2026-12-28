# Suncor Commerce City: import for reproduction

These scripts and inputs were developed outside this repository in `~/Methane_AMMBEC/suncor_fenceline`, in December 2026.
They are kept here so that each number below can be rerun and checked. Steps 101, 109, 144, 145, 149 and 159 in `scripts/` use them.

## Running

Run everything from the repository root. The scripts source `R/config.R` and `R/mobile_osse.R` from this repository,
and read and write under `suncor/`.

    Rscript suncor/scripts/<script>.R [args]

Script 03 writes `results/path_offsets_ch4_<run tag>.csv`, one per run (H, factor file, column), so runs no longer
overwrite each other. Script 04 now sets a seed (4), so its bootstrap intervals are reproducible.

Two environment variables override the paths:

- `EMIS_REPO`: the repository root. The default is the working directory.
- `SUNCOR_BASE`: the `suncor/` folder.

## What is and isn't included

Included, all public:

- `processed/fenceline_5min.rds`: the Suncor HB21-1189 open-path fenceline panel, Oct 2024 – Dec 2026, 5-min. It was
  built by `02_build_panel.R` from the public portal (`01_download.py`). The raw path JSON (about 170 MB) is not
  included.
- `raw/cems/*.csv.gz`: Suncor CEMS monthly exports, Apr 2025 – Oct 2026, from suncorcems.sensible-edp.com/Historical.
  They are gzipped; the scripts read them as they are.
- `raw/eip`: the Environmental Integrity Project's compilation of Suncor Method 325 benzene results (2018–2022).
- `raw/webfire_method325/CO_FLM*.xlsx`: the 13 EPA WebFIRE Method 325 quarterly reports for Suncor (2022 Q3 to 2025 Q4) that
  `07_method325_benzene.R` parses, downloaded again from WebFIRE on 18 Dec 2026 (source and query in
  `raw/webfire_method325/README.md`). Rerunning 07 on them reproduces the committed `method325_benzene_samples.csv` and
  `method325_periods.csv` byte for byte, and 12 reproduces its outputs unchanged.
- `raw/excess_emissions/suncor_excess_emission_events_2018_2023.csv`: Suncor's excess-emission reports filed with the state
  (2Q2018 to 4Q2023, with rows from three state compliance advisories), compiled by a third party; only reported fields are
  kept (one row per reported event: report, plant, emissions unit, AIRS point, pollutant, limit, units, averaging period, start
  and end date and time, reported duration and magnitude, explanation, cause code). Dates are YYYY-MM-DD and times HH:MM:SS;
  an end date that is not a date (`Continuing`) is kept as filed.
- `raw/epa/nov.txt`: the text of the EPA/CDPHE Notice of Violation of 2 July 2024 (CAA-08-2024-0010, redacted).
- `raw/osm/suncor_tanks.json`: OpenStreetMap storage-tank outlines (ODbL).
- `processed/`:
  - `aqs_wind_hourly_2018_2021.csv`: EPA AQS wind.
  - CCND canister CSVs, transcribed from CCND's public quarterly reports.
  - `suncor_tier2_notifications.csv`: Suncor's public alerts.
  - `suncor_sulfur_event_table.csv`.
- `results/`: the outputs as first computed, to compare against.

Not included:

- **CDPHE mobile-lab data** (`mobile.RData`, `mobile_ext.RData`). These were shared for this project and are not
  public. Scripts 10 and 18b read them from `MOBILE_RDATA`; the default is `~/Downloads/Suncor/mobile.RData`.
- **CCND PM2.5 raw files** (`raw/ccnd`, 662 MB), used by script 11.
- **Fence NMF factor files** (`processed/fence_factor_ch4_*.rds`, 2 × 31 MB). Regenerate them with script 06.
- **Source PDFs.** They are public but large; URLs are below.

The CCND 5-min H2S, gas and wind files that scripts 05, 08, 16 and 18 read are already in `data/processed/`.

## Scripts and the numbers each should reproduce

Units: t/yr unless stated. "Area source" means uniform over the Suncor fence polygon: 75 interior points, release
height H.

| Script | Inputs | What it does | Headline numbers to reproduce |
|---|---|---|---|
| `03_suncor_methane.R 3` | `fenceline_5min.rds` | Fence FTIR methane: downwind-minus-upwind fence contrasts by wind sector, converted to a rate with modelled path-averaged footprints. Week-block bootstrap. | E-wind (60–120°) contrast 20.4 ppb CH4 and 33 ppb butane. Q_Suncor **112 (78–157)**. Two-way FE: 9.1 all hours, 45.8 day. (`results/suncor_ch4_fence_contrast_H3.csv`, `suncor_ch4_twfe_H3.csv`) |
| `06_fence_factors.R`, then `03_suncor_methane.R 3 <factor file> <col>` | as above | NMF of fence enhancements, k = 3: CH4 + NH3 67%, butane + BTX 22%, ethylene 12%. Methane in the refinery factors only. | Refinery-factor CH4: E wind **22 (16–28)**. Butane factor: E 29. Read: 20–30 lower bound, 110 upper. |
| `05_cm2_reference_pair.R 3 roll` | CCND 5-min H2S, gases, wind (2025) | CM2 as a downwind site in NE winds. Background: CM2's own centred 6-h rolling 10th percentile. Zeros-retained ratio estimator on steps where the Suncor footprint is ≥ 80% of Suncor + Hite + P66. Fictitious point sources at the same distance in empty bearings. | Suncor H2S **7.2 (6.1–8.5)** all hours; day 10.4, night 8.5. Fictitious-source p90 **2.8**, so it clears. At H = 20 m: 8.0 (6.8–9.4). Benzene 0.2 does not clear. (`results/cm2_suncor_rates_H3_roll.csv`, `cm2_null_sources_H3_roll.csv`) |
| `07_method325_benzene.R`, `12_eip_benzene.R` | `raw/webfire_method325`, `raw/eip` | Parse the Method 325 reports and combine 2018–2026: WebFIRE reports 2022 Q3–2025 Q4, EIP copies for 2018–2022 and for Jan–Sep 2026 (no WebFIRE report there by default). `M325_WITH_2026=1` adds the WebFIRE 2026 Q1–Q3 reports instead of the EIP 2026 copies (sensitivity; outputs tagged `_webfire2026`). | 16 samplers. FL6, FL7, FL8 and FL10 read 2.75–2.92 µg/m³ (2018–2026 mean); the others 1.03–1.80. The south four are above the rest in **225 of 225** periods (median ×2.0). (`results/method325_combined_sampler_by_year.csv`) |
| `08_method325_benzene_rate.R 3 fence` with `SAMPLES=method325_benzene_samples_combined.csv` | combined samples; fence Met1 wind | C_sp = a_s + b_p + Q_S F_S,sp (+ Q_P F_P + Q_H F_H). Two-way FE, NNLS, period-block bootstrap, shuffled-period placebo. Fence-wind era only: 51 periods, 815 samples. **There is no spatial split within Suncor.** | Q_S **0.60 (0.32–0.92)**, shuffled p95 0.30. Adding P66 and Hite leaves Q_S 0.60 (0.27–0.92), with Q_P 0 and Q_H 0. At H = 20 m: 2.54 (0.12–5.53), Q_P 1.1. With CM2 wind: 0. With AQS wind 2018–2021: Alsup 0; Globeville 0.15 (0.06–0.23), and 0 once P66 is included. (`results/method325_suncor_benzene_rate_H3_fence_twoway_combined.csv`) Sensitivities: WebFIRE 2026 in place of EIP 2026 (`SAMPLES=method325_benzene_samples_combined_webfire2026.csv`) 0.57 (0.28–0.91), shuffled p95 0.30, same 51 periods; fence-wind periods to 2025 only (`MAX_DATE=2025-12-31`) 0.49 (0.14–0.89), shuffled p95 0.27, 32 periods. (`..._combined_webfire2026.csv`, `..._combined_to2025-12-31.csv`) |
| `10_van_tankfarm.R` | CDPHE mobile labs (not included) | Van benzene and aromatics within 150 m of the high (FL6/7/8/10) versus the low samplers. Day-paired sign test. | Higher near the high samplers on **72–79% of 120–122 paired days** in the 288-day record (`mobile_ext`; sign test p 2.5e-8 for benzene to 1.1e-6 for xylene), and on 71–77% of 81–83 days in the original 203-day record (p 3.2e-5 for benzene to 1.5e-4 for xylene). Benzene median 0.5 (288-day) or 0.4 (203-day) vs 0.2 ppb. (`results/van_tankfarm_paired_days_ext.csv`, `van_tankfarm_paired_days.csv`) The first results were computed from a version of the mobile file that is no longer available; these are the rerun values. |
| `16_cems_vs_cm2.R` | `raw/cems`, CCND | CM2 minus CM8 H2S against hourly CEMS flare and fuel-gas H2S, Apr–Dec 2025. | 785 NE-sector hours. Spearman with flare H2S **0.02–0.04** (n.s.), with fuel-gas H2S −0.13. Top-decile hours are 37% of hours but hold 27% of the positive excess. (`results/cems_vs_cm2_h2s.csv`) |
| `17_fence_flaring_alerts.R` | `fenceline_5min.rds`, alert windows | Fence spatial excess (max minus median over paths) in the ten 2026 flaring and maintenance alert windows vs other 2026 days. FE for hour × wind sector and for month; day bootstrap. | Butane **+14.5 ppb (+12%, −0.5 to 29)**. Benzene −1.4 (−2.3 to −0.5). H2S −1.8 (−4.0 to −0.2). CH4 −6%. (`results/fence_flaring_alerts_2026.csv`) |
| `18_flare_event_table.R` | `raw/excess_emissions`, `raw/cems`, CCND | Sulfur event table: quarterly reports, monthly-report dates and CEMS 3-h H2S > 162 ppmv; **1,126 events, 2018–2026**. CM2 minus CM8 in event hours vs other hours of the same months, adjusted for hour × month; day bootstrap. | Suncor NE sector dH2S **−0.16 (−0.69 to 0.32)**. Flare events only −0.18 (−1.07 to 0.47). dSO2 −0.20 (−0.43 to 0.02). (`results/sulfur_events_vs_cm2.csv`) |
| `18b_events_fence_van.R` | event table, fence, vans (not included) | The same events against the fence (adjusted for hour × month × sector) and van days near Suncor. | Fence H2S +5.6 (−0.7 to 16.9), butane −4.9 (−14.5 to 4.9), benzene 0.0, CO −1.9. 203-day van record: 18 van days overlap events; on the 7 near Suncor, the median daily H2S p95 is 3.0 ppb on event days vs 4.0 on the 62 other days (Wilcoxon p 0.43; 0.4–0.5 across the copies of the 203-day file). The first run gave 4.0 vs 4.45 (p 0.71) from a version of the mobile file with whole-number H2S that is no longer available; the conclusion (event days no higher) is unchanged. (`results/sulfur_events_van_days.csv`) |
| `19_events_vs_method325.R` | `raw/excess_emissions`, combined samples | Two-week benzene periods with vs without reported events, 2018–2023. Month and year FE. | Flare and FCCU events: no effect (p 0.4–0.6). Sulfur-unit events: south samplers +0.25 µg/m³ (p 0.04), 1 of 12 tests. (`results/events_vs_method325.csv`) |
| `13_canister_alkanes.R`, `15_trigger_wind.R` | canister CSVs, CCND wind | CCND Summa canisters with footprints. | Canisters cannot separate Suncor from Hite. CM8 propane 420 ppb on 26 Jul 2025, 05:26 MST, on a 197° wind. CM5 butane 99–290 ppb on SSE winds: a separate source. |
| `11_cm2_pm25.R` | `raw/ccnd` (not included) | PM2.5 at CM2 in the Suncor sector, 2023–2025. | Q 5.0 (4.3–6.0), but the fictitious-source median is 7.3 and p90 15: no Suncor PM2.5 signal. |

The tank placement is in `results/south_tank_clusters_osm.csv` (OSM tank outlines split by the fence polygon and by
Brighton Blvd) and is mapped by `20_tank_sampler_van_map.R`. Two documents are used, for different things:
- **Emission findings:** the EPA/CDPHE Notice of Violation of 2 July 2024 (2023 inspection; `raw/epa/nov.txt`). It names
  open sewer boxes at T70, T75, T777, T778 and eight other tanks, and rim-seal or vacuum-breaker emissions at T70, T78,
  T777 and T778 (with T38, T58, T67).
- **Approximate positions only:** Suncor's 2021 Stormwater Management Plan (EPA copy, inspection appendix C). It places
  T-71 and T-75 by "the south tank farm concrete drainage channel" on Plant 1's south-east boundary (near FL7/FL10),
  T-774 to T-778 north and north-west of Plant 1 by Sand Creek (near FL1/FL16), and a bermed "Plant 2 South Tank Farm"
  east of Brighton Blvd. It reports no OGI or emission findings. The Plant 2 South Tank Farm is named in the plan but
  has no NOV finding. No coordinates are published for individual tanks, so the mapped positions are approximate.

## Source documents (public)

- Suncor fenceline portal: https://suncor.data.spectrumenvsoln.com/data
- Suncor CEMS: https://suncorcems.sensible-edp.com/Historical
- EPA WebFIRE Method 325 reports: https://cfpub.epa.gov/webfire/
- EPA/CDPHE NOV, 2 July 2024: https://yosemite.epa.gov/oa/rhc/epaadmin.nsf/Filings/055A809A9DDCB97985258B5D007E8BBF/$File/CAA-08-2024-0010%20Suncor-notice-of-violation.pdf
- EPA 2021 inspection, stormwater plan: https://epa.gov/system/files/documents/2021-10/cos000009-suncor-energy-usa-cei-appendix-c.pdf
- Suncor alerts: https://member.everbridge.net/892807736722583/notif
- Suncor monthly reportable-event summaries: suncor.com, Commerce City safety and environment page
