# Step 128: writes REPRODUCE.md (18 Dec 2026). For every script in scripts/ (numeric order), it lists:
#   - what the script does (its first comment line);
#   - its inputs, detected from the code: committed files, files a script downloads, and private files with their path and whom to ask;
#   - the R packages it loads;
#   - its runtime in the last full rerun (data/reference/step_runtimes.csv);
#   - the results/manuscript_numbers.md entries whose source names it.
# It then lists the steps that cannot yet be reproduced from the repo alone, and why.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
SC <- list.files(file.path(REPO, "scripts"), "^[0-9]+[a-z]?_.*\\.R$")
SC <- SC[order(as.numeric(sub("^([0-9]+).*", "\\1", SC)), SC)]
I <- function(pat, label, avail, private = FALSE, external = FALSE) list(pat = pat, label = label, avail = avail, private = private, external = external)
IN <- list(
  ccnd   = I("RAW_CCND|ccnd_network", "CCND quarterly workbooks, Q3 2021-Q4 2025 (`../ccnd_network`, EMIS_RAW_CCND)", "public: CCND program site, sensor-reports section; xlsx not committed, processed panels in data/processed", external = TRUE),
  native = I("RAW_NATIVE|ccnd_native_5min", "CCND native 5-min data 2024-2025 (`../ccnd_native_5min`, `data/processed/ccnd_native_5min.csv.gz`)", "private: request from Onterris (Antonios Tasoglou); Onterris asked that it stay out of the public repo", private = TRUE),
  birch  = I("RAW_BIRCH|cdphe_birch", "CDPHE MT GOAT Birch Street 1-s data (`../cdphe_birch_st_ADCO/mtgoat`)", "public: CDPHE air toxics repository; processed 1-min series committed", external = TRUE),
  den    = I("RAW_DEN|noaa_isd", "NOAA ISD Denver International 725650-03017 (`../noaa_isd`)", "public: NOAA ISD; processed hourly file committed", external = TRUE),
  mobile = I("RAW_MOBILE|MOBILE_RDATA|mobile_ext|mobile_passes|mobile_grid200m", "CDPHE mobile-lab 1 Hz record (`mobile.RData`; extended `mobile_ext.RData` via MOBILE_RDATA) and pass/grid files derived from it", "private: request from CDPHE (shared for this project); only aggregates committed", private = TRUE),
  night  = I("NIGHT_XLSX|NIGHT_PTR_DIR|cdphe_evening_deployments", "CDPHE evening and night deployments workbook and PTR files (`../cdphe_evening_deployments`)", "private: request from CDPHE (shared for this project)", private = TRUE),
  car    = I("CAR_1HZ_FILE", "AMMBEC car methane survey, Oct 2025 (`merged_1hz.csv`, CAR_1HZ_FILE), rebuilt by `car_methane/` from Methane_Raw_Data.zip", "private: raw car data (Methane_Raw_Data.zip, P. deSouza)", private = TRUE),
  tac    = I("RAW_TAC|TAC_Rpt", "CDPHE HB22-1244 TAC report CY2024 (`../docs/TAC_Rpt_Data_2024__1-1-2026.xlsx`)", "public: CDPHE; xlsx not committed, summary committed", external = TRUE),
  tri    = I("RAW_TRI", "EPA TRI extract (`~/Downloads/Suncor/TRI.csv`)", "public: EPA TRI", external = TRUE),
  nei    = I("RAW_NEI|nei2020_adams_denver", "NEI 2020 point inventory, Adams (08001) and Denver (08031) County rows of the FF10 nonEGU point file (`data/external/nei2020_adams_denver.csv`; EMIS_RAW_NEI overrides)", "public: EPA 2020 NEI (2020ha2 modeling platform, nonegu_2020NEI_POINT_20230128_stack_update_17apr2023_v2.csv); extract committed"),
  roads  = I("RAW_ROADS", "TIGER roads (`all_colorado_roads.RData`)", "public: Census TIGER; road points committed", external = TRUE),
  sat    = I("METHANE_CM_STAC_DIR|\"satellite\"", "Carbon Mapper STAC pages (`../satellite`)", "public: Carbon Mapper STAC API; scene cache committed", external = TRUE),
  suncor = I("SUNCOR_BASE|SUNCOR_RESULTS|SUNCOR_BRANCH_DIR", "Suncor fenceline-benzene results (SUNCOR_BASE / SUNCOR_RESULTS; suncor-import-fixes branch)", "public data (EPA WebFIRE, EIP copies); results produced by the suncor/ scripts", external = TRUE),
  tox    = I("TOX_OUTPUTS", "AirToxics_Colorado outputs (TOX_OUTPUTS)", "separate repository, read only", external = TRUE),
  aermod = I("AERMOD_FP|AERMOD_DIR", "AERMOD inputs and dated footprints (`data/aermod`)", "committed (see data/aermod/README.md)"),
  aerexe = I("AERMOD_EXE", "AERMOD v26135 executable (AERMOD_EXE)", "build from the EPA SCRAM source; not committed", external = TRUE),
  web    = I("\"https?://|download\\.file|curl_download", "files downloaded from a public web service at run time", "public (network needed)", external = TRUE),
  interim = I("data/interim|INTERIM|s106_hourly_frame|RECHECK_WORK", "`data/interim` files built by earlier steps", "rebuilt by the pipeline (not committed)"))
