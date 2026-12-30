#!/bin/bash
# Runs the whole analysis in order, from the folder that holds scripts/ and data/. Log and run times: results/run_times.csv.
# Usage: bash scripts/run_all.sh [prepare|main|figures ...]   (default: all three)
set -eu; mkdir -p results logs; T=results/run_times.csv; [ -f $T ] || echo "step,seconds" > $T
run(){ local n; n=$(echo "$*" | sed 's#^prepare/##; s#[ /]#_#g; s#\.R##'); echo "== $*"; local a=$SECONDS; Rscript scripts/"$@" > logs/$n.log 2>&1 || { echo "FAILED: $*"; tail -20 logs/$n.log; exit 1; }; echo "\"$*\",$((SECONDS-a))" >> $T; }
for part in ${@:-prepare main figures}; do case $part in
prepare) [ -f data/ccnd/ccnd_local.rds ] || run prepare/02_ccnd_hourly.R; run prepare/03_engine_inputs.R; [ -f data/source_table.csv ] || run prepare/04_source_table.R; run prepare/05_settings.R; run prepare/06_caches.R; run unit_tests.R;;
main) for r in trim mad; do run headline.R $r; done
  for r in trim mad; do for s in wind_error_grid transport_factors information flare_size real_record; do run $s.R $r; done; run diagnostics.R real $r; done
  run groupings.R; for p in nonneg perfect coverage; do run intervals.R $p; done; run plant2_flare_height.R; run sru3_stack.R
  for r in trim mad; do run investments.R $r; run weighting_tests.R $r; done; run timing.R; run structural_ensemble.R
  for p in develop validate eval; do run diagnostics.R $p; done; run forward_models.R; run score_forward_models.R; run event_tests.R; run record_checks.R; run replicate_counts.R; run paper_numbers.R;;
figures) for f in fig1_map fig2_forward_models fig3_wind_error fig4_compensating fig5_timing fig6_diagnostics fig7_investments; do run $f.R; done;;
esac; done; echo "all steps finished"
