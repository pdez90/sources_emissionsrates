# Builds shiny_app/{data,public_data}/findings.rds: the aggregate tables behind the app's "Findings" page (no raw data).
# Run from the repo root:  Rscript shiny_app/prep_findings.R   (also sourced at the end of prep_app_data.R)
if (!exists("REPO")) { .repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), ".."))
  source(file.path(.repo, "R", "config.R")); src_files() }
rdf <- function(f) { p <- file.path(RESULTS, f); if (file.exists(p)) fread(p) else NULL }
F <- list(
  factorial   = rdf("instrument_gap/instrument_background_factorial.csv"),
  crossmodel  = rdf("osse/aermod_osse_harmonised_calibration.csv"),
  stability   = rdf("transport_plausibility/night_stability_evidence.csv"),
  budget      = rdf("campaign_objectives/campaign_budget_needed.csv"),
  objectives  = rdf("campaign_objectives/campaign_objectives_summary.csv"),
  methanethiol = rdf("night_mobile/night_methanethiol_episodes.csv"),
  satellite   = rdf("methane/satellite_nondetection_summary.csv"),
  audit       = rdf("mobile_audit/mobile_audit_summary.csv"),
  suncor_peak = rdf("suncor_peak/suncor_peak_inflation.csv"),
  averaging   = rdf("89_mobile_averaging_interval.csv"),
  built       = Sys.Date())
for (d in c("data", "public_data")) { o <- file.path(REPO, "shiny_app", d); dir.create(o, showWarnings = FALSE); saveRDS(F, file.path(o, "findings.rds"), compress = "xz") }
cat("findings.rds:", paste(names(F)[!vapply(F, is.null, TRUE)], collapse = ", "), "\n")
