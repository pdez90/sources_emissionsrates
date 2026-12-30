#!/bin/bash
# Step 1 (needs internet): download the 19 public CCND quarterly workbooks (Q3 2021 to Q1 2026) listed in ccnd_workbooks.tsv from
# https://www.ccnd-air.com/Documents (direct links, no login) into data/ccnd/workbooks/, then check them against ccnd_workbooks_sha256.txt
# (the files used for the paper, downloaded 20-21 Dec 2026). Run from the folder that holds scripts/ and data/.
set -eu
D="data/ccnd/workbooks"; mkdir -p "$D"
while IFS=$'\t' read -r u f; do
  [ -s "$D/$f" ] && continue
  curl -sSL -m 900 -o "$D/$f.part" "$u" && mv "$D/$f.part" "$D/$f"; sleep 1
done < scripts/prepare/ccnd_workbooks.tsv
(cd "$D" && shasum -a 256 -c ../../../scripts/prepare/ccnd_workbooks_sha256.txt) || echo "WARNING: a workbook differs from the version used in the paper (CCND may have re-posted it)."
