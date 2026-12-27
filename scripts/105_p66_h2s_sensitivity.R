# Step 105: Phillips 66 H2S sensitivity (owner's review, 18 Dec 2026: do not assume P66 H2S is zero only because no inventory
# reports it). Suncor geometry: the primary (SOURCES centroid, 20 m; P66 = 0 reproduces the published 2025 rates) and the
# fence polygon (3 m). P66 H2S fixed at 0, 0.5, 2, 5 and 7 t/yr (hypothetical), geometry split 50/50 between the 19 tanks (9.1 m) and
# the rack fugitives (2 m), and tanks only and rack only; plus "P66 explains it all": P66 7 t/yr with Suncor fixed at 0.
# Frame: as step 102 (copied unchanged: 2025, CM8-scaled wind, transport, 8 CCND sites, CM8 Q1 2025 masked, gain-corrected
#   enhancement; Suncor uniform fence 3 m), plus a Q1-2025-dropped run (step 104 sensitivity).
# For each fixed P66 rate R:
#   (1) the step-30 estimator: zeros-retained ratio (ratio_by_site, dominance 0.3) for Suncor and for Hite on the enhancement
#       minus R x P66 footprint (x instrument gain), median over sites with the day-block bootstrap interval (300 draws);
#   (2) joint NNLS on hourly means over all 8 sites (Hite, Suncor, asphalt free; P66 fixed): rates, day-block bootstrap
#       interval for Suncor (200 draws), in-sample and 5-fold day-block cross-validated SSE (all hours, and CM2 refinery-sector
#       hours), Gaussian log-likelihood difference against R = 0 from the CV SSE (n/2 log(SSE_R/SSE_0)), and per site the
#       predicted/observed ratio and wind-direction profile correlation in refinery-sector hours.
# Outputs: results/p66_h2s_sensitivity/ (ratio_estimator.csv, nnls_fits.csv, by_site.csv).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time()
OUT <- file.path(RESULTS, "p66_h2s_sensitivity"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
P <- load_panel(); t2 <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
i2 <- match(as.numeric(t2), as.numeric(P$t)); W <- regional_wind(P, t2); U <- W$U; V <- W$V; hr <- mst_hour(t2); day <- day_of(t2)
S <- setdiff(SITE_LIST, c("CM6", "CM9")); enh <- enhancement(P$h2s[i2, S, drop = FALSE]); sp <- sqrt(U^2 + V^2)
mask <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; cm8 <- !(t2 >= as.POSIXct("2025-01-01", tz = TZ_MST) & t2 < as.POSIXct("2025-04-01", tz = TZ_MST))
SUN <- suncor_fence_points(3); SUNC20 <- data.table(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], H = 20, w = 1)
PT <- p66_points("tanks"); PR <- p66_points("rack_fug")
CEN <- list(Suncor = c(mean(SUN$lat), mean(SUN$lon)), P66 = c(weighted.mean(PT$lat, PT$w), weighted.mean(PT$lon, PT$w)))
FPS <- parallel::mclapply(S, function(s) { f <- footprint(s, U, V, hr, HITE_SPLIT); a <- footprint(s, U, V, hr, ASPHALT_SPLIT)
  list(Hite = f, Asphalt = a, Suncor = fp_table(SITES[[s]], U, V, hr, SUN), Suncor_c20 = fp_table(SITES[[s]], U, V, hr, SUNC20),
       P66_tanks = fp_table(SITES[[s]], U, V, hr, PT), P66_rack = fp_table(SITES[[s]], U, V, hr, PR)) }, mc.cores = 8); names(FPS) <- S
# hourly rows = hour-end stamps (R/hourly.R hour_end(): the published value and the footprint of the trailing-hour wind there are clock-hour
# means; averaging the 12 stamps again was a two-hour smoothing; code audit 27 Dec 2026)
hid <- as.integer(floor((as.numeric(t2) - 1)/3600))
H <- rbindlist(lapply(S, function(s) { o <- enh[, s]/site_gain(s, t2); m <- mask & hour_end(t2) & is.finite(o) & is.finite(FPS[[s]]$Hite); if (s == "CM8") m <- m & cm8
  d <- data.table(site = s, h = hid[m], day = day[m], o = o[m], U = U[m], V = V[m]); for (k in names(FPS[[s]])) d[[k]] <- FPS[[s]][[k]][m]
  d[, c(list(n = .N, day = day[1]), lapply(.SD, mean)), by = .(site, h), .SDcols = c("o", "U", "V", names(FPS[[s]]))][n >= 1] }))
H[, wf := wind_from(U, V)]
BR <- rbindlist(lapply(S, function(s) data.table(site = s, b_suncor = bearing(SITES[[s]], CEN$Suncor)[["bearing"]], b_p66 = bearing(SITES[[s]], CEN$P66)[["bearing"]],
  d_suncor_m = bearing(SITES[[s]], CEN$Suncor)[["dist"]], d_p66_m = bearing(SITES[[s]], CEN$P66)[["dist"]], b_hite = bearing(SITES[[s]], SOURCES$HiteMain[1:2])[["bearing"]])))
