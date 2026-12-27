# Step 86 (review items 6 + F): which transport model do the monitors support, and why do the two AERMOD numbers differ?
# Part F, harmonising AERMOD 16.2 (step 63) and 23.4 (step 52/56). Both use the 2025 CCND record, the q10_6h enhancement,
# transport steps (CM8-scaled wind >= 0.8 m/s), site gains, CM8 masked in Q1 and the same AERMOD file. They differ in:
#   (s) sampling: step 63 repeats each AERMOD hour over its twelve 5-min steps; step 52 keeps only the 5-min step at the hour
#       ending (one sample per hour, the same instant as the hour label, not an hourly mean);
#   (a) the dominance screen: step 63's footprints include the asphalt plants (a step counts for Hite only when Suncor +
#       asphalt < 0.3 x Hite), step 52's include Suncor only;
#   (n) the site set: step 63 uses the OSSE frame's sites (CM1-5, CM7, CM8, CM10), step 52 all CCND sites but CM6 and CM9.
# The ladder switches these one at a time, and adds the coherent version (hourly-mean enhancement and wind, hourly gate)
# for AERMOD and for the Gaussian kernel. Day-block bootstrap (200) for the endpoints.
# Part 6, plausibility of three transport models on the same harmonised hourly data: Briggs urban kernel (repo, "base"), the
# alternative Gaussian ("alt": area source, sigma_y x1.5, sigma_z x1.25, night E-F classes set to D) and AERMOD.
# For each model the per-stratum ratio estimate Q_s = sum obs / sum pred (zeros retained) by: site (and log Q_s vs log distance
# to Hite); 3-h MST bin; wind-speed tercile; stability class of the base kernel (B-D unstable/neutral day, E-F stable night).
# A transport model that is right gives the same Q in every stratum. Scores: log-ratio RMSE across strata (each stratum log
# Q_s/Q_all, equal weight), site spread (SD of log Q_site), the distance slope, and night/day ratio (21-06 vs 09-18 MST).
# Outputs: results/transport_plausibility/*.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "transport_plausibility"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); T0 <- Sys.time()
NB <- as.integer(envpath("TP_NBOOT", "200"))
fr <- osse_frames(); A <- fr$A
# ---- F: the 5-min grid of step 52 with all its sites ----------------------------------------------------------------
P <- load_panel(gases = FALSE)
t2 <- A$t; sp <- sqrt(A$U^2 + A$V^2); hr <- A$hr; day <- A$day; tr <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
s52 <- setdiff(SITE_LIST, c("CM6", "CM9")); E52 <- enhancement(P$h2s[match(as.numeric(t2), as.numeric(P$t)), s52])
mask <- list(CM8 = !(t2 < as.POSIXct("2025-04-01", tz = TZ_MST)))
AE <- fread(AERMOD_FP)[met == "CM8" & year == 2025 & group %in% c("HMAIN", "HNORTH", "SUNCOR")]
d <- sprintf("%08d", AE$date_mst_hour_ending)
AE[, t := as.POSIXct(sprintf("20%s-%s-%s", substr(d, 1, 2), substr(d, 3, 4), substr(d, 5, 6)), tz = TZ_MST) + as.integer(substr(d, 7, 8))*3600]
AE[, ppb := conc_ug_m3_per_gps*PPB_PER_UGM3]; AW <- dcast(AE, t + site ~ group, value.var = "ppb")
he <- ceiling(as.numeric(t2)/3600)*3600; at_end <- (as.numeric(t2) %% 3600) == 0
FPg <- footprints(s52, A$U, A$V, hr)
aer_fp <- function(sites, asphalt) setNames(lapply(sites, function(s) { w <- AW[site == s][match(he, as.numeric(t))]
  o <- list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR); if (asphalt) o$Asphalt <- FPg[[s]]$Asphalt; o }), sites)
drop_asph <- function(FP) lapply(FP, function(f) f[c("Hite", "Suncor")])
sub_fp <- function(FP, i) lapply(FP, function(f) lapply(f, function(x) x[i]))
est <- function(E, FP, base, dd, tt, mk) median(ratio_by_site(E, FP, "Hite", base, dd, tt, site_mask = mk)$q)
sA <- A$sites
LAD <- list()
add <- function(lbl, sites, asph, samp, kern = "AERMOD") {
  FP <- if (kern == "AERMOD") aer_fp(sites, asph) else { f <- FPg[sites]; if (!asph) drop_asph(f) else f }
  i <- if (samp == "hour_end") at_end else rep(TRUE, length(t2))
  LAD[[length(LAD) + 1]] <<- data.table(step = lbl, transport = kern, sites = paste(sites, collapse = " "), asphalt_in_screen = asph, sampling = samp,
    Q = est(E52[i, sites, drop = FALSE], sub_fp(FP, i), tr[i], day[i], t2[i], lapply(mask, `[`, i))) }
