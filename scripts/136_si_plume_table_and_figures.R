# Step 136: Supporting Information table of every H2S plume event of 2025, with per-plume emission rates from several approaches,
# and the SI time-series, pollution-rose and plume-timing figures (owner's request, 20 Dec 2026).
# Events: step 43 (results/events_2025.csv, event_sites_2025.csv; ten community sites, CM8 H2S before 1 Apr 2025 masked); Q4 2025
#   with Birch Street as an eleventh site: step 20 (q4_2025_events.csv), a separate detection of the same months, NOT added to the
#   2025 count. There is no event list for Birch Street in 2026 (one site cannot be attributed by the network method).
# Times: the 5-min community values are trailing 1-h means, so a start can lag and a duration can be lengthened by up to ~1 h.
# Peak enhancement: as reported, and divided by the instrument gain (0.70 for RAMP, 1 for T101). The peak site is the site with the
#   largest gain-corrected peak. Wind: regional wind (CM8 x 1/0.37, trailing 1 h) at the peak. Regime of the event: step 43
#   (stagnation if the median wind over the event's sites < 0.8 m/s, or >= 6 sites for > 5 h). Hourly regime at the peak
#   (transport, variable, stagnation): step 106 frame. Boundary-layer height: HRRR at the peak site, mean of the analyses at the
#   start and end of the peak hour (as step 110).
#   Events with no regional wind at the peak of any site cannot be attributed; step 43 files them under "ambiguous" (or stagnation,
#   by duration and number of sites). They are shown here as "no wind data".
# Rates (kg/h; 1 kg/h = 8.76 t/yr): only for events attributed to Hite or to the refinery (Suncor), for that source alone, on
#   gain-corrected enhancements. Every rate has a status column: ok, or the reason why there is none.
#   centreline : peak of the hourly-smoothed series x Gaussian centreline factor, sites within 30 deg of the source axis with wind
#                >= 0.8 m/s, median over sites (the step 30 plume-conditioned method, extended to all of 2025).
#   peak_5min  : the single largest native 5-min enhancement in the event (looking back 1 h, because the published values are
#                trailing hours) at a site meeting the same conditions, x centreline factor (peak_based() in R/osse.R).
#   zeros_retained : sum(enhancement) / sum(modelled footprint) over the event's 5-min steps and the eight estimate sites (not CM6,
#                CM9), wind >= 0.8 m/s, footprint > 0.05 ppb per g/s, other sources < 0.3 of it; downwind sites without a plume are
#                kept (the primary annual estimator's rule, applied to one event; pooled over sites). At least 3 site-steps.
#   aermod     : as zeros_retained, hourly, with the dated AERMOD footprints of step 127 (CM8 met).
#   joint_fit  : non-negative least squares for Hite, Suncor and the asphalt plants together, all ten sites, the event's steps (the
#                model of the annual joint fit, unbinned). A rate of 0 means the fit gave the plume to another source.
#   The puff model (step 114) has no results yet, so it has no column.
#   All of these are conditional on a plume being seen and attributed, so they are biased high as annual rates (the zeros kept within
#   an event do not undo that); one event is uncertain by about an order of magnitude. Only the annual zeros-retained estimate, over
#   all downwind hours, is comparable with an inventory.
# Outputs: results/si/ (table_S_plumes_2025.csv/.xlsx, plume_summary.csv, plume_rate_summary.csv, README_plume_table.md, figS_*.png).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
suppressPackageStartupMessages({ library(ggplot2) })
OUT <- file.path(RESULTS, "si"); dir.create(OUT, showWarnings = FALSE)
pt <- function(x) as.POSIXct(x, tz = TZ_MST)
rdt <- function(f, cols) { d <- fread(file.path(RESULTS, f), colClasses = list(character = cols)); for (k in cols) set(d, j = k, value = pt(d[[k]])); stopifnot(!anyNA(d[[cols[1]]])); d }
EV <- rdt("events_2025.csv", c("t0", "t1")); SR <- rdt("event_sites_2025.csv", "tpeak")
tt <- seq(pt("2025-01-01 00:05:00"), pt("2026-01-01 00:00:00"), by = 300)
P <- load_panel(gases = TRUE); ip <- match(as.numeric(tt), as.numeric(P$t)); M <- P$h2s[ip, SITE_LIST]
M[tt < pt("2025-04-01"), "CM8"] <- NA                                # as step 43
E <- enhancement(M); G <- sapply(SITE_LIST, function(s) site_gain(s, tt)); Eg <- E/G
W <- regional_wind(P, tt); ws <- sqrt(W$U^2 + W$V^2); wf <- wind_from(W$U, W$V); hr <- mst_hour(tt)
FP <- footprints(SITE_LIST, W$U, W$V, hr, t = tt)

