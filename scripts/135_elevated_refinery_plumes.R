# Step 135: do Suncor's tall, hot stacks explain part of the refinery signal, and can the monitors tell stack from ground releases?
# 1. Stack table: every Suncor (NEI facility 1099511) SO2 release point in the 2020 NEI, with height, diameter, temperature and exit
#    velocity -> data/reference/suncor_stacks_nei2020.csv. NEI gives one shared position for nearly all stacks (a facility point), so
#    the stacks are not resolved horizontally. No building downwash (no building data). Flares are taken with the NEI stack values.
# 2. AERMOD (step 127 runstream, met and receptors, 2025, CM8 met; as step 63) with two groups added: ELEV, all stacks together,
#    each weighted by its share of the facility's SO2, 1 g/s in total; FENCE, the fence polygon as an area source at 3 m, 1 g/s;
#    and Birch Street as a receptor. Hite (HMAIN, HNORTH) as in step 127; asphalt plants from the repo Gaussian kernel (as step 63).
#    Output data/aermod/aermod_elevated_footprints.csv.gz. A second kernel set uses the repo Gaussian for every source (stacks with
#    Briggs final rise, R/p66.R) to show how far the answer depends on the dispersion model.
# 3. Test with SO2, whose emission is reported (207.7 t/yr in 2020, nearly all from stacks): hourly enhancements (6-h rolling 10th
#    percentile baseline; >= 9 of 12 values), T101 sites CM1, CM2, CM6, CM7, CM8, CM10 (CM8 from 2 Apr), wind >= 0.8 m/s.
#    Nothing is tuned to the reported value.
# 4. H2S (same sites plus Birch Street in Q4) and benzene: fits with ground only, stacks only and both.
#    Intervals: 500 day-block bootstraps. Cross-validation: five day-block folds.
# 5. Known-source simulation (20 replicates): known stack and ground H2S rates plus the real hourly enhancement of the same site shifted
#    by 30-200 days. "same kernel": truth and fit use AERMOD. "other kernel": truth from the Gaussian set, fit with AERMOD.
# AERMOD has no 2025 value for calm or missing-met hours, which include every daytime hour from May and every hour from
#    September 2025 (step 127), so the AERMOD fits cover January-August, mostly nights, and Birch Street (from October) enters only the Gaussian ones. The Gaussian set is given for all hours and
#    for the hours AERMOD has.
# Env: AERMOD_EXE (as step 127), AERMOD_REUSE=1 keeps the footprint file. Outputs: results/elevated_plumes/.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); suppressPackageStartupMessages({ library(ggplot2); library(sf) }); T0 <- Sys.time(); options(width = 220)
OUT <- file.path(RESULTS, "elevated_plumes"); dir.create(OUT, showWarnings = FALSE); sg <- function(d, k = 4) { d <- copy(d); n <- names(d)[sapply(d, is.double)]; d[, (n) := lapply(.SD, signif, k), .SDcols = n][] }
utm <- function(lat, lon) st_coordinates(st_transform(st_sfc(lapply(seq_along(lat), function(i) st_point(c(lon[i], lat[i]))), crs = 4326), 32613))
# ---- 1. stacks ----
N <- fread(file.path(REPO, "data", "external", "nei2020_adams_denver.csv"))[facility_id == 1099511]; T_ <- 0.90718474
ST <- N[poll == "SO2", .(so2_t_yr = sum(ann_value)*T_, height_m = stkhgt[1]*0.3048, diam_m = stkdiam[1]*0.3048, temp_k = (stktemp[1] - 32)/1.8 + 273.15, vel_m_s = stkvel[1]*0.3048, lat = latitude[1], lon = longitude[1], scc = scc[1], n_par = uniqueN(paste(stkhgt, stkdiam, stktemp, stkvel))), by = rel_point_id][order(-so2_t_yr)]
stopifnot(all(ST$n_par == 1), !anyNA(ST[, .(height_m, diam_m, temp_k, vel_m_s)])); ST[, n_par := NULL][, w := so2_t_yr/sum(so2_t_yr)]
REP <- c(so2 = sum(ST$so2_t_yr), h2s = N[poll == "7783064", sum(ann_value)]*T_, benz = N[poll == "71432", sum(ann_value)]*T_)
rf <- file.path(REPO, "data", "reference", "suncor_stacks_nei2020.csv"); writeLines("# Suncor Commerce City SO2 release points, EPA 2020 NEI point file (data/external/nei2020_adams_denver.csv, facility 1099511), metric units; w = share of facility SO2. Written by scripts/135.", rf)
fwrite(sg(ST, 8), rf, append = TRUE, col.names = TRUE); cat(sprintf("%d stacks, SO2 %.1f t/yr; SO2-weighted height %.0f m; reported H2S %.2f, benzene %.2f t/yr (2020 NEI)\n", nrow(ST), REP["so2"], sum(ST$w*ST$height_m), REP["h2s"], REP["benz"]))
# ---- 2. AERMOD ----
FPF <- file.path(AERMOD_DIR, "aermod_elevated_footprints.csv.gz"); GR <- c("HMAIN", "HNORTH", "ELEV", "FENCE"); T6 <- c("CM1", "CM2", "CM6", "CM7", "CM8", "CM10"); RB <- utm(BIRCH[1], BIRCH[2])
if (Sys.getenv("AERMOD_REUSE") != "1" || !file.exists(FPF)) {
  EXE <- normalizePath(envpath("AERMOD_EXE", file.path(PROJECT, "aermod_package", "bin", "aermod")), mustWork = TRUE); L <- readLines(file.path(AERMOD_DIR, "aermod_CM8_2025.inp"))
  xs <- utm(ST$lat, ST$lon); id <- sprintf("S%03d", seq_len(nrow(ST))); F <- P66_REF("suncor_fence_polygon.csv"); xf <- utm(F$lat, F$lon); ar <- sum(xf[, 1]*c(xf[-1, 2], xf[1, 2]) - c(xf[-1, 1], xf[1, 1])*xf[, 2])/2; if (ar > 0) xf <- xf[rev(seq_len(nrow(xf))), ]
  vv <- split(seq_len(nrow(xf)), (seq_len(nrow(xf)) - 1) %/% 4)
  src <- c(rbind(sprintf("   LOCATION  %s     POINT  %.1f %.1f 0.0", id, xs[, 1], xs[, 2]), sprintf("   SRCPARAM  %s     %.6E %.2f %.2f %.3f %.3f", id, ST$w, ST$height_m, ST$temp_k, ST$vel_m_s, ST$diam_m)),
    sprintf("   LOCATION  FENCE    AREAPOLY %.1f %.1f 0.0", xf[1, 1], xf[1, 2]), sprintf("   SRCPARAM  FENCE    %.6E 3.0 %d", 1/(abs(ar)), nrow(xf)), sapply(vv, function(k) paste("   AREAVERT  FENCE   ", paste(sprintf("%.1f %.1f", xf[k, 1], xf[k, 2]), collapse = " "))))
  grp <- c(sapply(split(id, (seq_along(id) - 1) %/% 8), function(k) paste("   SRCGROUP  ELEV    ", paste(k, collapse = " "))), "   SRCGROUP  FENCE    FENCE")
  L <- L[!grepl("^ +(LOCATION|SRCPARAM|SRCGROUP) +(SUNCOR|P66)", L) & !grepl("POSTFILE.*(SUNCOR|P66)", L)]
  i <- grep("URBANSRC", L); L <- append(L, src, i - 1); i <- grep("SO FINISHED", L); L <- append(L, grp, i - 1); i <- grep("RE FINISHED", L); L <- append(L, sprintf("   DISCCART  %.1f %.1f", RB[1], RB[2]), i - 1)
  i <- grep("OU FINISHED", L); L <- append(L, sprintf("   POSTFILE  1 %-8s PLOT post_CM8_2025_%s.plt", c("ELEV", "FENCE"), c("ELEV", "FENCE")), i - 1)
  writeLines(L, file.path(AERMOD_DIR, "aermod_elevated_CM8_2025.inp")); d <- file.path(envpath("AERMOD_WORK", tempdir()), "elevated_CM8_2025"); dir.create(d, showWarnings = FALSE, recursive = TRUE)
  writeLines(L, file.path(d, "aermod.inp")); for (e in c("sfc", "pfl")) file.copy(file.path(AERMOD_DIR, "met", paste0("hite_CM8_2025.", e)), d, overwrite = TRUE)
  system(sprintf("cd '%s' && '%s' > screen.txt 2>&1", d, EXE)); ok <- any(grepl("AERMOD Finishes Successfully", readLines(file.path(d, "aermod.out")))); if (!ok) { print(tail(readLines(file.path(d, "aermod.out")), 60)); stop("AERMOD failed") }
  RC <- fread(file.path(AERMOD_DIR, "receptors_ccnd.csv"), colClasses = list(character = c("from", "to"))); RC[, `:=`(f = fifelse(from == "" | is.na(from), "00000000", format(as.Date(from), "%y%m%d00")), t = fifelse(to == "" | is.na(to), "99999999", format(as.Date(to), "%y%m%d00")))]
  RC <- rbind(RC[, .(site, x = round(utm_x, 1), y = round(utm_y, 1), f, t)], data.table(site = "BIRCH", x = round(RB[1], 1), y = round(RB[2], 1), f = "00000000", t = "99999999"))
  O <- rbindlist(lapply(GR, function(g) { z <- fread(cmd = sprintf("grep -v '^\\*' '%s'", file.path(d, sprintf("post_CM8_2025_%s.plt", g))), header = FALSE)[, .(x = round(V1, 1), y = round(V2, 1), conc = V3, date = sprintf("%08d", as.integer(V9)))]
    merge(z, RC, by = c("x", "y"), allow.cartesian = TRUE)[date > f & date <= t, .(group = g, site, date_mst_hour_ending = date, conc_ug_m3_per_gps = conc)] }))
  stopifnot(all(O[, .N, by = .(group, date_mst_hour_ending)]$N == 11)); setorder(O, group, date_mst_hour_ending, site); fwrite(O, FPF) }
