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
