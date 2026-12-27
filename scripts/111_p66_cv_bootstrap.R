# Step 111: day-block bootstrap intervals for the held-out prediction-error differences of step 105 (owner's review, 18 Dec
# 2026). Frame, folds, joint NNLS and cases copied unchanged from scripts/105 (primary mask; both Suncor geometries). For each
# case the 5-fold day-block cross-validated squared errors are summed per day (all hours, and CM2 refinery-sector hours);
# the change in held-out SSE against P66 = 0 (same Suncor geometry) is then bootstrapped over days (B = 1000, days drawn with
# replacement, paired: the same days for both cases). Reports the point change (reproduces nnls_fits.csv), the 95% interval
# and the share of resamples in which the case predicts worse than P66 = 0.
# Output: results/p66_h2s_sensitivity/cv_bootstrap.csv. Env: P111_B (1000).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time()
OUT <- file.path(RESULTS, "p66_h2s_sensitivity")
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

P66G <- list(split = c(P66_tanks = 0.5, P66_rack = 0.5), tanks = c(P66_tanks = 1, P66_rack = 0), rack = c(P66_tanks = 0, P66_rack = 1))

f105 <- file.path(INTERIM, "s111_frame.rds"); saveRDS(list(H = H, P66G = P66G), f105)
B <- as.integer(Sys.getenv("P111_B", "1000")); RATES <- c(0, 0.5, 2, 5, 7)
set.seed(20261218); dd <- unique(H$day); fold <- setNames(sample(rep(1:5, length.out = length(dd))), dd)
nnfix <- function(d, R, g, sun0) { y <- d$o - R*(P66G[[g]][["P66_tanks"]]*d$P66_tanks + P66G[[g]][["P66_rack"]]*d$P66_rack)/TPY_PER_GS
  cols <- if (sun0) c("Hite", "Asphalt") else c("Hite", "Suncor", "Asphalt"); f <- nnls::nnls(as.matrix(d[, cols, with = FALSE]), y); setNames(f$x, cols) }
prd <- function(d, q, R, g) drop(as.matrix(d[, names(q), with = FALSE]) %*% q) + R*(P66G[[g]][["P66_tanks"]]*d$P66_tanks + P66G[[g]][["P66_rack"]]*d$P66_rack)/TPY_PER_GS
CASES <- rbind(CJ(g = names(P66G), R = RATES, sun0 = FALSE), data.table(g = "split", R = 7, sun0 = TRUE))
SG <- list(repo_centroid_20m = "Suncor_c20", fence_3m = "Suncor")
PD <- list()
for (sg in names(SG)) { D <- copy(H); D[, Suncor := get(SG[[sg]])]
  for (k in seq_len(nrow(CASES))) { g <- CASES$g[k]; R <- CASES$R[k]; sun0 <- CASES$sun0[k]
    cv <- rbindlist(lapply(1:5, function(f) { trn <- D[fold[as.character(day)] != f]; te <- D[fold[as.character(day)] == f]; qq <- nnfix(trn, R, g, sun0)
      data.table(day = te$day, site = te$site, sector = te$sector, e2 = (te$o - prd(te, qq, R, g))^2) }))
    PD[[length(PD) + 1]] <- cv[, .(sse = sum(e2), sse_cm2 = sum(e2[site == "CM2" & sector])), by = day][, `:=`(suncor_geometry = sg, p66_geometry = g, p66_tpy = R, suncor_fixed_0 = sun0)] } }
PD <- rbindlist(PD); PD[, case := paste(suncor_geometry, p66_geometry, p66_tpy, suncor_fixed_0)]
W <- dcast(PD, day ~ case, value.var = "sse", fill = 0); WC <- dcast(PD, day ~ case, value.var = "sse_cm2", fill = 0)
set.seed(111); IDX <- replicate(B, sample(nrow(W), nrow(W), TRUE))
bs <- function(M, a, r) { x <- M[[a]]; y <- M[[r]]; pt <- 100*(sum(x)/sum(y) - 1); bb <- apply(IDX, 2, function(i) 100*(sum(x[i])/sum(y[i]) - 1)); c(pt, quantile(bb, c(.025, .975), names = FALSE), mean(bb > 0)) }
CB <- unique(PD[, .(suncor_geometry, p66_geometry, p66_tpy, suncor_fixed_0, case)])[!(p66_tpy == 0 & !suncor_fixed_0 & p66_geometry == "split")]
CB[, ref := paste(suncor_geometry, "split 0 FALSE")]
CB[, c("cv_sse_change_pct", "lo", "hi", "p_worse") := as.list(bs(W, case, ref)), by = case]
CB[, c("cm2_sector_change_pct", "cm2_lo", "cm2_hi", "cm2_p_worse") := as.list(bs(WC, case, ref)), by = case]
NN <- fread(file.path(OUT, "nnls_fits.csv"))[mask == "primary"]; chk <- NN[CB, on = .(suncor_geometry, p66_geometry, p66_tpy, suncor_fixed_0)]
stopifnot(max(abs(chk$cv_sse_change_pct - chk$i.cv_sse_change_pct)) < 0.05, max(abs(chk$cm2_sector_cv_sse_change_pct - chk$cm2_sector_change_pct)) < 0.05); cat("point changes reproduce step 105\n")
CB[, `:=`(case = NULL, ref = NULL, n_days = nrow(W), B = B)]
fwrite(CB[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "cv_bootstrap.csv"))
options(width = 220); print(CB[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)])
