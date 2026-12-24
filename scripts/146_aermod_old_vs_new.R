# Step 146: every AERMOD-dependent number the manuscript quotes, before and after the AERMOD weather rebuild (steps 138-139, commit d925989), side by side.
# "old" = each result file as of the 19 Dec 2026 full rerun (commit 280d56a), which the draft quotes; files that did not exist then: as just before the first
# commit after d925989 that rewrote them. "new" = the working tree. paper = the value as the
# manuscript draft quotes it (from the coordinator's list of 20 Dec 2026), so a reader can see where the draft already differed from the repo before the rebuild.
# Output: results/aermod_rerun_old_vs_new.csv and .md. Needs git.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
WX <- "d925989"; git <- function(...) system2("git", c("-C", REPO, ...), stdout = TRUE)
OLD <- "280d56a"
old_ref <- function(p) { if (length(0) == 0 && system2("git", c("-C", REPO, "cat-file", "-e", paste0(OLD, ":", p)), stderr = FALSE) == 0) return(OLD); h <- git("log", "--format=%h", paste0(WX, "..HEAD"), "--", p); if (length(h)) paste0(tail(h, 1), "^") else "HEAD" }
rd <- function(f, old) { p <- file.path("results", f); if (!old) return(fread(file.path(REPO, p))); fread(text = paste(git("show", paste0(old_ref(p), ":", p)), collapse = "\n")) }
kn <- function(sec, k, old) { p <- "results/key_numbers.json"; j <- jsonlite::fromJSON(if (old) paste(git("show", paste0(old_ref(p), ":", p)), collapse = "\n") else file.path(REPO, p)); unlist(j[[sec]][[k]]) }
f1 <- function(x) formatC(x, format = "f", digits = 1); f2 <- function(x) formatC(x, format = "f", digits = 2); ci <- function(q, l, h, f = f1) sprintf("%s (%s-%s)", f(q), f(l), f(h))
R <- list(); add <- function(quantity, step, key, paper, fun, note = "") R[[length(R) + 1]] <<- data.table(quantity, step, key, paper, old = fun(TRUE), new = fun(FALSE), note)
# Hite estimates table
add("Hite, AERMOD hourly (harmonised), t/yr", "86", "transport_plausibility/transport_harmonised_estimates.csv: AERMOD", "16.0 (14.2-22.8)", function(o) rd("transport_plausibility/transport_harmonised_estimates.csv", o)[transport == "AERMOD", ci(Q, lo, hi)])
add("Hite, AERMOD on the 5-min grid, t/yr", "63", "key_numbers aermod_osse.real_aermod_transport", "16.6", function(o) f1(kn("aermod_osse", "real_aermod_transport", o)))
add("Hite, Gaussian hourly (harmonised), t/yr", "86", "transport_plausibility/transport_harmonised_estimates.csv: base", "", function(o) rd("transport_plausibility/transport_harmonised_estimates.csv", o)[transport == "base", ci(Q, lo, hi)])
# harmonised cross-model calibration (step 87)
hc <- function(idv, what) function(o) { d <- rd("osse/aermod_osse_harmonised_calibration.csv", o); d <- d[d$id == idv]; switch(what, implied = d[, ci(Q_true_implied, p05, p95)], slope = f2(d$slope), ratio20 = f2(d$ratio20)) }
for (z in list(c("GG15", "self-calibrated, Gaussian (implied true)", "23.0 (20.4-32.7)"), c("AA", "self-calibrated, AERMOD (implied true)", "17.1 (13.6-21.0)"), c("AG", "AERMOD truth, Gaussian estimate (implied true)", "56.1 (44.1-70.4)"),
              c("GA0", "Gaussian truth, AERMOD estimate, no wind error (implied true)", "32.3"), c("GA15", "Gaussian truth, AERMOD estimate, 15 deg wind error (implied true)", "33.7"))) add(paste("Harmonised calibration:", z[2], "t/yr"), "87", paste0("osse/aermod_osse_harmonised_calibration.csv: ", z[1]), z[3], hc(z[1], "implied"))
