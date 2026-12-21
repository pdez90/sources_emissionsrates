# Step 141: how large must Suncor's H2S emission be before the network can detect it, and how much of one facility's H2S is given to another?
# (owner's request, 20 Dec 2026; reuses the simulation of steps 100 and 112, R/osse.R, and the P66 geometry of R/p66.R.)
# FIXED BEFORE ANY RESULT WAS SEEN
#   Detection statistic (primary): the paper's Suncor estimate itself (zeros-retained ratio, median over eight monitors, Suncor as a point at 20 m).
#   Threshold: the 95th percentile of the statistic when Suncor emits nothing and Hite 21 t/yr (scenario A), so the false-positive rate is 5% by
#     construction. Power = share of replicates above it. Detection limit = smallest Suncor rate with 80% power (linear interpolation on the rates).
#   Secondary statistics, same rule: network with Suncor as the fence area (3 m); CM2 alone, point and fence; the joint non-negative fit, point and fence.
#   The threshold is also applied when Hite emits 15 or 30 t/yr and Suncor nothing, because Hite's true rate is not known.
# SCENARIOS (Hite/Suncor, t/yr): A 21/0, B 21/2, C 21/5, D 21/7.7, E 21/10, F 21/15, G 21/20, H 5/20; added: 15/0, 30/0, 21/30, 21/40.
#   Asphalt plants 9.3 t/yr in every truth, Phillips 66 zero (it reports no H2S). True Suncor: point at 20 m, or fence area at 3 m.
# TRUTH: real 2025 wind, monitor positions and gaps; hourly lognormal Hite variability; instrument gain, noise, offsets, floor, trailing hour (as step 112).
#   Transport mismatch, new in every replicate: wind direction error (AR(1), SD 15 degrees) plus a constant bias (SD 5 degrees); speed error (lognormal 0.3);
#   horizontal and vertical plume spread multiplied by lognormal factors (SD 0.2 and 0.3); night-time stable air treated as neutral in half of the replicates.
#   Background: "model" (diurnal + slow regional, step 112) and "real" (the real 2025 record of all monitors, moved by 30-335 days so that its link with the
#   wind is broken; it keeps real gaps, episodes and other sources, but also contains the real Hite and Suncor H2S, so it is a pessimistic case).
# PART 4: Suncor split equally into tanks (two tank areas inside the fence, 9.1 m), drains and wastewater (position unknown: fence area, 2 m) and a stack (the NEI
#   stack that reports most of the H2S, with plume rise). Does a fit with three parts recover the total better than one source? The split is hypothetical.
# PART 5: joint non-negative fit of Hite, Suncor, Phillips 66, asphalt and a diffuse ground-level term (uniform over the monitored area, standing for sewers).
#   One facility at a time emits (10 t/yr; Hite 21); the matrix is the fitted rates minus those with every facility at zero, per t/yr emitted.
# Env: SD_NREP (500), SD_CORES (8), SD_FIRST (1). Outputs: results/suncor_detection/ (sim_rows_<first>.csv.gz; tables from scripts/143).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R")); source(file.path(REPO, "R", "p66.R")); data.table::setDTthreads(1)
OUT <- file.path(RESULTS, "suncor_detection"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); NREP <- as.integer(envpath("SD_NREP", "500")); CORES <- as.integer(envpath("SD_CORES", "8")); FIRST <- as.integer(envpath("SD_FIRST", "1")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A; S <- A$sites; NT <- length(A$t); spA <- sqrt(A$U^2 + A$V^2); TRANS <- !is.na(spA) & spA >= TRANSPORT_MIN_WS; WFA <- wind_from(A$U, A$V)
# ---- source geometries ----
tab <- function(split) rbindlist(lapply(names(split), function(n) data.table(lat = SOURCES[[n]][1], lon = SOURCES[[n]][2], H = SOURCES[[n]][3], w = split[[n]])))
thin <- function(P, k) { Q <- P[seq(1, .N, by = k)]; Q[, w := 1/.N][] }
F3 <- suncor_fence_points(3); ll <- do.call(rbind, SITES[S]); DG <- CJ(lat = seq(min(ll[, 1]), max(ll[, 1]), length.out = 6), lon = seq(min(ll[, 2]), max(ll[, 2]), length.out = 6))[, `:=`(H = 3, w = 1/36)]
CL <- fread(file.path(REPO, "data", "reference", "suncor_tank_clusters_osm.csv")); ctk <- rbindlist(lapply(c("in_west", "in_east"), function(k) { P <- as.matrix(CL[cluster == k, .(lon, lat)]); G <- CJ(lat = seq(min(P[, 2]) + 3e-4, max(P[, 2]), by = 0.0011), lon = seq(min(P[, 1]) + 3e-4, max(P[, 1]), by = 0.0014)); G[pip(lon, lat, P)][, `:=`(n = CL[cluster == k]$n_tanks[1]/.N)] }))
N <- fread(file.path(REPO, "data", "external", "nei2020_adams_denver.csv"))[facility_id == 1099511 & poll == "7783064" & erptype == 2]; stopifnot(nrow(N) == 1)
PTS <- list(Hite = tab(HITE_SPLIT), Asphalt = tab(ASPHALT_SPLIT), SunP = data.table(lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], H = 20, w = 1), SunF = F3, P66 = rbind(p66_points("tanks")[, w := w/2], p66_points("rack_fug")[, w := w/2]), Diffuse = DG,
  Tanks = ctk[, .(lat, lon, H = 9.1, w = n/sum(n))], Drains = copy(F3)[, H := 2], Stack = data.table(lat = N$latitude, lon = N$longitude, H = NA_real_, w = 1, hs = N$stkhgt*0.3048, d = N$stkdiam*0.3048, Ts = (N$stktemp - 32)/1.8 + 273.15, vs = N$stkvel*0.3048))
