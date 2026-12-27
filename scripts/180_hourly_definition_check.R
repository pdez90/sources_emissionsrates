# Step 180: which hourly H2S value is a true 1-hour mean? (code audit relayed by the coordinator, 27 Dec 2026.)
# The published CCND 5-min H2S value is already the trailing 12-point (1-h) mean of the native 5-min values, stamped at the end of
# the hour (R/ccnd_native.R native_check(); results/validation_native_vs_published.csv). Steps 68, 106 and 131 build their hourly
# value as the mean of the twelve published values in the clock hour, which is a mean of trailing means: a triangular weight over
# two hours, not a 1-h mean.
# FIXED BEFORE THE RESULTS WERE SEEN. For the T101 site-hours of 2025 (instrument T101 at the hour, from ccnd_site_history.csv; T101
# has no gain), the same exclusions as the panel (h2s_sensitivity / apply_conc_exclusions), three hourly definitions, each labelled
# with the end of its clock hour:
#   N  native clock-hour mean: mean of the 12 native 5-min values in the hour, kept with >= 9 of 12 valid (the reference, a true 1-h mean)
#   P  published value stamped at the end of the hour (:00); kept if present
#   D  current rule: mean of the 12 published values in the hour, kept with >= 9 of 12 valid
# Reported per site and pooled: hours, agreement of P and D with N (share within 0.05 ppb, max abs difference, correlation, in hours
# where both exist), hours above the OEHHA acute REL (30.13 ppb), maximum, and episodes (runs of consecutive hours) above 5 and 10 ppb
# with the share starting at night (start hour 18:00-07:59 MST, as step 68). Output: results/hourly_definition/; keys hourly_definition.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "hourly_definition"); dir.create(OUT, showWarnings = FALSE)
REL <- fread(file.path(REPO, "data", "reference", "health_benchmarks.csv"))[pollutant == "H2S" & benchmark_name == "OEHHA acute REL"]$value_ppb[1]
P <- apply_conc_exclusions(load_panel()); N <- load_native(); N$h2s <- apply_conc_exclusions(list(t = N$t, h2s = N$h2s))$h2s
Y0 <- as.POSIXct("2025-01-01", tz = TZ_MST); Y1 <- as.POSIXct("2026-01-01", tz = TZ_MST)
hourly <- function(t, x) data.table(he = floor((as.numeric(t) - 1)/3600)*3600 + 3600, x)[, .(n = sum(is.finite(x)), m = mean(x, na.rm = TRUE)), by = he][n >= 9, .(he, m)]
H <- rbindlist(lapply(SITE_LIST, function(s) {
  kN <- N$t > Y0 & N$t <= Y1; kP <- P$t > Y0 & P$t <= Y1
  a <- hourly(N$t[kN], N$h2s[kN, s])[, def := "N"]; d <- hourly(P$t[kP], P$h2s[kP, s])[, def := "D"]
  st <- kP & as.numeric(P$t) %% 3600 == 0 & is.finite(P$h2s[, s]); p <- data.table(he = as.numeric(P$t[st]), m = P$h2s[st, s], def = "P")
  x <- rbind(a, d, p)[, site := s]; x[site_instrument(s, .POSIXct(he - 1, tz = TZ_MST)) == "T101"] }))
W <- dcast(H, site + he ~ def, value.var = "m")
AG <- rbind(W[, .(def = "P vs N", both = sum(is.finite(P) & is.finite(N)), within_0.05 = mean(abs(P - N) < 0.05, na.rm = TRUE), max_abs = max(abs(P - N), na.rm = TRUE), r = cor(P, N, use = "complete")), by = site],
            W[, .(def = "D vs N", both = sum(is.finite(D) & is.finite(N)), within_0.05 = mean(abs(D - N) < 0.05, na.rm = TRUE), max_abs = max(abs(D - N), na.rm = TRUE), r = cor(D, N, use = "complete")), by = site])
episodes <- function(he, x, thr) { o <- order(he); he <- he[o]; a <- x[o] > thr; gap <- c(TRUE, diff(he) != 3600); r <- cumsum(a != shift(a, fill = FALSE) | gap)
  s <- data.table(he, a, r)[a == TRUE, .(start = min(he)), by = r]; c(n = nrow(s), night = if (nrow(s)) mean(as.integer(format(.POSIXct(s$start - 3600, tz = TZ_MST), "%H")) %in% c(18:23, 0:7)) else NA) }
SM <- H[, { e5 <- episodes(he, m, 5); e10 <- episodes(he, m, 10)
  .(hours = .N, hours_above_rel = sum(m > REL), max_ppb = max(m), mean_ppb = mean(m), episodes_gt5 = e5[["n"]], night_share_gt5 = e5[["night"]], episodes_gt10 = e10[["n"]], night_share_gt10 = e10[["night"]]) }, by = .(site, def)]
SM <- rbind(SM, SM[, .(site = "all T101", hours = sum(hours), hours_above_rel = sum(hours_above_rel), max_ppb = max(max_ppb), mean_ppb = weighted.mean(mean_ppb, hours), episodes_gt5 = sum(episodes_gt5),
  night_share_gt5 = weighted.mean(night_share_gt5, episodes_gt5), episodes_gt10 = sum(episodes_gt10), night_share_gt10 = weighted.mean(night_share_gt10, episodes_gt10)), by = def])[order(site, def)]
# P restricted to hours where N exists (same completeness as the reference)
SMP <- W[is.finite(P) & is.finite(N), .(hours = .N, hours_above_rel = sum(P > REL), max_ppb = max(P)), by = site][, def := "P where N valid"]
r4 <- function(D) D[, lapply(.SD, function(x) if (is.double(x)) signif(x, 4) else x)]
fwrite(r4(AG), file.path(OUT, "agreement_with_native.csv")); fwrite(r4(SM), file.path(OUT, "summary_by_definition.csv")); fwrite(r4(SMP), file.path(OUT, "published_where_native_valid.csv"))
options(width = 200); print(r4(AG)); print(r4(SM)); print(SMP)
g <- function(d, k) SM[site == "all T101" & def == d][[k]]
record("hourly_definition", rel_ppb = REL, pn_within_005 = round(mean(abs(W$P - W$N) < 0.05, na.rm = TRUE), 4), dn_within_005 = round(mean(abs(W$D - W$N) < 0.05, na.rm = TRUE), 4),
  hours_above_rel_N = g("N", "hours_above_rel"), hours_above_rel_P = g("P", "hours_above_rel"), hours_above_rel_D = g("D", "hours_above_rel"),
  cm8_hours_above_rel_N = SM[site == "CM8" & def == "N"]$hours_above_rel, cm8_hours_above_rel_P = SM[site == "CM8" & def == "P"]$hours_above_rel, cm8_hours_above_rel_D = SM[site == "CM8" & def == "D"]$hours_above_rel)
