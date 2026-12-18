# Step 95: CCND site positions (sensitivity only; the primary keeps R/config.R SITES).
# Sources compared with R/config.R (provenance of the repo values is not recorded; they entered with the first commit):
#   "CCND public site table (ccnd-air.com /Home/GetCommunitySites), read 17 Dec 2026" (current sites 1, 2, 6, 7, 8, 10; values as relayed)
#   "CCND Summa Canister Q4 2025, Table 1 'CCND Monitors and Summa Canister Sampling Locations', p. 9 (as relayed)"
#   "CCND Trigger_CM2_20250721, site table, PDF p. 7 (as relayed)"
# Outputs (results/site_coordinates/):
#   coordinates.csv      every coordinate, its source, distance from the repo value, distance and bearing to the Hite point
#   quarterly_rates.csv  per site and quarter, the single-site zeros-retained Hite rate (transport, CM8-scaled wind, as step 30
#                        part B) with the repo position and each alternative; a move shows as a break in which position fits
#   quarterly_rose.csv   per site and quarter, the wind-from direction of the largest mean H2S enhancement (10-deg bins, +/-10 deg
#                        smoothing, bins with >= 30 transport steps) and the enhancement-weighted mean direction of the top 2%
#   cm9_include.csv      2025 Hite network median (step 30 part B, transport) with CM9 added: repo position, new position,
#                        old-then-new switching at 2025-04-01 and at the break date found below
#   cm9_direction.csv    CM9 2025 mean enhancement by wind-from sector with modelled Hite at 20.7 t/yr from the old and new position
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
if (nzchar(Sys.getenv("EMIS_SITE_OVERRIDE"))) stop("run without EMIS_SITE_OVERRIDE")
OUT <- file.path(RESULTS, "site_coordinates"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
SRC_WEB <- "CCND public site table (ccnd-air.com GetCommunitySites), read 17 Dec 2026"
SRC_CAN <- "CCND Summa Canister Q4 2025, Table 1, p. 9 (as relayed)"; SRC_TRG <- "CCND Trigger_CM2_20250721, site table p. 7 (as relayed)"
ALT <- rbind(data.table(site = c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10"), source = SRC_WEB,
                        lat = c(SITES$CM1[1], 39.7960265, SITES$CM6[1], SITES$CM7[1], 39.81546, 39.820263), lon = c(SITES$CM1[2], -104.9552282, SITES$CM6[2], SITES$CM7[2], -104.94505, -104.936635)),
             data.table(site = c("CM2", "CM5", "CM9", "CM10"), source = SRC_CAN, lat = c(39.79606, 39.81457, 39.78936, 39.82063), lon = c(-104.95518, -104.91928, -104.96308, -104.93536)),
             data.table(site = c("CM2", "CM5", "CM9", "CM10"), source = SRC_TRG, lat = c(39.79630, 39.81365, 39.78936, 39.820268), lon = c(-104.95727, -104.92191, -104.96308, -104.936616)))
CO <- rbind(data.table(site = SITE_LIST, source = "R/config.R (repo, primary)", lat = sapply(SITES, `[`, 1), lon = sapply(SITES, `[`, 2)), ALT)
hp <- SOURCES$HitePoint
CO[, `:=`(m_from_repo = mapply(function(s, a, b) bearing(SITES[[s]], c(a, b))[["dist"]], site, lat, lon),
          km_to_hite = mapply(function(a, b) bearing(c(a, b), hp[1:2])[["dist"]]/1000, lat, lon),
          bearing_to_hite = mapply(function(a, b) bearing(c(a, b), hp[1:2])[["bearing"]], lat, lon))]
fwrite(CO[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 5) else x)], file.path(OUT, "coordinates.csv")); print(CO)