# ---------------- event table ----------------
SR[, gain := mapply(function(s, t) site_gain(s, .POSIXct(t, tz = TZ_MST)), site, as.numeric(tpeak))][, peak_gc := dh2s/gain]
stopifnot(nrow(SR[, .N, by = .(ev, site)]) == nrow(SR), all(SR$ev %in% EV$ev))
# step 43 writes no row for a site whose peak has no regional wind: take the peak from the same enhancement series
AL <- EV[, .(site = strsplit(sites, ",")[[1]]), by = .(ev, t0, t1)][!paste(ev, site) %in% paste(SR$ev, SR$site)]
ADD <- rbindlist(lapply(seq_len(nrow(AL)), function(r) { i <- which(tt >= AL$t0[r] & tt <= AL$t1[r]); j <- i[which.max(E[i, AL$site[r]])]; data.table(ev = AL$ev[r], site = AL$site[r], tpeak = tt[j], dh2s = E[j, AL$site[r]]) }))
SRw <- SR; SR <- rbind(SR, ADD, fill = TRUE)
SR[, gain := mapply(function(s, t) site_gain(s, .POSIXct(t, tz = TZ_MST)), site, as.numeric(tpeak))][, peak_gc := dh2s/gain]
chk <- merge(EV[, .(ev, nsites, maxdh2s)], SR[, .(n = .N, mx = max(dh2s)), by = ev], by = "ev"); stopifnot(nrow(chk) == nrow(EV), chk$n == chk$nsites, abs(chk$mx - chk$maxdh2s) < 0.02)
cat("site peaks without wind, taken from the series:", nrow(ADD), "\n")
EXB <- function(site, t) Reduce(`|`, lapply(CONC_EXCLUDE, function(x) site == x$site & t > pt(x$from) & t <= pt(x$to)))
SR[, excluded_sensor := EXB(site, tpeak)]
PK <- SR[order(ev, -peak_gc), .(peak_site = site[1], peak_time = tpeak[1], peak_ppb_reported = dh2s[1], peak_ppb = peak_gc[1], peak_instrument = fifelse(gain[1] == 1, "T101", "RAMP"),
  only_excluded_sensor = all(excluded_sensor), only_ramp = all(gain < 1)), by = ev]
T <- merge(EV, PK, by = "ev"); k <- match(as.numeric(T$peak_time), as.numeric(tt)); stopifnot(!anyNA(k))
T[, `:=`(duration_min = as.numeric(difftime(t1, t0, units = "mins")) + 5, wind_ms = ws[k], wind_from_deg = wf[k], start_hour = as.integer(format(t0 - 300, "%H", tz = TZ_MST)), month = as.integer(format(t0 - 300, "%m", tz = TZ_MST)))]
T[, day_night := fifelse(start_hour >= 8 & start_hour < 18, "day", "night")]
noW <- EV[!ev %in% SRw$ev]$ev
T[, attribution := fcase(ev %in% noW, "no wind data", final == "Refinery", "refinery (Suncor)", final == "other/local", "other", default = final)]
T[, attribution_probability := fcase(ev %in% noW, NA_real_, final == "Hite", p_Hite_comb, final == "Refinery", p_Ref_comb, final == "other/local", p_other, default = NA_real_)]
F6 <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025"]
hpk <- floor((as.numeric(T$peak_time) - 1)/3600)
T[, hourly_regime_at_peak := F6$regime[match(paste(peak_site, hpk), paste(F6$site, floor((as.numeric(F6$t) - 1)/3600)))]]
HP <- fread(file.path(PROCESSED, "hrrr_hpbl_2025_sites.csv.gz"))[is.finite(hpbl_m)][, h := floor(as.numeric(as.POSIXct(hour_utc, tz = "UTC"))/3600)]; kh <- paste(HP$site, HP$h)
T[, boundary_layer_m := { x <- rowMeans(cbind(HP$hpbl_m[match(paste(peak_site, hpk), kh)], HP$hpbl_m[match(paste(peak_site, hpk + 1), kh)]), na.rm = TRUE); fifelse(is.nan(x), NA_real_, x) }]
# overlap with the Q4 2025 (Birch) events behind the published plume-conditioned rates of step 30
PCQ <- rbind(fread(file.path(RESULTS, "q4_2025_plume_conditioned_Hite.csv"))[, src := "Hite"], fread(file.path(RESULTS, "q4_2025_plume_conditioned_Refinery.csv"))[, src := "Refinery"])
Q4 <- rdt("q4_2025_events.csv", c("t0", "t1")); Q4U <- merge(Q4, unique(PCQ[, .(ev, src)]), by = "ev")
T[, in_plume_conditioned_estimate := mapply(function(a, b, f) any(Q4U$src == f & Q4U$t0 <= b & Q4U$t1 >= a), t0, t1, final)]

