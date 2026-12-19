# car_methane: rebuild the 1-Hz car methane record (merged_1hz.csv)

These scripts come from Priyanka deSouza's Denver mobile plume pipeline (written in a separate project; files
config.R, R/functions.R, scripts/01_read_raw.R, 02_align_merge.R, 03_plumes.R are copied verbatim). 06_write_merged_1hz.R
is new: it writes merged_1hz.csv exactly as the pipeline's 06_outputs.R does, without steps 04-05 (GRA2PES prior).

Raw data: Methane_Raw_Data.zip (LI-COR LI-7810 .data, Aeris MIRA Ultra, NMEA COM GPS and phone GPX for the October 2025 drives).
It is private and stays out of git; ask Priyanka for it.

    cd car_methane
    export PLUME_DATA_DIR=/path/to/Methane_Raw_Data PLUME_OUT_DIR=/path/outside/git PLUME_GRA2PES=none
    Rscript scripts/01_read_raw.R && Rscript scripts/02_align_merge.R && Rscript scripts/03_plumes.R && Rscript scripts/06_write_merged_1hz.R

Then point the main pipeline at it: CAR_1HZ_FILE=$PLUME_OUT_DIR/merged_1hz.csv (step 71).

Time alignment (02): the LI-COR is shifted by the mean bump-test response (10, 8, 7, 8, 7 s -> 8 s), then by a per-drive
lag found by cross-correlating high-passed LI-COR and Aeris CH4 (a clock difference of minutes, not a tube delay; written to
lags_by_drive.csv). Sampling time = Aeris time - 5 s Aeris inlet delay (Aeris is on GPS time; checked against repeat plumes).

## Provenance: comparison with the original merged_1hz.csv (19 Dec 2026)

The owner's original merged_1hz.csv (56,880,261 bytes, md5 399941ace93cb86aeee7d036d9d35671) was made with the pipeline's
earlier background block of 300 s (config.R has used 60 s since 30 Sep 2026). The rebuild here (default 60 s; 56,410,608 bytes,
md5 25db9d71515506f477111da88b332b92) has the same 292,390 rows, 34 drives, time span (2025-10-08T13:33:30Z to
2025-10-31T17:29:27Z) and the same raw columns (sums of lat, lon, ch4_licor, ch4_aeris, c2h6 and co2 agree to floating-point
precision). Only the background-dependent columns differ (d_ch4, d_c2h6, d_co2, plume_id: 934 plumes vs 852).
With PLUME_BG_BLOCK_S=300 the rebuild reproduces the original's d_ch4 and d_c2h6 sums and its 852 plumes (file 56,880,262 bytes).
Step 71 uses its own per-pass background for CH4, so its rates are the same with either file (435 kg/h, 247-860); only the
transect C2H6:CH4 column moves (<= 0.007) and no transect changes ethane class.
Decision (owner, 19 Dec 2026): the rebuild with the current settings (60 s) is the version of record.