# ---------------- panel, wind, enhancement (step 30 part B frame, extended back to the start of the panel) ----------------
P <- load_panel(); tt <- P$t; W <- regional_wind(P, tt); U <- W$U; V <- W$V; sp <- sqrt(U^2 + V^2); hr <- mst_hour(tt); day <- day_of(tt)
enh <- enhancement(P$h2s); trans <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; wf <- wind_from(U, V); qq <- P$quarter
POS <- list(CM2 = list(repo = SITES$CM2, web = c(39.7960265, -104.9552282)), CM5 = list(repo = SITES$CM5, canister = c(39.81457, -104.91928)),
            CM8 = list(repo = SITES$CM8, web = c(39.81546, -104.94505)), CM9 = list(repo = SITES$CM9, new = c(39.78936, -104.96308)),
            CM10 = list(repo = SITES$CM10, canister = c(39.82063, -104.93536)))
fp_at <- function(s, pos) { old <- ALL_SITES[[s]]; ALL_SITES[[s]] <<- pos; on.exit(ALL_SITES[[s]] <<- old); footprints(s, U, V, hr) }
FPS <- lapply(names(POS), function(s) lapply(POS[[s]], function(p) fp_at(s, p))); names(FPS) <- names(POS)
cm8q1 <- list(CM8 = !(tt >= as.POSIXct("2025-01-01", tz = TZ_MST) & tt < as.POSIXct("2025-04-01", tz = TZ_MST)))
QR <- list()
for (s in names(POS)) for (pn in names(POS[[s]])) for (q in setdiff(sort(unique(qq)), "")) {
  r <- ratio_by_site(enh, FPS[[s]][[pn]], "Hite", trans & qq == q, day, tt, site_mask = cm8q1)
  QR[[length(QR) + 1]] <- data.table(site = s, position = pn, quarter = q, Q_tpy = if (length(r$q)) unname(r$q[s]) else NA_real_,
    downwind_steps = if (length(r$daily)) sum(sapply(r$daily, nrow)) else 0L) }
QR <- rbindlist(QR); fwrite(QR[, Q_tpy := round(Q_tpy, 2)], file.path(OUT, "quarterly_rates.csv"))
print(dcast(QR, site + quarter ~ position, value.var = "Q_tpy"))
RO <- list()
for (s in names(POS)) for (q in setdiff(sort(unique(qq)), "")) { m <- trans & qq == q & is.finite(enh[, s]); if (sum(m) < 500) next
  e <- enh[m, s]; w <- wf[m]; b <- (round(w/10)*10) %% 360
  B <- data.table(b, e)[, .(e = mean(e), n = .N), keyby = b]; full <- data.table(b = seq(0, 350, 10)); B <- B[full, on = "b"]
  sm <- sapply(seq_len(36), function(i) { j <- ((i - 2):(i)) %% 36 + 1; k <- B$n[j] >= 30; if (any(k, na.rm = TRUE)) sum(B$e[j][k]*B$n[j][k], na.rm = TRUE)/sum(B$n[j][k], na.rm = TRUE) else NA })
  top <- e >= quantile(e, 0.98); cm <- (atan2(sum(sin(w[top]*pi/180)), sum(cos(w[top]*pi/180)))*180/pi) %% 360
  RO[[length(RO) + 1]] <- data.table(site = s, quarter = q, peak_dir = B$b[which.max(sm)], peak_mean_enh = max(sm, na.rm = TRUE), top2pct_mean_dir = cm, n = sum(m)) }
RO <- rbindlist(RO); for (s in names(POS)) for (pn in names(POS[[s]])) RO[site == s, paste0("bearing_to_hite_", pn) := bearing(POS[[s]][[pn]], hp[1:2])[["bearing"]]]
fwrite(RO[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 1) else x)], file.path(OUT, "quarterly_rose.csv")); print(RO[site %in% c("CM2", "CM9")])

