# One-time setup: install the R packages the pipeline uses. The HRRR downloads (steps 93, 110, 179) also need Python with Herbie.
pkgs <- c("data.table", "R.utils", "readxl", "readr", "jsonlite", "caTools", "nnls", "curl", "dplyr", "fixest", "ggplot2", "ggrepel",
          "jpeg", "lubridate", "maptiles", "matrixStats", "openair", "openxlsx", "patchwork", "reticulate", "scales", "sf", "stringr",
          "terra", "tidycensus", "zoo")   # every non-base package used by scripts/, R/, suncor/, p66/ and car_methane/ (shiny_app/ has its own)
miss <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(miss)) install.packages(miss, repos = "https://cloud.r-project.org")
cat("R", R.version$major, ".", R.version$minor, " packages OK:", paste(pkgs, collapse = ", "), "\n")
