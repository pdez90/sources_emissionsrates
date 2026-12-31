# Step 144: which suncor/ results change when CM2's 2025 wind direction is corrected? (follow-up to step 142)
# CM2's direction from 4 Feb 2025 (the anemometer move in ccnd_site_history.csv) is turned back by its monthly median offset from CM8 (step 142); speed unchanged. The scripts of the
# suncor/ folder that use CM2's own wind are then run twice with this repository's site positions: wind as recorded, wind corrected. Nothing in suncor/ is changed; the
# runs happen in a work folder. Step 08 (benzene rate) is not rerun: its quoted rate uses the fenceline wind.
# Needs: the suncor/ folder (SUNCOR_BRANCH_DIR overrides) and the CCND workbooks (EMIS_RAW_CCND), RECHECK_WORK (work folder, outside git; default ../cm2recheck beside the repository, kept after the run because step 145 reads it). RECHECK_REUSE=1 only rebuilds the table.
# Output: results/suncor_detection/cm2_wind_recheck.csv
# Run checks (review, 28 Dec 2026): the copied suncor/results folder is emptied before the jobs run, so every file the table reads
# must be written by this run; any nonzero child exit status stops the step; each expected output must exist, be newer than the
# run start and carry the expected columns. RECHECK_REUSE=1 is the only path that reads existing work folders (checks of the files
# and columns still apply, the run-start check does not).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
BR <- normalizePath(envpath("SUNCOR_BRANCH_DIR", file.path(REPO, "suncor")), mustWork = TRUE); WK <- envpath("RECHECK_WORK", file.path(dirname(REPO), "cm2recheck")); OUT <- file.path(RESULTS, "suncor_detection")
T0 <- Sys.time()
EXPECT <- list(`05` = list(f = "cm2_suncor_rates_H3_roll.csv", cols = c("species", "period", "Q_tpy", "Q_lo", "Q_hi", "null_p90", "clears_null")),
  `11` = list(f = "cm2_suncor_pm25.csv", cols = c("period", "hours", "Q_tpy", "Q_lo", "Q_hi", "null_p90", "clears_null")),
  `13` = list(f = "canister_suncor_footprint_test.csv", cols = c("compound", "spearman_fS", "perm_p")),
  `16` = list(f = "cems_vs_cm2_h2s.csv", cols = c("sector", "cems", "rho_H2S")),
  `18` = list(f = "sulfur_events_vs_cm2.csv", cols = c("sector", "var", "diff_adj", "lo", "hi")))
