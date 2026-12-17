# CCND Q1 2026 (step 61)

## Source
- Public workbook "CCND Q1 2026 Data.xlsx" from https://ccnd-air.com/lib/files/CCND%20Q1%202026%20Data.xlsx.
- Downloaded 2026-12-17; 60,888,789 bytes; sha256 7e66d41cda9f0b95568fa6c832c23a34b9c5df232e5373d9a9f0b762f5329747.
- Stored with the other quarterly workbooks in ../ccnd_network, outside git.

## Parsing
- Read with the repo reader (extract_workbook, quarter_frames). The 2021–2025 panel in data/processed is unchanged.
- H2S is present at CM1, CM2, CM6, CM7, CM8 and CM10 (all T101 sensors, gain 1), with 95–98% coverage.
- CM3, CM4, CM5 and CM9 are absent (decommissioned 2026-01-01).
- On-site wind is present at all six stations.

## Estimator
Same as step 53: zeros-retained transport ratio, area split, day-block bootstrap, no event mask. CM6 is excluded from the primary receptor set, as in step 30; a variant includes it.

## Results: Hite, transport regime (t/yr, 95% CI)

| Receptors | Birch wind | CM8-scaled wind |
|---|---|---|
| CCND + Birch (primary) | 15.6 (13.1–18.4) | 20.7 (17.0–23.7) |
| CCND only | 17.4 (14.3–20.4) | 21.7 (16.6–25.6) |
| Including CM6 | 13.8 (11.4–17.9) | 19.6 (16.3–22.6) |
| Birch only | 10.6 (7.9–13.5) | 18.7 (15.2–22.6) |

## Results: Suncor, CCND + Birch (t/yr, 95% CI)

| Receptors | Birch wind | CM8-scaled wind |
|---|---|---|
| CCND + Birch | 9.1 (7.8–12.2) | 10.8 (8.4–14.6) |
| Birch only | 32.6 | 22.3 |

Birch alone does not separate Suncor well.

## Reading
- The low 2026 Birch-only value (10.6) is mostly a wind-frame effect, not a fall in emissions:
  - with CM8 wind, Birch alone gives 18.7;
  - the six CCND T101 sites with Birch wind give 15.6.
- For comparison, Q4 2025 (step 53) gave 18.9 with Birch wind and 21.6 with CM8 wind.
- Q1 2026 is therefore at most modestly lower than 2025, not halved.
