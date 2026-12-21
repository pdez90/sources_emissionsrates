# Carbon Mapper detectability at Hite (step 70; ported from satellite step 06).
# Every EMIT and Tanager scene carries Carbon Mapper's probability-of-detection summary (cm:pod): the point-source rate detected
# with 10, 50 and 90% probability under that scene's conditions (STAC property "pod"; no published curve form found). We fit a Burr curve
# POD(Q) = 1 - (1 + (Q/Q0)^k)^(-1.5): Q0 and k follow from the 50% and 90% rates, and the 10% rate is an independent check (it matches every scene).
CM_CACHE <- file.path(REPO, "data", "external", "carbonmapper", "hite_scenes.json")

pip <- function(x, y, m) { n <- nrow(m); j <- c(n, seq_len(n - 1)); xi <- m[, 1]; yi <- m[, 2]; xj <- m[j, 1]; yj <- m[j, 2]
  sum(((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)) %% 2 == 1 }
scene_contains <- function(g, lat, lon) { if (is.null(g)) return(FALSE)
  polys <- if (g$type == "Polygon") list(g$coordinates) else if (g$type == "MultiPolygon") g$coordinates else list()
  any(vapply(polys, function(p) pip(lon, lat, matrix(unlist(p[[1]]), ncol = 2, byrow = TRUE)), NA)) }
`%||%` <- function(a, b) if (is.null(a)) b else a

# One-time: keep the scenes (from the latest dated set of saved STAC pages, cm_stac_scenes_YYYYMMDD_off*.json, written by the
# satellite step 05) whose footprint contains any Hite point, with only the fields used here. Public data (Carbon Mapper STAC API).
cm_build_cache <- function(stac_dir, pts) {
  files <- sort(list.files(stac_dir, "^cm_stac_scenes_.*\\.json$", full.names = TRUE))
  if (!length(files)) stop("no saved STAC pages in ", stac_dir)
  day <- sub("^cm_stac_scenes_([0-9]+)_.*$", "\\1", basename(files)); files <- files[day == max(day)]
  feats <- unlist(lapply(files, function(f) jsonlite::fromJSON(f, simplifyVector = FALSE)$features), recursive = FALSE)
  keep <- Filter(function(f) any(vapply(seq_len(nrow(pts)), function(i) scene_contains(f$geometry, pts$lat[i], pts$lon[i]), NA)), feats)
  slim <- lapply(keep, function(f) { p <- f$properties
    list(type = "Feature", id = f$id, geometry = f$geometry,
         properties = list(datetime = p$datetime, `processing:datetime` = p[["processing:datetime"]] %||% NA,
                           instrument = p[["cm:scene:instrument"]] %||% unlist(p$instruments)[1],
                           cloud_pct = p[["cm:scene:cloud_cover_pct"]] %||% p[["eo:cloud_cover"]] %||% NA,
                           sensitivity_mode = p[["cm:sensitivity_mode"]] %||% NA, pod = p[["cm:pod"]] %||% NA)) })
  dir.create(dirname(CM_CACHE), recursive = TRUE, showWarnings = FALSE)
  jsonlite::write_json(list(type = "FeatureCollection", source = "Carbon Mapper public STAC API (methane scenes), saved pages of " , pages_date = max(day),
                            features = slim), CM_CACHE, auto_unbox = TRUE, digits = NA, null = "null", na = "null")
  length(slim)
}
# scenes containing (lat, lon), one row each, with the Burr fit
cm_scenes_at <- function(feats, lat, lon) {
  sc <- rbindlist(lapply(feats, function(f) { if (!scene_contains(f$geometry, lat, lon)) return(NULL); p <- f$properties; pod <- p$pod
    num <- function(x) if (is.null(x) || identical(x, NA)) NA_real_ else as.numeric(x)
    data.table(scene = f$id, instrument = p$instrument %||% NA_character_, date = as.Date(substr(p$datetime, 1, 10)), cloud_pct = num(p$cloud_pct),
               sensitivity_mode = as.character(p$sensitivity_mode %||% NA), pod10 = num(pod[["0.1"]]), pod50 = num(pod[["0.5"]]),
               pod90 = num(pod[["0.9"]]), processed = as.character(p[["processing:datetime"]] %||% NA)) }))
  if (!nrow(sc)) return(sc)
  setorder(sc, scene, -processed, na.last = TRUE); sc <- sc[!duplicated(scene)][order(date)]
  g <- function(P) (1 - P)^(-2/3) - 1
  sc[, k := log(g(0.9)/g(0.5))/log(pod90/pod50)][, Q0 := pod50/g(0.5)^(1/k)]
  sc[, pod10_err_pct := round(100*(Q0*g(0.1)^(1/k)/pod10 - 1), 1)][, processed := NULL][]
}
pod_burr <- function(Q, Q0, k) 1 - (1 + (Q/Q0)^k)^(-1.5)