A <- fread(FPF, colClasses = list(character = "date_mst_hour_ending")); A[, h := as.numeric(as.POSIXct(paste0("20", substr(date_mst_hour_ending, 1, 6)), format = "%Y%m%d", tz = TZ_MST))/3600 + as.integer(substr(date_mst_hour_ending, 7, 8))]
OLD <- fread(AERMOD_FP)[met == "CM8" & year == 2025 & group == "HMAIN" & is.finite(conc_ug_m3_per_gps)][, date := sprintf("%08d", as.integer(date_mst_hour_ending))]; cm <- merge(A[group == "HMAIN"], OLD, by.x = c("site", "date_mst_hour_ending"), by.y = c("site", "date")); cat("Hite footprint against step 127, largest difference:", max(abs(cm$conc_ug_m3_per_gps.x - cm$conc_ug_m3_per_gps.y)), "ug/m3 per g/s\n")
AW <- dcast(A, h + site ~ group, value.var = "conc_ug_m3_per_gps"); bad <- AW[, .(z = all(HMAIN + HNORTH + ELEV + FENCE == 0)), by = h][z == TRUE]$h   # AERMOD writes 0 for calm and missing hours (as step 127)
AW[h %in% bad, (GR) := NA]; cat("hours AERMOD cannot compute (set to NA):", length(bad), "\n")
# ---- 3. hourly frame ----
P <- load_panel(gases = TRUE); tt <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); ip <- match(as.numeric(tt), as.numeric(P$t)); W <- regional_wind(P, tt); hr <- mst_hour(tt); hh <- ceiling(as.numeric(tt)/3600)
X <- apply_conc_exclusions(P); SUN <- suncor_fence_points(3); STP <- ST[, .(lat, lon, H = NA_real_, w, hs = height_m, d = diam_m, Ts = temp_k, vs = vel_m_s)]
b5 <- birch_five_min(); ib <- match(as.numeric(tt), as.numeric(b5$t)); SS <- c(T6, "BIRCH"); wsp <- sqrt(W$U^2 + W$V^2)
MK <- function(g, s) { if (s == "BIRCH") { if (g != "h2s") return(NULL); return(enhancement(cbind(BIRCH = b5$h2s[ib]))[, 1]) }; y <- if (g == "h2s") X$h2s[ip, s] else P[[g]][ip, s]; if (s == "CM8") y[tt < as.POSIXct("2025-04-02", tz = TZ_MST)] <- NA; e <- enhancement(matrix(y, ncol = 1, dimnames = list(NULL, s)))[, 1]; if (g == "h2s") e/site_gain(s, tt) else e }
GP <- rbindlist(parallel::mclapply(SS, function(s) { rec <- ALL_SITES[[s]]; data.table(site = s, h = hh, g_Ground = fp_table(rec, W$U, W$V, hr, SUN), g_Stacks = fp_table(rec, W$U, W$V, hr, STP), g_Hite = footprint(s, W$U, W$V, hr, HITE_SPLIT, t = tt), g_Asphalt = footprint(s, W$U, W$V, hr, ASPHALT_SPLIT, t = tt), ws = wsp, U = W$U, V = W$V)[, lapply(.SD, mean), by = .(site, h)] }, mc.cores = 7))
OB <- rbindlist(lapply(c("so2", "h2s", "benz"), function(g) rbindlist(lapply(SS, function(s) { y <- MK(g, s); if (is.null(y)) return(NULL); data.table(poll = g, site = s, h = hh, y = y)[, .(n = sum(is.finite(y)), o = mean(y, na.rm = TRUE)), by = .(poll, site, h)][n >= 9] }))))
H <- merge(merge(OB, GP, by = c("site", "h")), AW, by = c("site", "h")); H <- H[is.finite(ws) & ws >= TRANSPORT_MIN_WS]; MW <- c(so2 = 64.06, h2s = 34.08, benz = 78.11); H[, k := 28.64/MW[poll]]
# footprints in ppb of each gas per g/s; the Gaussian ones are in ppb of H2S
H[, `:=`(a_Stacks = ELEV*k, a_Ground = FENCE*k, a_Hite = (HITE_SPLIT$HiteMain*HMAIN + HITE_SPLIT$HiteNorth*HNORTH)*k, a_Asphalt = g_Asphalt/PPB_PER_UGM3*k)]; for (v in c("Stacks", "Ground", "Hite", "Asphalt")) H[, paste0("g_", v) := get(paste0("g_", v))/PPB_PER_UGM3*k]
H[, `:=`(day = floor((h - 1 - 7)/24), hod = (h - 1 - 7) %% 24, wf = wind_from(U, V))][, night := hod < 8 | hod >= 18]; br <- sapply(SS, function(s) bearing(ALL_SITES[[s]], c(mean(SUN$lat), mean(SUN$lon)))[["bearing"]])
H[, suncor_dom := abs(angdiff(wf, br[site])) <= 30 & (g_Hite + g_Asphalt) < 0.3*(g_Stacks + g_Ground)]
cat("hours:\n"); print(dcast(H, site ~ poll, value.var = "o", fun.aggregate = length)); print(H[poll == "so2", .(mean_stack_footprint = mean(a_Stacks, na.rm = TRUE), mean_ground_footprint = mean(a_Ground, na.rm = TRUE), gauss_stacks = mean(g_Stacks), gauss_ground = mean(g_Ground)), by = .(site, night)][order(site)])
SUB <- list("all transport hours" = quote(!is.na(h)), "Suncor-dominant hours" = quote(suncor_dom == TRUE), day = quote(night == FALSE), night = quote(night == TRUE))
MOD <- list("ground only" = c("Ground", "Hite", "Asphalt"), "stacks only" = c("Stacks", "Hite", "Asphalt"), both = c("Stacks", "Ground", "Hite", "Asphalt"))
agg <- function(d, cols) { M <- as.matrix(d[, cols, with = FALSE]); list(M = M, o = d$o, day = match(d$day, unique(d$day))) }
fitq <- function(M, o) nnls::nnls(M, o)$x*TPY_PER_GS
# bootstrap through per-day cross products (NNLS from the normal equations)
nn_xx <- function(XX, Xy) { R <- chol(XX + diag(1e-12*max(diag(XX), 1e-12), nrow(XX))); nnls::nnls(R, backsolve(R, Xy, transpose = TRUE))$x*TPY_PER_GS }
bootq <- function(z, B = 500) { p <- ncol(z$M); nd <- max(z$day); C <- matrix(0, nd, p*p); Y <- matrix(0, nd, p); for (i in 1:p) { Y[, i] <- rowsum(z$M[, i]*z$o, z$day)[, 1]; for (j in 1:p) C[, (j - 1)*p + i] <- rowsum(z$M[, i]*z$M[, j], z$day)[, 1] }
  set.seed(135); t(replicate(B, { w <- tabulate(sample.int(nd, nd, TRUE), nd); nn_xx(matrix(w %*% C, p), drop(w %*% Y)) })) }
