# Step 164: sensitivity of the emission estimates and the placebo comparison to unexplained measurement events (owner, 22 Dec 2026).
# FIXED BEFORE THE RESULTS WERE SEEN: with EMIS_EVENT_EXCLUDE=1 (R/config.R) the H2S panel and native series lose CM3 30 Dec 2024 -
# 31 Jan 2025, CM8 20 Feb - 3 Mar 2025 and every value of exactly 7.00 ppb at a site while it had a RAMP sensor; steps 30 (Hite and
# refinery estimates) and 64 (placebo map: Hite's percentile among fictitious sources) are rerun on a copy of results/ (R/variant_run.R).
# Before this step, the first two periods were excluded only from concentration statistics (R/config.R CONC_EXCLUDE), not from the
# emission estimates, and the 7.00 ppb values were not excluded anywhere.
# Output: results/event_exclusion/event_exclusion.csv, values_removed.csv; keys event_exclusion.*
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "variant_run.R")); library(data.table); OUT <- file.path(RESULTS, "event_exclusion"); dir.create(OUT, showWarnings = FALSE)
P0 <- load_panel(); H1 <- h2s_sensitivity(P0$h2s, P0$t, agg = 5L, excl = TRUE)
RM <- rbindlist(lapply(SITE_LIST, function(s) data.table(site = s, valid = sum(is.finite(P0$h2s[, s])), removed = sum(is.finite(P0$h2s[, s]) & !is.finite(H1[, s])),
  removed_2025 = sum(is.finite(P0$h2s[, s]) & !is.finite(H1[, s]) & format(P0$t - 1, "%Y", tz = TZ_MST) == "2025"))))
fwrite(RM, file.path(OUT, "values_removed.csv")); print(RM)
RX <- run_variant("events", c("30_invert", "64_placebo_map"), "EMIS_EVENT_EXCLUDE=1")
one <- function(r, lab) { E <- fread(file.path(r, "estimates.csv")); K <- kn_of(r)$placebo_map; e <- function(tg, pn = "2025") E[part == "B_cm8wind" & target == tg & regime == "transport" & period == pn]
  data.table(run = lab, hite = e("Hite")$site_median, hite_lo = e("Hite")$ci_lo, hite_hi = e("Hite")$ci_hi, refinery = e("Refinery")$site_median, refinery_lo = e("Refinery")$ci_lo,
    refinery_hi = e("Refinery")$ci_hi, hite_2024 = e("Hite", "2024")$site_median, placebo_hite_q = K$hite_q, placebo_percentile = K$hite_percentile, placebo_dm_percentile = K$dm_hite_percentile,
    placebo_p95 = K$placebo_p95) }
EX <- rbind(one(RESULTS, "primary"), one(RX, "events excluded")); fwrite(EX, file.path(OUT, "event_exclusion.csv")); options(width = 250); print(EX)
L <- list(); for (v in setdiff(names(EX), "run")) { L[[paste0(v, "_primary")]] <- EX[[v]][1]; L[[paste0(v, "_excluded")]] <- EX[[v]][2] }
L$values_removed <- sum(RM$removed); L$values_removed_2025 <- sum(RM$removed_2025); do.call(record, c(list("event_exclusion"), L))
