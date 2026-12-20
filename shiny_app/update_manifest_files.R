# Refresh the "files" section of manifest.json (md5 checksums) for everything the deployed
# app needs at runtime: app.R, site_pages.R, investigate.R, public_data/*.rds and www/**. Only that block of
# the file is rewritten, so the package list and R version stay exactly as they are (the app
# needs no packages beyond those already listed; openair figures are pre-rendered PNGs).
# Run from shiny_app/ after the prep scripts:  Rscript update_manifest_files.R
f <- c("app.R", "site_pages.R", "investigate.R", sort(list.files("public_data", pattern = "\\.rds$", full.names = TRUE)),
       sort(list.files("www", recursive = TRUE, full.names = TRUE)))
md5 <- unname(tools::md5sum(f))
block <- paste0('  "files": {\n',
  paste0('    "', f, '": {\n      "checksum": "', md5, '"\n    }', collapse = ",\n"), "\n  },\n")
txt <- readChar("manifest.json", file.size("manifest.json"), useBytes = TRUE)
a <- regexpr('  "files": {', txt, fixed = TRUE); b <- regexpr('  "users":', txt, fixed = TRUE)
stopifnot(a > 0, b > a)
txt <- paste0(substr(txt, 1, a - 1), block, substr(txt, b, nchar(txt, type = "bytes")))
writeChar(txt, "manifest.json", eos = NULL, useBytes = TRUE)
if (!jsonlite::validate(txt)) stop("manifest.json is not valid JSON")
cat(length(f), "files listed in manifest.json\n")
