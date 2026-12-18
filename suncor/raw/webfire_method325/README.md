# EPA WebFIRE Method 325 fenceline reports, Suncor Commerce City refinery

Downloaded 18 Dec 2026 from EPA WebFIRE (https://cfpub.epa.gov/webfire/reports/esearch2.cfm).
Query: Facility Name "Suncor", State CO (167 records). Each "AER" record below is a zip holding one
quarterly Method 325 (40 CFR 63.658) report in the EPA template; the xlsx files are stored here unchanged.

| WebFIRE document ID | Submitted | File |
|---|---|---|
| 84791805 | 2022-10-27 | CO_FLM Suncor Refinery 2022 Q3 (updated).xlsx |
| 85437281 | 2023-05-05 | CO_FLM Suncor Refinery 2023 Q1 (1).xlsx |
| 85470947 | 2023-08-11 | CO_FLM Suncor Refinery 2023 Q2.xlsx |
| 85732570 | 2023-11-07 | CO_FLM Suncor Refinery 2023 Q3.xlsx |
| 85781780 | 2024-02-06 | CO_FLM Suncor Refinery 2023 Q4.xlsx |
| 85820178 | 2024-05-08 | CO_FLM Suncor Refinery 2024 Q1 .xlsx |
| 85863300 | 2024-08-06 | CO_FLM Suncor Refinery 2024 Q2 (1).xlsx |
| 86114570 | 2024-11-05 | CO_FLM Suncor Refinery 2024 Q3.xlsx |
| 86167918 | 2025-02-04 | CO_FLM Suncor Refinery 2024 Q4.xlsx |
| 86252502 | 2025-05-07 | CO_FLM Suncor Refinery 2025 Q1.xlsx |
| 86405967 | 2025-08-08 | CO_FLM Suncor Refinery 2025 Q2.xlsx |
| 86530109 | 2025-10-16 | CO_FLM Suncor Refinery 2025 Q3.xlsx |
| 86950432 | 2026-02-09 | CO_FLM Suncor Refinery 2025 Q4.xlsx |
| 87090672 | 2026-05-08 | CO_FLM Suncor Refinery 2026 Q1.xlsx (sensitivity only) |
| 87282948 | 2026-08-11 | CO_FLM Suncor Refinery 2026 Q2.xlsx (sensitivity only) |
| 87709093 | 2026-11-06 | CO_FLM Suncor Refinery 2026 Q3.xlsx (sensitivity only) |

Each file downloads from https://cfpub.epa.gov/webfire/FIRE/view/dspERTDocumentDetails.cfm?ID=<document ID>.

The 2026 reports are used only when `M325_WITH_2026=1` is set for `07_method325_benzene.R` and `12_eip_benzene.R` (outputs
tagged `_webfire2026`); by default 07 reads 2022 Q3 to 2025 Q4 only.