# ---------------- rates per plume ----------------
AE <- fread(AERMOD_FP)[met == "CM8" & year == 2025 & group %in% c("HMAIN", "HNORTH", "SUNCOR")]
d8 <- sprintf("%08d", as.integer(AE$date_mst_hour_ending))
AE[, he := as.numeric(as.POSIXct(paste0("20", substr(d8, 1, 6)), format = "%Y%m%d", tz = TZ_MST))/3600 + as.integer(substr(d8, 7, 8))]
AW <- dcast(AE, he + site ~ group, value.var = "conc_ug_m3_per_gps"); AW[, `:=`(Hite = PPB_PER_UGM3*(HITE_SPLIT$HiteMain*HMAIN + HITE_SPLIT$HiteNorth*HNORTH), Suncor = PPB_PER_UGM3*SUNCOR)]
ka <- paste(AW$site, AW$he); ESTS <- setdiff(SITE_LIST, c("CM6", "CM9")); htt <- ceiling(as.numeric(tt)/3600)
N5 <- load_native(); N5 <- enhancement(N5$h2s[match(as.numeric(tt), as.numeric(N5$t)), SITE_LIST]); N5[tt < pt("2025-04-01"), "CM8"] <- NA
kgh <- TPY_PER_GS*1000/8760
rate1 <- function(e, a, b, f) {
  tg <- if (f == "Hite") "Hite" else "Suncor"; i <- which(tt >= a & tt <= b); out <- list(ev = e); cand <- if (f == "Hite") c("HiteMain", "HiteNorth") else "Suncor"
  d <- SR[ev == e & is.finite(wspd)]; q <- c(); best <- NULL; ang <- apply(as.matrix(d[, paste0("dang_", cand), with = FALSE]), 1, min)
  for (r in which(ang <= 30 & d$wspd >= TRANSPORT_MIN_WS)) { c <- cand[which.min(unlist(d[r, paste0("dang_", cand), with = FALSE]))]; s <- d$site[r]
    dist <- bearing(site_ll(s, d$tpeak[r])[1, ], SOURCES[[c]][1:2])["dist"]
    q <- c(q, d$peak_gc[r]*centerline_factor(dist, d$wspd[r], mst_hour(d$tpeak[r]), H = SOURCES[[c]][3])*kgh)
    k <- which(tt >= a - 3600 & tt <= b); x <- N5[k, s]; if (any(is.finite(x))) { j <- k[which.max(x)]; dc <- N5[j, s]/site_gain(s, tt[j])
      if (is.null(best) || dc > best$dc) best <- list(dc = dc, q = dc*centerline_factor(dist, d$wspd[r], mst_hour(tt[j]), H = SOURCES[[c]][3])*kgh) } }
  why <- if (!nrow(d)) "no_wind" else if (!any(d$wspd >= TRANSPORT_MIN_WS)) "wind_below_0.8" else "no_plume_site_within_30deg"
  out$centreline <- if (length(q)) median(q) else NA_real_; out$centreline_status <- if (length(q)) "ok" else why
  out$peak_5min <- if (!is.null(best)) best$q else NA_real_; out$peak_5min_status <- if (!is.null(best)) "ok" else if (length(q)) "no_native_5min_data" else why
  so <- sp <- 0; n <- 0; ha <- pa <- 0; na <- 0; X <- list(); dw <- fpany <- FALSE
  for (s in SITE_LIST) { F <- FP[[s]]; pr <- F[[tg]][i]; oth <- Reduce(`+`, F[setdiff(names(F), tg)])[i]; o <- Eg[i, s]; ok <- is.finite(o) & is.finite(pr) & ws[i] >= TRANSPORT_MIN_WS
    if (any(ok)) X[[s]] <- cbind(o = o[ok], Hite = F$Hite[i][ok], Suncor = F$Suncor[i][ok], Asphalt = F$Asphalt[i][ok])
    if (s %in% ESTS) { if (any(ok & pr > 0.05)) dw <- TRUE; m <- ok & pr > 0.05 & oth < 0.3*pr; so <- so + sum(o[m]); sp <- sp + sum(pr[m]); n <- n + sum(m)
      hz <- unique(htt[i]); z <- data.table(h = hz, o = Eg[match(hz*3600, as.numeric(tt)), s])[is.finite(o)];   # hour-end value of each hour the event touches = clock-hour mean (R/hourly.R)
      j <- match(paste(s, z$h), ka); p <- AW[[tg]][j]; p2 <- AW[[setdiff(c("Hite", "Suncor"), tg)]][j]
      if (any(is.finite(p))) fpany <- TRUE; ma <- is.finite(p) & p > 0.05 & p2 < 0.3*p; ha <- ha + sum(z$o[ma]); pa <- pa + sum(p[ma]); na <- na + sum(ma) } }
  w0 <- if (!any(is.finite(ws[i]))) "no_wind" else if (!any(ws[i] >= TRANSPORT_MIN_WS, na.rm = TRUE)) "wind_below_0.8" else NULL
  out$zeros_retained <- if (n >= 3) so/sp*kgh else NA_real_; out$zeros_retained_status <- if (n >= 3) "ok" else if (!is.null(w0)) w0 else if (!dw) "no_site_downwind" else "other_source_overlaps"
  out$aermod <- if (na >= 1) ha/pa*kgh else NA_real_; out$aermod_status <- if (na >= 1) "ok" else if (!fpany) "no_footprint" else "no_site_downwind_or_overlap"
  X <- do.call(rbind, X); okf <- !is.null(X) && nrow(X) >= 12 && max(X[, tg]) > 0.05
  out$joint_fit <- if (okf) nnls::nnls(X[, -1], X[, 1])$x[match(tg, colnames(X)[-1])]*kgh else NA_real_; out$joint_fit_status <- if (okf) "ok" else if (!is.null(w0)) w0 else "no_site_downwind"
  as.data.table(out) }