# functions in R/ that read an input: a script calling one inherits that input
FN <- list()
for (f in list.files(file.path(REPO, "R"), "\\.R$", full.names = TRUE)) {
  ex <- tryCatch(parse(f, keep.source = FALSE), error = function(e) expression())
  for (e in ex) if (is.call(e) && as.character(e[[1]]) %in% c("<-", "=") && is.name(e[[2]]) && is.call(e[[3]]) && identical(e[[3]][[1]], as.name("function"))) {
    b <- paste(deparse(e[[3]]), collapse = "\n"); h <- names(IN)[vapply(IN, function(z) grepl(z$pat, b, perl = TRUE), logical(1))]
    if (length(h)) FN[[as.character(e[[2]])]] <- h } }
RT <- fread(file.path(REPO, "data", "reference", "step_runtimes.csv"))
MN <- readLines(file.path(REPO, "results", "manuscript_numbers.md"))
tit <- grep("^\\*\\*.+\\*\\*.*source:", MN, value = TRUE)
tit_name <- sub("^\\*\\*(.+?)\\*\\*.*$", "\\1", tit)
rows <- list(); blockers <- list()
for (s in SC) {
  code <- readLines(file.path(REPO, "scripts", s), warn = FALSE); body <- paste(code[!grepl("^\\s*#", code)], collapse = "\n")
  stepno <- sub("^([0-9]+[a-z]?)_.*", "\\1", s); stem <- sub("\\.R$", "", s)
  what <- sub("^#\\s*", "", code[grepl("^#", code)][1]); if (is.na(what)) what <- ""
  what <- sub("^(Step|step) [0-9]+[a-z]?[:.]\\s*", "", what); if (nchar(what) > 160) what <- paste0(substr(what, 1, 157), "...")
  hit <- names(IN)[vapply(IN, function(z) grepl(z$pat, body, perl = TRUE), logical(1))]
  for (fn in names(FN)) if (grepl(paste0("(^|[^A-Za-z0-9._])", gsub(".", "\\\\.", fn, fixed = TRUE), "\\("), body, perl = TRUE)) hit <- union(hit, FN[[fn]])
  hit <- names(IN)[names(IN) %in% hit]
  pk <- sort(unique(unlist(regmatches(body, gregexpr("(?<=library\\()[A-Za-z0-9.]+", body, perl = TRUE)))))
  pk <- sort(union(union("data.table", pk), unique(sub("::$", "", unlist(regmatches(body, gregexpr("[A-Za-z][A-Za-z0-9.]+(?=::)", body, perl = TRUE)))))))
  rt <- RT[script == s]; rtxt <- if (nrow(rt)) { if (rt$exit[1] == 0) sprintf("%s min", rt$minutes[1]) else sprintf("failed (exit %d)", rt$exit[1]) } else "not run in the last full rerun"
  ent <- tit_name[grepl(paste0("scripts/", stem, "\\.R|\\(step ", as.integer(sub("[a-z]$", "", stepno)), "[),]"), tit)]
  rows[[s]] <- data.table(step = stepno, script = s, what = what,
    inputs = if (length(hit)) paste(vapply(hit, function(h) sprintf("%s [%s]", IN[[h]]$label, IN[[h]]$avail), ""), collapse = "; ") else "committed files only",
    packages = paste(pk, collapse = ", "), runtime = rtxt, n_entries = length(ent),
    entries = if (length(ent)) paste(head(ent, 6), collapse = "; ") else "")
  priv <- hit[vapply(hit, function(h) IN[[h]]$private, logical(1))]
  if (length(priv)) blockers[[s]] <- data.table(script = s, why = paste(vapply(priv, function(h) sprintf("needs %s (%s)", IN[[h]]$label, IN[[h]]$avail), ""), collapse = "; "))
}
R <- rbindlist(rows); B <- rbindlist(blockers)
fmt <- function(x) gsub("\\|", "/", x)
sess <- sessionInfo(); pkv <- sort(unique(unlist(strsplit(R$packages, ", "))))
pkv <- vapply(pkv, function(p) tryCatch(sprintf("%s %s", p, as.character(packageVersion(p))), error = function(e) sprintf("%s (not installed)", p)), "")
L <- c("# Reproducing the analysis",
  "",
  sprintf("Written by `scripts/128_reproduce_md.R` on %s from the scripts, `data/reference/step_runtimes.csv` and `results/manuscript_numbers.md`. Do not edit by hand.", format(Sys.Date())),
  "",
  "Data sources and their provenance: [DATA.md](DATA.md). AERMOD inputs, version and executable: [data/aermod/README.md](data/aermod/README.md).",
  "",
  "## Conventions",
  "",
  "- R first: every analysis script is in R unless a step needs a tool that has no maintained R equivalent. The remaining non-R code is listed under Environment; Python scripts are being ported to R one at a time, each kept until its R version reproduces the committed outputs.",
  "- Raw and licensed data stay out of git (CCND/Onterris 5-min data at Onterris's request, CDPHE workbooks and 1-Hz mobile records, the car raw data, the AERMOD executable); the repo holds code, small reference files and aggregated results.",
  "",
  "## Environment",
  "",
  sprintf("- R: %s on %s (%s).", R.version.string, sess$running, R.version$platform),
  sprintf("- R packages (versions installed when this file was written): %s.", paste(pkv, collapse = ", ")),
  "- `install_packages.R` installs the packages; paths to raw data are set in `R/config.R` and can be overridden with the EMIS_RAW_* and other variables named below.",
  "- Base maps in the map figures (steps 56, 64, 69, 161; `R/basemap.R`): OpenStreetMap standard tiles (tile.openstreetmap.org; map data \u00a9 OpenStreetMap contributors, ODbL, attribution printed on each map), fetched with the maptiles package on the first run, converted to light grey and stored as `data/external/basemap/<map>.tif` (not in git). Later runs reuse those files; delete one to fetch the tiles again, which may differ slightly if OpenStreetMap has changed.",
  "- AERMOD v26135 (step 127): compiled from the EPA SCRAM source; see data/aermod/README.md.",
  "- Phillips 66 fenceline analysis (`p66/`, on the p66-import branch): Python 3.11.18 with the versions pinned in `p66/requirements.txt` (numpy 2.4.6, scipy 1.17.1, pandas 3.1.2, openpyxl 3.1.5); order and runtimes in `p66/README.md`.",
  "- Car methane 1-Hz file (`merged_1hz.csv`, steps 71 and 130): rebuilt from the raw car data (Methane_Raw_Data.zip, private) by `car_methane/` (R; see car_methane/README.md, including how the rebuild differs from the original file).",
  "- Python steps still in the repo: `scripts/py/110_hrrr_hpbl_fetch.py` (HRRR download with Herbie; no maintained R equivalent), `p66/scripts/*.py` and `suncor/scripts/{01,09,14}*.py` (to be ported to R).",
  sprintf("- Runtimes: last full rerun, %s, on %s, with the default replicate counts.", RT$run_date[1], RT$machine[1]),
  "",
  "## Order",
  "",
  "`run_all.sh` runs the build steps (01-10) and the core steps. The steps after it run with `Rscript scripts/<step>.R`, in the numeric order below; `scripts/90_manuscript_numbers.R` runs last and rebuilds `results/manuscript_numbers.md`.",
  "",
  "| step | script | what | inputs [availability] | packages | runtime | manuscript_numbers.md entries |",
  "|---|---|---|---|---|---|---|",
  R[, sprintf("| %s | `%s` | %s | %s | %s | %s | %s |", step, script, fmt(what), fmt(inputs), packages, runtime,
              ifelse(n_entries == 0, "", sprintf("%d: %s%s", n_entries, fmt(entries), ifelse(n_entries > 6, "; ...", ""))))],
  "",
  "## Steps that cannot yet be reproduced from the repo alone",
  "",
  "These need private files that are not in the repo. Everything else runs from committed files, public downloads, or outputs of earlier steps.",
  "",
  "| script | why |", "|---|---|", B[, sprintf("| `%s` | %s |", script, fmt(why))],
  "",
  "Steps that were not part of the last full rerun, and why:",
  "",
  paste0("- ", readLines(file.path(REPO, "data", "reference", "step_runtimes_notes.txt"))))
writeLines(L, file.path(REPO, "REPRODUCE.md")); cat("REPRODUCE.md:", nrow(R), "steps,", nrow(B), "need private data\n")