# ---------------- CM9 included (2025, transport, as step 30 part B) ----------------
y25 <- tt >= as.POSIXct("2025-01-01", tz = TZ_MST); base <- y25 & trans
sites8 <- setdiff(SITE_LIST, c("CM6", "CM9")); FP8 <- footprints(sites8, U, V, hr)
r8 <- ratio_by_site(enh, FP8, "Hite", base, day, tt, site_mask = cm8q1)
switch_fp <- function(d0) { o <- FPS$CM9$repo$CM9; n <- FPS$CM9$new$CM9; k <- tt >= as.POSIXct(d0, tz = TZ_MST); list(CM9 = mapply(function(a, b) ifelse(k, b, a), o, n, SIMPLIFY = FALSE)) }
# break date for CM9: first quarter whose single-site rate is closer (log ratio) to the network median with the new position
brk <- QR[site == "CM9" & quarter >= "2024Q1"]; brk <- dcast(brk, quarter ~ position, value.var = "Q_tpy")
cat("CM9 quarterly Hite rate, repo vs new position:\n"); print(brk)
VARS <- list(`CM9 excluded (primary)` = NULL, `CM9 included, repo position` = FPS$CM9$repo, `CM9 included, new position all 2025` = FPS$CM9$new,
             `CM9 included, old until 2025-04-01 then new` = switch_fp("2025-04-01"), `CM9 included, old until 2025-07-01 then new` = switch_fp("2025-07-01"))
INC <- rbindlist(lapply(names(VARS), function(v) { FPv <- if (is.null(VARS[[v]])) FP8 else c(FP8, VARS[[v]])
  r <- ratio_by_site(enh, FPv, "Hite", base, day, tt, site_mask = cm8q1); ci <- boot_site_median(r$daily, nb = 300)
  data.table(variant = v, site_median = median(r$q), ci_lo = ci[1], ci_hi = ci[3], n_sites = length(r$q), cm9_rate = if ("CM9" %in% names(r$q)) unname(r$q["CM9"]) else NA_real_) }))
fwrite(INC[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "cm9_include.csv")); print(INC)
# CM9 by wind sector, 2025 transport: observed enhancement vs modelled Hite at the primary rate from each position
m <- base & is.finite(enh[, "CM9"]); g <- site_gain("CM9", tt[m])
D9 <- data.table(sector = (round(wf[m]/15)*15) %% 360, obs = enh[m, "CM9"]/g, old = FPS$CM9$repo$CM9$Hite[m]*20.7/TPY_PER_GS, new = FPS$CM9$new$CM9$Hite[m]*20.7/TPY_PER_GS)
D9 <- D9[, .(obs_ppb = mean(obs), model_old_ppb = mean(old, na.rm = TRUE), model_new_ppb = mean(new, na.rm = TRUE), n = .N), keyby = sector]
fwrite(D9[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "cm9_direction.csv")); print(D9)

# ---------------- network estimate with alternative positions (2025, transport, step 30 part B; the primary row must match) ----
swap <- function(FP, s, pn) { FP[[s]] <- FPS[[s]][[pn]][[s]]; FP }
PV <- list(`primary (repo positions)` = FP8, `S1: CM2 web table` = swap(FP8, "CM2", "web"), `CM2 + CM8 web table` = swap(swap(FP8, "CM2", "web"), "CM8", "web"),
           `S2: CM2 web + CM5 canister report` = swap(swap(FP8, "CM2", "web"), "CM5", "canister"),
           `S3: CM2 web + CM5 + CM10 canister report` = swap(swap(swap(FP8, "CM2", "web"), "CM5", "canister"), "CM10", "canister"),
           `CM5 canister only` = swap(FP8, "CM5", "canister"), `CM10 canister only` = swap(FP8, "CM10", "canister"))
NET <- rbindlist(lapply(names(PV), function(v) { r <- ratio_by_site(enh, PV[[v]], "Hite", base, day, tt, site_mask = cm8q1); ci <- boot_site_median(r$daily, nb = 300)
  data.table(variant = v, site_median = median(r$q), ci_lo = ci[1], ci_hi = ci[3], t101_median = median(r$q[intersect(names(r$q), T101_SITES)]),
             orig_sensor_median = median(r$q[setdiff(names(r$q), T101_SITES)]), t(round(r$q[sites8], 2))) }), fill = TRUE)
pub <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & target == "Hite" & regime == "transport" & period == "2025"]
stopifnot(abs(NET$site_median[1] - pub$site_median) < 1e-9, abs(NET$ci_lo[1] - pub$ci_lo) < 1e-9)
fwrite(NET[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "network_2025_by_position.csv")); print(NET)

