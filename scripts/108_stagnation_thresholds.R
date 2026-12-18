# Step 108: is the stagnation result (step 106) robust to the wind-speed threshold, and to the instrument?
# (owner's review, 18 Dec 2026). Uses step 106's hourly frame (cached by 106 in data/interim; 106 is rerun if absent).
# Regime is recomputed for thresholds 0.5, 0.8 (step 68/106 definition), 1.0 and 1.5 m/s: stagnation = hourly vector-mean
# regional wind < threshold; variable = >= threshold but circular SD > 45 deg; missing wind; transport = the rest.
# Metrics as step 106 (share of hours, cumulative enhancement, top 5% and top 1% hours, each site's own ranking), per site
# and pooled. Instrument subset: CCND has no FEM/FRM H2S monitor (no federal reference or equivalent method exists for
# ambient H2S); the closest to reference grade are the Teledyne T101 analyzers (R/config.R T101_SITES: CM1, CM2, CM6, CM7,
# CM8, CM10 from 2025; CM6 excluded from every estimate) and the CDPHE Birch St T101. The T101 pool is CM1, CM2, CM7, CM8,
# CM10; the original-sensor pool is CM3, CM4, CM5. Periods: 2025 and Apr-Dec 2025 (Q1 2025 has no night wind, step 104).
# Output: results/community_burden/stagnation_thresholds_by_site.csv, stagnation_thresholds_pooled.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "community_burden"); f <- file.path(INTERIM, "s106_hourly_frame.rds")
if (!file.exists(f)) system2("Rscript", file.path(.repo, "scripts", "106_stagnation_by_site.R"))
H <- readRDS(f)
met <- function(d) { k <- d$regime == "stagnation"; data.table(hours = nrow(d), share_of_hours = mean(k), share_of_enh = sum(d$enh0[k])/sum(d$enh0),
  share_of_top5 = sum(k & d$top5)/sum(d$top5), share_of_top1 = sum(k & d$top1)/sum(d$top1), share_missing_wind = mean(d$regime == "missing wind")) }
W <- list("all hours" = function(d) rep(TRUE, nrow(d)), "night" = function(d) !d$day)
POOL <- list("8 primary sites" = setdiff(SITE_LIST, c("CM6", "CM9")), "T101 sites (CM1, CM2, CM7, CM8, CM10)" = c("CM1", "CM2", "CM7", "CM8", "CM10"), "original sensors (CM3, CM4, CM5)" = c("CM3", "CM4", "CM5"))
S <- list(); N <- list()
for (th in c(0.5, 0.8, 1.0, 1.5)) {
  H[, regime := fifelse(!is.finite(ws), "missing wind", fifelse(ws < th, "stagnation", fifelse(is.finite(wsd) & wsd > 45, "variable", "transport")))]
  for (w in names(W)) { d <- H[W[[w]](H)]
    S[[length(S) + 1]] <- d[, met(.SD), by = .(site, period)][, `:=`(threshold_ms = th, window = w)]
    for (pn in names(POOL)) for (pp in c("2025", "Apr-Dec 2025")) N[[length(N) + 1]] <- met(d[site %in% POOL[[pn]] & period == pp])[, `:=`(pool = pn, period = pp, threshold_ms = th, window = w)] } }
S <- rbindlist(S); N <- rbindlist(N)
r6 <- fread(file.path(OUT, "stagnation_by_site.csv"))[window == "all hours" & regime == "stagnation"]
chk <- S[threshold_ms == 0.8 & window == "all hours"][r6, on = .(site, period)]; stopifnot(max(abs(chk$share_of_top5 - chk$i.share_of_top5)) < 2e-3); cat("threshold 0.8 reproduces step 106\n")
S[, instrument := fifelse(site == "BIRCH", "T101 (CDPHE)", fifelse(site %in% T101_SITES, "T101", "original sensor"))][site %in% c("CM6", "CM9"), instrument := paste(instrument, "(excluded)")]
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.double)]; d[, (k) := lapply(.SD, signif, 3), .SDcols = k]; d }
setcolorder(S, c("threshold_ms", "window", "site", "instrument", "period")); setcolorder(N, c("threshold_ms", "window", "pool", "period"))
fwrite(num(S), file.path(OUT, "stagnation_thresholds_by_site.csv")); fwrite(num(N), file.path(OUT, "stagnation_thresholds_pooled.csv"))
options(width = 220); print(num(N[period == "Apr-Dec 2025"])); print(dcast(num(S[window == "all hours" & period != "2025"]), site ~ threshold_ms, value.var = "share_of_top5"))
