# Step 5: parse the native 5-min CCND workbooks (Onterris, 2024-2025) -> data/processed/ccnd_native_5min.csv.gz
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
W <- native_build(); cat("native 5-min rows", nrow(W), format(min(W$t)), "..", format(max(W$t)), "\n")