# ---------------- full reruns with CM2 at the site-table position (steps 30, 68, 78, 75) ----------------
# Run separately in a copy of the repo with EMIS_SITE_OVERRIDE="CM2=39.7960265,-104.9552282" (R/config.R); CM2_RERUN_RESULTS
# points at that copy's results/ folder. AERMOD footprints are not recomputed (step 78's AERMOD rows use the repo position).
CR <- Sys.getenv("CM2_RERUN_RESULTS")
if (nzchar(CR) && dir.exists(CR)) {
  cmp <- function(step, quantity, f, pick) { a <- tryCatch(pick(fread(file.path(RESULTS, f))), error = function(e) NA_real_); b <- tryCatch(pick(fread(file.path(CR, f))), error = function(e) NA_real_)
    data.table(step = step, quantity = quantity, primary = a, cm2_site_table = b, difference = b - a, source = f) }
  e <- function(col, pn = "2025") function(d) d[part == "B_cm8wind" & target == "Hite" & regime == "transport" & period == pn][[col]]
  bs <- function(col) function(d) d[site == "CM2" & period == "2025"][[col]]
  f78 <- function(tr, rw, bg) function(d) d[transport == tr & row == rw & background == bg]$calibrated
  vc <- function(cs, ds, D, est, col) function(d) d[case == cs & design == ds & D == D & estimator == est][[col]]
  OUTC <- rbindlist(list(
    cmp("30", "2025 Hite network median, t/yr", "estimates.csv", e("site_median")), cmp("30", "2025 interval low", "estimates.csv", e("ci_lo")), cmp("30", "2025 interval high", "estimates.csv", e("ci_hi")),
    cmp("30", "2025 T101-site median", "estimates.csv", e("median_t101_sites")), cmp("30", "Q4 2025 network median", "estimates.csv", e("site_median", "Q4_2025")),
    cmp("30", "Q4 2025 interval high", "estimates.csv", e("ci_hi", "Q4_2025")), cmp("30", "2025 CM2 rate", "2025_Hite_by_site_transport.csv", function(d) d[site == "CM2"]$Q_tpy),
    cmp("68", "CM2 Hite share of observed", "community_burden/burden_attribution_by_site.csv", bs("hite_share_of_observed")),
    cmp("68", "CM2 Hite share of enhancement", "community_burden/burden_attribution_by_site.csv", bs("hite_share_of_enh")),
    cmp("68", "CM2 modelled Hite mean, ppb", "community_burden/burden_attribution_by_site.csv", bs("hite_mod_mean_ppb")),
    cmp("78", "T101, rolling background, Gaussian, calibrated (preferred)", "instrument_gap/instrument_background_factorial.csv", f78("Gaussian", "T101", "q10_6h")),
    cmp("78", "T101, crosswind background, Gaussian, calibrated", "instrument_gap/instrument_background_factorial.csv", f78("Gaussian", "T101", "crosswind")),
    cmp("78", "all sites, rolling background, Gaussian, calibrated", "instrument_gap/instrument_background_factorial.csv", f78("Gaussian", "all", "q10_6h")),
    cmp("78", "T101, rolling background, AERMOD (repo AERMOD footprints)", "instrument_gap/instrument_background_factorial.csv", f78("AERMOD", "T101", "q10_6h")),
    rbindlist(lapply(c(10, 30), function(D0) cmp("75", sprintf("hybrid campaign (CM2 monitor), real, daytime, %d days: share within 50%%", D0), "virtual_campaigns/campaign_summary.csv",
      function(d) d[case == "real" & design == "daytime" & estimator == "hybrid" & D == D0]$within_50pct[1]))),
    rbindlist(lapply(c(10, 30), function(D0) cmp("75", sprintf("hybrid campaign (CM2 monitor), real, daytime, %d days: median ratio", D0), "virtual_campaigns/campaign_summary.csv",
      function(d) d[case == "real" & design == "daytime" & estimator == "hybrid" & D == D0]$median_ratio[1])))))
  fwrite(OUTC[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "cm2_web_reruns.csv")); print(OUTC)
} else cat("CM2_RERUN_RESULTS not set: cm2_web_reruns.csv not rewritten\n")
