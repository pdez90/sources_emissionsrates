# Step 43: plume chemistry for all of 2025 and co-pollutant screens for the H2S estimates.
#  (A) Network plume detection over 2025 (CCND only, CM8-scaled regional wind; CM8 H2S in Q1 2025 masked), attribution
#      by geometry + chemistry ("final") and by geometry alone (no circularity).  Emission ratio dX/dH2S per source and
#      Q_X = Q_H2S (2025 transport, step 30) x ratio x MW_X/34.08, against NEI 2020 / CDPHE TAC 2024.
#  (D1) Suncor vs P66 fingerprints from refinery event-sites whose wind points at one and not the other.
#  (D2) Traffic screen: rerun the 2025 H2S ratio estimator (and the null-source test) dropping 5-min steps with an NO2
#      or CO plume but no H2S.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
P <- load_panel(gases = TRUE); K <- load_keys()
tt <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); i <- match(as.numeric(tt), as.numeric(P$t))
X <- list(); for (k in c("h2s", SPECIES)) if (!is.null(P[[k]])) X[[k]] <- P[[k]][i, , drop = FALSE]
X$h2s[tt < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA                       # CM8 Q1 2025 start-up anomaly
W <- regional_wind(P, tt); D <- detect_events(tt, X, W$U, W$V); C <- chemistry(D$EV, D$SR)
EV <- C$EV; SR <- C$SR; EV[, quarter := paste0("Q", (as.integer(format(t0, "%m", tz = TZ_MST)) - 1) %/% 3 + 1)]
wcsv(EV, file.path(RESULTS, "events_2025.csv")); wcsv(SR, file.path(RESULTS, "event_sites_2025.csv"))
cat("2025 events:", nrow(EV), "\n"); print(EV[, .N, by = .(final, regime)][order(-N)]); print(EV[regime == "transport", .N, by = .(geom_attrib)])
cat(sprintf("chemistry agrees with geometry: %.0f%%\n", 100*C$agree))
# ---- (A) emission ratios and rates ----
PR <- rbindlist(lapply(c("final", "geom_attrib"), function(a) rbind(plume_ratios(EV, SR, "Hite", a), plume_ratios(EV, SR, "Refinery", a))))
qh <- c(Hite = K$invert_2024_2025$hite_2025_transport, Refinery = K$invert_2024_2025$refinery_2025_transport)
PR[, q_h2s := qh[source]][, mw := SPECIES_INFO$mw[match(species, SPECIES_INFO$sp)]]
PR[, tpy := q_h2s*ratio_ppb_per_ppb*mw/34.08][, tpy_lo := q_h2s*lo*mw/34.08][, tpy_hi := q_h2s*hi*mw/34.08]
PR[, circular := attribution == "final" & species %in% c("co", "benz", "no2")]
BU <- fread(file.path(REPO, "data", "reference", "bottomup_inventory.csv"))
BU <- rbind(BU[source == "Hite"], BU[source %in% c("Suncor", "P66"), .(source = "Refinery", tpy = sum(tpy)), by = .(sp, inventory)], fill = TRUE)
BUw <- dcast(BU, source + sp ~ inventory, value.var = "tpy"); setnames(BUw, "sp", "species"); PR <- merge(PR, BUw, all.x = TRUE, by = c("source", "species"))
# inverse cross-check: the H2S rate implied by an inventory value of species X and the measured ratio
PR[, implied_h2s_from_TAC := `CDPHE TAC 2024`/(ratio_ppb_per_ppb*mw/34.08)][, implied_h2s_from_NEI := `NEI 2020`/(ratio_ppb_per_ppb*mw/34.08)]
wcsv(PR, file.path(RESULTS, "plume_chemistry_2025.csv"))
print(PR[species %in% c("benz", "tol", "tvoc") & attribution == "geom_attrib", .(source, species, implied_h2s_from_TAC, implied_h2s_from_NEI)], digits = 3)
options(width = 220); print(PR[, .(source, attribution, species, n_events, ratio = signif(ratio_ppb_per_ppb, 3), tpy = signif(tpy, 3), lo = signif(tpy_lo, 3), hi = signif(tpy_hi, 3),
  TAC = signif(`CDPHE TAC 2024`, 3), NEI = signif(`NEI 2020`, 3))][order(source, species, attribution)])
PQ <- rbind(plume_ratios(EV, SR, "Hite", "geom_attrib", nb = 200, by = "quarter"), plume_ratios(EV, SR, "Refinery", "geom_attrib", nb = 200, by = "quarter"))
wcsv(PQ, file.path(RESULTS, "plume_chemistry_2025_by_quarter.csv")); print(dcast(PQ, source + species ~ group, value.var = "ratio_ppb_per_ppb"), digits = 2)
# ---- (D1) Suncor vs P66 ----
ref <- EV[final == "Refinery" | geom_attrib == "Refinery"]$ev; h0 <- "mh2s"
S2 <- SR[ev %in% ref & wspd >= TRANSPORT_MIN_WS & is.finite(get(h0)) & get(h0) > 0]
S2[, which_ := fifelse(dang_Suncor < 15 & dang_P66 > 25, "Suncor", fifelse(dang_P66 < 15 & dang_Suncor > 25, "P66", NA_character_))]
S2[, g := mapply(function(s, t) site_gain(s, t), site, tpeak)][, h := mh2s/g]
fp <- S2[!is.na(which_), c(list(n = .N, sites = paste(sort(unique(site)), collapse = ","), mean_dh2s = mean(h)),
  lapply(setNames(c("dso2", "dno2", "dco", "dtvoc", "dbenz", "dtol", "debz", "dxyl"), c("so2", "no2", "co", "tvoc", "benz", "tol", "ebz", "xyl")),
         function(cn) { ok <- is.finite(get(cn)); if (sum(ok) < 3) NA_real_ else sum(get(cn)[ok])*SPECIES_INFO[sp == sub("^d", "", cn)]$to_ppb/sum(h[ok]) })), by = which_]
wcsv(fp, file.path(RESULTS, "suncor_vs_p66_fingerprints_2025.csv")); print(fp, digits = 3)
# ---- (D2) traffic screen on the H2S ratio estimator ----
sites2 <- setdiff(SITE_LIST, c("CM6", "CM9")); U <- W$U; V <- W$V; sp2 <- sqrt(U^2 + V^2); hr <- mst_hour(tt); day <- day_of(tt)
EH <- enhancement(P$h2s[i, sites2]); EN <- list(no2 = enhancement(P$no2[i, sites2]), co = enhancement(P$co[i, sites2]))
NULLS <- list(NullN = c(39.830, -104.930, 3), NullE = c(39.810, -104.900, 3), NullSE = c(39.785, -104.905, 3), NullNW = c(39.835, -104.965, 3))
SOURCES0 <- SOURCES; SOURCES <- c(SOURCES0, NULLS)
FP <- footprints(sites2, U, V, hr); FPn <- lapply(names(NULLS), function(nm) footprints(sites2, U, V, hr, parts = c(PARTS, setNames(list(setNames(list(1), nm)), "Null"))))
SOURCES <- SOURCES0
cm8q1 <- list(CM8 = tt >= as.POSIXct("2025-04-01", tz = TZ_MST)); base <- !is.na(sp2) & sp2 >= TRANSPORT_MIN_WS
tm <- traffic_mask(EN, EH); both <- lapply(setNames(sites2, sites2), function(s) tm[[s]] & (if (s == "CM8") cm8q1$CM8 else TRUE))
cat(sprintf("traffic screen drops %.0f%% of transport steps (median over sites)\n", 100*median(sapply(sites2, function(s) mean(!tm[[s]][base])))))
rows <- list()
for (scr in c("none", "traffic")) { mk <- if (scr == "none") cm8q1 else both
  for (tg in c("Hite", "Refinery", "Suncor", "Asphalt")) { r <- ratio_by_site(EH, FP, tg, base, day, tt, site_mask = mk); ci <- boot_site_median(r$daily, nb = 300)
    rows[[length(rows) + 1]] <- data.table(screen = scr, source = tg, tpy = median(r$q), lo = ci[1], hi = ci[3]) }
  for (j in seq_along(NULLS)) { r <- ratio_by_site(EH, FPn[[j]], "Null", base, day, tt, site_mask = mk)
    rows[[length(rows) + 1]] <- data.table(screen = scr, source = names(NULLS)[j], tpy = median(r$q)) } }
TS <- rbindlist(rows, fill = TRUE); wcsv(TS, file.path(RESULTS, "h2s_traffic_screen_2025.csv")); print(TS, digits = 3)
nm <- function(scr) median(TS[screen == scr & grepl("^Null", source)]$tpy)
g <- function(src, sp_, a = "geom_attrib") PR[source == src & species == sp_ & attribution == a]$tpy
record("plume_chemistry_2025", n_events = nrow(EV), n_hite_final = sum(EV$final == "Hite"), n_refinery_final = sum(EV$final == "Refinery"),
  n_hite_geom_transport = sum(EV$geom_attrib == "Hite" & EV$regime == "transport"), n_refinery_geom_transport = sum(EV$geom_attrib == "Refinery" & EV$regime == "transport"),
  hite_tvoc = g("Hite", "tvoc"), hite_co = g("Hite", "co"), hite_so2 = g("Hite", "so2"), refinery_benz = g("Refinery", "benz"), refinery_tol = g("Refinery", "tol"),
  null_median_none = nm("none"), null_median_traffic = nm("traffic"),
  refinery_h2s_implied_by_tac_benz = PR[source == "Refinery" & species == "benz" & attribution == "geom_attrib"]$implied_h2s_from_TAC,
  hite_traffic = TS[screen == "traffic" & source == "Hite"]$tpy, refinery_traffic = TS[screen == "traffic" & source == "Refinery"]$tpy)