APP <- c("centreline", "peak_5min", "zeros_retained", "aermod", "joint_fit"); AST <- paste0(APP, "_status")
RA <- T[final %in% c("Hite", "Refinery")]; RT <- rbindlist(lapply(seq_len(nrow(RA)), function(r) rate1(RA$ev[r], RA$t0[r], RA$t1[r], RA$final[r])))
T <- merge(T, RT, by = "ev", all.x = TRUE); none <- T[, fcase(ev %in% noW, "no_wind", final == "stagnation", "not_estimable_stagnation", default = "no_attributed_source")]
for (k in AST) set(T, which(is.na(T[[k]])), k, none[is.na(T[[k]])])
f0 <- function(x) format(x, "%Y-%m-%d %H:%M", tz = TZ_MST); setorder(T, t0); T[, plume := seq_len(.N)]
TAB <- T[, .(plume, event_id = ev, start_mst = f0(t0), end_mst = f0(t1), duration_min, quarter, day_night, n_sites = nsites, sites, peak_enhancement_ppb = peak_ppb, peak_enhancement_as_reported_ppb = peak_ppb_reported,
  peak_site, peak_instrument, peak_time_mst = f0(peak_time), wind_speed_ms = wind_ms, wind_from_deg = round(wind_from_deg), regime, hourly_regime_at_peak, boundary_layer_m = round(boundary_layer_m),
  attribution, attribution_probability, p_hite = p_Hite_comb, p_suncor = p_Ref_comb, p_other,
  centreline_kg_h = centreline, centreline_status, peak_5min_kg_h = peak_5min, peak_5min_status, zeros_retained_event_kg_h = zeros_retained, zeros_retained_event_status = zeros_retained_status, aermod_kg_h = aermod, aermod_status, joint_fit_kg_h = joint_fit, joint_fit_status,
  overlaps_q4_plume_conditioned_estimate = in_plume_conditioned_estimate, only_ramp_sensors = only_ramp, only_excluded_sensor_period = only_excluded_sensor)]
num <- names(TAB)[sapply(TAB, is.double)]; TAB[, (num) := lapply(.SD, signif, 3), .SDcols = num]
fwrite(TAB, file.path(OUT, "table_S_plumes_2025.csv"))
ST <- "ok, or why the rate to the left is missing"
DEF <- data.table(column = names(TAB), meaning = c("running number, by start time", "event id in results/events_2025.csv", "start (MST, UTC-7 all year)", "end", "duration including the last 5-min step; 1-h trailing means lengthen it by up to about 1 h",
  "quarter of the start", "day: start 08:00-17:59; night: otherwise", "sites with a plume", "sites, in the order of their peaks", "largest site peak above the rolling 10th-percentile baseline, RAMP values divided by 0.70", "the same peak as reported",
  "site of the largest gain-corrected peak", "instrument at that site then", "time of that peak", "regional wind speed (CM8 x 1/0.37, 1-h mean) at the peak", "direction the wind blew from", "transport or stagnation (whole event)",
  "transport, variable or stagnation in the peak hour at the peak site", "HRRR boundary-layer height at the peak site and hour", "final attribution: wind geometry and co-pollutants; no wind data = cannot be attributed", "probability of the attributed class; blank for stagnation and ambiguous",
  "probability that the plume is Hite's", "probability that it is Suncor's", "probability of another source (geometry only)", "peak of the smoothed series x Gaussian centreline factor, median over sites within 30 degrees, kg/h (x 8.76 = t/yr)", ST, "largest native 5-min enhancement x centreline factor, kg/h", ST,
  "sum observed / sum modelled over the event, downwind sites without a plume kept, kg/h", ST, "the same with hourly AERMOD footprints, kg/h", ST, "joint fit of Hite, Suncor and the asphalt plants to the event, kg/h; 0 = given to another source", ST, "overlaps a Q4 2025 (Birch Street) event used in the published plume-conditioned estimate", "every site with a plume had an original RAMP sensor (unresolved offsets)",
  "every site with a plume was in a period excluded as a suspected sensor fault (CM3, 30 Dec 2024 - 31 Jan 2025)"))
