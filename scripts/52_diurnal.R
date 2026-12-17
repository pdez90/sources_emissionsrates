# Step 52: does Hite emit more at some times of day? (new; nothing in R/ changed)
#  1. zeros-retained ratio (ratio_by_site, area split, instrument gain) by 3-h MST bin: 2025 with CM8-scaled wind (sites as
#     Part B of 30_invert.R), and Q4 2025 - Q2 2026 with Birch wind and Birch as receptor; day-block bootstrap; weekday/weekend.
#  2. model-free: mean enhancement at CM8 and Birch with wind from Hite (+/-20 deg) vs other sectors, by bin; Hite plume
#     events per 100 Hite-downwind transport hours, by bin (2025 events of step 43, Q4 events of step 20).
#  3. artefact baseline: a STEADY 20 t/yr Hite in the OSSE (R/osse.R) through the same binned estimator; AERMOD footprints
#     (../aermod_package, CM8 met 2025) as an independent dispersion model.
#  4. figure results/paper_figs/diurnal_hite.png + CSVs.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "diurnal"); FIG <- file.path(RESULTS, "paper_figs"); for (d in c(OUT, FIG)) dir.create(d, showWarnings = FALSE, recursive = TRUE)
NREP <- as.integer(envpath("DIURNAL_NREP", "10")); CORES <- as.integer(envpath("OSSE_CORES", "10"))
BINS <- sprintf("%02d-%02d", seq(0, 21, 3), seq(3, 24, 3)); hbin <- function(hr) factor(BINS[hr %/% 3 + 1], BINS)
wkend <- function(t) { w <- as.integer(format(t - 1800, "%u", tz = TZ_MST)); w >= 6 }
binned <- function(enh, FP, base, day, tt, bin, label, excl = "CM9", site_mask = NULL, nb = 300, extra = list()) {
  rbindlist(lapply(levels(bin), function(b) { m <- base & !is.na(bin) & bin == b
    r <- ratio_by_site(enh, FP, "Hite", m, day, tt, site_mask = site_mask); keep <- setdiff(names(r$q), excl)
    ci <- if (length(keep)) boot_site_median(r$daily[keep], nb = nb) else c(NA, NA, NA)
    c(list(frame = label, bin = b, Q = if (length(keep)) median(r$q[keep]) else NA_real_, lo = ci[1], hi = ci[3], n_sites = length(keep), n_steps = sum(m)), extra) }))
}
P <- load_panel(gases = FALSE); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)

# ---- 1a. 2025, CM8-scaled wind --------------------------------------------------------------------------------------
t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
W2 <- regional_wind(P, t2); U2 <- W2$U; V2 <- W2$V; sp2 <- sqrt(U2^2 + V2^2); hr2 <- mst_hour(t2); day2 <- day_of(t2)
s2 <- setdiff(SITE_LIST, c("CM6", "CM9")); enh2 <- enhancement(P$h2s[match(as.numeric(t2), as.numeric(P$t)), s2])
FP2 <- footprints(s2, U2, V2, hr2); cm8q1 <- list(CM8 = !(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST)))
tr2 <- !is.na(sp2) & sp2 >= TRANSPORT_MIN_WS; al2 <- !is.na(sp2); b2 <- hbin(hr2); we2 <- wkend(t2)
D <- list()
D[[1]] <- binned(enh2, FP2, tr2, day2, t2, b2, "2025 CM8 wind, transport", site_mask = cm8q1)
D[[2]] <- binned(enh2, FP2, al2, day2, t2, b2, "2025 CM8 wind, all hours", site_mask = cm8q1)
D[[3]] <- binned(enh2, FP2, tr2 & !we2, day2, t2, b2, "2025 CM8 wind, transport, weekdays", site_mask = cm8q1)
D[[4]] <- binned(enh2, FP2, tr2 & we2, day2, t2, b2, "2025 CM8 wind, transport, weekends", site_mask = cm8q1)
cat("2025 transport, all bins:", round(median(ratio_by_site(enh2, FP2, "Hite", tr2, day2, t2, site_mask = cm8q1)$q), 2), "\n")