H <- BR[H, on = "site"]; H[, sector := abs(angdiff(wf, b_suncor)) <= 30 | abs(angdiff(wf, b_p66)) <= 30]
H[, b_ref := (b_suncor + angdiff(b_p66, b_suncor)/2) %% 360]
print(BR); print(H[, .(hours = .N, sector_hours = sum(sector)), by = site])

P66G <- list(split = c(P66_tanks = 0.5, P66_rack = 0.5), tanks = c(P66_tanks = 1, P66_rack = 0), rack = c(P66_tanks = 0, P66_rack = 1))
RATES <- c(0, 0.5, 2, 5, 7); q1 <- t2 < as.POSIXct("2025-04-01", tz = TZ_MST); tr <- mask
MASKS <- list(primary = list(CM8 = cm8), Q1_2025_dropped = setNames(rep(list(!q1), length(S)), S))
SG <- list(repo_centroid_20m = "Suncor_c20", fence_3m = "Suncor")   # Suncor geometry: the primary (SOURCES centroid, 20 m) and the fence polygon
FPg <- function(sg) lapply(FPS, function(F) setNames(F[c("Hite", SG[[sg]], "Asphalt")], c("Hite", "Suncor", "Asphalt")))
RAT <- rbindlist(lapply(names(SG), function(sg) { FPr <- FPg(sg); rbindlist(lapply(names(MASKS), function(mn) rbindlist(lapply(names(P66G), function(g) rbindlist(lapply(c(RATES, -7), function(R) {
  sun0 <- R == -7; RR <- abs(R); e2 <- enh
  for (s in S) e2[, s] <- enh[, s] - RR*(P66G[[g]][["P66_tanks"]]*FPS[[s]]$P66_tanks + P66G[[g]][["P66_rack"]]*FPS[[s]]$P66_rack)/TPY_PER_GS*site_gain(s, t2)
  if (sun0 && g != "split") return(NULL)
  rows <- list(); for (tg in c("Suncor", "Hite")) { if (sun0 && tg == "Suncor") next
    FF <- if (sun0) lapply(FPr, function(F) F[c("Hite", "Asphalt")]) else FPr
    r <- ratio_by_site(e2, FF, tg, tr, day, t2, site_mask = MASKS[[mn]]); ci <- boot_site_median(r$daily, nb = 300)
    rows[[tg]] <- data.table(suncor_geometry = sg, mask = mn, p66_geometry = g, p66_tpy = RR, suncor_fixed_0 = sun0, target = tg, site_median = median(r$q), ci_lo = ci[1], ci_hi = ci[3], CM2 = if ("CM2" %in% names(r$q)) r$q[["CM2"]] else NA_real_, n_sites = length(r$q)) }
  rbindlist(rows) })))))) }))
fwrite(RAT[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 4) else x)], file.path(OUT, "ratio_estimator.csv")); print(RAT[mask == "primary" & p66_geometry == "split"])
pub <- fread(file.path(RESULTS, "estimates.csv"))[part == "B_cm8wind" & regime == "transport" & period == "2025"]
stopifnot(abs(RAT[suncor_geometry == "repo_centroid_20m" & mask == "primary" & p66_tpy == 0 & p66_geometry == "split" & target == "Suncor"]$site_median - pub[target == "Suncor"]$site_median) < 1e-6,
  abs(RAT[suncor_geometry == "repo_centroid_20m" & mask == "primary" & p66_tpy == 0 & p66_geometry == "split" & target == "Hite"]$site_median - pub[target == "Hite"]$site_median) < 1e-6)
cat("P66 = 0 reproduces the primary Hite and Suncor\n")
H[, q1h := h*3600 + 3600 < as.numeric(as.POSIXct("2025-04-01", tz = TZ_MST))]
set.seed(20261218); dd <- unique(H$day); fold <- setNames(sample(rep(1:5, length.out = length(dd))), dd)
nnfix <- function(d, R, g, sun0) { y <- d$o - R*(P66G[[g]][["P66_tanks"]]*d$P66_tanks + P66G[[g]][["P66_rack"]]*d$P66_rack)/TPY_PER_GS
  cols <- if (sun0) c("Hite", "Asphalt") else c("Hite", "Suncor", "Asphalt"); f <- nnls::nnls(as.matrix(d[, cols, with = FALSE]), y); setNames(f$x, cols) }
