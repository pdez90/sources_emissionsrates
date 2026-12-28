# Step 159: the Suncor Method 325 benzene sampler record used by the main steps, rebuilt from suncor/results (owner's pre-submission review, 21 Dec 2026).
# Source: suncor/results/method325_benzene_samples_combined_webfire2026.csv (Suncor step 12 with M325_WITH_2026=1): the facility's own CEDRI reports on
#   WebFIRE for every period they cover (June 2022 - September 2026), the EIP download elsewhere (2018 - 2022), with EIP's averaging of a field blank into
#   the neighbouring sample undone where it can be detected (Suncor step 12). Writes data/reference/suncor_method325_samples.csv and recomputes the
#   sampler means in data/reference/suncor_method325_sampler_means.csv (previously relayed by the coordinator from the raw EIP download).
# Env: SUNCOR_M325_CSV (default: that file).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
library(data.table); REF <- file.path(REPO, "data", "reference")
C <- fread(envpath("SUNCOR_M325_CSV", file.path(REPO, "suncor", "results", "method325_benzene_samples_combined_webfire2026.csv"))); stopifnot(uniqueN(C$start) == 225); fwrite(C, file.path(REF, "suncor_method325_samples.csv"))
R <- C[SamplerType == "Regular Monitor" & skipped == "no" & is.finite(benz)]; old <- fread(file.path(REF, "suncor_method325_sampler_means.csv"), skip = 1)
M <- merge(old[, .(sampler, lat, lon, group)], R[, .(mean_2018_2026_ugm3 = round(mean(benz), 2), mean_2024_2025_ugm3 = round(mean(benz[year(as.IDate(start)) %in% 2024:2025]), 2)), by = .(sampler = SamplerName)], by = "sampler")
M <- M[order(as.integer(sub("FL", "", sampler))), .(sampler, lat, lon, mean_2018_2026_ugm3, mean_2024_2025_ugm3, group)]; stopifnot(nrow(M) == 16)
f <- file.path(REF, "suncor_method325_sampler_means.csv")
writeLines(c("# Suncor Commerce City Method 325 (two-week passive) benzene sampler coordinates and means, ug/m3. Coordinates from the EIP Method 325 download; means for 2018-2026 and 2024-2025 computed by scripts/159 from data/reference/suncor_method325_samples.csv (WebFIRE CEDRI reports June 2022 - September 2026, EIP download otherwise, field-blank averaging undone). Hotspot group FL6, FL7, FL8, FL10; low group FL1-FL5, FL9, FL13-FL15."), f)
fwrite(M, f, append = TRUE, col.names = TRUE); print(merge(M, old[, .(sampler, old_2018_2026 = mean_2018_2026_ugm3, old_2024_2025 = mean_2024_2025_ugm3)], by = "sampler"))