cvr2 <- function(z) { set.seed(135); f <- sample(rep(1:5, length.out = max(z$day)))[z$day]; p <- numeric(length(z$o)); for (k in 1:5) p[f == k] <- z$M[f == k, , drop = FALSE] %*% (fitq(z$M[f != k, , drop = FALSE], z$o[f != k])/TPY_PER_GS); c(1 - sum((z$o - p)^2)/sum((z$o - mean(z$o))^2), cor(z$o, p)) }
KN <- c(a = "AERMOD", g = "Gaussian, all hours", c = "Gaussian, AERMOD hours")
one <- function(pl, kk, sn, mn) { d <- H[poll == pl]; if (kk != "g") d <- d[is.finite(a_Stacks)]; kn <- if (kk == "a") "a" else "g"; d <- d[eval(SUB[[sn]], d)]; src <- MOD[[mn]]; z <- agg(d, paste0(kn, "_", src)); q <- fitq(z$M, z$o); B <- bootq(z); cv <- cvr2(z)
  data.table(pollutant = pl, kernel = KN[[kk]], hours = sn, model = mn, source = src, t_yr = q, lo = apply(B, 2, quantile, .025), hi = apply(B, 2, quantile, .975), n_hours = nrow(d), n_days = max(z$day), cv_R2 = cv[1], cv_cor = cv[2]) }
