# Step 42: emission rates of every CCND species from Hite, the Suncor refinery and the highways (P66 is not modelled: it reports no H2S).
# 2025, CM8-scaled regional wind, transport hours (>= 0.8 m/s), CM6/CM9 excluded and CM8 Q1 2025 masked (as for H2S).
#   (1) zeros-retained ratio per target (dominance filter 0.3; others now include the highway line source);
#   (2) joint binned NNLS over Hite, Suncor, the asphalt plants and Highways;
#   (3) plume chemistry: Q_X = Q_H2S x (dX/dH2S in attributed Q4 2025 transport plumes) x MW_X/34.08.
# Non-H2S species are used as published (gain 1; no reference check).  NO2 is a lower bound on NOx (NO not measured).
# All sources are ground-level (H = 3 m; highways 1 m); a stack-height sensitivity (Hite 12 m, Suncor 30 m) is
# run for SO2, NO2 and CO.  Mass rates in metric t/yr; tVOC as isobutylene-equivalent.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
P <- load_panel(gases = TRUE); RP <- road_points(); HW <- RP[group == "Highways"]
t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); idx <- match(as.numeric(t2), as.numeric(P$t))
W <- regional_wind(P, t2); U <- W$U; V <- W$V; sp <- sqrt(U^2 + V^2); hr <- mst_hour(t2); day <- day_of(t2); wf <- wind_from(U, V)
sites <- setdiff(SITE_LIST, c("CM6", "CM9")); cm8q1 <- list(CM8 = !(t2 < as.POSIXct("2025-04-01", tz = TZ_MST)))
base_tr <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; base_all <- !is.na(sp)
build_fp <- function() { F <- footprints(sites, U, V, hr)
  for (s in sites) { d <- sapply(seq_len(nrow(HW)), function(k) bearing(ALL_SITES[[s]], c(HW$lat[k], HW$lon[k]))["dist"])
    F[[s]]$Highways <- footprint_points(s, U, V, hr, HW[d <= 6000][, w := 1/nrow(HW)]) }; F }
