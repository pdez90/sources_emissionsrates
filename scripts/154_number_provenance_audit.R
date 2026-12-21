# Step 154: which numbers quoted in prose (website text, SI notes, README) have no source in key_numbers.json or results/manuscript_numbers.md?
# Owner's audit, 21 Dec 2026: key_numbers.json + manuscript_numbers.md must be the one version-controlled source for every number.
# Rule (fixed before running): a quoted number is "sourced" if some value in key_numbers.json or in a table cell of manuscript_numbers.md
#   rounds to it at the quoted precision, either as is or x100 (shares quoted as %). Years 2000-2030, ordinals of steps/sites (CM1-CM10,
#   "step NN"), dates, clock times and numbers inside code (not in quoted strings) are skipped. A match is evidence, not proof: the same
#   number can occur by coincidence, so short numbers (one significant digit) are reported separately as "ambiguous", and matches are split
#   by significant digits (with thousands of values in the pool, a 1-2 digit match says little; a 3+ digit match is good evidence).
# Env: PA_REF (git ref whose website files are audited; default origin/main). Output: results/provenance/unsourced_numbers.csv + summary.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
library(jsonlite); OUTP <- file.path(RESULTS, "provenance"); dir.create(OUTP, showWarnings = FALSE); REF <- envpath("PA_REF", "origin/main")
kn <- unlist(fromJSON(file.path(RESULTS, "key_numbers.json"), simplifyVector = FALSE)); kv <- suppressWarnings(as.numeric(kn)); kv <- kv[is.finite(kv)]
mn <- readLines(file.path(RESULTS, "manuscript_numbers.md")); mv <- suppressWarnings(as.numeric(unlist(regmatches(mn, gregexpr("-?[0-9]+\\.?[0-9]*(e-?[0-9]+)?", mn)))))
POOL <- unique(c(kv, mv[is.finite(mv)])); POOL <- c(POOL, POOL*100)
git_lines <- function(path) system2("git", c("-C", REPO, "show", paste0(REF, ":", path)), stdout = TRUE)
FILES <- c(sprintf("shiny_app/%s", c("site_pages.R", "app.R", "prep_findings.R", "prep_site.R", "prep_timeline.R", "investigate.R")), "README.md", "results/si/README_plume_table.md")
sourced <- function(tok) { v <- as.numeric(tok); d <- nchar(sub("^[^.]*\\.?", "", tok)); any(abs(round(POOL, d) - v) < 1e-9) }
out <- list()
for (f in FILES) { L <- tryCatch(git_lines(f), warning = function(w) character(0), error = function(e) character(0)); isR <- grepl("\\.R$", f)
  for (i in seq_along(L)) { s <- L[i]
    txt <- if (isR) paste(unlist(regmatches(s, gregexpr('"([^"\\\\]|\\\\.)*"', s))), collapse = " ") else s
    if (!nzchar(txt)) next
    txt <- gsub("\\b(CM|FL)[0-9]+\\b|\\b(step|steps|Step|Steps|Fig|Figure|Table|S)[ -]?[0-9]+[a-z]?\\b|\\b[0-9]{4}-[0-9]{2}(-[0-9]{2})?\\b|\\b[0-9]{1,2}:[0-9]{2}\\b|#[0-9A-Fa-f]{3,8}\\b|[0-9]+px\\b", " ", txt)
    tk <- unlist(regmatches(txt, gregexpr("(?<![A-Za-z0-9_.])[0-9]+(\\.[0-9]+)?(?![0-9A-Za-z_])", txt, perl = TRUE)))
    tk <- tk[!(as.numeric(tk) >= 2000 & as.numeric(tk) <= 2030 & !grepl("\\.", tk))]
    for (t in tk) { sig <- nchar(gsub("^0+|\\.", "", sub("0+$", "", t)))
      out[[length(out) + 1]] <- data.table(file = f, line = i, number = t, sig_digits = sig, sourced = sourced(t), ambiguous = sig <= 1 | as.numeric(t) %in% c(0:12, 24, 30, 50, 60, 100), context = substr(trimws(gsub("\\s+", " ", txt)), 1, 220)) } } }
A <- rbindlist(out); U <- A[sourced == FALSE & ambiguous == FALSE]
fwrite(U, file.path(OUTP, "unsourced_numbers.csv")); S <- A[, .(numbers = .N, sourced = sum(sourced), unsourced_clear = sum(!sourced & !ambiguous), unsourced_ambiguous = sum(!sourced & ambiguous), sourced_3plus_digits = sum(sourced & sig_digits >= 3), sourced_1_2_digits = sum(sourced & sig_digits <= 2)), by = file]
fwrite(S, file.path(OUTP, "summary.csv")); cat("audited ref", REF, "\n"); print(S); print(U[, .N, by = .(file, line)][order(file, line)], nrows = 300)
