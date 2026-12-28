# Step 99: how much of the measured H2S exposure at each community monitor can be attributed to a source.
# Frame: step 68 (scripts/68_community_burden.R), reused as written: CCND CM1-CM10 for 2025 with CM8-scaled regional wind
# (CM8 Q1 2025 masked), Birch St for its whole record (Oct 2025 - Jun 2026) with Birch wind; hourly means; CCND values divided
# by the instrument gain; enhancement = value minus the centred 6-h rolling 10th percentile (q10_6h), floored at 0;
# modelled contributions = primary 2025 rates (Hite 20.7 area split, Suncor 7.32, asphalt 19.1 t/yr) x Gaussian footprint.
# CM6 and CM9 are reported but flagged: both are excluded from every estimate.
# Eligible hours, two definitions:
#   "ws>=0.8"   hourly vector-mean regional wind >= 0.8 m/s (the estimator's TRANSPORT_MIN_WS, as step 30)
#   "transport" step 68's transport regime: ws >= 0.8 and the circular SD of the 5-min directions within the hour <= 45 deg
#               (modelled contributions exist only in these hours; step 68 sets them to zero elsewhere)
# Per site, for all hours, daytime (08:00-18:00 MST, the step-68 burden split) and night (the rest):
#   share of hours eligible; share of cumulative concentration (sum of hourly ppb) and of cumulative enhancement in eligible
#   hours; share of the site's top 1% and top 5% hours (by hourly concentration, ranked over the whole period) that are eligible;
#   modelled Hite, Suncor (Suncor/Phillips 66: Phillips 66 reports no H2S, so the refinery source is Suncor alone, as everywhere
#   in this repo) and asphalt shares of the cumulative concentration (all hours) and of the eligible-hour enhancement;
#   the unattributed remainder = 1 - sum of the three (negative when the model exceeds the observation).
# Network summary: median over the primary sites (CM1, CM2, CM3, CM4, CM5, CM7, CM8, CM10) and the pooled sums over them.
# Sensitivity (end of script): pooled shares with hours lacking regional wind left out of the denominators.
# Outputs: results/community_burden/attributable_exposure_by_site.csv, attributable_exposure_network.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "community_burden")
# Q1_2025_DROP=1 (step 104 sensitivity): drop Jan-Mar 2025 at every CCND site (the Q1 2025 wind sheets have unusable
# timestamps); outputs go to results/q1_2025_check/ and the step-68 check is skipped. Default (unset): unchanged.
Q1DROP <- nzchar(Sys.getenv("Q1_2025_DROP")); OUTW <- if (Q1DROP) file.path(RESULTS, "q1_2025_check") else OUT
K <- jsonlite::fromJSON(file.path(RESULTS, "key_numbers.json"))$invert_2024_2025
QH <- K$hite_2025_transport; QS <- K$suncor_2025_transport; QA <- K$asphalt_2025_transport
P <- apply_conc_exclusions(load_panel()); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
# ---- step 68 frame: R/hourly.R hourly_frame() (true clock-hour means; code audit 27 Dec 2026, step 180) ----
N <- load_native(); N$h2s <- apply_conc_exclusions(list(t = N$t, h2s = N$h2s))$h2s
frame <- function(tt, sites, birch) { d <- hourly_frame(P, N, b5, tt, sites, birch, QH, QS, QA, TRANSPORT_MIN_WS)
  if (Q1DROP && !birch) d <- d[t > as.POSIXct("2025-04-01", tz = TZ_MST)]; d }
tA <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
tB <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-07-01 00:00:00", tz = TZ_MST), by = 300)
H <- rbind(frame(tA, SITE_LIST, FALSE)[, period := "2025"], frame(tB, "BIRCH", TRUE)[, period := "Oct 2025 - Jun 2026"])
H[, hr := as.integer(format(t - 1800, "%H", tz = TZ_MST))]
# check against the step-68 output (same frame): hours and modelled Hite mean per site
chk <- merge(H[, .(hours = .N, hite_mod_mean_ppb = signif(mean(hite), 4)), by = site], fread(file.path(OUT, "burden_attribution_by_site.csv"))[, .(site, hours, h68 = hite_mod_mean_ppb)], by = c("site", "hours"))
if (!Q1DROP) { stopifnot(nrow(chk) == uniqueN(H$site), all(abs(chk$hite_mod_mean_ppb - chk$h68) <= 1e-3*abs(chk$h68)))
  cat("step-68 frame reproduced (hours and modelled Hite mean at every site)\n") }