# ---- 1b. Q4 2025 - Q2 2026, Birch wind, Birch receptor ----------------------------------------------------------------
tb <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-07-01 00:00:00", tz = TZ_MST), by = 300)
Wb <- regional_wind(P, tb, birch5 = b5); Ub <- Wb$U; Vb <- Wb$V; spb <- sqrt(Ub^2 + Vb^2); hrb <- mst_hour(tb); dayb <- day_of(tb)
eb <- enhancement(cbind(BIRCH = roll_mean(series_at(b5$t, b5$h2s, tb), 12, 9)))       # Birch as panel_q4 builds it
FPb <- footprints("BIRCH", Ub, Vb, hrb); trb <- !is.na(spb) & spb >= TRANSPORT_MIN_WS; bb <- hbin(hrb); web <- wkend(tb)
D[[5]] <- binned(eb, FPb, trb, dayb, tb, bb, "Q4 2025-Q2 2026 Birch wind+receptor, transport", excl = character())
D[[6]] <- binned(eb, FPb, !is.na(spb), dayb, tb, bb, "Q4 2025-Q2 2026 Birch wind+receptor, all hours", excl = character())
D[[7]] <- binned(eb, FPb, trb & !web, dayb, tb, bb, "Q4 2025-Q2 2026 Birch, transport, weekdays", excl = character())
D[[8]] <- binned(eb, FPb, trb & web, dayb, tb, bb, "Q4 2025-Q2 2026 Birch, transport, weekends", excl = character())
REAL <- rbindlist(D, fill = TRUE); fwrite(REAL[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "diurnal_ratio_by_bin.csv"))
print(dcast(REAL, bin ~ frame, value.var = "Q", fun.aggregate = function(x) round(x, 1)))

# ---- 2. model-free -------------------------------------------------------------------------------------------------
mf <- function(e, wf, ws, site, bin, label) {
  bh <- bearing(ALL_SITES[[site]], SOURCES$HitePoint[1:2])["bearing"]; ok <- is.finite(e) & is.finite(wf) & ws >= TRANSPORT_MIN_WS
  ins <- ok & abs(angdiff(wf, bh)) <= 20; out <- ok & abs(angdiff(wf, bh)) > 45
  rbindlist(lapply(levels(bin), function(b) { k <- !is.na(bin) & bin == b
    data.table(frame = label, site = site, bin = b, enh_from_hite = mean(e[ins & k]), enh_other = mean(e[out & k]), n_from_hite = sum(ins & k), n_other = sum(out & k)) }))
}
MF <- rbind(mf(enh2[, "CM8"]/site_gain("CM8", t2), wind_from(U2, V2), sp2, "CM8", b2, "2025, CM8 wind"),
            mf(eb[, "BIRCH"], wind_from(Ub, Vb), spb, "BIRCH", bb, "Q4 2025-Q2 2026, Birch wind"))
MF[, excess := enh_from_hite - enh_other]; fwrite(MF[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "diurnal_model_free.csv"))
# plume events per 100 Hite-downwind transport hours
dwn <- function(tt, U, V, sites) { wf <- wind_from(U, V); sp <- sqrt(U^2 + V^2); dw <- rep(FALSE, length(tt))
  for (s in sites) for (src in c("HiteMain", "HiteNorth")) { bd <- bearing(ALL_SITES[[s]], SOURCES[[src]][1:2]); if (bd["dist"] <= 3500) dw <- dw | (!is.na(wf) & abs(angdiff(wf, bd["bearing"])) <= 20) }
  dw & !is.na(sp) & sp >= TRANSPORT_MIN_WS }
evrate <- function(file, tt, U, V, sites, label) {
  EV <- fread(file, colClasses = list(character = c("t0", "t1"))); EV[, `:=`(t0 = as.POSIXct(t0, tz = TZ_MST), t1 = as.POSIXct(t1, tz = TZ_MST))]
  EV <- EV[final == "Hite"]; tm <- EV$t0 + (EV$t1 - EV$t0)/2; eb_ <- hbin(mst_hour(tm, 0)); dw <- dwn(tt, U, V, sites); bt <- hbin(mst_hour(tt))
  data.table(frame = label, bin = BINS, n_hite_events = as.integer(table(eb_)[BINS]), downwind_hours = as.numeric(tapply(dw, bt, sum)[BINS])/12)[, events_per_100h := 100*n_hite_events/downwind_hours][]
}
ER <- rbind(evrate(file.path(RESULTS, "events_2025.csv"), t2, U2, V2, setdiff(SITE_LIST, "CM9"), "2025 events (step 43, CM8 wind)"),
            { tq <- tb[tb <= as.POSIXct("2026-01-01", tz = TZ_MST)]; i <- seq_along(tq)
              evrate(file.path(RESULTS, "q4_2025_events.csv"), tq, Ub[i], Vb[i], c(SITE_LIST, "BIRCH"), "Q4 2025 events (step 20, Birch wind)") })
