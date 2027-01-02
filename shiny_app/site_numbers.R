# The numbers the website quotes in its text, each tied to where the analysis writes it.
# Sourced by prep_site.R, which resolves every entry against results/ and saves the table in site.rds (SITE$NUM)
# and in public_data/site_numbers.csv. The pages print these with nm("id"), so a rerun of the analysis followed by
# Rscript shiny_app/prep_site.R updates the text; nothing is typed twice.
#
# Each entry: id, entered (the value agreed when the entry was written, used only to report changes and as a
# fallback), digits shown, src (a label for the csv) and get (a function returning the current value).
# Entries with get = NULL are not yet in results/key_numbers.json or a results csv: they are hand-entered and
# listed as such in site_numbers.csv until the analysis writes them.

num_json <- function(..., scale = 1, fun = NULL) { path <- c(...)
  list(src = paste0("results/key_numbers.json: ", paste(path, collapse = ".")),
       get = function() { x <- K; for (n in path) x <- x[[n]]; if (!is.null(fun)) x <- fun(x); as.numeric(x) * scale }) }
num_csv <- function(file, row, col, label = NULL)
  list(src = paste0("results/", file, ": ", if (is.null(label)) col else label),
       get = function() { d <- fread(file.path(RES, file), header = TRUE); as.numeric(row(d)[[col]][1]) })
num_hand <- function(note) list(src = paste0("hand-entered: ", note), get = NULL)
tr_row  <- function(k) function(d) d[transport == k]
os_row  <- function(k) function(d) d[id == k]
det_row <- function(d) d[background == "model" & true_shape == "point" & grepl("primary", statistic)]
hite_ci <- function(i) list(src = "results/placebo/placebo_summary.csv: Hite 95% day-bootstrap",
  get = function() { d <- fread(file.path(RES, "placebo/placebo_summary.csv"), header = TRUE)
    as.numeric(strsplit(d[quantity == "Hite 95% day-bootstrap"]$value, "-")[[1]][i]) })
sum_stable <- function() list(src = "results/key_numbers.json: night_stability.aermet_night_tr_stable + aermet_night_tr_slightly",
  get = function() 100 * (K$night_stability$aermet_night_tr_stable + K$night_stability$aermet_night_tr_slightly))