if (requireNamespace("openxlsx", quietly = TRUE)) openxlsx::write.xlsx(list(plumes = TAB, columns = DEF), file.path(OUT, "table_S_plumes_2025.xlsx"), headerStyle = openxlsx::createStyle(textDecoration = "bold"), firstRow = TRUE) else message("openxlsx not installed: csv only")
fwrite(DEF, file.path(OUT, "table_S_plumes_2025_columns.csv"))

# ---------------- summaries ----------------
cnt <- function(d, by, lab) d[, .N, by = c(by)][, .(group = lab, level = as.character(get(by)), n = N)][order(level)]
qs <- function(x) quantile(x, c(.25, .5, .75), names = FALSE)
SUM <- rbind(data.table(group = "total", level = "2025", n = nrow(T)), cnt(T, "quarter", "quarter"), cnt(T, "attribution", "attribution"), cnt(T[!ev %in% noW], "regime", "regime (events with wind)"),
  merge(data.table(start_hour = 0:23), T[, .N, by = start_hour], all.x = TRUE)[, .(group = "start hour (MST)", level = sprintf("%02d", start_hour), n = fifelse(is.na(N), 0L, N))], merge(data.table(month = 1:12), T[, .N, by = month], all.x = TRUE)[, .(group = "month", level = sprintf("%02d", month), n = fifelse(is.na(N), 0L, N))],
  cnt(T, "day_night", "day or night (start)"), cnt(SR, "site", "site (a plume can be at several sites)"),
  data.table(group = "flag", level = c("two or more sites", "only RAMP sensors", "only CM3 in its excluded period", "total without the CM3 excluded period"), n = c(sum(T$nsites >= 2), sum(T$only_ramp), sum(T$only_excluded_sensor), sum(!T$only_excluded_sensor))))
SUM[, value := NA_real_]
SUM <- rbind(SUM, data.table(group = rep(c("duration (min)", "peak enhancement (ppb, gain-corrected)"), each = 3), level = rep(c("25th percentile", "median", "75th percentile"), 2), n = nrow(T), value = c(qs(T$duration_min), qs(T$peak_ppb))),
  data.table(group = "share", level = "starting 18:00-08:00", n = sum(T$day_night == "night"), value = mean(T$day_night == "night")))
fwrite(SUM[, value := signif(value, 4)], file.path(OUT, "plume_summary.csv")); options(width = 200); print(SUM, nrows = 200)
L <- melt(T[final %in% c("Hite", "Refinery"), c("ev", "attribution", APP), with = FALSE], id.vars = c("ev", "attribution"), variable.name = "approach", value.name = "kg_h")
q_ <- function(x, p) quantile(x, p, na.rm = TRUE, names = FALSE)
RS <- L[, .(n_events = .N, n_valid = sum(is.finite(kg_h)), n_zero = sum(kg_h <= 0, na.rm = TRUE), p5 = q_(kg_h, .05), q25 = q_(kg_h, .25), median = median(kg_h, na.rm = TRUE), q75 = q_(kg_h, .75), p95 = q_(kg_h, .95)), by = .(attribution, approach)]
KN <- load_keys()$invert_2024_2025; RS[, annual_zeros_retained_t_yr := fifelse(attribution == "Hite", KN$hite_2025_transport, KN$refinery_2025_transport)][, annual_zeros_retained_kg_h := annual_zeros_retained_t_yr*1000/8760]
RS <- rbind(RS, CJ(attribution = c("stagnation", "ambiguous", "other", "no wind data"), approach = APP, sorted = FALSE)[, `:=`(n_events = vapply(attribution, function(a) T[attribution == a, .N], 1L), n_valid = 0L)], fill = TRUE)
nk <- names(RS)[sapply(RS, is.double)]; RS[, (nk) := lapply(.SD, signif, 3), .SDcols = nk]; fwrite(RS, file.path(OUT, "plume_rate_summary.csv")); print(RS)
print(melt(T[final %in% c("Hite", "Refinery"), c("attribution", AST), with = FALSE], id.vars = "attribution")[, .N, by = .(attribution, variable, value)])
cat("Spearman correlation between approaches (Hite plumes):\n"); print(round(cor(T[final == "Hite", ..APP], method = "spearman", use = "pairwise.complete.obs"), 2))