for (z in list(c("AG", "0.37", "0.73"), c("GA0", "0.31", "about 0.6"), c("GA15", "0.30", "about 0.6"))) { add(paste("Harmonised calibration slope,", z[1]), "87", paste0("osse/aermod_osse_harmonised_calibration.csv: ", z[1], " slope"), z[2], hc(z[1], "slope")); add(paste("Harmonised calibration recovery at 20 t/yr,", z[1]), "87", paste0("osse/aermod_osse_harmonised_calibration.csv: ", z[1], " ratio20"), z[3], hc(z[1], "ratio20")) }
add("Transport structure: range of the harmonised AERMOD estimate and implied true rates, t/yr", "87", "osse/aermod_osse_harmonised_calibration.csv: min(real AERMOD), max(implied)", "16-56", function(o) { d <- rd("osse/aermod_osse_harmonised_calibration.csv", o); sprintf("%s-%s", f1(min(d[grepl("AERMOD inversion", pairing)]$real_estimate)), f1(max(d$Q_true_implied))) })
# systematic-uncertainty paragraph (step 63, unharmonised 5-min)
sc <- function(idv) function(o) { d <- rd("osse/aermod_osse_calibration.csv", o); d <- d[d$id == idv & d$estimator == "ratio_transport_2025"]; sprintf("%s + %s x true; from %s -> %s", f1(d$intercept), f2(d$slope), f1(d$real_estimate), ci(d$Q_true_implied, d$p05, d$p95)) }
add("AERMOD truth, Gaussian 5-min estimate: calibration line and implied true rate", "63", "osse/aermod_osse_calibration.csv: AG ratio_transport_2025", "5.3 + 0.31 x true; 52 (42-64)", sc("AG"))
add("AERMOD truth, Gaussian 5-min estimate: recovery at 20 t/yr", "63", "key_numbers aermod_osse.ag_ratio_q20", "0.56", function(o) f2(kn("aermod_osse", "ag_ratio_q20", o)))
add("Gaussian truth, AERMOD 5-min estimate: calibration line and implied true rate", "63", "osse/aermod_osse_calibration.csv: GA0 ratio_transport_2025", "7.7 + 0.29 x true; from 16.2 -> 31 (26-39)", sc("GA0"))
add("AERMOD single-value variant (step 52 configuration), t/yr", "86", "key_numbers transport_plausibility.aermod_step52_config", "23.4", function(o) f1(kn("transport_plausibility", "aermod_step52_config", o)))
# factorial (step 78), AERMOD rows
# (loop names avoid the table's own columns, e.g. b)
for (rw in c("T101", "original", "all")) for (bg in c("q10_6h", "crosswind", "gam")) local({ rw_ <- rw; bg_ <- bg
  add(sprintf("Factorial, AERMOD, %s sites, %s background: estimate; simulation-calibrated", rw_, bg_), "78", sprintf("instrument_gap/instrument_background_factorial.csv: AERMOD %s %s", rw_, bg_), if (rw_ == "T101" && bg_ == "q10_6h") "calibrated 19.5 (15.8-21.6)" else "",
      function(o) rd("instrument_gap/instrument_background_factorial.csv", o)[transport == "AERMOD" & row == rw_ & background == bg_, sprintf("%s; %s", ci(Q, lo, hi), ci(calibrated, cal_p05, cal_p95))], note = if (bg_ == "gam") "gam intervals not repeatable before the 20 Dec fix; new value from the 21 Dec rerun of step 78" else "") })
