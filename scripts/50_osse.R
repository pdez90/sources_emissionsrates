# Step 50: OSSE of the Hite H2S estimators (see results/osse/README_osse.md and R/osse.R).
# Known Hite emission (20 t/yr, area split 0.79/0.21) + Suncor 7 t/yr + asphalt plants 9.3 t/yr (TAC 2024) -> synthetic
# H2S on the real 2025 grid -> the repo's own estimators, unchanged. Env: OSSE_NREP (default 30), OSSE_CORES (default 8).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "osse"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("OSSE_NREP", "30")); CORES <- as.integer(envpath("OSSE_CORES", "8"))
T0 <- Sys.time()
fr <- osse_frames(); cat(sprintf("frames built in %.0f s\n", as.numeric(Sys.time() - T0, units = "secs")))

# ---- real-data check: the harness must reproduce the repo's own numbers on the real data -----------------------------
B <- fr$B; natR <- if (!is.null(B$real_native)) cbind(B$real_native, BIRCH = series_at(B$real_b5$t, B$real_b5$h2s, B$t)) else NULL
real <- osse_estimate(fr, fr$A$real, B$real_pq$X, natR, B$real_b1, gain = CCND_GAIN)
fwrite(data.table(estimator = names(real), Q_real = round(unname(real), 2)), file.path(OUT, "osse_real_data_check.csv"))
print(round(real, 2))

# ---- replicates ---------------------------------------------------------------------------------------------------
run1 <- function(r) tryCatch(osse_replicate(fr, r), error = function(e) data.table(scenario = "ERROR", replicate = r, estimator = conditionMessage(e), Q_est = NA_real_, Q_true = NA_real_, sec = NA_real_))
R <- rbindlist(parallel::mclapply(seq_len(NREP), run1, mc.cores = CORES, mc.preschedule = FALSE))
if (any(R$scenario == "ERROR")) print(R[scenario == "ERROR"])
R <- R[scenario != "ERROR"]
runtime <- as.numeric(Sys.time() - T0, units = "mins")
cnt <- R[estimator %in% c("n_hite_events", "n_events")]
R <- R[!estimator %in% c("n_hite_events", "n_events")][, ratio := Q_est/Q_true]
fwrite(R[, .(scenario, estimator, replicate, Q_est = round(Q_est, 3), Q_true, ratio = round(ratio, 4))], file.path(OUT, "osse_recovery.csv"))
fwrite(dcast(cnt, scenario + replicate ~ estimator, value.var = "Q_est"), file.path(OUT, "osse_event_counts.csv"))

scen_order <- sapply(OSSE_SCENARIOS, `[[`, "name"); est_order <- c("ratio_transport_2025", "ratio_allhours_2025", "nnls_transport_2025", "ratio_transport_q4_birch", "plume_conditioned_q4", "peak_based_q4")
S <- R[, .(n = sum(is.finite(ratio)), median = median(ratio, na.rm = TRUE), p05 = quantile(ratio, 0.05, na.rm = TRUE, names = FALSE),
           p95 = quantile(ratio, 0.95, na.rm = TRUE, names = FALSE), median_Q = median(Q_est, na.rm = TRUE)), by = .(scenario, estimator, Q_true)]
S[, `:=`(scenario = factor(scenario, scen_order), estimator = factor(estimator, est_order))]; setorder(S, scenario, estimator)
ev <- cnt[estimator == "n_hite_events", .(median_hite_events = median(Q_est)), by = scenario]; S <- merge(S, ev, by = "scenario", all.x = TRUE); setorder(S, scenario, estimator)
fwrite(S[, .(scenario, estimator, Q_true, n, median_ratio = round(median, 3), p05 = round(p05, 3), p95 = round(p95, 3), median_Q = round(median_Q, 2), median_hite_events)], file.path(OUT, "osse_summary.csv"))
print(dcast(S, scenario ~ estimator, value.var = "median", fun.aggregate = function(x) round(x, 2)))

# ---- figure: ratio (log axis) by scenario, one colour per estimator ------------------------------------------------
cols <- c("#1b6ca8", "#7fb3d5", "#2e8b57", "#8e44ad", "#d35400", "#c0392b")
png(file.path(OUT, "osse_recovery.png"), width = 2200, height = 1100, res = 200)
par(mar = c(9, 5, 3, 1)); ns <- length(scen_order); ne <- length(est_order)
yl <- range(c(0.05, 20, S$p05, S$p95), na.rm = TRUE); yl <- c(max(yl[1], 0.02), min(yl[2], 200))
plot(NA, xlim = c(0.5, ns + 0.5), ylim = yl, log = "y", xaxt = "n", xlab = "", ylab = "Q_est / Q_true", main = sprintf("OSSE: recovery of a known Hite H2S emission (%d replicates)", NREP))
abline(h = 1, lwd = 2, col = "grey30"); abline(h = c(0.5, 2), lty = 3, col = "grey60"); abline(v = seq(1.5, ns - 0.5), col = "grey90")
axis(1, at = seq_len(ns), labels = scen_order, las = 2, cex.axis = 0.8)
for (i in seq_len(ns)) for (j in seq_len(ne)) {
  x <- i + (j - (ne + 1)/2)*0.13; d <- R[scenario == scen_order[i] & estimator == est_order[j] & is.finite(ratio) & ratio > 0]
  if (!nrow(d)) next
  points(rep(x, nrow(d)), pmin(pmax(d$ratio, yl[1]), yl[2]), pch = 16, cex = 0.35, col = adjustcolor(cols[j], 0.35))
  s <- S[scenario == scen_order[i] & estimator == est_order[j]]
  segments(x, max(s$p05, yl[1]), x, min(s$p95, yl[2]), col = cols[j], lwd = 2); points(x, s$median, pch = 21, bg = cols[j], cex = 1.1)
}
legend("topleft", legend = est_order, col = cols, pt.bg = cols, pch = 21, lwd = 2, cex = 0.7, bg = "white", ncol = 2)
dev.off()
cat(sprintf("runtime %.1f min, %d replicates, %d cores\n", runtime, NREP, CORES))
writeLines(sprintf("runtime_min=%.2f\nreplicates=%d\ncores=%d", runtime, NREP, CORES), file.path(OUT, "osse_runtime.txt"))