# ---------------- figures ----------------
COL <- c(Hite = "#b2182b", "refinery (Suncor)" = "#2166ac", ambiguous = "#8c6bb1", other = "#f1a340", stagnation = "#969696", "no wind data" = "#d9d9d9"); T[, attribution := factor(attribution, names(COL))]
hb <- floor((as.numeric(tt) - 1)/3600)*3600; PX <- apply_conc_exclusions(P)$h2s[ip, SITE_LIST]/G
# hourly values: the hour-end published value and regional wind (clock-hour means; R/hourly.R, code audit 27 Dec 2026)
H <- rbindlist(lapply(SITE_LIST, function(s) data.table(site = s, hb, x = PX[, s], U = W$U, V = W$V)[hour_end(tt), .(site, hb, n = 12L, h2s = x, U, V)]))
H[n < 9, h2s := NA][, `:=`(date = .POSIXct(hb - 7*3600, tz = "GMT"), ws = sqrt(U^2 + V^2), wd = wind_from(U, V), site = factor(site, SITE_LIST))]; H[!is.finite(h2s), h2s := NA]
g0 <- function(x) .POSIXct(as.numeric(x) - 7*3600, tz = "GMT")
SG <- merge(SR[, .(ev, site)], T[, .(ev, t0, t1, attribution)], by = "ev")[, site := factor(site, SITE_LIST)][order(-as.integer(attribution))]   # attributed plumes drawn on top
IC <- as.data.table(SITE_HISTORY)[component == "h2s" & !is.na(from) & from_t >= pt("2025-01-01") & from_t < pt("2026-01-01"), .(site = factor(site, SITE_LIST), d = g0(from_t), what = fifelse(site == "CM9", "site moved", "new T101 instrument"))]
pa <- ggplot(H, aes(date, h2s)) + geom_line(linewidth = .2, colour = "grey25", na.rm = TRUE) + geom_segment(data = SG, aes(x = g0(t0), xend = g0(t1), y = -1.2, yend = -1.2, colour = attribution), linewidth = 2.2) +
  geom_vline(data = IC, aes(xintercept = d, linetype = what), colour = "darkgreen") + facet_wrap(~ site, ncol = 1, strip.position = "right") + scale_colour_manual(values = COL, name = "Plume attributed to", drop = FALSE) +
  scale_linetype_manual(values = c("new T101 instrument" = 2, "site moved" = 3), name = NULL) + scale_y_continuous(trans = scales::pseudo_log_trans(1), breaks = c(0, 2, 10, 50)) + scale_x_datetime(date_breaks = "1 month", date_labels = "%b", expand = c(.01, 0)) +
  labs(x = "2025 (MST)", y = expression(H[2]*S ~ "(ppb, hourly mean, log-like scale)")) + theme_bw(base_size = 11) + theme(legend.position = "bottom", legend.box = "vertical", panel.grid.minor = element_blank())
ggsave(file.path(OUT, "figS_h2s_timeseries_2025.png"), pa, width = 11, height = 13, dpi = 300)
# pollution rose: share of hours by wind direction (16 sectors), coloured by concentration; hours with wind < 0.5 m/s are left out
rose <- function(d, brk, key, f, w, h, facet = TRUE, ttl = NULL) { d <- d[is.finite(x) & ws >= 0.5]; lv <- c(paste("under", brk[1]), paste(head(brk, -1), "to", brk[-1]), paste(tail(brk, 1), "or more"))
  d[, `:=`(cl = factor(lv[findInterval(x, brk) + 1], rev(lv)), sec = (round(wd/22.5) %% 16)*22.5)]
  z <- d[, .N, by = .(site, sec, cl)][, pct := 100*N/sum(N), by = site]; nh <- d[, .(lab = sprintf("%s (%s h)", site[1], format(.N, big.mark = ","))), by = site]
  g <- ggplot(z, aes(sec, pct, fill = cl)) + geom_col(width = 20) + coord_polar(start = -11.25*pi/180) + scale_x_continuous(limits = c(-11.25, 348.75), breaks = c(0, 90, 180, 270), labels = c("N", "E", "S", "W")) +
    scale_fill_viridis_d(direction = -1, name = key, drop = FALSE) + guides(fill = guide_legend(reverse = TRUE, nrow = 1)) + labs(x = NULL, y = "Share of hours (%)", title = ttl) + theme_bw(base_size = 11) + theme(legend.position = "bottom", panel.grid.minor = element_blank())
  if (facet) g <- g + facet_wrap(~ site, ncol = 4, labeller = as_labeller(setNames(nh$lab, nh$site))); ggsave(file.path(OUT, f), g, width = w, height = h, dpi = 300) }