add("step 63 configuration", sA, TRUE, "all_5min")
add("  drop asphalt from the screen", sA, FALSE, "all_5min")
add("  hour-end step only", sA, TRUE, "hour_end")
add("  hour-end + no asphalt", sA, FALSE, "hour_end")
add("step 52 configuration (52 sites, hour-end, no asphalt)", s52, FALSE, "hour_end")
add("  52 sites, all 5-min, no asphalt", s52, FALSE, "all_5min")
add("  52 sites, all 5-min, asphalt", s52, TRUE, "all_5min")
add("Gaussian, step 63 configuration", sA, TRUE, "all_5min", "Gaussian")
add("Gaussian, hour-end only", sA, TRUE, "hour_end", "Gaussian")
add("Gaussian, 52 sites hour-end no asphalt", s52, FALSE, "hour_end", "Gaussian")
LAD <- rbindlist(LAD); print(LAD[, .(step, transport, asphalt_in_screen, sampling, Q = round(Q, 2))])

# ---- harmonised hourly data ---------------------------------------------------------------------------------------
hk <- he; H <- sort(unique(hk)); ih <- match(hk, H); nH <- length(H)
# hourly values = hour-end stamps (R/hourly.R hour_end(): the published value and the footprint of the trailing-hour wind there are clock-hour
# means; averaging the 12 stamps again was a two-hour smoothing; code audit 27 Dec 2026)
hmean <- function(x) { o <- rep(NA_real_, nH); o[ih[at_end]] <- x[at_end]; o }
Eh <- sapply(sA, function(s) hmean(enhancement(A$real[, s, drop = FALSE])[, 1]))                                  # hourly means of the 5-min q10_6h enhancement
Uh <- hmean(A$U); Vh <- hmean(A$V); th <- as.POSIXct(H, origin = "1970-01-01", tz = TZ_MST); hrh <- mst_hour(th); dh <- day_of(th - 1)
sph <- sqrt(Uh^2 + Vh^2); trh <- !is.na(sph) & sph >= TRANSPORT_MIN_WS; mh <- list(CM8 = th > as.POSIXct("2025-04-01 00:30:00", tz = TZ_MST))
fp_h <- function(FP) lapply(FP, function(f) lapply(f, hmean))
KF <- list(base = fp_h(A$FP), alt = fp_h(footprints_alt(sA, A$U, A$V, A$hr, "alt")),
           AERMOD = setNames(lapply(sA, function(s) { w <- AW[site == s][match(H, as.numeric(t))]
             list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR, Asphalt = hmean(A$FP[[s]]$Asphalt)) }), sA))
cat(sprintf("hourly steps %d; transport %d\n", nH, sum(trh)))
# AERMOD has no value in calm or missing-met hours (steps 127, 138): compare the three models on the hours all have
GFULL <- ratio_by_site(Eh, KF$base, "Hite", trh, dh, th, site_mask = mh); trh <- trh & is.finite(KF$AERMOD[[1]]$Hite); cat(sprintf("transport hours with AERMOD: %d; base kernel, all transport hours: %.2f t/yr\n", sum(trh), median(GFULL$q)))
# coherent harmonised estimates + bootstrap
HARM <- rbindlist(lapply(names(KF), function(k) { r <- ratio_by_site(Eh, KF[[k]], "Hite", trh, dh, th, site_mask = mh); b <- boot_site_median(r$daily, NB, 86)
  data.table(transport = k, Q = median(r$q), lo = b[1], hi = b[3]) }))
LAD <- rbind(LAD, HARM[transport != "alt", .(step = paste0("harmonised hourly means (", transport, ")"), transport, sites = paste(sA, collapse = " "), asphalt_in_screen = TRUE, sampling = "hourly_mean", Q)], fill = TRUE)
fwrite(LAD[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "aermod_harmonisation_ladder.csv")); print(HARM)