TPTS <- PTS; TPTS$SunF <- thin(F3, 4); TPTS$Drains <- thin(PTS$Drains, 4); stopifnot(nrow(PTS$Tanks) > 4, !anyNA(PTS$Stack[, .(hs, d, Ts, vs)])); print(sapply(TPTS, nrow)); print(PTS$Stack)
# footprint with changed plume spread (equals fp_table when sy = sz = 1 and neutral = FALSE)
fpm <- function(rec, U, V, hr, pts, sy = 1, sz = 1, neutral = FALSE, zr = 3, umin = 0.5) { n <- sqrt(U^2 + V^2); sp <- pmax(n, umin); wf <- wind_from(U, V); cls <- stab(sp, hr); if (neutral) cls[cls == 4] <- 3; out <- numeric(length(U))
  for (k in seq_len(nrow(pts))) { bd <- bearing(rec, c(pts$lat[k], pts$lon[k])); H <- if (is.na(pts$H[k])) pts$hs[k] + briggs_dh(n, cls, pts$d[k], pts$Ts[k], pts$vs[k]) else pts$H[k]
    dth <- (wf - bd[["bearing"]])*pi/180; xd <- bd[["dist"]]*cos(dth); i <- which(xd > 10); yd <- bd[["dist"]]*sin(dth[i]); g <- sig(xd[i], cls[i]); a <- g$sy*sy; b <- g$sz*sz; if (length(H) > 1) H <- H[i]   # upwind steps add nothing
    out[i] <- out[i] + pts$w[k]/(2*pi*sp[i]*a*b)*exp(-yd^2/(2*a^2))*(exp(-(zr - H)^2/(2*b^2)) + exp(-(zr + H)^2/(2*b^2)))*1e6*PPB_PER_UGM3 }
  out[!is.finite(U) | !is.finite(V)] <- NA; out }
all_fp <- function(U, V, L, ...) setNames(lapply(names(L), function(g) sapply(S, function(s) fpm(SITES[[s]], U, V, A$hr, L[[g]], ...))), names(L))     # group -> time x site
FE <- setNames(parallel::mclapply(names(PTS), function(g) all_fp(A$U, A$V, PTS[g])[[1]], mc.cores = CORES), names(PTS)); z <- fp_table(SITES$CM2, A$U, A$V, A$hr, PTS$SunF); stopifnot(max(abs(z - FE$SunF[, "CM2"]), na.rm = TRUE) < 1e-9)
FE$Mix <- (FE$Tanks + FE$Drains + FE$Stack)/3
fset <- function(v) setNames(lapply(S, function(s) lapply(v, function(g) FE[[g]][, s])), S)      # v: names in the fit -> geometry
FPr <- list(point = fset(c(Hite = "Hite", Suncor = "SunP", Asphalt = "Asphalt")), fence = fset(c(Hite = "Hite", Suncor = "SunF", Asphalt = "Asphalt")), mix = fset(c(Hite = "Hite", Suncor = "Mix", Asphalt = "Asphalt")))
FPj <- list(point = fset(c(Hite = "Hite", Suncor = "SunP", P66 = "P66", Asphalt = "Asphalt", Diffuse = "Diffuse")), fence = fset(c(Hite = "Hite", Suncor = "SunF", P66 = "P66", Asphalt = "Asphalt", Diffuse = "Diffuse")),
  parts = fset(c(Hite = "Hite", Tanks = "Tanks", Drains = "Drains", Stack = "Stack", P66 = "P66", Asphalt = "Asphalt", Diffuse = "Diffuse")))
