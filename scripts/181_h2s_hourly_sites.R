# Step 181: the hourly H2S series of step 131, written out for the website (coordinator request, 28 Dec 2026).
# Exactly step 131's input: panel and native series after apply_conc_exclusions(), then
# hourly_h2s(P, N, SITE_LIST, min(P$t) - 1, max(P$t)) (R/hourly.R). Per site and clock hour:
#   src "native"             mean of the native 5-min values in the clock hour (2024-2025), n = number of valid values (of 12)
#   src "published hour-end" the published value at the end of the hour (itself the trailing 1-h mean), n = NA; used for every
#                            site-hour without a native row. hourly_native() returns a row for every hour of 2024-2025 (n = 0 and
#                            x = NA when no value is valid), so in practice this is the hours before the native file starts only;
#                            native-period hours with no valid native value are dropped (x not finite), as in step 131
# No completeness filter here: step 131 keeps rows with n >= 9 or n = NA; users apply the same rule.
# x is the concentration before the instrument gain (ppb, 3 decimals). hb = hour beginning, MST, "YYYY-MM-DD HH:MM".
# Output: results/health_benchmarks/h2s_hourly_sites.csv.gz (columns hb, site, n, x, src).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "health_benchmarks"); dir.create(OUT, showWarnings = FALSE)
P <- apply_conc_exclusions(load_panel()); N <- load_native(); N$h2s <- apply_conc_exclusions(list(t = N$t, h2s = N$h2s))$h2s
HN <- hourly_h2s(P, N, SITE_LIST, min(P$t) - 1, max(P$t))
stopifnot(!anyDuplicated(HN[, .(site, hb)]))
HN <- HN[is.finite(x)]
nat0 <- min(HN[src == "native"]$hb)
cat(sprintf("rows %d; native %d; published hour-end %d (of which %d inside the native period)\n", nrow(HN), HN[src == "native", .N],
  HN[src != "native", .N], HN[src != "native" & hb >= nat0, .N]))
print(HN[, .(rows = .N, first = min(hb), last = max(hb)), by = .(site, src)][order(site, src)][, `:=`(first = format(.POSIXct(first, tz = TZ_MST), "%Y-%m-%d %H:%M"), last = format(.POSIXct(last, tz = TZ_MST), "%Y-%m-%d %H:%M"))][])
W <- HN[order(site, hb), .(hb = format(.POSIXct(hb, tz = TZ_MST), "%Y-%m-%d %H:%M"), site, n, x = round(x, 3), src)]
fwrite(W, file.path(OUT, "h2s_hourly_sites.csv.gz"))