# consistency scores (step 86)
add("Consistency: log-ratio RMSE over all strata (base / alt / AERMOD)", "86", "transport_plausibility/transport_scores.csv: rmse_log_all_strata", "0.42-0.50", function(o) rd("transport_plausibility/transport_scores.csv", o)[, paste(f2(rmse_log_all_strata), collapse = " / ")])
add("Consistency: distance slope (base / alt / AERMOD)", "86", "transport_plausibility/transport_scores.csv: dist_slope", "0.77-0.92", function(o) rd("transport_plausibility/transport_scores.csv", o)[, paste(f2(dist_slope), collapse = " / ")], note = "slope of log site estimate on log distance; 0 = no drift with distance")
# AERMET night stability (step 88)
add("AERMET night transport hours: stable / slightly stable / near-neutral (share; hours)", "88", "transport_plausibility/night_stability_evidence.csv: AERMET, night, transport hours", "35% / 49% / 15% of 2,007", function(o) { d <- rd("transport_plausibility/night_stability_evidence.csv", o)[grepl("AERMET", source) & subset == "night, transport hours"]
  sprintf("%s / %s / %s of %s", d[grepl("^stable", class), sprintf("%.0f%%", 100*share)], d[grepl("slightly", class), sprintf("%.0f%%", 100*share)], d[grepl("neutral", class), sprintf("%.0f%%", 100*share)], format(sum(d$n), big.mark = ",")) })
add("Every night neutral ('alt' kernel), t/yr", "86", "transport_plausibility/transport_harmonised_estimates.csv: alt", "about 100", function(o) rd("transport_plausibility/transport_harmonised_estimates.csv", o)[transport == "alt", ci(Q, lo, hi)], note = "Gaussian classes; does not use AERMET. Changes only through the set of hours with AERMOD weather")
# SI plume table AERMOD column (step 136)
for (a in c("Hite", "refinery (Suncor)")) local({ a <- a; add(sprintf("SI plume table, AERMOD column, %s: plumes with a rate; median (IQR) kg/h", a), "136", "si/plume_rate_summary.csv: aermod", "",
  function(o) rd("si/plume_rate_summary.csv", o)[attribution == a & approach == "aermod", sprintf("%d of %d; %s (%s-%s)", n_valid, n_events, f2(median), f2(q25), f2(q75))]) })
add("SI plume table, AERMOD column: plumes whose AERMOD rate changed", "136", "si/table_S_plumes_2025.csv: aermod_kg_h", "", function(o) if (o) "" else { a <- rd("si/table_S_plumes_2025.csv", TRUE); b <- rd("si/table_S_plumes_2025.csv", FALSE); m <- merge(a[, .(plume, x = aermod_kg_h)], b[, .(plume, y = aermod_kg_h)], by = "plume")
  sprintf("%d of %d events (newly computed %d, no longer computed %d)", m[, sum(!(is.na(x) & is.na(y)) & (is.na(x) != is.na(y) | abs(x - y) > 1e-9), na.rm = TRUE)], nrow(m), m[, sum(is.na(x) & !is.na(y))], m[, sum(!is.na(x) & is.na(y))]) })
O <- rbindlist(R); O[, changed := old != new]; fwrite(O, file.path(RESULTS, "aermod_rerun_old_vs_new.csv"))
md <- c("# AERMOD-dependent numbers before and after the weather rebuild", "", sprintf("Written by `scripts/146_aermod_old_vs_new.R`. Old = the 19 Dec full rerun (%s), or for files made later, as just before the first commit after the weather rebuild (%s) that rewrote them; new = current. Paper = as quoted in the draft (20 Dec 2026). Step 66 does not use AERMOD. Pending: the step 78 rerun with repeatable gam intervals.", OLD, WX), "",
  "| Quantity | Step | Paper | Old | New | Key | Note |", "|---|---|---|---|---|---|---|", O[, sprintf("| %s | %s | %s | %s | %s | `%s` | %s |", quantity, step, paper, old, new, key, note)])
writeLines(md, file.path(RESULTS, "aermod_rerun_old_vs_new.md")); options(width = 250); print(O[, .(quantity = substr(quantity, 1, 70), paper, old, new)])
