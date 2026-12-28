#!/usr/bin/env bash
# Full pipeline (R). From raw data (steps 01-04) or, with --from-processed, from the committed data/processed files.
# Raw-data locations default to ../ccnd_network, ../cdphe_birch_st_ADCO/mtgoat, ../noaa_isd (override with EMIS_RAW_*).
set -euo pipefail
cd "$(dirname "$0")"
export RUN_ID=${RUN_ID:-run-$(date +%Y%m%dT%H%M%S)}   # one id for every step of this run (R/results.R record(), scripts/99_vet.R staleness)
RS=${RSCRIPT:-Rscript}
if [[ "${1:-}" != "--from-processed" ]]; then
  $RS scripts/01_extract_ccnd.R        # ~8 min: CCND workbooks -> data/interim/ccnd_sheets
  $RS scripts/02_build_ccnd_panel.R    # ~2 min: -> data/processed/ccnd_5min_{h2s,wind,gases}.csv.gz
  $RS scripts/03_build_birch.R         # ~4 min: MT GOAT 1-s zips -> data/processed/birch_1min.csv.gz
  $RS scripts/04_build_den.R           # DEN hourly wind -> data/processed/den_hourly.csv.gz
  $RS scripts/05_build_native.R        # Onterris native 5-min CCND (2024-2025) -> data/processed/ccnd_native_5min.csv.gz
  $RS scripts/07_build_bottomup.R      # NEI 2020 + CDPHE TAC 2024 -> data/reference/bottomup_inventory.csv (skips if absent)
  $RS scripts/09_build_hite_dmr.R       # EPA ECHO DMR Hite influent BOD5 -> data/reference/hite_dmr_influent_bod.csv (keeps the file if ECHO is unreachable)
  $RS scripts/10_build_hite_eia923.R    # EIA-923 plant 10180 (Hite cogeneration) monthly digester gas -> data/reference/hite_eia923_monthly.csv (downloads zips)
  $RS scripts/08_build_facilities.R    # EPA TRI + CDPHE TAC 2024 H2S reporters in the study box -> data/reference/facilities_nearby.csv
  $RS scripts/06_build_roads.R         # TIGER highways/arterials -> data/processed/road_points.csv (skips if roads file absent)
fi
$RS scripts/10_validate.R              # Birch vs CCND: clock, timing, gain, wind QA
$RS scripts/20_detect_q4_2025.R        # network plume detection + attribution (Q4 2025)
$RS scripts/30_invert.R                # emission estimates (Hite, refinery)
$RS scripts/40_descriptive.R           # descriptive statistics: CCND (all species), Birch, mobile labs
$RS scripts/41_mobile_compare.R        # mobile passes vs fixed sites (skips without the mobile file)
$RS scripts/42_multipollutant.R        # all-species emission estimates: Hite, refinery, highways; null-source test; inventories
$RS scripts/43_plume_chemistry_2025.R  # 2025 plume detection + co-pollutant/H2S ratios, Suncor vs P66, traffic screen
$RS scripts/44_unknown_source_scan.R  # ~8 min: residual roses + grid scan for sources not in the model
# Methane at Hite (Oct 2025 car survey, Carbon Mapper, bottom-up). 71-72 skip without the car file (CAR_1HZ_FILE)
$RS scripts/70_methane_detectability.R # Carbon Mapper detection odds at Hite (committed public scene cache)
$RS scripts/71_methane_car_flux.R      # Hite CH4 from the car transects, Birch/CM8 wind, area-split vs point
$RS scripts/72_methane_peak_positions.R # where the car's CH4 peaks sit (no wind), ethane test
$RS scripts/73_methane_bottom_up.R     # bottom-up Hite CH4 (IPCC, measured US factors, digester gas loss)
$RS scripts/74_methane_benchmark.R     # Hite CH4 vs other measured plants and per-BOD factors; GHGRP/gridded inventory status; fig6
$RS scripts/99_vet.R                   # checks; exits non-zero on failure
