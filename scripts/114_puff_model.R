# Step 114: time-dependent Gaussian puff model for H2S (owner's request, 18 Dec 2026: "try puff model as a targeted check for
# some of the stagnant conditions"). Kept alongside the steady Gaussian plume (R/gaussian.R) and AERMOD; nothing they produce
# is changed. This script computes unit footprints (ppb per g/s) at every monitor, every 5 min, Apr-Dec 2025; the analysis is
# step 115.
# Sources (unit emission 1 g/s per group): Hite (HiteMain 52/66, HiteNorth 14/66, 3 m), Suncor (SOURCES point, 20 m, as the
# step-30 primary), P66 (hypothetical H2S: 50% 19 tanks at their weighted centroid, 9.1 m; 50% rack fugitives, 2 m), asphalt
# plants (Trumbull 24 m, Denver Roofing 14 m, split by reported H2S). Every 5 min each source point releases a puff of
# 300 g x its share; a puff lives 12 h or until it is 30 km from the network.
# Wind (case "idw", primary): the 10 CCND anemometers (5-min) and Birch St (5-min, where available), each corrected per
#   quarter to the CM8-scaled regional wind (median direction offset and speed ratio over hours with regional wind > 1 m/s;
#   the CCND vanes drift by tens of degrees between quarters, results/wind_qa_vs_den.csv), interpolated to each puff by
#   inverse squared distance; the CM8-scaled regional wind (R/wind.R, unsmoothed 5-min) where fewer than 2 sites report.
#   Case "regional": the CM8-scaled regional wind everywhere (sensitivity).
# Dispersion: puff spread = the steady plume's Briggs urban sigma_y, sigma_z (R/gaussian.R; Pasquill class from the regional
#   speed and hour at each step) evaluated at the puff's travel path length, added in quadrature to a low-wind meander and
#   vertical-mixing term that grows with puff age by Taylor's rule, 2 sigma^2 T_L (1 - exp(-age/T_L)) per unit time:
#   horizontal sigma_v = meander floor 0.3 m/s (primary; 0.2 and 0.5 as sensitivities), T_L 600 s; vertical sigma_w 0.1 m/s
#   at night (T_L 100 s), 0.3 m/s by day (T_L 300 s); initial sigma 10 m (horizontal) and 5 m (vertical). In steady transport
#   the puff therefore reproduces the plume; in calm air it keeps spreading by meander instead of growing with distance.
#   Vertical: reflection at the ground and at the boundary-layer top h (images n = -2..2); well mixed (1/h) once
#   sigma_z > 0.8 h. h = HRRR HPBL (step 110, hourly, mean of the network cells) if data/processed/hrrr_hpbl_2025_sites.csv.gz
#   exists, else fixed 100 m at night and 1000 m by day (case "fixed_pbl"). Sub-step 1 min for advection and sampling;
#   5-min value = mean of 5 sub-steps; receptor height 3 m. The meander and vertical-mixing values are assumptions.
# Output (data/interim, not committed): s114_puff_<case>.rds = list(t, sites, F = array [time x site x group], FA = array
#   [time x site x group x age bin: 0-1, 1-3, 3-6, 6-12 h], settings). Env: PUFF_CASES (comma list; default
#   "idw,regional,floor0.2,floor0.5,fixed_pbl"), PUFF_CORES (5).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time()
P <- load_panel(); b5 <- birch_five_min(birch_load_1min())
t0 <- as.POSIXct(envpath("PUFF_START", "2025-04-01 00:05:00"), tz = TZ_MST); t1 <- as.POSIXct(envpath("PUFF_END", "2026-01-01 00:00:00"), tz = TZ_MST)
tt <- seq(t0 - 12*3600, t1, by = 300); keep <- tt >= t0; nT <- length(tt)
REC <- c(SITE_LIST, "BIRCH"); RXY <- xy(sapply(REC, function(s) ALL_SITES[[s]][1]), sapply(REC, function(s) ALL_SITES[[s]][2]))
# ---- wind at the anemometers, corrected to the CM8-scaled regional wind ----
i <- match(as.numeric(tt), as.numeric(P$t)); WR <- regional_wind(P, tt, smooth = 1)
Ub <- series_at(b5$t, b5$u, tt); Vb <- series_at(b5$t, b5$v, tt)
SU <- cbind(P$u[i, SITE_LIST], BIRCH = Ub); SV <- cbind(P$v[i, SITE_LIST], BIRCH = Vb)
qof <- function(x) paste0(format(x, "%Y", tz = TZ_MST), "Q", (as.integer(format(x, "%m", tz = TZ_MST)) - 1) %/% 3 + 1)
q <- qof(tt); CORR <- list()
# corrections estimated over the whole quarter (2025-01-01 to 2026-01-01), applied to the run window
tq <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300); iq <- match(as.numeric(tq), as.numeric(P$t))
WQ <- regional_wind(P, tq, smooth = 1); QU <- cbind(P$u[iq, SITE_LIST], BIRCH = series_at(b5$t, b5$u, tq)); QV <- cbind(P$v[iq, SITE_LIST], BIRCH = series_at(b5$t, b5$v, tq))
qq_all <- qof(tq); hq <- floor(as.numeric(tq)/3600)
for (s in REC) for (qq in unique(q)) { m <- q == qq; mq <- qq_all == qq
  d <- data.table(h = hq[mq], u = QU[mq, s], v = QV[mq, s], ur = WQ$U[mq], vr = WQ$V[mq])[, lapply(.SD, mean, na.rm = TRUE), by = h]
  d <- d[is.finite(u) & is.finite(ur) & sqrt(ur^2 + vr^2) > 1 & sqrt(u^2 + v^2) > 0.05]
  if (nrow(d) < 50) { SU[m, s] <- NA; SV[m, s] <- NA; next }
  off <- median(angdiff(wind_from(d$u, d$v), wind_from(d$ur, d$vr))); rat <- median(sqrt(d$u^2 + d$v^2))/median(sqrt(d$ur^2 + d$vr^2))
  a <- off*pi/180; u <- SU[m, s]; v <- SV[m, s]     # rotate the vector by +off (wind_from decreases by off), scale by 1/rat
  SU[m, s] <- (u*cos(a) - v*sin(a))/rat; SV[m, s] <- (u*sin(a) + v*cos(a))/rat
  CORR[[length(CORR) + 1]] <- data.table(site = s, quarter = qq, dir_offset_deg = off, speed_ratio = rat, hours = nrow(d)) }
