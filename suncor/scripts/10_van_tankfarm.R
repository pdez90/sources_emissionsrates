# CDPHE mobile labs (CAT/EMU, 1 Hz PTR-ToF-MS BTEX + H2S) near the Method 325 samplers: are benzene and other
# aromatics higher on roads beside the high south-fence samplers (FL6/7/8/10, south tank farm) than beside the low ones?
# Input ~/Downloads/Suncor/mobile.RData (df_out). Zones: within R m of a sampler group. Day-level medians avoid giving
# long parked periods too much weight.
suppressMessages(library(data.table))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); R_M <- 150
MOB <- Sys.getenv("MOBILE_RDATA", "~/Downloads/Suncor/mobile.RData"); e <- new.env(); load(MOB, e); M <- as.data.table(e$df_out); rm(e)
M <- M[is.finite(Latitude) & is.finite(Longitude) & Latitude > 39.78 & Latitude < 39.83 & Longitude > -104.98 & Longitude < -104.92]
S <- unique(fread(file.path(OUT, "method325_benzene_samples.csv"))[SamplerType == "Regular Monitor" & is.finite(lat), .(SamplerName, lat, lon)])
HIGH <- c("FL6", "FL7", "FL8", "FL10")
dist <- function(la, lo, a, b) sqrt(((la - a)*110540)^2 + ((lo - b)*111320*cos(39.8*pi/180))^2)
dmin <- function(set) { d <- rep(Inf, nrow(M)); for (i in which(S$SamplerName %in% set)) d <- pmin(d, dist(M$Latitude, M$Longitude, S$lat[i], S$lon[i])); d }
M[, d_high := dmin(HIGH)][, d_low := dmin(setdiff(S$SamplerName, HIGH))]
M[, zone := fifelse(d_high <= R_M, "near high samplers (south tank farm)", fifelse(d_low <= R_M, "near low samplers", "rest of survey area"))]
M[, hr := as.POSIXlt(date, tz = "Etc/GMT+7")$hour]
SP <- c("Benzene_ppb", "Toluene_ppb", "Xylene_ppb", "Trimethylbenzene_ppb", "Hydrogen_Sulfide_ppb")
Z <- M[, c(list(seconds = .N, days = uniqueN(day)), lapply(.SD, function(x) round(median(x, na.rm = TRUE), 3)),
           setNames(lapply(.SD, function(x) round(quantile(x, .95, na.rm = TRUE), 2)), paste0(SP, "_p95"))), by = zone, .SDcols = SP]
print(Z)
# paired by day: on days the van passed both zones, ratio of day medians (near high / near low)
DD <- M[zone != "rest of survey area", lapply(.SD, median, na.rm = TRUE), by = .(day, zone), .SDcols = SP]
W <- dcast(DD, day ~ zone, value.var = SP)
pr <- rbindlist(lapply(SP, function(s) { a <- W[[paste0(s, "_near high samplers (south tank farm)")]]; b <- W[[paste0(s, "_near low samplers")]]; k <- is.finite(a) & is.finite(b)
  data.table(species = s, paired_days = sum(k), median_diff_ppb = round(median(a[k] - b[k]), 3), share_days_high_gt_low = round(mean(a[k] > b[k]), 2),
             sign_test_p = if (sum(k) > 5) signif(binom.test(sum(a[k] > b[k]), sum(k))$p.value, 2) else NA_real_) }))
print(pr)
cat("survey period:", format(range(M$date)), " assets:", paste(unique(M$Asset), collapse = ","), "\n")
tg <- if (grepl("mobile_ext", MOB)) "_ext" else ""; fwrite(Z, file.path(OUT, paste0("van_tankfarm_zones", tg, ".csv"))); fwrite(pr, file.path(OUT, paste0("van_tankfarm_paired_days", tg, ".csv")))