fwrite(ER[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "diurnal_plume_rate.csv")); print(ER)

# ---- 3a. steady-source artefact (OSSE, steady 20 t/yr, same binned estimator) ------------------------------------------
fr <- osse_frames()
art_sc <- list(list(name = "steady_S2", noise = TRUE, instr = TRUE, dsd = 0, var = "none", bg = FALSE, Q = 20),
               list(name = "steady_S5", noise = TRUE, instr = TRUE, dsd = 15, var = "none", bg = TRUE, Q = 20))
art1 <- function(r) { rnd <- osse_draw(fr, r); rows <- list()
  for (sc in art_sc) { FA <- truth_fp(fr$A, rnd, sc$dsd, "A"); FB <- truth_fp(fr$B, rnd, sc$dsd, "B"); S <- osse_synth(fr, rnd, sc, FA, FB)
    A <- fr$A; spA <- sqrt(A$U^2 + A$V^2); eA <- enhancement(S$pubA)
    x <- binned(eA, A$FP, !is.na(spA) & spA >= TRANSPORT_MIN_WS, A$day, A$t, hbin(A$hr), "2025 CM8 wind, transport", site_mask = A$site_mask, nb = 2)
    B <- fr$B; spB <- sqrt(B$U^2 + B$V^2); eB <- enhancement(S$X$h2s[, "BIRCH", drop = FALSE])
    y <- binned(eB, B$FP["BIRCH"], !is.na(spB) & spB >= TRANSPORT_MIN_WS, B$day, B$t, hbin(B$hr), "Q4 2025 Birch wind+receptor, transport", excl = character(), nb = 2)
    rows[[length(rows) + 1]] <- rbind(x, y)[, `:=`(scenario = sc$name, replicate = r)] }
  rbindlist(rows) }
ART <- rbindlist(parallel::mclapply(seq_len(NREP), art1, mc.cores = CORES))
ARTs <- ART[, .(Q_steady_median = median(Q, na.rm = TRUE), Q_steady_p05 = quantile(Q, 0.05, na.rm = TRUE, names = FALSE), Q_steady_p95 = quantile(Q, 0.95, na.rm = TRUE, names = FALSE)), by = .(scenario, frame, bin)]
fwrite(ARTs[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "diurnal_steady_source_artefact.csv")); print(dcast(ARTs, bin ~ scenario + frame, value.var = "Q_steady_median", fun.aggregate = function(x) round(x, 1)))

# ---- 3b. AERMOD footprints (CM8 met, 2025), hourly ------------------------------------------------------------------
af <- file.path(PROJECT, "aermod_package", "aermod_footprints.csv"); AER <- NULL
if (file.exists(af)) {
  A <- fread(af)[met == "CM8" & year == 2025 & group %in% c("HMAIN", "HNORTH", "SUNCOR")]
  d <- sprintf("%08d", A$date_mst_hour_ending); A[, t := as.POSIXct(sprintf("20%s-%s-%s", substr(d, 1, 2), substr(d, 3, 4), substr(d, 5, 6)), tz = TZ_MST) + as.integer(substr(d, 7, 8))*3600]
  A[, ppb := conc_ug_m3_per_gps*PPB_PER_UGM3]; W <- dcast(A, t + site ~ group, value.var = "ppb")
  th <- sort(unique(W$t)); ih <- match(as.numeric(th), as.numeric(t2)); ok <- !is.na(ih); th <- th[ok]; ih <- ih[ok]
  FA <- setNames(lapply(s2, function(s) { w <- W[site == s][match(as.numeric(th), as.numeric(t))]; list(Hite = HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH, Suncor = w$SUNCOR) }), s2)
  eh <- enh2[ih, , drop = FALSE]; sph <- sp2[ih]; hrh <- mst_hour(th); dh <- day_of(th); mh <- list(CM8 = cm8q1$CM8[ih])
  cat("AERMOD 2025 transport, all bins:", round(median(ratio_by_site(eh, FA, "Hite", !is.na(sph) & sph >= TRANSPORT_MIN_WS, dh, th, site_mask = mh)$q), 2), "\n")
  AER <- binned(eh, FA, !is.na(sph) & sph >= TRANSPORT_MIN_WS, dh, th, hbin(hrh), "2025 AERMOD (CM8 met), transport, hourly", site_mask = mh)
  fwrite(AER[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "diurnal_aermod_by_bin.csv")); print(AER)
}

