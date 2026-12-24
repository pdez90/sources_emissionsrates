# Step 2: harmonize the extracted quarters through Q4 2025 (the study period; later quarters are left to step 61 so that a rebuild cannot change the panel) -> data/processed/ccnd_5min_{h2s,wind,gases}.csv.gz (MST, 5-min).
# The panel holds the study period only: quarter files through Q4 2025 (the grid ends 1 Jan 2026 00:00, the interval ending at
# midnight). Later quarters are still extracted here, for step 61 (Q1 2026), but are not merged into the panel: the Q1 2026 file
# also carries a value stamped 1 Jan 2026 00:00, and merging it changed the panel's last row (found by the 24 Dec 2026
# reproducibility run; the panel committed on 3 Nov 2026 was built before that file arrived).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
tags <- sort(sub("\\.done$", "", list.files(file.path(INTERIM, "ccnd_sheets"), "\\.done$")))
for (tag in tags) if (!file.exists(file.path(INTERIM, "ccnd_quarters", paste0(tag, ".rds")))) {
  t0 <- Sys.time(); quarter_frames(tag); cat(sprintf("%s: %.0fs\n", tag, as.numeric(Sys.time() - t0, units = "secs"))) }
PT <- tags[sapply(tags, function(g) quarter_of(g)["y"] <= 2025)]; cat("panel quarters:", length(PT), "of", length(tags), "extracted\n")
P <- build_panel(PT); save_panel(P)
cat("panel", dim(P$h2s), " H2S coverage by site:", round(colMeans(is.finite(P$h2s)), 2), "\n")
