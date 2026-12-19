# Step 133: what changed in results/manuscript_numbers.md between two commits (default: f6390f8, the last version pushed before
# the Dec 2026 corrections, and the working tree). Every markdown table is parsed; a row is keyed by its table title plus its
# non-numeric cells, and numeric cells are compared after parsing (commas removed). Also lists tables and key_numbers lines
# lines (key_numbers.json `section`: name = value; ...) that were added, removed or changed.
# Env: MN_OLD (git revision, default f6390f8), MN_NEW (git revision or "WORKTREE", default WORKTREE), MN_TOL (relative
# tolerance below which a numeric change is ignored, default 0.001).
# Output: results/manuscript_numbers_changes.md
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
OLD <- envpath("MN_OLD", "f6390f8"); NEW <- envpath("MN_NEW", "WORKTREE"); TOL <- as.numeric(envpath("MN_TOL", "0.001"))
rd <- function(rev) if (rev == "WORKTREE") readLines(file.path(REPO, "results", "manuscript_numbers.md")) else
  system2("git", c("-C", shQuote(REPO), "show", paste0(rev, ":results/manuscript_numbers.md")), stdout = TRUE)
num <- function(x) suppressWarnings(as.numeric(gsub("[, ]", "", x)))
parse_md <- function(L) {
  sec <- ""; title <- ""; rows <- list(); bul <- list(); i <- 1
  while (i <= length(L)) {
    l <- L[i]
    if (grepl("^## ", l)) sec <- sub("^## ", "", l)
    else if (grepl("^\\*\\*", l)) title <- sub("^\\*\\*([^*]+)\\*\\*.*", "\\1", l)
    else if (grepl("^key_numbers.json `[^`]+`: ", l)) {
      ks <- sub("^key_numbers.json `([^`]+)`: .*", "\\1", l); kv <- strsplit(sub("^key_numbers.json `[^`]+`: ", "", l), "; ", fixed = TRUE)[[1]]
      bul[[length(bul) + 1]] <- data.table(section = ks, name = sub(" = .*", "", kv), value = sub("^[^=]+ = ", "", kv)) }
    else if (grepl("^\\|", l) && i + 1 <= length(L) && grepl("^\\|[-| ]+\\|$", L[i + 1])) {
      hdr <- trimws(strsplit(sub("^\\|(.*)\\|$", "\\1", l), "|", fixed = TRUE)[[1]]); i <- i + 2
      while (i <= length(L) && grepl("^\\|", L[i])) {
        cel <- trimws(strsplit(sub("^\\|(.*)\\|$", "\\1", L[i]), "|", fixed = TRUE)[[1]]); length(cel) <- length(hdr)
        rows[[length(rows) + 1]] <- data.table(section = sec, table = title, col = hdr, cell = cel, r = i); i <- i + 1 }
      next }
    i <- i + 1 }
  R <- rbindlist(rows); R[, isnum := !is.na(num(cell)) | cell %in% c("", "NA")]
  # row key: the table's non-numeric cells; duplicate keys numbered in order
  R[, key := paste(cell[!isnum], collapse = " / "), by = .(table, r)]
  R[, k := frank(r, ties.method = "dense"), by = .(table, key)][, key := fifelse(k > 1, paste0(key, " #", k), key)]
  list(R = R, B = rbindlist(bul))
}
O <- parse_md(rd(OLD)); N <- parse_md(rd(NEW))
a <- O$R[isnum == TRUE, .(section, table, key, col, old = cell)]; b <- N$R[isnum == TRUE, .(section, table, key, col, new = cell)]
X <- merge(a, b, by = c("table", "key", "col"), all = TRUE, suffixes = c("_old", "_new"))
X[, `:=`(o = num(old), n = num(new))]
CH <- X[!is.na(old) & !is.na(new) & (xor(is.na(o), is.na(n)) | (!is.na(o) & abs(n - o) > TOL * pmax(abs(o), 1e-12)))]
tabs_o <- unique(O$R$table); tabs_n <- unique(N$R$table)
rows_o <- unique(O$R[, .(table, key)]); rows_n <- unique(N$R[, .(table, key)])
newrows <- rows_n[!rows_o, on = .(table, key)][table %in% tabs_o]; gone <- rows_o[!rows_n, on = .(table, key)][table %in% tabs_n]
KB <- merge(unique(O$B, by = c("section", "name")), unique(N$B, by = c("section", "name")), by = c("section", "name"), all = TRUE, suffixes = c("_old", "_new"))[is.na(value_old) | is.na(value_new) | value_old != value_new]
f <- function(x) gsub("\\|", "/", x)
L <- c("# Changes in manuscript_numbers.md", "",
  sprintf("Written by `scripts/133_manuscript_numbers_diff.R`: %s -> %s (relative tolerance %g). Rows are keyed by table title and their text cells; a row whose text changed shows as removed + added.", OLD, NEW, TOL), "",
  sprintf("- Tables: %d before, %d now; %d added, %d removed.", length(tabs_o), length(tabs_n), length(setdiff(tabs_n, tabs_o)), length(setdiff(tabs_o, tabs_n))),
  sprintf("- Changed numeric cells in tables present in both: %d (in %d rows of %d tables); rows added to existing tables: %d; rows removed: %d.",
          nrow(CH), uniqueN(CH[, .(table, key)]), uniqueN(CH$table), nrow(newrows), nrow(gone)), "",
  "## Changed values (old -> new), by table", "")
for (t in unique(CH$table)) {
  d <- CH[table == t]; L <- c(L, sprintf("**%s**", f(t)), "", "| row | changed (column: old -> new) |", "|---|---|",
    d[, .(s = paste(sprintf("%s: %s -> %s", col, old, new), collapse = "; ")), by = key][, sprintf("| %s | %s |", f(key), f(s))], "") }
L <- c(L, "## Tables added", "", paste0("- ", f(setdiff(tabs_n, tabs_o))), "", "## Tables removed", "", paste0("- ", f(setdiff(tabs_o, tabs_n))), "",
       "## Rows added to existing tables", "", if (nrow(newrows)) newrows[, sprintf("- %s: %s", f(table), f(key))] else "- none", "",
       "## Rows removed from existing tables", "", if (nrow(gone)) gone[, sprintf("- %s: %s", f(table), f(key))] else "- none", "",
       "## key_numbers.json values changed, added or removed (section / name)", "",
       if (nrow(KB)) KB[, sprintf("- %s / %s: %s -> %s", f(section), f(name), fifelse(is.na(value_old), "(new)", value_old), fifelse(is.na(value_new), "(removed)", value_new))] else "- none")
writeLines(L, file.path(RESULTS, "manuscript_numbers_changes.md"))
cat(sprintf("%d changed cells in %d tables; %d tables added, %d removed\n", nrow(CH), uniqueN(CH$table), length(setdiff(tabs_n, tabs_o)), length(setdiff(tabs_o, tabs_n))))