J <- CJ(pl = c("so2", "h2s", "benz"), kn = names(KN), sn = names(SUB), mn = names(MOD), sorted = FALSE); FIT <- rbindlist(parallel::mclapply(seq_len(nrow(J)), function(i) one(J$pl[i], J$kn[i], J$sn[i], J$mn[i]), mc.cores = 10))
FIT[, reported_2020_t_yr := REP[pollutant]][!source %in% c("Stacks", "Ground"), reported_2020_t_yr := NA]; fwrite(sg(FIT), file.path(OUT, "fits.csv"))
cat("\nSO2, fit:\n"); print(sg(FIT[pollutant == "so2" & source %in% c("Stacks", "Ground")], 3)[, !"pollutant"], nrows = 60); cat("\nH2S, AERMOD:\n"); print(sg(FIT[pollutant == "h2s" & kernel == "AERMOD"], 3)[, !c("pollutant", "kernel")], nrows = 60); cat("\nbenzene, AERMOD:\n"); print(sg(FIT[pollutant == "benz" & kernel == "AERMOD" & source %in% c("Stacks", "Ground")], 3)[, !c("pollutant", "kernel")], nrows = 60)
# SO2 zeros-retained ratio, stacks as the only source: every hour with a stack footprint above 5% of the site's 99th percentile
zr <- function(d, v, B = 500) { q <- c(); D <- list(); for (s in unique(d$site)) { x <- d[site == s]; th <- 0.05*quantile(H[poll == "so2" & site == s][[v]], .99, na.rm = TRUE); x <- x[get(v) > th]; if (nrow(x) < 20) next; y <- x[, .(o = sum(o), p = sum(get(v))), by = .(d = day)]; q[s] <- sum(y$o)/sum(y$p)*TPY_PER_GS; D[[s]] <- y }; ci <- boot_site_median(D, B); list(q = q, med = median(q), ci = ci) }
ZR <- rbindlist(lapply(c(AERMOD = "a_Stacks", Gaussian = "g_Stacks"), function(v) rbindlist(lapply(names(SUB), function(sn) { d <- H[poll == "so2"]; if (v == "a_Stacks") d <- d[is.finite(a_Stacks)]; r <- zr(d[eval(SUB[[sn]], d)], v); data.table(hours = sn, median_t_yr = r$med, lo = r$ci[1], hi = r$ci[3], t(r$q)) }), fill = TRUE)), idcol = "kernel"); ZR[, reported_2020_t_yr := REP["so2"]]
fwrite(sg(ZR), file.path(OUT, "so2_ratio_by_site.csv")); cat("\nSO2, zeros-retained ratio with stacks only:\n"); print(sg(ZR, 3))
# footprint correlation, stacks against ground
cr <- function(x, y, m = "pearson") { k <- is.finite(x) & is.finite(y); if (sum(k) < 24) NA_real_ else cor(x[k], y[k], method = m) }
FC <- H[site != "BIRCH"][, .(hours = .N, r_aermod = cr(a_Stacks, a_Ground), rank_r_aermod = cr(a_Stacks, a_Ground, "spearman"), r_gaussian = cor(g_Stacks, g_Ground), ratio_stack_to_ground_mean = mean(a_Stacks, na.rm = TRUE)/mean(a_Ground, na.rm = TRUE)), by = .(poll, site, period = fifelse(night, "night", "day"))][poll == "h2s" & site != "BIRCH", !"poll"][order(site, period)]; fwrite(sg(FC, 3), file.path(OUT, "footprint_correlation.csv")); print(sg(FC, 3))
# ---- 5. known-source simulation, H2S ----
TR <- list(none = c(0, 0), "ground 8, stacks 0" = c(0, 8), "ground 0, stacks 8" = c(8, 0), "ground 6, stacks 2.2" = c(2.2, 6), "ground 5, stacks 20" = c(20, 5)); D <- H[poll == "h2s" & is.finite(a_Stacks)][order(site, h)]; SRC <- MOD$both; Q0 <- c(Hite = 20, Asphalt = 9.3)
OS <- rbindlist(parallel::mclapply(1:20, function(r) { set.seed(13500 + r); nz <- D[, .(h, e = { full <- rep(NA_real_, 8760); full[h - min(hh) + 1] <- o; sh <- sample(30:200, 1)*24; c(tail(full, sh), head(full, -sh))[h - min(hh) + 1] }), by = site]$e
  rbindlist(lapply(names(TR), function(tn) rbindlist(lapply(c("a", "g"), function(kt) { q <- c(Stacks = TR[[tn]][1], Ground = TR[[tn]][2], Q0)[SRC]; y <- drop(as.matrix(D[, paste0(kt, "_", SRC), with = FALSE]) %*% (q/TPY_PER_GS)) + nz; ok <- is.finite(y)
    e <- fitq(as.matrix(D[ok, paste0("a_", SRC), with = FALSE]), y[ok]); data.table(rep = r, truth = tn, transport = c(a = "same kernel", g = "other kernel")[[kt]], source = SRC, true_t_yr = q, est_t_yr = e) })))) }, mc.cores = 10))