GA <- osse_gain(S, A$t); colnames(GA) <- S; TN <- as.numeric(A$t); site_gain <- function(site, t, scheme = GAIN_SCHEME) unname(GA[match(as.numeric(t), TN), site])   # same values as R/config.R, looked up (its date search is slow)

# ---- estimates from one enhancement matrix ---- (ratio_by_site and binned_nnls of R/invert.R with the unchanging parts worked out once; checked equal below)
pre_ratio <- function(FP, tg) setNames(lapply(S, function(s) { q <- target_split(FP[[s]], tg); m <- TRANS & q$oth < 0.3*q$pt & q$pt > 0.05; if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]; i <- which(m); list(i = i, p = q$pt[i], g = GA[i, s], d = A$day[i]) }), S)
fast_ratio <- function(enh, PR) { q <- c(); daily <- list(); for (s in S) { r <- PR[[s]]; x <- enh[r$i, s]/r$g; k <- is.finite(x); if (sum(k) < 20) next; q[s] <- sum(x[k])/sum(r$p[k])*TPY_PER_GS; daily[[s]] <- list(x = x[k], p = r$p[k], d = r$d[k]) }; list(q = q, daily = daily) }
daily_dt <- function(r) lapply(r$daily, function(z) as.data.table(z)[, .(o = sum(x), p = sum(p)), by = d])
NB_ <- (WFA %/% 10)*10 + findInterval(spA, c(1.5, 3))*2 + as.integer(A$hr < 7 | A$hr >= 19)
pre_nnls <- function(FP) setNames(lapply(S, function(s) { m <- TRANS & is.finite(FP[[s]]$Hite); if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]; i <- which(m); list(i = i, b = NB_[i], g = GA[i, s], F = do.call(cbind, lapply(FP[[s]], `[`, i))) }), S)
fast_nnls <- function(enh, PN) { G <- do.call(rbind, lapply(S, function(s) { r <- PN[[s]]; x <- enh[r$i, s]/r$g; k <- is.finite(x); if (!any(k)) return(NULL); rowsum(cbind(c = 1, o = x[k], r$F[k, , drop = FALSE]), r$b[k]) })); G <- G[G[, 1] >= 12, , drop = FALSE]; w <- 1/sqrt(G[, 1]); f <- nnls::nnls(G[, -(1:2), drop = FALSE]*w, G[, 2]*w); setNames(f$x*TPY_PER_GS, colnames(G)[-(1:2)]) }
PRr <- lapply(FPr, function(f) list(Suncor = pre_ratio(f, "Suncor"), Hite = pre_ratio(f, "Hite"))); PRj <- lapply(FPj, pre_nnls)
local({ e <- enhancement(A$real); for (g in names(FPr)) for (tg in c("Suncor", "Hite")) { a <- ratio_by_site(e, FPr[[g]], tg, TRANS, A$day, A$t, site_mask = A$site_mask); b <- fast_ratio(e, PRr[[g]][[tg]]); stopifnot(isTRUE(all.equal(a$q, b$q))); if (g == "point") stopifnot(isTRUE(all.equal(boot_site_median(a$daily, 50), boot_site_median(daily_dt(b), 50)))) }
  for (g in names(FPj)) stopifnot(isTRUE(all.equal(binned_nnls(e, FPj[[g]], TRANS, WFA, spA, A$hr, A$t, site_mask = A$site_mask), fast_nnls(e, PRj[[g]]), tolerance = 1e-6))); cat("fast estimators equal the repo's\n") })
est <- function(enh, boot = FALSE, mix = FALSE) { o <- list()
  for (g in c("point", "fence", if (mix) "mix")) { r <- fast_ratio(enh, PRr[[g]]$Suncor); o[[paste0(g, "_Suncor")]] <- if (length(r$q)) median(r$q) else NA_real_; o[[paste0(g, "_cm2")]] <- if ("CM2" %in% names(r$q)) r$q[["CM2"]] else NA_real_; if (boot) o[[paste0(g, "_lo")]] <- boot_site_median(daily_dt(r), nb = 200)[1]; o[[paste0(g, "_Hite")]] <- median(fast_ratio(enh, PRr[[g]]$Hite)$q) }
  for (g in c("point", "fence", if (mix) "parts")) { f <- fast_nnls(enh, PRj[[g]]); o[paste0("joint_", g, "_", names(f))] <- as.list(f) }
  data.table(stat = names(o), value = as.numeric(unlist(o))) }
