# key_numbers.json: headline numbers written by each step and checked by scripts/99_vet.R
KEYFILE <- file.path(RESULTS, "key_numbers.json")
# Provenance of every record() call (review, 28 Dec 2026): results/key_provenance.json holds, per section and producing
# script, the keys written, the time, the code that wrote them as content hashes (script_blob: git hash-object of the script
# file; r_tree: git tree hash of R/ at HEAD; code_dirty: whether R/ or scripts/ had uncommitted changes), the run id
# (RUN_ID, set by run_all.sh; otherwise "adhoc-<time>-<pid>") and md5 hashes of the main processed inputs. scripts/99_vet.R
# uses it to mark keys as stale (inputs changed since, or not written in the current run).
PROVFILE <- file.path(RESULTS, "key_provenance.json")
PROV_INPUTS <- c("ccnd_5min_h2s.csv.gz", "ccnd_5min_gases.csv.gz", "ccnd_5min_wind.csv.gz", "birch_1min.csv.gz", "den_hourly.csv.gz", "ccnd_native_5min.csv.gz")
input_hashes <- function() { f <- file.path(PROCESSED, PROV_INPUTS); f <- f[file.exists(f)]; as.list(setNames(unname(tools::md5sum(f)), basename(f))) }
.PROV <- new.env()
prov_now <- function() { if (is.null(.PROV$p)) { g <- function(a) tryCatch(suppressWarnings(system2("git", c("-C", REPO, a), stdout = TRUE, stderr = FALSE)), error = function(e) character())
    sc <- sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])
    if (is.na(sc)) { of <- unlist(lapply(sys.frames(), function(f) f$ofile)); if (length(of)) sc <- of[length(of)] }   # run with source()
    .PROV$p <- list(script = if (is.na(sc)) "interactive" else basename(sc),
      script_blob = if (is.na(sc)) NA_character_ else g(c("hash-object", normalizePath(sc)))[1], r_tree = g(c("rev-parse", "HEAD:R"))[1],
      code_dirty = length(g(c("status", "--porcelain", "--untracked-files=no", "--", "R", "scripts"))) > 0,
      run_id = Sys.getenv("RUN_ID", sprintf("adhoc-%s-%d", format(Sys.time(), "%Y%m%dT%H%M%S"), Sys.getpid())), inputs = input_hashes()) }
  .PROV$p }
# key files are shared by every step: steps that run at the same time take a lock (a directory, created atomically) for the
# read-merge-write, and each file is written to a temporary name and then renamed, so no reader sees half a file
with_key_lock <- function(expr) {
  L <- paste0(KEYFILE, ".lock"); t0 <- Sys.time()
  while (!dir.create(L, showWarnings = FALSE)) {
    if (difftime(Sys.time(), t0, units = "secs") > 600) stop("key lock held for 10 min: ", L, " (remove it if no step is running)")
    Sys.sleep(0.2) }
  on.exit(unlink(L, recursive = TRUE), add = TRUE); force(expr) }
write_json_atomic <- function(x, file, ...) { tmp <- paste0(file, ".tmp", Sys.getpid()); jsonlite::write_json(x, tmp, ...); stopifnot(file.rename(tmp, file)) }
record <- function(section, ...) with_key_lock({
  d <- if (file.exists(KEYFILE)) jsonlite::read_json(KEYFILE, simplifyVector = TRUE) else list()
  kv <- list(...); if (is.null(d[[section]])) d[[section]] <- list()
  for (k in names(kv)) d[[section]][[k]] <- kv[[k]]
  write_json_atomic(d, KEYFILE, auto_unbox = TRUE, digits = 6, pretty = TRUE)
  pv <- if (file.exists(PROVFILE)) jsonlite::read_json(PROVFILE) else list(); p <- prov_now()
  old <- pv[[section]][[p$script]]; keys <- union(if (!is.null(old) && identical(old$run_id, p$run_id)) unlist(old$keys) else character(), names(kv))
  pv[[section]][[p$script]] <- c(p[c("script_blob", "r_tree", "code_dirty", "run_id")], list(time = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), keys = as.list(keys), inputs = p$inputs))
  write_json_atomic(pv, PROVFILE, auto_unbox = TRUE, pretty = TRUE)
})
load_keys <- function() if (file.exists(KEYFILE)) jsonlite::read_json(KEYFILE, simplifyVector = TRUE) else list()
# write a table with POSIXct columns as MST "YYYY-MM-DD HH:MM:SS" text
wcsv <- function(d, file) {
  d <- as.data.table(copy(d))
  for (k in names(d)) if (inherits(d[[k]], "POSIXct")) set(d, j = k, value = format(d[[k]], "%Y-%m-%d %H:%M:%S", tz = TZ_MST))
  fwrite(d, file)
}