OSS <- OS[, .(true_t_yr = true_t_yr[1], median = median(est_t_yr), p5 = quantile(est_t_yr, .05), p95 = quantile(est_t_yr, .95)), by = .(transport, truth, source)]; fwrite(sg(OSS), file.path(OUT, "osse.csv")); cat("\nknown-source simulation:\n"); print(sg(OSS[source %in% c("Stacks", "Ground")], 3), nrows = 40)
z <- dcast(OSS[source %in% c("Stacks", "Ground")], transport + truth ~ source, value.var = c("true_t_yr", "median", "p5", "p95")); dif <- merge(OS[source %in% c("Stacks", "Ground")], OS[truth == "none", .(rep, transport, source, base = est_t_yr)], by = c("rep", "transport", "source"))[truth != "none" & true_t_yr > 0, .(recovered_fraction = median((est_t_yr - base)/true_t_yr)), by = .(transport, truth, source)]; print(sg(dif, 3)); fwrite(sg(dif), file.path(OUT, "osse_recovered_fraction.csv"))
# ---- figure ----
FF <- FIT[hours == "all transport hours" & model == "both" & source %in% c("Stacks", "Ground")][, pollutant := factor(pollutant, c("so2", "h2s", "benz"), c("SO2", "H2S", "Benzene"))]
g <- ggplot(FF, aes(source, t_yr, ymin = lo, ymax = hi, colour = kernel)) + geom_pointrange(position = position_dodge(.4)) + facet_wrap(~ pollutant, scales = "free_y") + geom_hline(aes(yintercept = reported_2020_t_yr), linetype = 2) + scale_colour_manual(values = c(AERMOD = "#1b6ca8", "Gaussian, all hours" = "#d35400", "Gaussian, AERMOD hours" = "#f0b27a"), name = "Dispersion model") +
  labs(x = NULL, y = "Estimated emission (t/yr)", caption = "Both sources fitted together with Hite and the asphalt plants. Bars: 95% day-block bootstrap. Dashed: Suncor's 2020 reported total.") + theme_bw(base_size = 12) + theme(legend.position = "bottom"); ggsave(file.path(OUT, "elevated_fits.png"), g, width = 9, height = 4.8, dpi = 300)
gv <- function(pl, mn, s, sn = "all transport hours") FIT[pollutant == pl & kernel == "AERMOD" & hours == sn & model == mn & source == s]
KV <- list(reported_so2 = REP[["so2"]], n_stacks = nrow(ST), so2_ratio_aermod = ZR[kernel == "AERMOD" & hours == names(SUB)[1]]$median_t_yr, so2_ratio_gaussian = ZR[kernel == "Gaussian" & hours == names(SUB)[1]]$median_t_yr)
for (p in c("so2", "h2s", "benz")) { for (s in c("Stacks", "Ground")) { x <- gv(p, "both", s); KV[[paste0(p, "_both_", tolower(s))]] <- x$t_yr; KV[[paste0(p, "_both_", tolower(s), "_ci")]] <- c(x$lo, x$hi) }; KV[[paste0(p, "_cv_r2_ground")]] <- gv(p, "ground only", "Ground")$cv_R2; KV[[paste0(p, "_cv_r2_both")]] <- gv(p, "both", "Ground")$cv_R2 }
do.call(record, c(list("elevated_plumes"), KV)); cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
