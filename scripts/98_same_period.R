# Step 98: Hite H2S over the same period (Q4 2025 - Q2 2026) from the mobile lab and the fixed monitors, side by side.
# Mobile (primary delays, ext record, step 92): step 54 mean excess (current model) and step 60 zeros-retained sectors (all
#   5-s bins), by wind (HRRR, CM8-scaled, Birch) for "Q4 2025..Q2 2026" and "Q1-Q2 2026".
# Fixed: the Birch-receptor-only rate and the network (CCND + Birch, transport, Birch wind) from results/birch_wind/
#   birch_wind_rerun.csv (Q4 2025, Q1 2026, Q2 2026, H1 2026, pooled) and results/ccnd_q1_2026/q1_2026_estimates.csv (Q1 2026
#   network, step 61). CCND data end with Q1 2026, so Q2 2026 is Birch only.
# Output: results/mobile_extend/same_period_q4_2025_q2_2026.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
X <- file.path(RESULTS, "mobile_extend"); TAG <- "ext+ext_readme+orig_readme+ext_xgonly"
a <- fread(file.path(X, sprintf("s92_step54_excess_%s.csv", TAG)))[variant == "ext" & grepl("^current", model) & subset == "Q4 2025..Q2 2026"]
e <- fread(file.path(X, sprintf("s92_step60_emission_%s.csv", TAG)))[variant == "ext" & tracer == "H2S" & bins == "all 5-s bins" & subset %in% c("Q4 2025..Q2 2026", "Q1-Q2 2026")]
bw <- fread(file.path(RESULTS, "birch_wind", "birch_wind_rerun.csv"))[target == "Hite" & regime == "transport" & receptors == "ccnd_birch" & wind == "birch"]
q1 <- fread(file.path(RESULTS, "ccnd_q1_2026", "q1_2026_estimates.csv"))[target == "Hite" & regime == "transport" & receptors == "ccnd_birch" & wind == "birch"]
OUT <- rbind(
  a[, .(platform = "mobile lab", method = "step 54 mean excess along the Hite axis", wind, period = subset, Q_tpy = Q_implied_by_excess, lo = NA_real_, hi = NA_real_, n = sprintf("%d points, %d days", n_points, n_days))],
  e[, .(platform = "mobile lab", method = "step 60 zeros-retained sectors, 5-s bins", wind, period = subset, Q_tpy, lo, hi, n = sprintf("%d axis bins, %d days", n_axis, days))],
  bw[, .(platform = "fixed: Birch St only", method = "zeros-retained ratio, transport", wind = "Birch", period, Q_tpy = birch_Q, lo = NA_real_, hi = NA_real_, n = "1 site")],
  bw[n_sites > 1, .(platform = "fixed: CCND + Birch network", method = "zeros-retained ratio, site median, transport", wind = "Birch", period, Q_tpy, lo = ci_lo, hi = ci_hi, n = paste(n_sites, "sites"))],
  q1[, .(platform = "fixed: CCND + Birch network", method = "zeros-retained ratio, site median, transport (step 61)", wind = "Birch", period = "Q1_2026", Q_tpy, lo = ci_lo, hi = ci_hi, n = paste(n_sites, "sites"))])
fwrite(OUT[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(X, "same_period_q4_2025_q2_2026.csv")); print(OUT)