# ---- 4. figure ------------------------------------------------------------------------------------------------------
F <- rbind(REAL[frame %in% c("2025 CM8 wind, transport", "Q4 2025-Q2 2026 Birch wind+receptor, transport")][, kind := "real data, Gaussian"],
           if (!is.null(AER)) AER[, kind := "real data, AERMOD footprints"],
           ARTs[scenario == "steady_S5", .(frame = sub("Q4 2025 Birch", "Q4 2025-Q2 2026 Birch", frame), bin, Q = Q_steady_median, lo = Q_steady_p05, hi = Q_steady_p95, kind = "steady 20 t/yr (OSSE): artefact")], fill = TRUE)
F[, panel := fifelse(grepl("Birch", frame), "Birch wind, Birch receptor (Q4 2025 - Q2 2026)", "CCND sites, CM8-scaled wind (2025)")]
fwrite(F[, .(panel, kind, frame, bin, Q = round(Q, 2), lo = round(lo, 2), hi = round(hi, 2))], file.path(FIG, "diurnal_hite.csv"))
png(file.path(FIG, "diurnal_hite.png"), width = 3000, height = 1300, res = 300); par(mfrow = c(1, 2), mar = c(4.5, 4.5, 2.5, 1), family = "sans")
kc <- c("real data, Gaussian" = "#1b6ca8", "real data, AERMOD footprints" = "#2e8b57", "steady 20 t/yr (OSSE): artefact" = "#c0392b")
for (pn in unique(F$panel)) { d <- F[panel == pn]; yl <- c(0, min(150, max(d$hi, d$Q, na.rm = TRUE)*1.05))
  plot(NA, xlim = c(0.5, 8.5), ylim = yl, xaxt = "n", xlab = "Hour of day (MST, 3-h bins)", ylab = "Hite H2S (t/yr)", main = pn, cex.main = 0.85)
  axis(1, at = 1:8, labels = BINS, cex.axis = 0.75); abline(h = 20, lty = 3, col = "grey50")
  ks <- intersect(names(kc), unique(d$kind)); off <- seq(-0.15, 0.15, length.out = length(ks))
  for (k in seq_along(ks)) { e <- d[kind == ks[k]]; x <- match(e$bin, BINS) + off[k]
    segments(x, pmin(e$lo, yl[2]), x, pmin(e$hi, yl[2]), col = kc[ks[k]], lwd = 1.5); lines(x, pmin(e$Q, yl[2]), col = kc[ks[k]], lwd = 1.2); points(x, pmin(e$Q, yl[2]), pch = 21, bg = kc[ks[k]], cex = 0.9) }
  legend("topright", ks, col = kc[ks], pt.bg = kc[ks], pch = 21, lwd = 1.2, cex = 0.6, bty = "n") }
dev.off(); cat("wrote", file.path(FIG, "diurnal_hite.png"), "\n")

# ---- 5. artefact-corrected profile: real / (steady-source estimate / 20 t/yr) ------------------------------------------
REALc <- fread(file.path(OUT, "diurnal_ratio_by_bin.csv"))[frame == "2025 CM8 wind, transport"]
ARTc <- fread(file.path(OUT, "diurnal_steady_source_artefact.csv"))[frame == "2025 CM8 wind, transport"]
CORR <- merge(REALc[, .(bin, Q_real = Q, lo, hi)], dcast(ARTc, bin ~ scenario, value.var = "Q_steady_median"), by = "bin")
CORR[, `:=`(factor_S5 = steady_S5/20, Q_corrected_S5 = 20*Q_real/steady_S5, lo_corrected_S5 = 20*lo/steady_S5, hi_corrected_S5 = 20*hi/steady_S5, Q_corrected_S2 = 20*Q_real/steady_S2)]
fwrite(CORR[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "diurnal_artefact_corrected.csv")); print(CORR, digits = 3)
