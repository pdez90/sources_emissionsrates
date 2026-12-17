# Step 70: could Carbon Mapper have seen methane at Hite? (ported from satellite step 06). The aircraft inversion puts ~0.6 t CH4/h
# at the plant; Carbon Mapper has no plume there. For each EMIT / Tanager scene whose footprint contains a Hite part, POD(Q) is the
# scene's Burr curve (R/methane_pod.R). A total rate Q is spread over N sources:
#   point geometry (the satellite scripts' single point): N equal sources at the point;
#   split geometry (default): Q x 0.79 at the main area and Q x 0.21 at the north area, each part's share split equally over n_k
#     sources, n_north = max(1, round(N x 0.21)), n_main = N - n_north; N = 1 puts everything in one source at the main area.
#   P(scene detects anything) = 1 - prod over sources (1 - POD(rate))^[scene covers the part]; sources independent and resolved.
#   P(at least one detection in the record) = 1 - prod over scenes (1 - P_scene).
# N = 1 is the most detectable arrangement; large N the least (real sub-plumes a few hundred metres apart partly merge in 30-60 m
# pixels). Also: the total rate at which the record had a 50% / 95% chance of at least one detection. Limits: no cloud screening
# over the plant itself; constant emissions; airborne GAO scenes have no POD (none covers the plant).
# Input: data/external/carbonmapper/hite_scenes.json (public Carbon Mapper STAC scenes covering Hite; committed). Rebuilt from the
# satellite step 05 pages if absent or if METHANE_CM_REBUILD=1 (pages in METHANE_CM_STAC_DIR, default ../satellite/outputs/raw).
# Outputs: results/methane/methane_cm_scene_pod.csv, methane_cm_detectability.csv, methane_cm_max_hidden_rate.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
for (f in c("methane_common", "methane_pod")) source(file.path(REPO, "R", paste0(f, ".R")))
OUT <- file.path(RESULTS, "methane"); dir.create(OUT, showWarnings = FALSE)
TOTALS <- c(300, 600, 1000); SPLITS <- c(1, 2, 3, 6, 12)
GEOMS <- list(split = hite_geometry("split"), point = hite_geometry("point"))

if (!file.exists(CM_CACHE) || Sys.getenv("METHANE_CM_REBUILD") == "1") {
  n <- cm_build_cache(envpath("METHANE_CM_STAC_DIR", file.path(PROJECT, "satellite", "outputs", "raw")), rbindlist(GEOMS, fill = TRUE))
  cat("Built", CM_CACHE, "with", n, "scenes\n")
}
feats <- jsonlite::read_json(CM_CACHE, simplifyVector = FALSE)$features

# per geometry: scenes covering each part (with a POD), and the arrangement of sources
scenes <- rbindlist(lapply(names(GEOMS), function(gn) { G <- GEOMS[[gn]]
  rbindlist(lapply(seq_len(nrow(G)), function(k) { s <- cm_scenes_at(feats, G$lat[k], G$lon[k]); if (nrow(s)) cbind(geometry = gn, part = G$part[k], s) })) }))
fwrite(scenes[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 5) else x)], file.path(OUT, "methane_cm_scene_pod.csv"))
arrangement <- function(gn, N) { G <- GEOMS[[gn]]
  if (nrow(G) == 1) return(data.table(part = G$part, share = 1, n = N))
  nn <- if (N == 1) 0 else max(1, round(N*G$w[2])); data.table(part = G$part, share = if (N == 1) c(1, 0) else G$w, n = c(N - nn, nn)) }
p_scenes <- function(gn, Q, N) { A <- arrangement(gn, N)[n > 0]; S <- scenes[geometry == gn & is.finite(Q0)]
  S[, .(miss = prod(vapply(seq_len(nrow(A)), function(i) if (A$part[i] %in% part) (1 - pod_burr(Q*A$share[i]/A$n[i], Q0[part == A$part[i]][1], k[part == A$part[i]][1]))^A$n[i] else 1, 0))),
    by = scene][, 1 - miss] }
p_any <- function(gn, Q, N) 1 - prod(1 - p_scenes(gn, Q, N))
lab <- function(gn, N) { A <- arrangement(gn, N)[n > 0]; paste(sprintf("%s %d x %.0f%%", sub("Hite", "", A$part), A$n, 100*A$share/A$n), collapse = ", ") }

det <- rbindlist(lapply(names(GEOMS), function(gn) rbindlist(lapply(if (gn == "point") setdiff(SPLITS, 2) else SPLITS, function(N)
  rbindlist(lapply(TOTALS, function(Q) { p <- p_scenes(gn, Q, N)
    data.table(geometry = gn, total_kg_hr = Q, n_sources = N, arrangement = lab(gn, N), n_scenes = length(p), p_best_scene = round(max(p), 3),
               expected_detections = round(sum(p), 3), p_at_least_one = round(1 - prod(1 - p), 3)) }))))))
setorder(det, geometry, total_kg_hr, n_sources); fwrite(det, file.path(OUT, "methane_cm_detectability.csv"))
hidden <- rbindlist(lapply(names(GEOMS), function(gn) rbindlist(lapply(if (gn == "point") setdiff(SPLITS, 2) else SPLITS, function(N) {
  f <- function(P) uniroot(function(Q) p_any(gn, Q, N) - P, c(1, 1e6))$root
  data.table(geometry = gn, n_sources = N, arrangement = lab(gn, N), rate_50pct_chance_kg_hr = round(f(0.5)), rate_95pct_chance_kg_hr = round(f(0.95))) }))))
fwrite(hidden, file.path(OUT, "methane_cm_max_hidden_rate.csv"))

u <- scenes[geometry == "split" & is.finite(Q0)]
cat(sprintf("\nHite (split): %d scenes cover a part, %d with a POD (%s)\n", uniqueN(scenes[geometry == "split"]$scene), uniqueN(u$scene),
            paste(names(table(u[!duplicated(scene)]$instrument)), table(u[!duplicated(scene)]$instrument), collapse = ", ")))
print(scenes[geometry == "split" & part == "HiteMain", .(date, instrument, cloud_pct, pod10 = round(pod10), pod50 = round(pod50), pod90 = round(pod90), k = round(k, 2), pod10_err_pct)])
cat("\nChance that the record contains at least one detection:\n"); print(det, nrows = 100)
cat("\nTotal rate (kg/h) at which the record had a 50% / 95% chance of at least one detection:\n"); print(hidden)
g <- function(gn, Q, N) det[geometry == gn & total_kg_hr == Q & n_sources == N]$p_at_least_one
record("methane_detectability", n_scenes_pod = uniqueN(u$scene), split_p_any_600_concentrated = g("split", 600, 1), split_p_any_600_area2 = g("split", 600, 2),
       split_p_any_600_n12 = g("split", 600, 12), point_p_any_600_n1 = g("point", 600, 1), point_p_any_600_n12 = g("point", 600, 12))