JOBS <- list(`05` = c("05_cm2_reference_pair.R", "3", "roll"), `11` = "11_cm2_pm25.R", `13` = "13_canister_alkanes.R", `16` = "16_cems_vs_cm2.R", `18` = "18_flare_event_table.R")
if (Sys.getenv("RECHECK_REUSE") != "1") for (k in c("recorded", "corrected")) { d <- file.path(WK, k); unlink(d, recursive = TRUE); dir.create(file.path(d, "data", "processed"), recursive = TRUE); dir.create(file.path(d, "results")); file.symlink(file.path(REPO, "R"), file.path(d, "R"))
  for (f in setdiff(list.files(file.path(REPO, "data")), "processed")) file.symlink(file.path(REPO, "data", f), file.path(d, "data", f)); wf <- "ccnd_5min_wind.csv.gz"
  for (f in list.files(PROCESSED)) if (k == "recorded" || f != wf) file.symlink(file.path(PROCESSED, f), file.path(d, "data", "processed", f)); stopifnot(file.copy(BR, d, recursive = TRUE))
  rs <- file.path(d, "suncor", "results"); unlink(rs, recursive = TRUE); dir.create(rs)   # no file from an earlier run can be read
  if (!dir.exists(file.path(d, "suncor", "raw", "ccnd"))) { rd <- file.path(d, "suncor", "raw", "ccnd", "data"); dir.create(rd, recursive = TRUE); for (f in grep("2023|2024|2025", list.files(RAW_CCND, "xlsx$"), value = TRUE)) file.symlink(normalizePath(file.path(RAW_CCND, f)), file.path(rd, f)) }   # step 11 covers 2023-2025
  if (k == "corrected") { x <- fread(file.path(PROCESSED, wf), colClasses = list(character = "t_mst")); o <- fread(file.path(OUT, "cm2_vane_offset.csv"))[against == "CM8"]; t <- as.POSIXct(x$t_mst, tz = "UTC", tryFormats = c("%Y-%m-%dT%H:%M:%SZ", "%Y-%m-%d %H:%M:%S"))
    i <- which(format(t, "%Y") == "2025" & t >= as.POSIXct("2025-02-04", tz = "UTC") & is.finite(x$u_CM2)); s <- sqrt(x$u_CM2[i]^2 + x$v_CM2[i]^2); a <- atan2(-x$u_CM2[i], -x$v_CM2[i]) - o$offset[match(as.integer(format(t[i], "%m")), o$month)]*pi/180
    x[i, `:=`(u_CM2 = -s*sin(a), v_CM2 = -s*cos(a))]; fwrite(x, file.path(d, "data", "processed", wf)) }
  for (n in names(JOBS)) { st <- system2("Rscript", c(file.path(BR, "scripts", JOBS[[n]][1]), JOBS[[n]][-1]), env = c(paste0("EMIS_REPO=", d), paste0("SUNCOR_BASE=", file.path(d, "suncor"))), stdout = file.path(d, paste0(n, ".log")), stderr = file.path(d, paste0(n, ".err"))); cat(k, n, "exit", st, "\n")
    if (st != 0) stop(sprintf("%s job %s exited with status %s; see %s", k, n, st, file.path(d, paste0(n, ".err")))) } }
for (k in c("recorded", "corrected")) for (n in names(EXPECT)) { f <- file.path(WK, k, "suncor", "results", EXPECT[[n]]$f)
  if (!file.exists(f)) stop(k, " job ", n, ": missing ", f)
  if (Sys.getenv("RECHECK_REUSE") != "1" && file.mtime(f) < T0) stop(k, " job ", n, ": ", f, " is older than this run")
  miss <- setdiff(EXPECT[[n]]$cols, names(fread(f, nrows = 1))); if (length(miss)) stop(k, " job ", n, ": ", basename(f), " lacks ", paste(miss, collapse = ", ")) }
cat("all expected outputs present", if (Sys.getenv("RECHECK_REUSE") != "1") "and written by this run", "\n")
g <- function(k, f) fread(file.path(WK, k, "suncor", "results", f)); R <- rbindlist(lapply(c("recorded", "corrected"), function(k) { a <- g(k, "cm2_suncor_rates_H3_roll.csv")[period == "all hours"]; e <- g(k, "sulfur_events_vs_cm2.csv")[grepl("Suncor", sector)]; c13 <- g(k, "canister_suncor_footprint_test.csv"); p <- g(k, "cm2_suncor_pm25.csv"); print(p)
  rbind(a[, .(wind = k, step = "05 CM2 rate", item = paste(species, "t/yr"), value = Q_tpy, lo = Q_lo, hi = Q_hi, compare_p90 = null_p90, clears = clears_null)], e[, .(wind = k, step = "18 sulfur events", item = paste(sector, var, "ppb"), value = diff_adj, lo, hi, compare_p90 = NA, clears = lo > 0)],
    c13[, .(wind = k, step = "13 canisters", item = paste(compound, "rank correlation with the Suncor footprint"), value = spearman_fS, lo = NA, hi = NA, compare_p90 = NA, clears = perm_p < 0.05)]) }))
fwrite(R[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "cm2_wind_recheck.csv")); options(width = 170); print(dcast(R, step + item ~ wind, value.var = c("value", "clears")))
