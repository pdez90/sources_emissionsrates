# Step 173: abrupt monthly shifts in CCND community benzene (the step changes behind the withheld benzene comparison in step 131).
# Data: CCND published 1-h benzene (ppb) in the 5-min panel (load_panel(gases = TRUE), after apply_conc_exclusions). Benzene is
#   reported only in 2025 and only at the six T101 sites (CM1, CM2, CM6, CM7, CM8, CM10); no other site or year has any value, so the
#   test covers 2025 at those six sites.
# RULE FIXED BEFORE THE RESULTS WERE SEEN (committed with this header before the first run, 23 Dec 2026)
#   Hourly value: mean of the 5-min values in the hour, kept with >= 9 of 12. Monthly level: median of the month's hourly values;
#   a month is valid with >= 50% of its hours. Months are calendar months in MST.
#   A step at the boundary between month m and m+1 (both valid) is flagged when
#     |med(m+1) - med(m)| >= 1 ppb  AND  med(m+2) and med(m+3) are both valid and differ from med(m) by >= 1 ppb in the same direction
#   (the new level holds in the month of the change and the two months after it). Step size = mean(med(m+1..m+3)) - med(m).
#   Boundaries without three valid months after them (Oct-Nov and Nov-Dec 2025, and any next to a gap) are reported as not evaluable.
#   Secondary (reported separately, not the primary rule): (a) threshold 0.5 ppb; (b) persistence one month (m+2 only), which makes
#   Oct-Nov 2025 evaluable.
#   The claim "four sites, 1 to 4 ppb" is supported if exactly four sites have at least one flagged step under the primary rule and
#   every flagged step size is between 1 and 4 ppb in absolute value.
# Outputs: results/ccnd_benzene_steps/monthly.csv (site x month: hours, valid, median, mean), boundaries.csv (every boundary under
#   each rule: change, persistence, flagged / not evaluable), summary.csv; key_numbers section ccnd_benzene_steps.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
library(data.table); OUT <- file.path(RESULTS, "ccnd_benzene_steps"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
PG <- apply_conc_exclusions(load_panel(gases = TRUE)); B <- PG$benz
hb <- as.numeric(PG$t) - 1 - (as.numeric(PG$t) - 1) %% 3600   # 5-min values ending in (h, h+1h] belong to hour h
H <- rbindlist(lapply(colnames(B), function(s) data.table(hb = hb, x = B[, s])[, .(n = sum(is.finite(x)), x = mean(x, na.rm = TRUE)), by = hb][, site := s]))
H <- H[n >= 9]; H[, month := format(.POSIXct(hb, tz = TZ_MST), "%Y-%m")]
stopifnot(all(substr(H$month, 1, 4) == "2025"))
M <- H[, .(hours = .N, median_ppb = median(x), mean_ppb = mean(x)), by = .(site, month)]
M[, hours_in_month := as.numeric(difftime(seq(as.POSIXct(paste0(month, "-01"), tz = TZ_MST), by = "month", length.out = 2)[2], as.POSIXct(paste0(month, "-01"), tz = TZ_MST), units = "hours")), by = .(site, month)]
M[, valid := hours >= 0.5*hours_in_month]
ALLM <- format(seq(as.Date("2025-01-01"), as.Date("2025-12-01"), by = "month"), "%Y-%m")
M <- merge(CJ(site = sort(unique(H$site)), month = ALLM), M, by = c("site", "month"), all.x = TRUE)[is.na(valid), `:=`(valid = FALSE, hours = 0L)]
setorder(M, site, month); fwrite(M, file.path(OUT, "monthly.csv"))
rule <- function(thr, persist, name) M[, { md <- ifelse(valid, median_ppb, NA_real_); n <- .N
  rbindlist(lapply(seq_len(n - 1), function(i) { a <- md[i]; nx <- md[(i + 1):min(n, i + 1 + persist)]
    ev <- is.finite(a) && length(nx) == persist + 1 && all(is.finite(nx)); d <- if (ev) nx - a else rep(NA_real_, persist + 1)
    fl <- ev && all(abs(d) >= thr) && length(unique(sign(d))) == 1
    data.table(rule = name, from = month[i], to = month[i + 1], med_before = a, med_after = md[i + 1], change = md[i + 1] - a,
               evaluable = ev, flagged = fl, step_size = if (ev) mean(nx) - a else NA_real_) })) }, by = site]
BD <- rbind(rule(1, 2, "primary: >= 1 ppb, holds 3 months"), rule(0.5, 2, "secondary: >= 0.5 ppb, holds 3 months"), rule(1, 1, "secondary: >= 1 ppb, holds 2 months"))
fwrite(BD, file.path(OUT, "boundaries.csv"))
SM <- BD[, .(sites_tested = uniqueN(site), boundaries_evaluable = sum(evaluable), boundaries_flagged = sum(flagged), sites_flagged = uniqueN(site[flagged]),
  sites = paste(sort(unique(site[flagged])), collapse = " "), min_abs_step = if (any(flagged)) min(abs(step_size[flagged])) else NA_real_,
  max_abs_step = if (any(flagged)) max(abs(step_size[flagged])) else NA_real_), by = rule]
P <- SM[1]; SM[, supports_four_sites_1_to_4_ppb := rule == P$rule & P$sites_flagged == 4 & isTRUE(P$min_abs_step >= 1) & isTRUE(P$max_abs_step <= 4)]
fwrite(SM, file.path(OUT, "summary.csv")); options(width = 220); print(M); print(BD[flagged == TRUE]); print(SM)
record("ccnd_benzene_steps", sites_tested = P$sites_tested, boundaries_evaluable = P$boundaries_evaluable, boundaries_flagged = P$boundaries_flagged, sites_flagged = P$sites_flagged,
  sites = P$sites, min_abs_step_ppb = round(P$min_abs_step, 2), max_abs_step_ppb = round(P$max_abs_step, 2), supports_four_sites_1_to_4_ppb = SM$supports_four_sites_1_to_4_ppb[1])