prd <- function(d, q, R, g) drop(as.matrix(d[, names(q), with = FALSE]) %*% q) + R*(P66G[[g]][["P66_tanks"]]*d$P66_tanks + P66G[[g]][["P66_rack"]]*d$P66_rack)/TPY_PER_GS
CASES <- rbind(CJ(g = names(P66G), R = RATES, sun0 = FALSE), data.table(g = "split", R = 7, sun0 = TRUE))
NN <- list(); BS <- list()
for (sg in names(SG)) for (mn in names(MASKS)) { D <- copy(if (mn == "primary") H else H[q1h == FALSE]); D[, Suncor := get(SG[[sg]])]
  for (k in seq_len(nrow(CASES))) { g <- CASES$g[k]; R <- CASES$R[k]; sun0 <- CASES$sun0[k]; q <- nnfix(D, R, g, sun0); p <- prd(D, q, R, g)
    set.seed(1); udays <- unique(D$day); bq <- replicate(200, { b <- sample(udays, length(udays), TRUE); Db <- D[data.table(day = b), on = "day", allow.cartesian = TRUE]; x <- nnfix(Db, R, g, sun0); if (sun0) 0 else x[["Suncor"]] })*TPY_PER_GS
    cv <- rbindlist(lapply(1:5, function(f) { trn <- D[fold[as.character(day)] != f]; te <- D[fold[as.character(day)] == f]; qq <- nnfix(trn, R, g, sun0); data.table(site = te$site, sector = te$sector, o = te$o, p = prd(te, qq, R, g)) }))
    NN[[length(NN) + 1]] <- data.table(suncor_geometry = sg, mask = mn, p66_geometry = g, p66_tpy = R, suncor_fixed_0 = sun0, Q_hite = q[["Hite"]]*TPY_PER_GS, Q_suncor = if (sun0) 0 else q[["Suncor"]]*TPY_PER_GS,
      suncor_lo = quantile(bq, .025, names = FALSE), suncor_hi = quantile(bq, .975, names = FALSE), Q_asphalt = q[["Asphalt"]]*TPY_PER_GS, n_hours = nrow(D),
      sse_in = sum((D$o - p)^2), sse_cv = sum((cv$o - cv$p)^2), sse_cv_cm2_sector = cv[site == "CM2" & sector == TRUE, sum((o - p)^2)], n_cm2_sector = cv[site == "CM2" & sector == TRUE, .N])
    D[, p_ := p]
    BS[[length(BS) + 1]] <- D[sector == TRUE, .(obs = mean(o), pred = mean(p_), pred_over_obs = sum(p_)/sum(o)), by = site][
      D[abs(angdiff(wf, b_ref)) <= 60, .(n = .N, o = mean(o), p = mean(p_)), by = .(site, bin = wf %/% 10)][n >= 10, .(profile_cor = cor(o, p)), by = site], on = "site"][, `:=`(suncor_geometry = sg, mask = mn, p66_geometry = g, p66_tpy = R, suncor_fixed_0 = sun0)] } }
NN <- rbindlist(NN); BS <- rbindlist(BS)
NN[, ref := sse_cv[p66_tpy == 0 & !suncor_fixed_0 & p66_geometry == "split"][1], by = .(suncor_geometry, mask)]
NN[, `:=`(dloglik_cv_vs_0 = -n_hours/2*log(sse_cv/ref), cv_sse_change_pct = 100*(sse_cv/ref - 1))][, ref := NULL]
NN[, ref2 := sse_cv_cm2_sector[p66_tpy == 0 & !suncor_fixed_0 & p66_geometry == "split"][1], by = .(suncor_geometry, mask)][, `:=`(cm2_sector_cv_sse_change_pct = 100*(sse_cv_cm2_sector/ref2 - 1), dloglik_cm2_sector = -n_cm2_sector/2*log(sse_cv_cm2_sector/ref2))][, ref2 := NULL]
fwrite(NN[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 5) else x)], file.path(OUT, "nnls_fits.csv"))
fwrite(BS[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)], file.path(OUT, "by_site.csv"))
options(width = 230); print(NN[, .(suncor_geometry, mask, p66_geometry, p66_tpy, suncor_fixed_0, Q_hite, Q_suncor, suncor_lo, suncor_hi, cv_sse_change_pct, dloglik_cv_vs_0, cm2_sector_cv_sse_change_pct, dloglik_cm2_sector)])
print(dcast(BS[suncor_geometry == "repo_centroid_20m" & mask == "primary" & p66_geometry == "split"], site ~ paste0(p66_tpy, ifelse(suncor_fixed_0, "_S0", "")), value.var = "pred_over_obs"))
print(dcast(BS[suncor_geometry == "repo_centroid_20m" & mask == "primary" & p66_geometry == "split"], site ~ paste0(p66_tpy, ifelse(suncor_fixed_0, "_S0", "")), value.var = "profile_cor"))
n0 <- NN[suncor_geometry == "repo_centroid_20m" & mask == "primary" & p66_tpy == 0 & suncor_fixed_0 == FALSE][1]   # joint NNLS Hite / Suncor / asphalt, no P66 (21 Dec 2026 key for the website)
record("p66_h2s_sensitivity", joint_nnls_hite = n0$Q_hite, joint_nnls_suncor = n0$Q_suncor, joint_nnls_asphalt = n0$Q_asphalt)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