REALX <- A$real; REALX[A$t < as.POSIXct("2025-04-01", tz = TZ_MST), "CM8"] <- NA
SC <- list(A = c(21, 0), B = c(21, 2), C = c(21, 5), D = c(21, 7.7), E = c(21, 10), F = c(21, 15), G = c(21, 20), H = c(5, 20), A15 = c(15, 0), A30 = c(30, 0), X30 = c(21, 30), X40 = c(21, 40))
run_rep <- function(rep) { t1 <- Sys.time(); rnd <- osse_draw(fr, rep); set.seed(141000 + rep); bias <- rnorm(1, 0, 5); sy <- exp(rnorm(1, 0, 0.2)); sz <- exp(rnorm(1, 0, 0.3)); ne <- runif(1) < 0.5; dsh <- sample(30:335, 1)
  W <- rotate_wind(A$U, A$V, bias + 15*rnd$dirA, exp(OSSE_SPEED_SD*rnd$spdA)); FT <- all_fp(W$U, W$V, TPTS, sy = sy, sz = sz, neutral = ne); B0 <- background(A$t, rnd$slowA); OFF <- matrix(rnd$off[S], NT, length(S), byrow = TRUE)
  RS <- REALX[((seq_len(NT) - 1L + dsh*288L) %% NT) + 1L, ]
  syn <- function(q, bg) { C <- 0; for (g in names(q)) if (q[[g]] != 0) C <- C + q[[g]]*(if (g == "Hite") rnd$ln else 1)*FT[[g]]/TPY_PER_GS
    if (bg == "model") { X <- pmax(GA*(C + B0) + rnd$noiseA + OFF, 0); for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X[!A$avail] <- NA } else { X <- GA*C; for (j in seq_along(S)) X[, j] <- roll_mean(X[, j], 12, 9); X <- X + RS; X[!A$avail] <- NA }
    colnames(X) <- S; enhancement(X) }
  o <- list(); add <- function(d, ...) o[[length(o) + 1]] <<- cbind(d, data.table(...))
  for (bg in c("model", "real")) for (n in names(SC)) { q <- SC[[n]]; for (g in if (q[2] == 0) "point" else c("point", "fence")) add(est(syn(list(Hite = q[1], Asphalt = 9.3, SunP = q[2]*(g == "point"), SunF = q[2]*(g == "fence")), bg), boot = n == "A"), part = "scenario", scen = n, truth = if (q[2] == 0) "none" else g, bg = bg) }
  for (q in c(0, 7.7, 20)) add(est(syn(list(Hite = 21, Asphalt = 9.3, Tanks = q/3, Drains = q/3, Stack = q/3), "model"), mix = TRUE), part = "distributed", scen = sprintf("S%g", q), truth = "parts", bg = "model")
  for (n in c("zero", "Hite", "SunP", "SunF", "P66", "Diffuse", "Asphalt")) add(est(syn(setNames(list(if (n == "Hite") 21 else if (n == "zero") 0 else 10), if (n == "zero") "Hite" else n), "model")), part = "unit", scen = n, truth = n, bg = "model")
  rbindlist(o)[, `:=`(rep = rep, bias = bias, sy = sy, sz = sz, neutral = ne, shift = dsh, seconds = as.numeric(Sys.time() - t1, units = "secs"))] }
if (!nzchar(Sys.getenv("SD_SETUP_ONLY"))) {   # SD_SETUP_ONLY=1: stop after the setup (step 147 reuses it)
if (nzchar(Sys.getenv("SD_PROF"))) { Rprof("../p141.out"); X <- run_rep(1); Rprof(NULL); print(head(summaryRprof("../p141.out")$by.total, 45)); print(X$seconds[1]); quit() }
R <- rbindlist(parallel::mclapply(seq(FIRST, length.out = NREP), function(r) tryCatch(run_rep(r), error = function(e) { message("rep ", r, ": ", conditionMessage(e)); NULL }), mc.cores = CORES, mc.preschedule = FALSE))
real <- est(enhancement(A$real), boot = TRUE, mix = TRUE); fwrite(real, file.path(OUT, "real_statistics.csv"))
num <- names(R)[sapply(R, is.double)]; R[, (num) := lapply(.SD, signif, 5), .SDcols = num]; fwrite(R, file.path(OUT, sprintf("sim_rows_%d.csv.gz", FIRST)))
cat(sprintf("%d replicates, median %.0f s each on one core; runtime %.1f min\n", uniqueN(R$rep), median(R[, seconds[1], by = rep]$V1), as.numeric(Sys.time() - T0, units = "mins")))
}
