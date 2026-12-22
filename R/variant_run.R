# Rerun other steps under sensitivity switches (R/config.R: H2S_AGG_MIN, EMIS_EVENT_EXCLUDE) without touching the committed results:
# results/ is copied to a temporary folder (EMIS_RESULTS), data/interim is mirrored by links except the files the steps rewrite
# (EMIS_INTERIM), the steps run there in order, and the folder is returned for reading. Used by steps 163-164.
run_variant <- function(tag, steps, env, own_interim = c("s106_hourly_frame.rds")) {
  root <- file.path(tempdir(), paste0("variant_", tag)); unlink(root, recursive = TRUE); dir.create(root, recursive = TRUE)
  res <- file.path(root, "results"); dir.create(res); file.copy(list.files(RESULTS, full.names = TRUE, all.files = FALSE), res, recursive = TRUE)
  itm <- file.path(root, "interim"); dir.create(itm)
  for (f in setdiff(list.files(INTERIM), own_interim)) file.symlink(file.path(INTERIM, f), file.path(itm, f))
  for (f in intersect(list.files(INTERIM), own_interim)) file.copy(file.path(INTERIM, f), itm)
  ev <- c(sprintf("EMIS_RESULTS=%s", res), sprintf("EMIS_INTERIM=%s", itm), env)
  for (s in steps) { t0 <- Sys.time(); lg <- file.path(root, paste0(s, ".log"))
    e <- system2("Rscript", file.path(REPO, "scripts", paste0(s, ".R")), env = ev, stdout = lg, stderr = lg)
    cat(sprintf("%s [%s]: exit %d, %.1f min\n", s, tag, e, as.numeric(difftime(Sys.time(), t0, units = "mins"))))
    if (e != 0) stop(sprintf("step %s failed under %s; log %s", s, tag, lg)) }
  res }
kn_of <- function(res) jsonlite::read_json(file.path(res, "key_numbers.json"), simplifyVector = TRUE)
