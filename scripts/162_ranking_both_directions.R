# Step 162: ranking of the two facilities in both directions (pre-submission review, 21 Dec 2026). For each estimator and assumed refinery geometry,
# the number of simulated years in which the refinery is named the larger source, when Hite is truly larger (Hite 21 with Suncor 5, 7.7, 10) and when
# the refinery is truly larger (Hite 5, Suncor 20). Single-facility estimators: the network median of the per-site Suncor ratio and of the per-site Hite
# ratio (step 141 stats point_Suncor/point_Hite, fence_Suncor/fence_Hite). Joint fit: joint_<geometry>_Suncor vs joint_<geometry>_Hite.
# Input: results/suncor_detection/sim_rows_*.csv.gz (step 141, 500 years per cell; same draws in every cell). Nothing is simulated again.
# Output: results/ranking/ranking_both_directions.csv; keys ranking.*
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
library(data.table); OUT <- file.path(RESULTS, "ranking"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
W <- rbindlist(lapply(Sys.glob(file.path(RESULTS, "suncor_detection", "sim_rows_*.csv.gz")), fread))[part == "scenario" & scen %in% c("C", "D", "E", "H")]
QS <- c(C = 5, D = 7.7, E = 10, H = 20); QH <- c(C = 21, D = 21, E = 21, H = 5)
X <- dcast(W, bg + truth + scen + rep ~ stat, value.var = "value")
R <- rbindlist(lapply(c("point", "fence"), function(g) rbind(
  X[, .(estimator = "single-facility (network median ratio)", assumed = g, years = sum(is.finite(get(paste0(g, "_Suncor"))) & is.finite(get(paste0(g, "_Hite")))),
        refinery_named_larger = sum(get(paste0(g, "_Suncor")) >= get(paste0(g, "_Hite")), na.rm = TRUE)), by = .(bg, truth, scen)],
  X[, .(estimator = "joint fit", assumed = g, years = sum(is.finite(get(paste0("joint_", g, "_Suncor")))), refinery_named_larger = sum(get(paste0("joint_", g, "_Suncor")) >= get(paste0("joint_", g, "_Hite")), na.rm = TRUE)), by = .(bg, truth, scen)])))
R[, `:=`(hite_tpy = QH[scen], suncor_tpy = QS[scen])][, `:=`(refinery_truly_larger = suncor_tpy > hite_tpy, wrong = fifelse(suncor_tpy > hite_tpy, years - refinery_named_larger, refinery_named_larger))]
R <- R[order(estimator, bg, truth, assumed, suncor_tpy)]; fwrite(R, file.path(OUT, "ranking_both_directions.csv")); options(width = 220)
print(dcast(R[, .(estimator, bg, truth, assumed, cell = sprintf("%d/%d", refinery_named_larger, years), k = paste0("H", hite_tpy, "_S", suncor_tpy))], estimator + bg + truth + assumed ~ k, value.var = "cell"))
key <- function(e, b, t, a, sc) { z <- R[estimator == e & bg == b & truth == t & assumed == a & scen == sc]; z$refinery_named_larger }
L <- list(); for (e in c("single", "joint")) for (b in c("model", "real")) for (t in c("point", "fence")) for (a in c("point", "fence")) for (sc in names(QS)) {
  en <- if (e == "single") "single-facility (network median ratio)" else "joint fit"; L[[sprintf("%s_%s_true%s_fit%s_H%g_S%g", e, b, t, a, QH[[sc]], QS[[sc]])]] <- key(en, b, t, a, sc) }
L$years_per_cell <- unique(R$years)[1]; do.call(record, c(list("ranking"), L))