NUM_DEF <- list(
  # ---- Hite, hydrogen sulfide (metric tons a year, 2025) ----
  list("hite_ref",        21.4, 1, num_json("invert_2024_2025", "hite_2025_transport")),
  list("hite_ref_lo",     18.4, 1, hite_ci(1)),
  list("hite_ref_hi",     23.8, 1, hite_ci(2)),
  list("hite_wide_lo",    16,   0, num_json("suncor_detection", "hite_estimate_realbg_A_p05")),
  list("hite_wide_hi",    33,   0, num_json("suncor_detection", "hite_estimate_realbg_A_p95")),
  list("hite_headline",   21,   0, num_hand("headline rounding used in the paper for the preferred estimate (21.4 reference, 21.5 calibrated)")),
  list("t101_q10_cal",    21.5, 1, num_json("instrument_gap", "t101_q10_cal")),
  list("t101_cw_cal",     25.2, 1, num_json("instrument_gap", "t101_cw_cal")),
  list("t101_gam_cal",    20.7, 1, num_json("instrument_gap", "t101_gam_cal")),
  list("t101_aermod_cal", 19.2, 1, num_json("instrument_gap", "t101_q10_aermod_cal")),
  list("hite_native5",    21.8, 1, num_json("invert_native5", "hite_2025_transport")),
  list("hite_traffic",    20.8, 1, num_json("plume_chemistry_2025", "hite_traffic")),
  list("hite_birch",      16.4, 1, num_json("instrument_gap", "birch_q10")),
  # ---- dispersion models, same hours and hourly method ----
  list("aermod_h",        23.6, 1, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("AERMOD"), "Q", "AERMOD")),
  list("aermod_h_lo",     21.2, 1, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("AERMOD"), "lo", "AERMOD lo")),
  list("aermod_h_hi",     28.7, 1, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("AERMOD"), "hi", "AERMOD hi")),
  list("gauss_h",         20.1, 1, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("base"), "Q", "base")),
  list("gauss_h_lo",      17.5, 1, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("base"), "lo", "base lo")),
  list("gauss_h_hi",      24.7, 1, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("base"), "hi", "base hi")),
  list("neutral_night",   102,  0, num_csv("transport_plausibility/transport_harmonised_estimates.csv", tr_row("alt"), "Q", "alt")),
  list("aa_implied",      19.0, 1, num_json("aermod_osse_harmonised", "aa_implied")),
  list("gg_implied",      22.2, 1, num_json("aermod_osse_harmonised", "gg15_implied")),
  list("cross5_lo",       24,   0, num_json("aermod_osse", "ag_implied_5min_step63")),
  list("cross5_hi",       27,   0, num_json("aermod_osse", "ga0_implied")),
  list("cross_lo",        19,   0, num_json("aermod_osse_harmonised", "ag_implied_hourly_step87")),
  list("cross_hi",        28,   0, num_csv("osse/aermod_osse_harmonised_calibration.csv", os_row("GA15"), "Q_true_implied", "GA15 implied")),
  list("night_stable_pct", 86,  0, sum_stable()),
  # ---- placebo (fictitious-source) tests for Hite ----
  list("pl_p05",          4.7,  1, list(src = "results/placebo/placebo_grid.csv: 5th percentile of the distance-matched clean nodes",
    get = function() { g <- fread(file.path(RES, "placebo/placebo_grid.csv"), header = TRUE)
      quantile(g[flag == "" & n_sites >= 3 & abs(d_med_site_m / 2890 - 1) <= 0.3]$Q_tpy, 0.05, names = FALSE) })),
  list("pl_median",       8.7,  1, num_json("placebo_map", "dm_median")),
  list("pl_p95",          17.6, 1, num_json("placebo_map", "dm_p95")),
  list("pl_hite_pct",     97,   0, num_json("placebo_map", "dm_hite_percentile")),
  list("pl_cw_median", 0.8, 1, num_json("background_methods", "placebo_median_crosswind")),
  list("pl_cw_p95", 6.4, 1, num_json("background_methods", "placebo_p95_crosswind")),
  list("pl_gam_median", 0.05, 2, num_json("background_methods", "placebo_median_gam")),
  list("pl_gam_p95", 2.2, 1, num_json("background_methods", "placebo_p95_gam")),
  # ---- Suncor refinery, hydrogen sulfide ----
  list("sun_apparent",    7.7,  1, num_json("suncor_placebo", "suncor_point_tpy")),
  list("sun_pl_n",        370,  0, num_json("suncor_placebo", "point_all_n")),
  list("sun_pl_med_lo",   6.8,  1, num_json("suncor_placebo", "point_nearest2_placebo_median")),
  list("sun_pl_med_hi",   7.5,  1, num_json("suncor_placebo", "point_median_placebo_median")),
  list("sun_pl_p95_lo",   10.0, 1, num_json("suncor_placebo", "point_nearest2_placebo_p95")),
  list("sun_pl_p95_hi",   12.1, 1, num_json("suncor_placebo", "point_median_placebo_p95")),
  list("sun_pct_lo",      52,   0, num_json("suncor_placebo", "point_median_suncor_percentile")),
  list("sun_pct_hi",      72,   0, num_json("suncor_placebo", "point_nearest2_suncor_percentile")),
  list("sun_det",         31,   0, num_json("suncor_detection", "detection_limit_80")),
  list("sun_det_lo",      28,   0, num_csv("suncor_detection/detection_limit.csv", det_row, "dl_lo", "primary dl_lo")),
  list("sun_det_hi",      34,   0, num_csv("suncor_detection/detection_limit.csv", det_row, "dl_hi", "primary dl_hi")),
  list("sun_det_h0",      8.5,  1, num_csv("scenario_test/detection_limits.csv", function(d) d[h == 0 & variant == "grid" & stat == "sun"], "dl_own", "Hite 0, network median")),
  list("sun_det_h30",     46,   0, num_csv("scenario_test/detection_limits.csv", function(d) d[h == 30 & variant == "grid" & stat == "sun"], "dl_own", "Hite 30, network median")),
  # one added monitor at the best of 225 candidate sites (step 155/161), checked on fresh simulated years, four conditions x two fits
  list("mon_dl_lo",       4,    0, list(src = "results/key_numbers.json: monitor_grid_confirm.fresh_dl_* (minimum)",
    get = function() { m <- K$monitor_grid_confirm; min(as.numeric(unlist(m[grep("^fresh_dl_", names(m))]))) })),
  list("mon_dl_hi",       7,    0, list(src = "results/key_numbers.json: monitor_grid_confirm.fresh_dl_* (maximum)",
    get = function() { m <- K$monitor_grid_confirm; max(as.numeric(unlist(m[grep("^fresh_dl_", names(m))]))) })),
  list("zero_fp_ideal",   5,    0, num_json("zero_emission_ladder", "R0_pct_excl0", scale = 100)),
  list("zero_fp_night",   99.6, 1, num_json("zero_emission_ladder", "R4_pct_excl0", scale = 100)),
  list("cm2_diff_lo",     96,   0, num_json("si_wind_sites", "cm2_monthly_diff_min")),
  list("cm2_diff_hi",     101,  0, num_json("si_wind_sites", "cm2_monthly_diff_max")),
  list("sun_power_pct",   31,   0, num_json("suncor_detection", "power_7p7", scale = 100)),
  list("sun_sim_years",   500,  0, num_json("suncor_detection", "replicates")),
  list("sun_hite_corr",   0.97, 2, num_csv("suncor_detection/rate_correlation.csv", function(d) d[shape == "point" & source == "Hite"], "Suncor", "point, Hite vs Suncor")),
  # ---- Suncor flares, stacks and sulfur dioxide (second manuscript; analysis kept outside this repository) ----
  # Hand-entered from the working draft of 24 Dec 2026. Simulation results are exploratory and not independently reviewed.
  list("so2_ev_a", 1.79, 2, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 170: downwind minus other EPA monitors, 12-13 April 2023, ppb")),
  list("so2_ev_b", 0.65, 2, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 171: 28-30 April 2023")),
  list("so2_ev_c", 0.50, 2, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 172: 8-10 May 2026")),
  list("h25_measured", 27.7, 1, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 21: H-25 SO2 measured at the stack, t/yr")),
  list("h25_est_lo", 5, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 38: monitor-based H-25 estimate, most negative over assumed wind errors, sign dropped (the other end is 0)")),
  list("so2_rank_lo", 0.08, 2, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 29")),
  list("so2_rank_hi", 0.18, 2, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 29")),
  list("so2_tot_avg", 5, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 2: facility total low by 4.6 percent, wind-averaged plume")),
  list("so2_flare_over_lo", 27, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv rows 74-76: flares combined too high, lowest of three flare-size scenarios, t/yr")),
  list("so2_flare_over_hi", 41, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv rows 74-76: highest of three scenarios")),
  list("so2_stack_under", 46, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 17: stacks combined too low, main setup, t/yr")),
  list("so2_flare_over", 40, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 16: flares combined too high, main setup, t/yr")),
  list("so2_stack_under_lo", 37, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv rows 74-76: stacks combined too low, lowest of three scenarios")),
  list("so2_stack_under_hi", 45, 0, num_hand("manuscript 2 thread, 2 Jan 2027: stacks combined too low, highest of three flare-size scenarios (paper_numbers.csv rows 74-76)")),
  list("sat_seen_pct", 8, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 91: share of active flare hours at a clear night overpass (7.6 to 7.8 percent)")),
  list("sat_low_pct", 94, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 83: flare bias when hours between overpasses are set to zero, typical duty")),
  list("zero_flare_lo", 28, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 90: mean estimate for a flare with zero true emissions, t/yr")),
  list("zero_flare_hi", 34, 0, num_hand("manuscript 2 final, manuscript2_so2_attribution/results/paper_numbers.csv row 90")),
  # ---- hourly H2S patterns (true clock-hour means; steps 180 and 131) ----
  list("stag_top1_pct",   80,   0, num_json("t101_aggregation", "stag_top1_5min", scale = 100)),
  list("stag_hours_pct",  31,   0, num_json("t101_aggregation", "stag_hours_5min", scale = 100)),
  list("stag_enh_pct",    56,   0, num_json("t101_aggregation", "stag_enh_5min", scale = 100)),
  list("ep_n",            196,  0, num_json("t101_aggregation", "cm8_episodes_gt10_9of12_5min")),
  list("ep_night_pct",    94,   0, num_json("t101_aggregation", "cm8_episodes_gt10_9of12_night_start_5min", scale = 100)),
  list("cm8_rel_hours",   50,   0, num_json("health_benchmarks", "cm8_2025_hours_gt_oehha_acute")),
  list("cm8_t101_hours",  4266, 0, num_json("health_benchmarks", "cm8_2025_hours_t101")),
  list("work_hours_pct",  19,   0, num_json("community_burden", "median_hite_outside_08_18", fun = function(x) 100 * (1 - x))),
  # ---- other ----
  list("asphalt_est",     19,   0, num_json("invert_2024_2025", "asphalt_2025_transport")),
  list("asphalt_joint",   17,   0, num_json("p66_h2s_sensitivity", "joint_nnls_asphalt")),
  list("asphalt_rep",     9.3,  1, num_json("multipollutant_2025", "asphalt_h2s_tac2024")),
  list("mobile_mean",     1036, 0, num_json("mobile_audit", "orig_mean")),
  list("cm8_unattrib_pct", 80,  0, num_json("community_burden", "cm8_not_attributable", scale = 100)))

resolve_numbers <- function() rbindlist(lapply(NUM_DEF, function(e) {
  v <- if (is.null(e[[4]]$get)) NA_real_ else tryCatch(e[[4]]$get(), error = function(err) NA_real_)
  if (length(v) != 1) v <- NA_real_
  hand <- is.null(e[[4]]$get)
  status <- if (hand) "hand-entered" else if (is.na(v)) "source missing, entered value used" else
    if (round(v, e[[3]]) == round(e[[2]], e[[3]])) "from results" else "from results, changed"
  data.table(id = e[[1]], value = if (is.na(v)) e[[2]] else v, digits = e[[3]], entered = e[[2]], status = status, source = e[[4]]$src) }))
