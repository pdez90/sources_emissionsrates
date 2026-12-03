# Step 41: CDPHE mobile labs vs the fixed network.  Passes = contiguous mobile seconds within 300 m of a fixed site
# (gaps <= 60 s, >= 30 s).  Each pass mean is paired with the CCND published 1-h value centred on the pass and, for
# 2024-2025, the native 5-min mean over the pass +/- 5 min.  Birch Street (from Oct 2025) does not overlap the mobile
# record (to Jun 2025).  Output: results/mobile_passes.csv, mobile_vs_ccnd_*.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
if (!file.exists(RAW_MOBILE)) { message("mobile data not found (EMIS_RAW_MOBILE); skipping"); quit(save = "no") }
P <- load_panel(gases = TRUE); N <- if (file.exists(file.path(PROCESSED, "ccnd_native_5min.csv.gz"))) load_native() else NULL
M <- mobile_load(); PS <- mobile_passes(M); PS <- attach_fixed(PS, P, N)
wcsv(PS, file.path(RESULTS, "mobile_passes.csv"))
cat(sprintf("%d passes at %d sites, %s to %s\n", nrow(PS), uniqueN(PS$site), format(min(PS$t0)), format(max(PS$t1))))
CP <- compare_passes(PS); wcsv(CP, file.path(RESULTS, "mobile_vs_ccnd_passes.csv")); print(CP)
# per site: mobile pass-mean distribution vs CCND during the same passes and over the whole mobile period
S <- rbindlist(lapply(c("h2s", "benz", "tol", "xyl"), function(k) { if (is.null(P[[k]])) return(NULL)
  per <- P$t >= min(M$t) & P$t <= max(M$t)
  PS[is.finite(get(k)), .(species = k, passes = .N, mobile_mean = mean(get(k)), mobile_median = median(get(k)),
       ccnd_during_passes = mean(get(paste0("ccnd1h_", k)), na.rm = TRUE),
       ccnd_all_hours = if (site[1] %in% SITE_LIST) mean(P[[k]][per, site[1]], na.rm = TRUE) else NA_real_), by = site] }))
wcsv(S, file.path(RESULTS, "mobile_vs_ccnd_by_site.csv")); print(S)
h <- CP[species == "h2s" & fixed == "CCND published 1-h"]
record("mobile_compare", passes = nrow(PS), h2s_pairs = h$n_passes, h2s_spearman = h$spearman, h2s_mobile_median = h$mobile_median, h2s_ccnd_median = h$fixed_median)
