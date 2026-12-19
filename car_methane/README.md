# car_methane: rebuild the 1-Hz car methane record (merged_1hz.csv)

These scripts come from Priyanka deSouza's Denver mobile plume pipeline (written in a separate project; files
config.R, R/functions.R, scripts/01_read_raw.R, 02_align_merge.R, 03_plumes.R are copied verbatim). 06_write_merged_1hz.R
is new: it writes merged_1hz.csv exactly as the pipeline's 06_outputs.R does, without steps 04-05 (GRA2PES prior).

Raw data: Methane_Raw_Data.zip (LI-COR LI-7810 .data, Aeris MIRA Ultra, NMEA COM GPS and phone GPX for the October 2025 drives).
It is private and stays out of git; ask Priyanka for it.

    cd car_methane
    Rscript run_car_methane.R /path/to/Methane_Raw_Data /path/outside/git
    # -> <out>/bg300/merged_1hz.csv (version of record), <out>/bg60/merged_1hz.csv (sensitivity)

Then point the main pipeline at the version of record: CAR_1HZ_FILE=<out>/bg300/merged_1hz.csv (steps 71 and 130).
run_car_methane.R sets PLUME_BG_BLOCK_S (300 or 60) and PLUME_GRA2PES=none; the vendored config.R is not edited.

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
Line-by-line check (19 Dec 2026): the 300 s rebuild differs from the original only in speed_kmh, in about 20 rows, from the
10th significant digit on (largest difference 4.4e-9 km/h; floating-point output of the GPS speed calculation, which depends on
the machine and library versions). Every other field, including d_ch4, d_c2h6, d_co2 and plume_id, is identical in every row.
Step 71 uses its own per-pass background for CH4, so its rates are the same with either file (435 kg/h, 247-860); only the
transect C2H6:CH4 column moves (<= 0.007) and no transect changes ethane class.
Background window, version of record: 300 s (decision 19 Dec 2026). It matches the original file and the 5-minute windows of
the mobile-survey literature: Weller, Yang and von Fischer (2019, PLoS ONE; median of CH4 within +/-2.5 min), Maazallahi et
al. (2020, ACP 20, 14717; median of +/-2.5 min for CH4, 5th percentile for CO2) and Tettenborn et al. (2025, AMT 18, 3569;
10th percentile in a centred 5-min moving window). The statistic here differs from all three: the 5th percentile in fixed
300 s blocks, smoothed with a 3-block running median and interpolated to each second (block_bg() in R/functions.R).
The 60 s window (the pipeline default since 30 Sep 2026; 934 plumes) is kept as a sensitivity. The rebuild is deterministic:
run_car_methane.R gives md5 31abb15e895d851ce45746336ebe08e6 (300 s) and 25db9d71515506f477111da88b332b92 (60 s) on every run.
Step 71 on the 300 s file reproduces its pre-rebuild tables exactly; transect C2H6:CH4 (300 s / 60 s): 26 Oct -0.0040 / -0.0016,
23 Oct -0.0179 / -0.0112, 21 Oct 0.0018 / 0.0059, 29 Oct 0.0433 / 0.0459 (ethane classes unchanged).
