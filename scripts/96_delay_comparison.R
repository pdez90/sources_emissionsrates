# Step 96: every mobile Hite result under the two delay sets, side by side.
#   primary  H2S 21/17 s (CAT/EMU), aromatics 4/5, HCN 6/3, CH4 21/17: delays supplied by CDPHE for the whole period
#            (pers. comm. to P. deSouza), as in the Toxics build
#   readme   the quarterly read-me delays (scripts/91_mobile_extend.R README_DELAYS; CH4 24/25 s, listed in the
#            Q2 2026 read-me, applied by step 92 to all six 2026 CDPHE methane files, Jan-Jun), sensitivity
# Inputs: results/mobile_extend/s92_*_<4-variant tag>.csv (steps 54, 60, peak chain; variants ext = primary on 288 days,
#   ext_readme = read-me on 288 days, orig_readme = read-me on the 203 original days); results/mobile_osse and
#   results/mobile_audit (steps 55 and 82, primary, as published) against results/mobile_extend/readme_delays (the same scripts
#   run with EMIS_RAW_MOBILE = the orig_readme record built by scripts/94_mobile_variant_env.R, original 203 days only).
# Output: results/mobile_extend/delay_comparison.csv (quantity, wind, period, primary, readme, difference readme - primary).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
X <- file.path(RESULTS, "mobile_extend"); TAG <- "ext+ext_readme+orig_readme+ext_xgonly"; rd <- function(k) fread(file.path(X, sprintf("s92_%s_%s.csv", k, TAG)))
side <- function(D, val, keys, qname) { D <- D[variant %in% c("ext", "ext_readme")]
  W <- dcast(D, as.formula(paste(paste(keys, collapse = "+"), "~ variant")), value.var = val)
  W[, .(quantity = qname(.SD), wind, period = subset, primary = ext, readme = ext_readme)] }
a <- rd("step54_excess")[grepl("^current", model)]
A <- side(a, "Q_implied_by_excess", c("wind", "subset"), function(d) "step 54 Q implied by mean excess, t/yr (current model)")
c1 <- rd("peak_chain"); C1 <- side(c1, "candidates_flagged", c("wind", "subset"), function(d) "peak chain candidates flagged")
C2 <- side(c1, "retained", c("wind", "subset"), function(d) "peak chain plumes retained")
e <- rd("step60_emission"); e[, key := paste0("step 60 ", tracer, " sector estimate, ", bins, ", t/yr")]
E <- rbindlist(lapply(split(e, e$key), function(d) side(d, "Q_tpy", c("wind", "subset"), function(z) d$key[1])))
s <- rd("day_season"); S <- side(s[, subset := paste(period, season)][, wind := "-"], "sampling_days", c("wind", "subset"), function(d) "sampling days")
OUT <- rbindlist(list(A, C1, C2, E, S))
OUT <- OUT[!(is.na(primary) & is.na(readme))]
# steps 55 and 82: original 203 days, HRRR (as published)
p55 <- fread(file.path(RESULTS, "mobile_osse", "mobile_real_data_check.csv"))[1]; r55 <- fread(file.path(X, "readme_delays", "mobile_real_data_check.csv"))[1]
o55 <- fread(file.path(RESULTS, "mobile_osse", "mobile_osse_summary.csv")); q55 <- fread(file.path(X, "readme_delays", "mobile_osse_summary.csv"))
p82 <- fread(file.path(RESULTS, "mobile_audit", "mobile_audit_summary.csv")); r82 <- fread(file.path(X, "readme_delays", "mobile_audit_summary.csv"))
H <- function(q, p, r) data.table(quantity = q, wind = "HRRR", period = "orig 2023-02..2025-06", primary = as.numeric(p), readme = as.numeric(r))
OUT <- rbind(OUT,
  H("step 55 peak chain on real data: candidates flagged", p55$n_flagged, r55$n_flagged), H("step 55 peak chain on real data: plumes kept", p55$n_kept, r55$n_kept),
  H("step 55 peak chain on real data: mean Q, t/yr", p55$Q_mean, r55$Q_mean), H("step 55 peak chain on real data: median Q, t/yr", p55$Q_median, r55$Q_median),
  H("step 55 mean-plume ratio", p55$mean_plume_ratio, r55$mean_plume_ratio), H("step 55 mean-plume ratio, off-axis corrected", p55$mean_plume_offaxis_corrected, r55$mean_plume_offaxis_corrected),
  rbindlist(lapply(o55$scenario, function(k) H(paste("step 55 OSSE peak-chain ratio (median), scenario", k), o55[scenario == k, peak_ratio_median], q55[scenario == k, peak_ratio_median]))),
  rbindlist(lapply(p82$quantity[-(1:2)], function(k) H(paste("step 82", k), p82[quantity == k, value], r82[quantity == k, value]))))
OUT[, difference := readme - primary]
fwrite(OUT[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(X, "delay_comparison.csv")); print(OUT, nrows = 500)
