# R versions of the Suncor Python scripts (branch suncor-r-port)

| Script | Checked how | Result | Python version |
|---|---|---|---|
| `14_parse_trigger_canisters.R` | two made-up report texts (the 2025 PDFs are not on this computer) | 13 of 13 rows; same values except "1,200", which Python reads as 1 and R as 1200. No value in `processed/ccnd_canister_triggered_2025.csv` has a comma, so that file is not affected. | keep until the R version reproduces the 229 rows from the real PDFs |
| `09_sampler_imagery.R` | blank test image (the NAIP image is not on this computer); sampler means compared with the Python calculation | 5 of 16 samplers fall inside the image; means equal to 0.0005 ug/m3 | keep until drawn on the real image (ALLOW_DOWNLOAD=1 fetches it) |
