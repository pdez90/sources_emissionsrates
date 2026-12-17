# Step 83 (review item E): satellite non-detection surface for Hite methane. Extends step 70 (same Carbon Mapper EMIT/Tanager
# scenes and per-scene Burr POD curves, R/methane_pod.R; split geometry, Q x 0.79 main / 0.21 north) with intermittency.
# Grid: total time-averaged rate Q 100-1000 kg/h; N = 1-10 equal sources; duty cycle d = 0.25, 0.5, 0.75, 1.
# Each source is on independently in each scene with probability d. Two conventions:
#   mean-conserving (primary): an "on" source emits (Q/N)/d, so the annual mean stays Q (rarer, stronger releases);
#   rate-conserving: an "on" source emits Q/N (the instantaneous rate is Q; the annual mean is d x Q).
# P(scene misses a source) = 1 - d x POD(on-rate); P(no detection in the record) = prod over scenes and sources.
# Scenes: all scenes with a POD that cover a part (cloud screening as in step 70: none over the plant itself, so P(no
# detection) is a lower bound). Outputs: results/methane/satellite_nondetection_surface.csv, ..._summary.csv and
# results/paper_figs/figS_satellite_nondetection.png.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
for (f in c("methane_common", "methane_pod")) source(file.path(REPO, "R", paste0(f, ".R")))
suppressMessages(library(ggplot2))
OUT <- file.path(RESULTS, "methane"); S <- fread(file.path(OUT, "methane_cm_scene_pod.csv"))[geometry == "split" & is.finite(Q0)]
G <- hite_geometry("split"); W <- setNames(G$w, G$part)
cat(sprintf("%d scenes with a POD (%s)\n", uniqueN(S$scene), paste(names(table(S[!duplicated(scene)]$instrument)), table(S[!duplicated(scene)]$instrument), collapse = ", ")))
arr <- function(N) { nn <- if (N == 1) 0 else max(1, round(N*W[2])); data.table(part = names(W), share = if (N == 1) c(1, 0) else W, n = c(N - nn, nn))[n > 0] }
p_none <- function(Q, N, d, conv) { A <- arr(N)
  lp <- S[, { m <- 0; for (i in seq_len(nrow(A))) if (A$part[i] %in% part) { j <- which(part == A$part[i])[1]
      r <- Q*A$share[i]/A$n[i]/(if (conv == "mean") d else 1); m <- m + A$n[i]*log(1 - d*pod_burr(r, Q0[j], k[j])) }; .(lm = m) }, by = scene]
  exp(sum(lp$lm)) }
GR <- CJ(Q = seq(100, 1000, by = 25), N = 1:10, d = c(0.25, 0.5, 0.75, 1), conv = c("mean", "rate"))
GR[, p_no_detection := mapply(p_none, Q, N, d, conv)]
fwrite(GR[, .(total_kg_hr = Q, n_sources = N, duty = d, convention = conv, p_no_detection = signif(p_no_detection, 4))], file.path(OUT, "satellite_nondetection_surface.csv"))
# rate at which P(no detection) = 0.5 and 0.05
thr <- GR[, { f <- function(P) { x <- Q; y <- p_no_detection; if (min(y) > P) NA_real_ else if (max(y) < P) min(x) else approx(y[!duplicated(y)], x[!duplicated(y)], P)$y }
  .(rate_p_none_50 = f(0.5), rate_p_none_05 = f(0.05), p_none_at_300 = p_no_detection[Q == 300], p_none_at_600 = p_no_detection[Q == 600], p_none_at_1000 = p_no_detection[Q == 1000]) }, by = .(conv, N, d)]
fwrite(thr[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "satellite_nondetection_summary.csv")); print(thr[conv == "mean"], nrows = 100)
p <- ggplot(GR[conv == "mean"], aes(Q, N, fill = p_no_detection)) + geom_raster() +
  geom_contour(aes(z = p_no_detection), breaks = c(0.05, 0.5), colour = "white", linewidth = 0.4) +
  facet_wrap(~ sprintf("duty cycle %.2f", d), nrow = 1) + scale_fill_viridis_c("P(no detection\nin record)", limits = c(0, 1)) +
  scale_y_continuous(breaks = 1:10) + labs(x = "Total time-averaged CH4 rate (kg/h)", y = "Number of equal sources",
  title = sprintf("Hite: chance that %d Carbon Mapper scenes show no plume", uniqueN(S$scene)), subtitle = "White lines: P = 0.5 and 0.05. Intermittent sources emit (Q/N)/duty when on.") + theme_bw(9)
ggsave(file.path(RESULTS, "paper_figs", "figS_satellite_nondetection.png"), p, width = 10, height = 3.4, dpi = 200)
g <- function(n, dd, q) { m <- GR$conv == "mean" & GR$N == n & GR$d == dd & GR$Q == q; GR$p_no_detection[m] }
record("satellite_nondetection", n_scenes = uniqueN(S$scene), p_none_600_N1_d1 = g(1, 1, 600), p_none_600_N10_d1 = g(10, 1, 600),
       p_none_600_N1_d025 = g(1, 0.25, 600), p_none_600_N10_d025 = g(10, 0.25, 600), p_none_300_N10_d1 = g(10, 1, 300), p_none_1000_N10_d025 = g(10, 0.25, 1000))
