# Step 40: descriptive statistics of every pollutant measured by CCND (published 1-h and native 5-min), Birch Street
# (T101, 1-min) and the CDPHE mobile labs (1 Hz, study box).  Output: results/descriptive_*.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
P <- apply_conc_exclusions(load_panel(gases = TRUE))
D <- describe_panel(P); wcsv(D, file.path(RESULTS, "descriptive_ccnd_by_site_year.csv"))
yr <- as.integer(format(P$t, "%Y", tz = TZ_MST)); keys <- SPECIES_INFO$sp[SPECIES_INFO$sp %in% names(P)]
# network-wide summary by year (pooled over sites, 1-h values on the hour)
hourly <- as.integer(format(P$t, "%M", tz = TZ_MST)) == 0
NW <- rbindlist(lapply(keys, function(k) rbindlist(lapply(sort(unique(yr)), function(y) { v <- as.vector(P[[k]][yr == y & hourly, ]); v <- v[is.finite(v)]
  if (length(v) < 100) return(NULL)
  data.table(species = k, year = y, n_site_hours = length(v), sites = sum(colSums(is.finite(P[[k]][yr == y & hourly, , drop = FALSE])) > 100), mean = mean(v), median = median(v),
             p95 = unname(quantile(v, .95)), p99 = unname(quantile(v, .99)), max = max(v), frac_zero = mean(v == 0)) }))))
NW <- merge(NW, SPECIES_INFO[, .(species = sp, label, unit)], by = "species"); wcsv(NW, file.path(RESULTS, "descriptive_ccnd_network_by_year.csv")); print(NW[year == 2025])
wcsv(diurnal(P, keys, 2025), file.path(RESULTS, "descriptive_ccnd_diurnal_2025.csv"))
mo <- as.integer(format(P$t, "%m", tz = TZ_MST))
wcsv(rbindlist(lapply(keys, function(k) data.table(species = k, month = 1:12, mean = sapply(1:12, function(m) mean(P[[k]][yr == 2025 & mo == m, ], na.rm = TRUE))))),
     file.path(RESULTS, "descriptive_ccnd_monthly_2025.csv"))
C <- species_correlation(P, keys, 2025); wcsv(data.table(species = rownames(C), C), file.path(RESULTS, "descriptive_ccnd_correlation_2025.csv")); print(round(C, 2))
if (file.exists(file.path(PROCESSED, "ccnd_native_5min.csv.gz"))) {
  N <- apply_conc_exclusions(load_native()); wcsv(describe_panel(N, keys = intersect(c("h2s", "so2", "no2", "co"), names(N)), years = 2024:2025), file.path(RESULTS, "descriptive_ccnd_native5_by_site_year.csv")) }
b1 <- birch_load_1min(); b1[, q := paste0(format(t, "%Y", tz = TZ_MST), "Q", (as.integer(format(t, "%m", tz = TZ_MST)) - 1) %/% 3 + 1)]
B <- b1[is.finite(h2s), .(n_minutes = .N, mean = mean(h2s), median = median(h2s), p95 = quantile(h2s, .95), p99 = quantile(h2s, .99), max = max(h2s), frac_le0 = mean(h2s <= 0)), by = q]
wcsv(B, file.path(RESULTS, "descriptive_birch_h2s_by_quarter.csv")); print(B)
if (file.exists(RAW_MOBILE)) {
  M <- mobile_load(); DM <- describe_mobile(M); wcsv(DM, file.path(RESULTS, "descriptive_mobile_by_year.csv")); print(DM)
  # 200 m grid means in the study box (all years), for maps
  G <- M[in_bbox(Latitude, Longitude)][, .(gx = round((Longitude + 105)/0.0024), gy = round((Latitude - 39.76)/0.0018), h2s = Hydrogen_Sulfide_ppb, benz = Benzene_ppb, tol = Toluene_ppb, xyl = Xylene_ppb, d = as.Date(t))]
  G <- G[, .(lon = -105 + gx[1]*0.0024, lat = 39.76 + gy[1]*0.0018, n_seconds = .N, days = uniqueN(d), h2s = mean(h2s, na.rm = TRUE), benz = mean(benz, na.rm = TRUE),
             tol = mean(tol, na.rm = TRUE), xyl = mean(xyl, na.rm = TRUE)), by = .(gx, gy)][n_seconds >= 60]
  wcsv(G[, -c("gx", "gy")], file.path(RESULTS, "mobile_grid200m_means.csv"))
  record("descriptive", mobile_seconds_in_box = sum(DM$n_seconds[DM$species == "h2s"]), mobile_days_in_box = sum(DM$days[DM$species == "h2s"]))
} else message("mobile data not found (EMIS_RAW_MOBILE); skipping mobile statistics")
record("descriptive", ccnd_h2s_2025_network_mean = NW[species == "h2s" & year == 2025]$mean, ccnd_h2s_2025_network_p99 = NW[species == "h2s" & year == 2025]$p99)