# ---- metrics ----
H[, `:=`(enh0 = pmax(enh, 0), el08 = is.finite(ws) & ws >= TRANSPORT_MIN_WS, eltr = regime == "transport", day = hr >= 8 & hr < 18)]
H[, `:=`(top1 = obs >= quantile(obs, .99), top5 = obs >= quantile(obs, .95)), by = site]
met <- function(d) { e <- d$enh0; e[!is.finite(e)] <- 0; o <- d$obs; tr <- d$eltr
  list(hours = nrow(d), mean_ppb = mean(o),
    pct_hours_eligible_ws08 = 100*mean(d$el08), pct_hours_eligible_transport = 100*mean(tr),
    pct_conc_in_eligible_ws08 = 100*sum(o[d$el08])/sum(o), pct_conc_in_eligible_transport = 100*sum(o[tr])/sum(o),
    pct_enh_in_eligible_ws08 = 100*sum(e[d$el08])/sum(e), pct_enh_in_eligible_transport = 100*sum(e[tr])/sum(e),
    pct_top1_eligible_ws08 = 100*mean(d$el08[d$top1]), pct_top1_eligible_transport = 100*mean(tr[d$top1]), n_top1 = sum(d$top1),
    pct_top5_eligible_ws08 = 100*mean(d$el08[d$top5]), pct_top5_eligible_transport = 100*mean(tr[d$top5]), n_top5 = sum(d$top5),
    hite_pct_of_conc = 100*sum(d$hite)/sum(o), suncor_pct_of_conc = 100*sum(d$suncor)/sum(o), asphalt_pct_of_conc = 100*sum(d$asphalt)/sum(o),
    unattributed_pct_of_conc = 100*(1 - (sum(d$hite) + sum(d$suncor) + sum(d$asphalt))/sum(o)),
    hite_pct_of_eligible_enh = 100*sum(d$hite)/sum(e[tr]), suncor_pct_of_eligible_enh = 100*sum(d$suncor)/sum(e[tr]), asphalt_pct_of_eligible_enh = 100*sum(d$asphalt)/sum(e[tr]),
    unattributed_pct_of_eligible_enh = 100*(1 - (sum(d$hite) + sum(d$suncor) + sum(d$asphalt))/sum(e[tr])),
    hite_pct_of_all_enh = 100*sum(d$hite)/sum(e), unattributed_pct_of_all_enh = 100*(1 - (sum(d$hite) + sum(d$suncor) + sum(d$asphalt))/sum(e))) }
PRIM <- setdiff(SITE_LIST, c("CM6", "CM9"))
S <- rbindlist(lapply(c("all hours", "daytime 08-18", "night"), function(w) { k <- if (w == "all hours") TRUE else if (w == "night") !H$day else H$day
  H[k, c(list(period = period[1]), met(.SD)), by = site][, `:=`(window = w, flag = fifelse(site %in% c("CM6", "CM9"), "excluded from every estimate", ""))] }))
setcolorder(S, c("site", "period", "window", "flag"))
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(S), file.path(OUTW, "attributable_exposure_by_site.csv"))
N <- rbindlist(lapply(c("all hours", "daytime 08-18", "night"), function(w) { k <- if (w == "all hours") TRUE else if (w == "night") !H$day else H$day
  pooled <- as.data.table(met(H[k & site %in% PRIM])); med <- S[window == w & site %in% PRIM, lapply(.SD, median), .SDcols = is.numeric]
  rbind(pooled[, summary := "pooled over the 8 primary CCND sites"], med[, summary := "median over the 8 primary CCND sites"], fill = TRUE)[, window := w] }), fill = TRUE)
setcolorder(N, c("summary", "window")); fwrite(num(N), file.path(OUTW, "attributable_exposure_network.csv"))
options(width = 250)
print(num(S[window == "all hours", .(site, period, flag, hours, mean_ppb, pct_hours_eligible_ws08, pct_hours_eligible_transport, pct_conc_in_eligible_transport, pct_enh_in_eligible_transport,
  pct_top1_eligible_transport, pct_top5_eligible_transport, hite_pct_of_conc, suncor_pct_of_conc, asphalt_pct_of_conc, unattributed_pct_of_conc, hite_pct_of_eligible_enh, unattributed_pct_of_eligible_enh)]))
print(num(N))
if (!Q1DROP) record("attributable_exposure", pooled_pct_conc_in_transport = N[summary %like% "pooled" & window == "all hours"]$pct_conc_in_eligible_transport,
       pooled_hite_pct_of_conc = N[summary %like% "pooled" & window == "all hours"]$hite_pct_of_conc, pooled_unattributed_pct_of_conc = N[summary %like% "pooled" & window == "all hours"]$unattributed_pct_of_conc)
# ---- sensitivity: hours without regional wind left out of the denominators ----
# Main shares keep hours with no regional wind (no footprint, so no modelled contribution) in every denominator; this
# repeats the pooled all-hours shares over the primary sites with those hours removed, so the text can quote both.
# Rule fixed before the result was seen in this script (27 Dec 2026 code audit; the value was first computed ad hoc).
NW <- H[site %in% PRIM & is.finite(ws)]; mw <- met(NW)
cat(sprintf("missing-wind hours dropped: %d of %d pooled hours (%.1f%% of concentration); Hite %.2f%% of concentration, transport-eligible share %.2f%%\n",
  H[site %in% PRIM & !is.finite(ws), .N], H[site %in% PRIM, .N], 100*H[site %in% PRIM & !is.finite(ws), sum(obs)]/H[site %in% PRIM, sum(obs)],
  mw$hite_pct_of_conc, mw$pct_conc_in_eligible_transport))
if (!Q1DROP) record("attributable_exposure", nowind_dropped_pct_hours = 100*H[site %in% PRIM, mean(!is.finite(ws))],
       nowind_dropped_pct_conc = 100*H[site %in% PRIM & !is.finite(ws), sum(obs)]/H[site %in% PRIM, sum(obs)],
       nowind_dropped_hite_pct_of_conc = mw$hite_pct_of_conc, nowind_dropped_pct_conc_in_transport = mw$pct_conc_in_eligible_transport)