# ---- plausibility strata ---------------------------------------------------------------------------------------------
dist_h <- sapply(sA, function(s) bearing(ALL_SITES[[s]], SOURCES$HiteMain[1:2])["dist"])
cls <- stab(pmax(sph, 0.5), hrh); clsl <- c("1" = "B", "2" = "C", "3" = "D", "4" = "E-F")
wsT <- cut(sph, quantile(sph[trh], c(0, 1/3, 2/3, 1), na.rm = TRUE), include.lowest = TRUE, labels = c("ws low", "ws mid", "ws high"))
bin <- cut(hrh, seq(0, 24, 3), right = FALSE, labels = sprintf("%02d-%02d", seq(0, 21, 3), seq(3, 24, 3)))
ratio_mask <- function(FP, m) { r <- ratio_by_site(Eh, FP, "Hite", trh & m, dh, th, site_mask = mh); median(r$q) }
STR <- rbindlist(lapply(names(KF), function(k) { FP <- KF[[k]]; all <- ratio_by_site(Eh, FP, "Hite", trh, dh, th, site_mask = mh)
  rows <- list(data.table(dimension = "site", stratum = names(all$q), Q = as.numeric(all$q)))
  for (b in levels(bin)) rows[[length(rows) + 1]] <- data.table(dimension = "hour bin", stratum = b, Q = ratio_mask(FP, bin == b & !is.na(bin)))
  for (w in levels(wsT)) rows[[length(rows) + 1]] <- data.table(dimension = "wind speed", stratum = w, Q = ratio_mask(FP, wsT == w & !is.na(wsT)))
  for (c in sort(unique(na.omit(cls)))) rows[[length(rows) + 1]] <- data.table(dimension = "stability (base classes)", stratum = clsl[as.character(c)], Q = ratio_mask(FP, cls == c & !is.na(cls)))
  rows[[length(rows) + 1]] <- data.table(dimension = "night/day", stratum = c("night 21-06", "day 09-18"), Q = c(ratio_mask(FP, hrh >= 21 | hrh < 6), ratio_mask(FP, hrh >= 9 & hrh < 18)))
  cbind(transport = k, Q_all = median(all$q), rbindlist(rows)) }))
STR[, lr := log(pmax(Q, 0.01)/Q_all)]
SC <- STR[, .(Q_all = Q_all[1],
  rmse_log_all_strata = sqrt(mean(lr[dimension != "night/day"]^2, na.rm = TRUE)),
  rmse_log_site = sqrt(mean(lr[dimension == "site"]^2)), rmse_log_hour = sqrt(mean(lr[dimension == "hour bin"]^2, na.rm = TRUE)),
  rmse_log_ws = sqrt(mean(lr[dimension == "wind speed"]^2, na.rm = TRUE)), rmse_log_stab = sqrt(mean(lr[dimension == "stability (base classes)"]^2, na.rm = TRUE)),
  site_spread_sd_log = sd(log(pmax(Q[dimension == "site"], 0.01))),
  dist_slope = { q <- Q[dimension == "site"]; s <- stratum[dimension == "site"]; coef(lm(log(pmax(q, 0.01)) ~ log(dist_h[paste0(s, ".dist")])))[2] },
  night_over_day = Q[stratum == "night 21-06"]/Q[stratum == "day 09-18"]), by = transport]
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 3), .SDcols = k]; d }
fwrite(num(STR), file.path(OUT, "transport_strata.csv")); fwrite(num(SC), file.path(OUT, "transport_scores.csv")); fwrite(num(HARM), file.path(OUT, "transport_harmonised_estimates.csv"))
print(num(dcast(STR, dimension + stratum ~ transport, value.var = "Q"))); print(num(SC))
# what the alternative kernel changes, one piece at a time (hourly harmonised, same estimator)
PIECE <- rbindlist(lapply(c("area", "sigma", "stab", "alt"), function(k) { FP <- fp_h(footprints_alt(sA, A$U, A$V, A$hr, k))
  data.table(kernel = k, Q = median(ratio_by_site(Eh, FP, "Hite", trh, dh, th, site_mask = mh)$q),
             night_Q = ratio_mask(FP, hrh >= 21 | hrh < 6), day_Q = ratio_mask(FP, hrh >= 9 & hrh < 18)) }))
PIECE <- rbind(data.table(kernel = "base", Q = HARM[transport == "base"]$Q, night_Q = STR[transport == "base" & stratum == "night 21-06"]$Q, day_Q = STR[transport == "base" & stratum == "day 09-18"]$Q), PIECE)
SHARE_STABLE <- data.table(item = c("share of transport hours in base class E-F", "share of base-kernel predicted Hite signal (sum over sites) from E-F hours"),
  value = c(mean(cls[trh] == 4, na.rm = TRUE), { p <- rowSums(sapply(sA, function(s) KF$base[[s]]$Hite), na.rm = TRUE); sum(p[trh & cls == 4], na.rm = TRUE)/sum(p[trh], na.rm = TRUE) }))
fwrite(num(PIECE), file.path(OUT, "alt_kernel_pieces.csv")); fwrite(num(SHARE_STABLE), file.path(OUT, "stable_class_share.csv")); print(num(PIECE)); print(SHARE_STABLE)
record("transport_plausibility", aermod_step63_config = LAD$Q[1], aermod_step52_config = LAD$Q[5],
       harm_base = HARM[transport == "base"]$Q, harm_alt = HARM[transport == "alt"]$Q, harm_aermod = HARM[transport == "AERMOD"]$Q,
       rmse_base = SC[transport == "base"]$rmse_log_all_strata, rmse_alt = SC[transport == "alt"]$rmse_log_all_strata, rmse_aermod = SC[transport == "AERMOD"]$rmse_log_all_strata)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
