# Parse the 2025 CCND sensor-triggered canister reports (PDF) -> processed/ccnd_canister_triggered_2025.csv. R port of 14_parse_trigger_canisters.py.
# Usage: Rscript 14_parse_trigger_canisters.R <folder with "CCND Trigger_CMx_YYYYMMDD*.pdf"> <output csv>. Needs pdftotext (poppler).
# Columns: site, date, trigger time (local), compound, triggered value (ppbv; '<' = non-detect -> blank), the value as printed.
A <- commandArgs(TRUE); stopifnot(length(A) == 2)
CMP <- c("butane", "isobutane", "isopentane", "n-pentane", "propane", "ethane", "benzene", "toluene", "ethylbenzene", "m,p-xylenes")
FS <- sort(list.files(A[1], "^CCND Trigger_.*\\.pdf$", full.names = TRUE), method = "radix"); stopifnot(length(FS) > 0)
one <- function(f) { L <- system2("pdftotext", c("-layout", shQuote(f), "-"), stdout = TRUE); t <- paste(L, collapse = "\n")
  id <- regmatches(basename(f), regexec("Trigger_(CM[0-9]+)_([0-9]{8})", basename(f)))[[1]]; stopifnot(length(id) == 3)
  tm <- regmatches(t, regexec("(?i)collection occurred at\\s+(\\d{1,2}:\\d{2})\\s*([ap])\\.?m", t, perl = TRUE))[[1]]; hhmm <- if (length(tm)) paste0(tm[2], tolower(tm[3])) else ""
  i <- regexpr("(?i)\\n\\s*1,2,3-trimethylbenzene\\s+526-73-8\\s+[<0-9]", t, perl = TRUE); if (i < 0) return(NULL)      # the sample table starts at this row
  t <- substring(t, i); j <- regexpr("ppbv = parts per billion", t, fixed = TRUE); if (j > 0) t <- substring(t, 1, j - 1)
  L <- trimws(strsplit(t, "\n|\f")[[1]]); hit <- lapply(L, function(s) CMP[vapply(CMP, function(k) startsWith(tolower(s), k) && grepl("^\\s+\\d", substring(s, nchar(k) + 1), perl = TRUE), NA)])
  k <- which(lengths(hit) > 0); if (!length(k)) return(NULL); val <- vapply(strsplit(L[k], "\\s{2,}", perl = TRUE), function(x) x[length(x)], "")
  cv <- gsub("(?<=\\d),(?=\\d{3})", "", val, perl = TRUE); num <- ifelse(grepl("^[0-9.]+", cv), sub("^([0-9.]+).*", "\\1", cv), "")   # "1,200" is 1200 (the Python version read 1; no value in the 2025 reports has a comma)
  data.frame(site = id[2], date = paste(substr(id[3], 1, 4), substr(id[3], 5, 6), substr(id[3], 7, 8), sep = "-"), trigger_time = hhmm, compound = unlist(hit[k]), ppb = num, raw = val) }
R <- do.call(rbind, lapply(FS, one)); q <- function(x) ifelse(grepl("[,\"]", x), paste0("\"", gsub("\"", "\"\"", x), "\""), x)
writeLines(c(paste(names(R), collapse = ","), do.call(paste, c(lapply(R, q), sep = ","))), A[2]); cat(nrow(R), "rows from", nrow(unique(R[c("site", "date")])), "reports\n")
