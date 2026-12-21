# Step 157: are the detection thresholds calibrated on the same simulated years that are then used to measure power? (owner's pre-submission review, 21 Dec 2026)
# In steps 141/143, 147/148, 151 and 155 every truth in replicate r uses the same draws: osse_draw(fr, r) (Hite hourly lognormal, wind-error series, slow
#   background, instrument noise and offsets) and set.seed(141000 + r) (wind bias, plume-spread factors, night stability, real-background shift). The 2025
#   meteorology is common to all replicates. The zero-refinery years and the years with refinery emissions are therefore paired, and the in-sample
#   threshold (95th percentile of the zero-refinery years) and the power are computed over the same replicates.
# FIXED BEFORE THE RESULT WAS SEEN: (1) odd/even split: threshold from odd replicates, power and detection limit from even ones, and the reverse;
#   (2) 200 random half splits (seed 157): threshold from one half, power from the other; report the median and 5-95% of the detection limit and of the
#   false-positive rate on the held-out zero-refinery years. Inputs are the saved per-replicate rows; nothing is simulated again.
# Output: results/split_sample/ (split_sample_detection.csv); keys split_sample.*
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
library(data.table); OUT <- file.path(RESULTS, "split_sample"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
dl_of <- function(pw, s) { k <- which(pw >= 0.8); if (!length(k)) return(Inf); k <- k[1]; if (k == 1) return(s[1]); s[k - 1] + (0.8 - pw[k - 1])/(pw[k] - pw[k - 1])*(s[k] - s[k - 1]) }
# M: matrix replicate x truth (first column = zero refinery); s: refinery rates of the columns
evalset <- function(M, s, cal, ev) { th <- quantile(M[cal, 1], .95, na.rm = TRUE, names = FALSE); pw <- unname(colMeans(M[ev, , drop = FALSE] > th, na.rm = TRUE))
  c(threshold = th, fp = pw[[1]], power_7.7 = if (7.7 %in% s) pw[[which(s == 7.7)]] else NA, dl = dl_of(pw, s)) }
split_all <- function(M, s, label) { n <- nrow(M); all <- seq_len(n); odd <- all %% 2 == 1
  ins <- evalset(M, s, all, all); oe <- evalset(M, s, which(odd), which(!odd)); eo <- evalset(M, s, which(!odd), which(odd)); set.seed(157)
  R <- t(replicate(200, { k <- sample.int(n, n %/% 2); evalset(M, s, k, setdiff(all, k)) })); R[!is.finite(R[, "dl"]), "dl"] <- Inf
  data.table(quantity = label, replicates = n, threshold_in = ins[["threshold"]], fp_in = ins[["fp"]], power7.7_in = ins[["power_7.7"]], dl_in = ins[["dl"]],
    dl_odd_to_even = oe[["dl"]], dl_even_to_odd = eo[["dl"]], fp_odd_to_even = oe[["fp"]], fp_even_to_odd = eo[["fp"]],
    dl_split_median = median(R[, "dl"]), dl_split_p05 = quantile(R[, "dl"], .05, names = FALSE), dl_split_p95 = quantile(R[, "dl"], .95, names = FALSE),
    fp_split_median = median(R[, "fp"]), fp_split_p05 = quantile(R[, "fp"], .05, names = FALSE), fp_split_p95 = quantile(R[, "fp"], .95, names = FALSE),
    power7.7_split_median = median(R[, "power_7.7"]), share_splits_dl_inf = mean(!is.finite(R[, "dl"]))) }
O <- list()
# steps 141/143: scenario rows (model and real background, refinery a point), Hite 21
W <- rbindlist(lapply(Sys.glob(file.path(RESULTS, "suncor_detection", "sim_rows_*.csv.gz")), fread))[part == "scenario"]
LV <- c(A = 0, B = 2, C = 5, D = 7.7, E = 10, F = 15, G = 20, X30 = 30, X40 = 40)
for (b in c("model", "real")) for (st in c("point_Suncor", "point_cm2", "joint_point_Suncor")) { reps <- sort(unique(W$rep))
  M <- sapply(names(LV), function(l) { z <- W[bg == b & scen == l & truth == (if (l == "A") "none" else "point") & stat == st]; z$value[match(reps, z$rep)] })
  O[[length(O) + 1]] <- split_all(M, unname(LV), sprintf("step 141/143, %s background, %s", b, st)) }
# steps 147/148: primary grid, Hite 21, refinery a point
Z <- fread(file.path(RESULTS, "scenario_test", "sim_1.csv.gz"))[variant == "grid" & geom == "point" & h == 21]; SV <- sort(unique(Z$s)); reps <- sort(unique(Z$rep))
for (st in c("sun", "j_sun", "cm2")) { M <- sapply(SV, function(x) { z <- Z[s == x]; z[[st]][match(reps, z$rep)] }); O[[length(O) + 1]] <- split_all(M, SV, paste("step 147/148, grid, Hite 21,", st)) }
# step 151: existing network, winds as now
Y <- fread(file.path(RESULTS, "monitor_configs", "rows.csv.gz")); print(names(Y))
Y <- Y[wind == "as_now" & h == 21]; SV <- sort(unique(Y$s))
for (cf in unique(Y$config)) for (st in intersect(c("stat", "j_sun"), names(Y))) { Q <- Y[config == cf]; reps <- sort(unique(Q$rep)); M <- sapply(SV, function(x) { z <- Q[s == x]; z[[st]][match(reps, z$rep)] })
  O[[length(O) + 1]] <- split_all(M, SV, paste("step 151, winds as now,", cf, st)) }
SS <- rbindlist(O); fwrite(SS, file.path(OUT, "split_sample_detection.csv")); options(width = 250); print(SS[, .(quantity, threshold_in, fp_in, dl_in, dl_odd_to_even, dl_even_to_odd, dl_split_median, dl_split_p05, dl_split_p95, fp_split_median, fp_split_p05, fp_split_p95, power7.7_in, power7.7_split_median)])
g <- function(q, v) SS[quantity == q][[v]]
k1 <- "step 147/148, grid, Hite 21, sun"; k2 <- "step 141/143, model background, point_Suncor"; k3 <- "step 147/148, grid, Hite 21, j_sun"
do.call(record, c(list("split_sample"), list(primary_dl_in = g(k1, "dl_in"), primary_dl_split_median = g(k1, "dl_split_median"), primary_dl_split_p05 = g(k1, "dl_split_p05"), primary_dl_split_p95 = g(k1, "dl_split_p95"),
  primary_fp_split_median = g(k1, "fp_split_median"), primary_fp_split_p05 = g(k1, "fp_split_p05"), primary_fp_split_p95 = g(k1, "fp_split_p95"),
  s141_threshold = g(k2, "threshold_in"), s141_power7.7_in = g(k2, "power7.7_in"), s141_power7.7_split_median = g(k2, "power7.7_split_median"), s141_dl_in = g(k2, "dl_in"), s141_dl_split_median = g(k2, "dl_split_median"),
  joint_dl_in = g(k3, "dl_in"), joint_dl_split_median = g(k3, "dl_split_median"), joint_dl_split_p05 = g(k3, "dl_split_p05"), joint_dl_split_p95 = g(k3, "dl_split_p95"))))