fin <- H[date >= as.POSIXct("2025-04-02", tz = "GMT") & is.finite(h2s) & is.finite(ws)]
HL <- expression(H[2]*S~"(ppb)"); rose(fin[, .(site, ws, wd, x = h2s)], c(1, 2, 5, 10, 30), HL, "figS_h2s_pollution_rose_sites_apr_dec_2025.png", 11, 9)
b5 <- birch_five_min(); BH <- b5[, .(n = sum(is.finite(h2s)), h2s = mean(h2s, na.rm = TRUE), u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE)), by = .(hb = floor((as.numeric(t) - 1)/3600)*3600)][n >= 9 & is.finite(u)]
BH[, `:=`(date = .POSIXct(hb - 7*3600, tz = "GMT"), ws = sqrt(u^2 + v^2), wd = wind_from(u, v))]
rose(BH[, .(site = "Birch Street", ws, wd, x = h2s)], c(1, 2, 5, 10, 30), HL, "figS_h2s_pollution_rose_birch.png", 7, 6, FALSE, sprintf("Birch Street, its own wind, %s to %s", format(min(BH$date), "%b %Y"), format(max(BH$date), "%b %Y")))
BZ <- rbindlist(lapply(intersect(SITE_LIST, colnames(P$benz)), function(s) data.table(site = s, hb, x = P$benz[ip, s], U = W$U, V = W$V)[, .(n = sum(is.finite(x)), benzene = mean(x, na.rm = TRUE), U = mean(U, na.rm = TRUE), V = mean(V, na.rm = TRUE)), by = .(site, hb)][n >= 9]))
BZ[, `:=`(date = .POSIXct(hb - 7*3600, tz = "GMT"), ws = sqrt(U^2 + V^2), wd = wind_from(U, V), site = factor(site, SITE_LIST))]
cat("benzene hours by site, 2025:\n"); print(BZ[, .(hours = .N, first = min(date), last = max(date), median = median(benzene), p95 = quantile(benzene, .95), share_zero = mean(benzene == 0)), by = site])
pb <- ggplot(BZ, aes(date, benzene)) + geom_point(size = .15, colour = "grey25") + facet_wrap(~ site, ncol = 1, strip.position = "right") + scale_y_continuous(trans = scales::pseudo_log_trans(.1), breaks = c(0, .2, 1, 5, 20)) +
  scale_x_datetime(date_breaks = "1 month", date_labels = "%b", expand = c(.01, 0)) + labs(x = "2025 (MST)", y = "Benzene (ppb, hourly mean, log-like scale)") + theme_bw(base_size = 11) + theme(panel.grid.minor = element_blank())
ggsave(file.path(OUT, "figS_benzene_timeseries_2025.png"), pb, width = 11, height = 1.2 + 1.2*uniqueN(BZ$site), dpi = 300)
rose(BZ[date >= as.POSIXct("2025-04-02", tz = "GMT"), .(site, ws, wd, x = benzene)], c(.1, .2, .5, 1, 2), "Benzene (ppb)", "figS_benzene_pollution_rose_sites_apr_dec_2025.png", 11, 7)
# The benzene baseline moves in steps of 1-4 ppb at several sites (instrument, not air), so the rose of the raw values mostly shows
# when a site read high. The second rose uses the enhancement above the 6-h rolling 10th percentile, which removes the steps.
BM <- BZ[, .(median_ppb = signif(median(benzene), 3), hours = .N), by = .(site, month = as.integer(format(date, "%m")))][order(site, month)]; fwrite(BM, file.path(OUT, "benzene_monthly_median_2025.csv")); print(dcast(BM, site ~ month, value.var = "median_ppb"))
EB <- enhancement(P$benz[ip, levels(droplevels(BZ$site))]); BE <- rbindlist(lapply(colnames(EB), function(s) data.table(site = s, hb, x = EB[, s], U = W$U, V = W$V)[, .(n = sum(is.finite(x)), x = mean(x, na.rm = TRUE), U = mean(U, na.rm = TRUE), V = mean(V, na.rm = TRUE)), by = .(site, hb)][n >= 9]))
BE[, `:=`(ws = sqrt(U^2 + V^2), wd = wind_from(U, V), site = factor(site, SITE_LIST))]
rose(BE[hb >= as.numeric(pt("2025-04-02")), .(site, ws, wd, x)], c(.05, .1, .2, .5, 1), "Benzene above baseline (ppb)", "figS_benzene_enhancement_rose_sites_apr_dec_2025.png", 11, 7)
bar <- function(x, lab, br, lb, f) { g <- ggplot(T, aes(.data[[x]], fill = attribution)) + geom_bar(width = .85) + scale_fill_manual(values = COL, name = "Attributed to", drop = FALSE) + scale_x_continuous(breaks = br, labels = lb) + labs(x = lab, y = "Number of plumes") + theme_bw(base_size = 12) + theme(legend.position = "bottom", panel.grid.minor = element_blank()); ggsave(file.path(OUT, f), g, width = 8, height = 4.8, dpi = 300) }
bar("start_hour", "Hour of day the plume started (MST)", seq(0, 23, 3), seq(0, 23, 3), "figS_plumes_by_start_hour.png"); bar("month", "2025", 1:12, month.abb, "figS_plumes_by_month.png")
LL <- L[is.finite(kg_h)][, approach := factor(approach, APP, c("Peak (hourly),\ncentreline", "Peak (5-min),\ncentreline", "Zeros kept\nwithin event", "AERMOD", "Joint fit"))]; LO <- .05
pr <- ggplot(LL, aes(approach, pmax(kg_h, LO))) + geom_boxplot(outlier.shape = NA, colour = "grey40") + geom_jitter(width = .15, height = 0, size = .9, alpha = .5) + geom_hline(data = unique(RS[!is.na(annual_zeros_retained_kg_h), .(attribution, annual_zeros_retained_kg_h)]), aes(yintercept = annual_zeros_retained_kg_h), colour = "red", linetype = 2) +
  facet_wrap(~ attribution) + scale_y_log10() + labs(x = NULL, y = expression(H[2]*S ~ "rate while the plume was seen (kg h"^-1*")"), caption = "Dashed red: annual estimate over all downwind hours. Rates below 0.05 kg/h, including zeros, are drawn at 0.05.") + theme_bw(base_size = 11) + theme(axis.text.x = element_text(size = 8))