FP <- build_fp(); cat("footprints done\n")
SOURCES0 <- SOURCES; for (k in c("HiteMain", "HiteNorth")) SOURCES[[k]][3] <- 12; SOURCES[["Suncor"]][3] <- 30
FPst <- footprints(sites, U, V, hr); for (s in sites) FPst[[s]]$Highways <- FP[[s]]$Highways; SOURCES <- SOURCES0
# null-source test: fictitious ground-level points >= 2 km from Hite and Suncor (no known large source); the ratio
# estimate for a null point measures how much unrelated enhancement the estimator attributes to any upwind location
NULLS <- list(NullN = c(39.830, -104.930, 3), NullE = c(39.810, -104.900, 3), NullSE = c(39.785, -104.905, 3), NullNW = c(39.835, -104.965, 3))
SOURCES <- c(SOURCES0, NULLS); FPn <- list()
for (nm in names(NULLS)) { FPn[[nm]] <- footprints(sites, U, V, hr, parts = c(PARTS, setNames(list(setNames(list(1), nm)), "Null"))); for (s in sites) FPn[[nm]][[s]]$Highways <- FP[[s]]$Highways }
SOURCES <- SOURCES0
gain_fun <- function(k) if (k == "h2s") function(s, t) site_gain(s, t) else function(s, t) rep(1, length(t))
km_hw <- HW$km_total[1]
rows <- list(); nn <- list()
for (k in SPECIES_INFO$sp) { if (is.null(P[[k]])) next
  info <- SPECIES_INFO[sp == k]; enh <- enhancement(P[[k]][idx, sites]*info$to_ppb)
  gn <- if (k == "h2s") NULL else 1
  for (st in c("ground", if (k %in% c("so2", "no2", "co")) "stacks")) { F <- if (st == "ground") FP else FPst
    for (regime in c("transport", "all")) { if (st == "stacks" && regime == "all") next
      base <- if (regime == "transport") base_tr else base_all
      if (st == "ground" && regime == "transport") for (nm in names(NULLS)) { r <- ratio_by_site(enh, FPn[[nm]], "Null", base, day, t2, gain = gn, site_mask = cm8q1)
        if (length(r$q)) rows[[length(rows) + 1]] <- data.table(species = k, method = "ratio_null", heights = st, regime = regime, source = nm, n_sites = length(r$q), tpy = mass_rate(median(r$q), info$mw)) }
      for (tg in c("Hite", "Refinery", "Highways", if (k == "h2s") "Asphalt")) {
        r <- ratio_by_site(enh, F, tg, base, day, t2, gain = gn, site_mask = cm8q1); if (!length(r$q)) next
        ci <- if (regime == "transport") boot_site_median(r$daily, nb = 300) else c(NA, NA, NA)
        rows[[length(rows) + 1]] <- data.table(species = k, method = "ratio", heights = st, regime = regime, source = tg, n_sites = length(r$q),
          tpy = mass_rate(median(r$q), info$mw), lo = mass_rate(ci[1], info$mw), hi = mass_rate(ci[3], info$mw),
          site_min = mass_rate(min(r$q), info$mw), site_max = mass_rate(max(r$q), info$mw)) }
      if (regime == "transport") { q <- nnls_multi(enh, F, base, wf, sp, hr, t2, gain_fun(k), site_mask = cm8q1)
        rows[[length(rows) + 1]] <- data.table(species = k, method = "nnls", heights = st, regime = regime, source = names(q), n_sites = length(sites), tpy = mass_rate(q, info$mw)) }
    } }
  cat(k, "done\n")
}
R <- rbindlist(rows, fill = TRUE)
R <- rbind(R, R[method == "nnls" & source %in% c("Suncor", "P66"), .(source = "Refinery", tpy = sum(tpy), n_sites = n_sites[1]), by = .(species, method, heights, regime)], fill = TRUE)
R[source == "Highways", t_per_km := tpy/km_hw]
R <- merge(R, SPECIES_INFO[, .(species = sp, label, mw)], by = "species", sort = FALSE)
wcsv(R, file.path(RESULTS, "multipollutant_2025_estimates.csv"))
# plume chemistry (Q4 2025 event attribution)
EV <- fread(file.path(RESULTS, "q4_2025_events.csv")); SR <- fread(file.path(RESULTS, "q4_2025_event_sites.csv"), colClasses = list(character = "tpeak")); SR[, tpeak := as.POSIXct(tpeak, tz = TZ_MST)]
PR <- rbind(plume_ratios(EV, SR, "Hite"), plume_ratios(EV, SR, "Refinery"))
qh <- R[species == "h2s" & method == "ratio" & heights == "ground" & regime == "transport"]
PR[, q_h2s := qh$tpy[match(source, qh$source)]][, mw := SPECIES_INFO$mw[match(species, SPECIES_INFO$sp)]]
PR[, tpy := q_h2s*ratio_ppb_per_ppb*mw/34.08][, tpy_lo := q_h2s*lo*mw/34.08][, tpy_hi := q_h2s*hi*mw/34.08]
PR[, used_in_attribution := species %in% c("co", "benz", "no2")]
wcsv(PR, file.path(RESULTS, "multipollutant_plume_ratios_q4_2025.csv"))
# comparison with inventories
BU <- fread(file.path(REPO, "data", "reference", "bottomup_inventory.csv"))
BU <- rbind(BU[source %in% c("Hite", "Suncor")], BU[source == "Suncor", .(source = "Refinery", tpy = sum(tpy)), by = .(sp, inventory)], fill = TRUE)
BUw <- dcast(BU, source + sp ~ inventory, value.var = "tpy"); setnames(BUw, c("sp"), c("species"))
td <- R[method == "ratio" & heights == "ground" & regime == "transport", .(source, species, ratio_tpy = tpy, ratio_lo = lo, ratio_hi = hi)]
td <- merge(td, R[method == "nnls" & heights == "ground", .(source, species, nnls_tpy = tpy)], all = TRUE, by = c("source", "species"))
td <- merge(td, R[method == "ratio" & heights == "stacks" & regime == "transport", .(source, species, ratio_stacks_tpy = tpy)], all.x = TRUE, by = c("source", "species"))
td <- merge(td, PR[, .(source, species, plume_ratio_tpy = tpy)], all.x = TRUE, by = c("source", "species"))
CMP <- merge(td, BUw, all.x = TRUE, by = c("source", "species")); wcsv(CMP, file.path(RESULTS, "multipollutant_vs_inventories.csv"))
NL <- R[method == "ratio_null", .(null_median_tpy = median(tpy), null_max_tpy = max(tpy)), by = species]; CMP <- merge(CMP, NL, all.x = TRUE, by = "species")
wcsv(CMP, file.path(RESULTS, "multipollutant_vs_inventories.csv"))
options(width = 220); print(CMP[source %in% c("Hite", "Refinery", "Highways")][order(species, source)], digits = 3); print(PR, digits = 3)
g <- function(sp_, src) CMP[species == sp_ & source == src]$ratio_tpy
record("multipollutant_2025", hite_so2 = g("so2", "Hite"), refinery_so2 = g("so2", "Refinery"), hite_no2 = g("no2", "Hite"), refinery_no2 = g("no2", "Refinery"),
       refinery_benz = g("benz", "Refinery"), hite_h2s = g("h2s", "Hite"), refinery_h2s = g("h2s", "Refinery"), highways_h2s = g("h2s", "Highways"),
       h2s_null_median = NL[species == "h2s"]$null_median_tpy, h2s_null_max = NL[species == "h2s"]$null_max_tpy,
       highways_co_t_per_km = R[method == "ratio" & heights == "ground" & regime == "transport" & source == "Highways" & species == "co"]$t_per_km,
       hite_h2s_nnls = CMP[species == "h2s" & source == "Hite"]$nnls_tpy, refinery_benz_plume = PR[species == "benz" & source == "Refinery"]$tpy,
       refinery_benz_tac2024 = CMP[species == "benz" & source == "Refinery"]$`CDPHE TAC 2024`,
       asphalt_h2s_tac2024 = fread(file.path(REPO, "data", "reference", "bottomup_inventory.csv"))[sp == "h2s" & inventory == "CDPHE TAC 2024" & source %in% c("DenverRoofing", "Trumbull"), sum(tpy)])   # the two asphalt plants' reported H2S