CORR <- rbindlist(CORR); print(dcast(CORR, site ~ quarter, value.var = "dir_offset_deg"))
fwrite(CORR[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(RESULTS, "puff_wind_corrections.csv"))
if (nzchar(Sys.getenv("PUFF_TEST"))) {   # steady-wind check: every anemometer and the regional wind = constant (speed, from-direction)
  tw <- as.numeric(strsplit(Sys.getenv("PUFF_TEST"), ",")[[1]]); uu <- -tw[1]*sin(tw[2]*pi/180); vv <- -tw[1]*cos(tw[2]*pi/180)
  SU[] <- uu; SV[] <- vv; WR$U[] <- uu; WR$V[] <- vv }
# ---- boundary-layer height ----
hpf <- file.path(PROCESSED, "hrrr_hpbl_2025_sites.csv.gz"); hr <- mst_hour(tt); dayh <- hr >= 9 & hr <= 16
PBL_FIX <- ifelse(dayh, 1000, as.numeric(envpath("PUFF_NIGHT_PBL", "100"))); PBL_HRRR <- NULL
if (file.exists(hpf)) { hp <- fread(hpf)[, .(hpbl = mean(hpbl_m, na.rm = TRUE)), by = hour_utc]; hp[, hb := floor(as.numeric(as.POSIXct(hour_utc, tz = "UTC"))/3600)]
  PBL_HRRR <- pmax(hp$hpbl[match(floor((as.numeric(tt) - 1)/3600), hp$hb)], 20); PBL_HRRR[!is.finite(PBL_HRRR)] <- PBL_FIX[!is.finite(PBL_HRRR)] }
# ---- sources ----
PT <- p66_points("tanks"); PR <- p66_points("rack_fug")
SRC <- rbind(data.table(group = "Hite", lat = SOURCES$HiteMain[1], lon = SOURCES$HiteMain[2], H = 3, w = 52/66), data.table(group = "Hite", lat = SOURCES$HiteNorth[1], lon = SOURCES$HiteNorth[2], H = 3, w = 14/66),
  data.table(group = "Suncor", lat = SOURCES$Suncor[1], lon = SOURCES$Suncor[2], H = SOURCES$Suncor[3], w = 1),
  data.table(group = "P66", lat = weighted.mean(PT$lat, PT$w), lon = weighted.mean(PT$lon, PT$w), H = 9.1, w = 0.5), data.table(group = "P66", lat = PR$lat, lon = PR$lon, H = PR$H, w = 0.5),
  data.table(group = "Asphalt", lat = SOURCES$Trumbull[1], lon = SOURCES$Trumbull[2], H = SOURCES$Trumbull[3], w = 5.44/9.30), data.table(group = "Asphalt", lat = SOURCES$DenverRoofing[1], lon = SOURCES$DenverRoofing[2], H = SOURCES$DenverRoofing[3], w = 3.86/9.30))
GR <- c("Hite", "Suncor", "P66", "Asphalt"); SRC[, gi := match(group, GR)]; SXY <- xy(SRC$lat, SRC$lon); nS <- nrow(SRC)
AGEB <- c(0, 3600, 3*3600, 6*3600, 12*3600)
run_case <- function(case) {
  floor_v <- switch(case, floor0.2 = 0.2, floor0.5 = 0.5, 0.3); use_idw <- case != "regional"; PBL <- if (case == "fixed_pbl" || is.null(PBL_HRRR)) PBL_FIX else PBL_HRRR
  NP <- 144; N <- nS*NP; px <- rep(SXY[, 1], NP); py <- rep(SXY[, 2], NP); pz <- rep(SRC$H, NP); pm <- numeric(N); age <- rep(Inf, N)
  sh2 <- rep(0, N); sz2 <- rep(0, N); path <- rep(0, N); g <- rep(SRC$gi, NP); w0 <- rep(SRC$w, NP); slot <- 0
  F <- array(0, c(sum(keep), length(REC), 4), dimnames = list(NULL, REC, GR)); FA <- array(0, c(sum(keep), length(REC), 4, 4), dimnames = list(NULL, REC, GR, c("0-1h", "1-3h", "3-6h", "6-12h")))
  conv <- 1e6*PPB_PER_UGM3; k <- 0; nrec <- length(REC); dt <- 60
  for (it in seq_len(nT)) {
    # release: overwrite the oldest slot
    slot <- slot %% NP + 1; j <- (slot - 1)*nS + seq_len(nS); px[j] <- SXY[, 1]; py[j] <- SXY[, 2]; pm[j] <- 300*w0[j]; age[j] <- 0; sh2[j] <- 0; sz2[j] <- 0; path[j] <- 0
    su <- SU[it, ]; sv <- SV[it, ]; ok <- is.finite(su) & is.finite(sv); ur <- WR$U[it]; vr <- WR$V[it]; if (!is.finite(ur)) { ur <- 0; vr <- 0 }
    h <- PBL[it]; nite <- !dayh[it]; wf <- if (nite) 0.1 else 0.3; TLh <- 600; TLz <- if (nite) 100 else 300
    acc <- matrix(0, nrec, 16)
    for (sub in 1:5) {
      live <- pm > 0 & age < 12*3600
      if (use_idw && sum(ok) >= 2) { dx <- outer(px[live], RXY[ok, 1], "-"); dy <- outer(py[live], RXY[ok, 2], "-"); wgt <- 1/pmax(dx^2 + dy^2, 2500); wgt <- wgt/rowSums(wgt)
        u <- drop(wgt %*% su[ok]); v <- drop(wgt %*% sv[ok]) } else { u <- rep(ur, sum(live)); v <- rep(vr, sum(live)) }
      sp <- sqrt(u^2 + v^2); a <- age[live]
      sh2[live] <- sh2[live] + 2*floor_v^2*TLh*(1 - exp(-a/TLh))*dt; sz2[live] <- sz2[live] + 2*wf^2*TLz*(1 - exp(-a/TLz))*dt; path[live] <- path[live] + sp*dt
      px[live] <- px[live] + u*dt; py[live] <- py[live] + v*dt; age[live] <- a + dt
      gone <- live & (abs(px) > 30000 | abs(py) > 30000); pm[gone] <- 0; live <- pm > 0 & age < 12*3600
      if (it < which(keep)[1]) next
      L <- which(live); B <- sig(pmax(path[L], 1), rep(stab(pmax(sqrt(ur^2 + vr^2), 0.5), hr[it]), length(L))); s2 <- 100 + B$sy^2 + sh2[L]; sz <- sqrt(25 + B$sz^2 + sz2[L]); H <- pz[L]   # rep(): sig() applies ifelse() to the class, so a scalar class would give one sigma for all puffs
      e <- 0; for (n in -2:2) e <- e + exp(-(3 - H + 2*n*h)^2/(2*sz^2)) + exp(-(3 + H + 2*n*h)^2/(2*sz^2)); vz <- ifelse(sz > 0.8*h, 1/h, e/(sqrt(2*pi)*sz))
      amp <- pm[L]*vz/(2*pi*s2)
      r2 <- outer(px[L], RXY[, 1], "-")^2 + outer(py[L], RXY[, 2], "-")^2
      K <- amp*exp(-r2/(2*s2))                                    # n_live x n_rec, g/m3
      col <- (g[L] - 1)*4 + findInterval(age[L], AGEB, rightmost.closed = TRUE)
      Kc <- rowsum(K, col); ci <- as.integer(rownames(Kc)); acc[, ci] <- acc[, ci] + t(Kc)
    }
    if (keep[it]) { k <- k + 1; A <- aperm(array(acc/5*conv, c(nrec, 4, 4)), c(1, 3, 2)); FA[k, , , ] <- A; F[k, , ] <- rowSums(A, dims = 2) }
  }
  list(t = tt[keep], sites = REC, F = F, FA = FA, settings = list(case = case, floor_v = floor_v, wind = if (use_idw) "idw" else "regional", pbl = if (case == "fixed_pbl" || is.null(PBL_HRRR)) "fixed 100/1000 m" else "HRRR HPBL"))
}
CASES <- strsplit(envpath("PUFF_CASES", "idw,regional,floor0.2,floor0.5,fixed_pbl"), ",")[[1]]
if (is.null(PBL_HRRR)) { cat("HRRR HPBL not yet available: every case uses the fixed 100/1000 m boundary layer\n"); CASES <- setdiff(CASES, "fixed_pbl") }
res <- parallel::mclapply(CASES, function(cs) { r <- run_case(cs); saveRDS(r, file.path(INTERIM, sprintf("s114_puff_%s.rds", cs))); sprintf("%s done", cs) }, mc.cores = as.integer(envpath("PUFF_CORES", "5")), mc.preschedule = FALSE)
print(unlist(res)); cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