ggsave(file.path(OUT, "figS_plume_rates_by_approach.png"), pr, width = 11, height = 5, dpi = 300)

# ---------------- README ----------------
fm <- function(x) format(signif(x, 3), trim = TRUE); RSv <- RS[n_valid > 0]
writeLines(c("# SI plume table", "", sprintf("`table_S_plumes_2025.csv` (an `.xlsx` copy is written next to it but is not tracked in git): one row per H2S plume found at the ten community sites in 2025 (%s plumes). Written by `scripts/136_si_plume_table_and_figures.R`.", format(nrow(T), big.mark = ",")), "",
  "A plume is H2S more than 3 sigma and 2 ppb above a 6-hour rolling 10th percentile for at least 15 minutes; plumes at different sites within 45 minutes are one event.", "",
  "## Read this before using the rates", "",
  "- **Every rate here is the rate while a plume was seen, not an annual average.** Detection and attribution pick the hours with high concentrations, so all five columns are biased high.",
  "- The centreline and 5-minute-peak rates are biased most: they use the largest value and assume the monitor was on the plume axis.",
  "- `zeros_retained_event` keeps downwind sites without a plume, but still only inside detected events. It is not the annual zeros-retained estimate.",
  sprintf("- Only the annual zeros-retained estimate, over all downwind hours, is comparable with an inventory: Hite %s t/yr (%s kg/h), Suncor %s t/yr (%s kg/h).", fm(KN$hite_2025_transport), fm(KN$hite_2025_transport*1000/8760), fm(KN$refinery_2025_transport), fm(KN$refinery_2025_transport*1000/8760)),
  "- No rate is given for stagnant air (the plume model does not apply), for plumes without an identified source, or without wind data.",
  sprintf("- %d plumes were seen only at CM3 in the period excluded as a suspected sensor fault; %d only at original RAMP sensors.", sum(T$only_excluded_sensor), sum(T$only_ramp)),
  "- 1 kg/h sustained for a year is 8.76 t.", "", "## Median rates (kg/h)", "", "| Source | Approach | Plumes with a rate | Median | Middle half | 5th-95th percentile |", "|---|---|---|---|---|---|",
  RSv[, sprintf("| %s | %s | %d of %d | %s | %s-%s | %s-%s |", attribution, approach, n_valid, n_events, fm(median), fm(q25), fm(q75), fm(p5), fm(p95))], "", "## Columns", "", "| Column | Meaning |", "|---|---|", DEF[, sprintf("| `%s` | %s |", column, meaning)], "",
  "## Status codes", "", "`ok`; `not_estimable_stagnation`; `no_attributed_source`; `no_wind`; `wind_below_0.8` (m/s); `no_plume_site_within_30deg`; `no_native_5min_data`; `no_site_downwind`; `other_source_overlaps`; `no_site_downwind_or_overlap`; `no_footprint`."), file.path(OUT, "README_plume_table.md"))

rv <- function(a, p) RS[attribution == a & approach == p]$median
nv <- function(a, p) RS[attribution == a & approach == p]$n_valid
KV <- list(n_plumes = nrow(T), n_without_cm3_excluded = sum(!T$only_excluded_sensor), n_multisite = sum(T$nsites >= 2), n_hite = sum(T$final == "Hite"), n_refinery = sum(T$final == "Refinery"), n_ambiguous_with_wind = sum(T$attribution == "ambiguous"), n_other = sum(T$attribution == "other"), n_stagnation_with_wind = sum(T$attribution == "stagnation"), n_no_wind = length(noW),
  median_duration_min = median(T$duration_min), median_peak_ppb = median(T$peak_ppb), n_day = sum(T$day_night == "day"), n_night = sum(T$day_night == "night"), share_start_18_08 = mean(T$day_night == "night"))
for (q in paste0("Q", 1:4)) KV[[paste0("n_", tolower(q))]] <- sum(T$quarter == q)
for (h in c(0, 6, 12, 18)) KV[[sprintf("n_start_%02d_%02d", h, h + 6)]] <- sum(T$start_hour >= h & T$start_hour < h + 6)
for (a in c("Hite", "refinery (Suncor)")) for (p in APP) { k <- paste0(if (a == "Hite") "hite_" else "refinery_", p); KV[[paste0(k, "_median_kg_h")]] <- rv(a, p); KV[[paste0(k, "_n")]] <- nv(a, p) }
do.call(record, c(list("si_plumes_2025"), KV))
