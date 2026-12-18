# Suncor-only methane from the fenceline open paths.
# Model, per 5-min step t and path p:  y_pt = C_pt - off_p = b_t + Q_S*F_S,pt + Q_H*F_H,pt + e
# b_t (common background) is removed by taking each step's deviations across paths; Q's are fitted by NNLS
# on the pooled deviations, by day/night (and season); footprints F are path-averaged Gaussian plumes (the
# sources_emissionsrates kernel: Briggs urban, stability from wind speed + hour) from a grid of points over the
# Suncor perimeter (uniform area source) and the Hite area split; wind from the fenceline Met1 station.
# Also: a model-free downwind-minus-upwind fence contrast, a zeros-retained ratio estimator on
# Suncor-dominated path-steps, fictitious sources, and CH4:butane slopes on Suncor-dominated steps.
suppressMessages({ library(data.table); library(nnls) })
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(.repo, "R", "mobile_osse.R"))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); dir.create(OUT, FALSE)
set.seed(3); MWH <- 34.08; MWC <- 16.04; CONV <- MWH/MWC; ARGS <- commandArgs(TRUE); H_SUN <- if (length(ARGS)) as.numeric(ARGS[1]) else 3
W <- readRDS(file.path(BASE, "processed", "fenceline_5min.rds"))
# optional: replace path methane with a factor-attributed methane (06_fence_factors.R): args H, rds file, column
ALT <- if (length(ARGS) >= 3) list(file = ARGS[2], col = ARGS[3]) else NULL
if (!is.null(ALT)) { A <- readRDS(file.path(BASE, "processed", ALT$file)); W <- merge(W, A[, c("t_unix", "path", ALT$col), with = FALSE], by = c("t_unix", "path"))
  W[, ch4 := get(ALT$col)]; cat("methane replaced by", ALT$col, "from", ALT$file, "\n") }
W[, `:=`(hr = as.POSIXlt(t_mst, tz = "UTC")$hour, mon = as.POSIXlt(t_mst, tz = "UTC")$mon + 1, day = as.Date(t_mst))]
W[, ws := ws_mph*0.44704]; W[, `:=`(U = -ws*sin(wd*pi/180), V = -ws*cos(wd*pi/180))]   # vector towards
W[, period := fifelse(hr >= 9 & hr < 17, "day (09-17 MST)", fifelse(hr >= 20 | hr < 6, "night (20-06 MST)", "transition"))]
W[, season := c("DJF","DJF","MAM","MAM","MAM","JJA","JJA","JJA","SON","SON","SON","DJF")[mon]]

# ---- geometry: path end points (portal Map-bundle.js); A2 assumed collinear with A1 ----
pt <- list(m = c(39.809166, -104.950062), g = c(39.805691, -104.942811), v = c(39.80448, -104.941349), f = c(39.799785, -104.939662),
           w = c(39.800094, -104.945054), y = c(39.8002972684822, -104.945470658537), d = c(39.795784, -104.94898), T = c(39.796973, -104.950823),
           E = c(39.798666, -104.953168), p = c(39.801512, -104.95454), O = c(39.8053716881771, -104.951885056169), h = c(39.805287, -104.949655),
           S = c(39.8090112601968, -104.950127339784))
PATHS <- list(A1 = c("m","g"), A2 = c("m","g"), B1 = c("v","f"), B2 = c("w","f"), C1 = c("y","d"), C2 = c("T","d"), D1 = c("E","p"), D2 = c("O","p"), E1 = c("O","h"), E2 = c("S","h"))
NS <- 9; along <- function(a, b) cbind(lat = seq(pt[[a]][1], pt[[b]][1], length.out = NS), lon = seq(pt[[a]][2], pt[[b]][2], length.out = NS))
fwrite(rbindlist(lapply(names(PATHS), function(p) data.table(path = p, lat1 = pt[[PATHS[[p]][1]]][1], lon1 = pt[[PATHS[[p]][1]]][2], lat2 = pt[[PATHS[[p]][2]]][1], lon2 = pt[[PATHS[[p]][2]]][2],
  len_m = sqrt(((pt[[PATHS[[p]][1]]][1] - pt[[PATHS[[p]][2]]][1])*111320)^2 + ((pt[[PATHS[[p]][1]]][2] - pt[[PATHS[[p]][2]]][2])*111320*cos(39.8*pi/180))^2)))), file.path(OUT, "path_geometry.csv"))
# Suncor perimeter polygon (portal suncor-perimeter.geojson) -> grid of interior points, ~120 m spacing
poly <- matrix(c(-104.9504217742732,39.80993596916467,-104.951129855736,39.80888162638696,-104.9497890166989,39.80728905856763,-104.949787635057,39.80537616010483,-104.9520601104563,39.80537869135538,-104.9521797790558,39.8048584345692,-104.9528319158806,39.80420910614856,-104.9535574963524,39.80367134015449,-104.9542093402778,39.80255561620797,-104.9550052492852,39.8020568134741,-104.955489232298,39.80192691282866,-104.9555108562623,39.80127765741008,-104.9545661647464,39.80103693041438,-104.9547120971629,39.80046187729612,-104.9541564579976,39.79983148813272,-104.9536605128155,39.79872547993104,-104.9533115909869,39.79834797226059,-104.9525785066974,39.79829858324175,-104.9517798025105,39.79824601993752,-104.9512006961458,39.79780343926262,-104.952292073385,39.79716666283401,-104.9506529873277,39.79624000864251,-104.9488657994744,39.79567814319133,-104.9468683821988,39.79830216016205,-104.9455193594377,39.80005818470849,-104.9419835493803,39.79993022997353,-104.9418898381865,39.79836031355305,-104.9402272929083,39.79834027471153,-104.9387688764059,39.80033413712174,-104.9404107586066,39.80185279766469,-104.9404055866312,39.80490907856299,-104.9409564080305,39.80528153804573,-104.9504217742732,39.80993596916467), ncol = 2, byrow = TRUE)
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i,1]; yi <- P[i,2]; xj <- P[j,1]; yj <- P[j,2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
G <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); G <- G[inpoly(lon, lat, poly)]
cat("Suncor area points:", nrow(G), " stack/release height", H_SUN, "m\n")
for (i in seq_len(nrow(G))) SOURCES[[sprintf("SunG%02d", i)]] <- c(G$lat[i], G$lon[i], H_SUN)
SUNPARTS <- setNames(as.list(rep(1/nrow(G), nrow(G))), sprintf("SunG%02d", seq_len(nrow(G))))
NULLP <- list(NullN = c(39.830, -104.930), NullE = c(39.810, -104.900), NullSE = c(39.785, -104.905), NullS = c(39.780, -104.945), NullSW = c(39.785, -104.975))
for (n in names(NULLP)) SOURCES[[n]] <- c(NULLP[[n]], 3)

# ---- footprints (ppb CH4 per g/s), path-averaged ----
TT <- unique(W[is.finite(U) & is.finite(V), .(t_unix, U, V, hr)]); setkey(TT, t_unix)
fp_path <- function(parts) { out <- matrix(NA_real_, nrow(TT), length(PATHS), dimnames = list(NULL, names(PATHS)))
  for (p in names(PATHS)) { A <- along(PATHS[[p]][1], PATHS[[p]][2]); acc <- 0
    for (k in seq_len(NS)) acc <- acc + fp_points(rep(A[k, 1], nrow(TT)), rep(A[k, 2], nrow(TT)), TT$U, TT$V, TT$hr, parts = parts, zr = 3)
    out[, p] <- acc/NS*CONV }; out }
cat("footprints...\n"); FS <- fp_path(SUNPARTS); FH <- fp_path(HITE_SPLIT); FN <- lapply(names(NULLP), function(n) fp_path(setNames(list(1), n))); names(FN) <- names(NULLP)
lng <- function(F, nm) data.table(t_unix = rep(TT$t_unix, ncol(F)), path = rep(colnames(F), each = nrow(TT)), v = as.vector(F))[, setnames(.SD, "v", nm)]
D <- merge(W[, .(t_unix, path, ch4, but, h2s, ws, wd, hr, period, season, day, sigth, dT)], lng(FS, "fS"), by = c("t_unix", "path"))
D <- merge(D, lng(FH, "fH"), by = c("t_unix", "path")); for (n in names(NULLP)) D <- merge(D, lng(FN[[n]], paste0("f", n)), by = c("t_unix", "path"))

# ---- path offsets, by path and ISO week: median deviation from the step's network median in windy daytime (ws > 4 m/s) ----
D[, wk := format(day, "%G-%V")]
D[, dev := ch4 - median(ch4, na.rm = TRUE), by = t_unix]
OFFW <- D[ws > 4 & hr >= 9 & hr < 17 & is.finite(dev), .(offw = median(dev), nw = .N), by = .(path, wk)]
OFFG <- D[ws > 4 & hr >= 9 & hr < 17 & is.finite(dev), .(offg = median(dev)), by = path]
D <- merge(D, OFFW, by = c("path", "wk"), all.x = TRUE); D <- merge(D, OFFG, by = "path")
D[, off := fifelse(!is.na(nw) & nw >= 24, offw, offg)][, y := ch4 - off]
fwrite(D[, .(off_week_median = median(off), off_week_p10 = quantile(off, .1), off_week_p90 = quantile(off, .9), off_global = offg[1]), by = path], file.path(OUT, sprintf("path_offsets_ch4_H%g%s.csv", H_SUN, if (is.null(ALT)) "" else paste0("_", sub("\\.rds$", "", ALT$file), "_", ALT$col))))   # run-specific file name: runs no longer overwrite each other
D[, devb := but - median(but, na.rm = TRUE), by = t_unix]
OB <- D[ws > 4 & hr >= 9 & hr < 17 & is.finite(devb), .(offb = median(devb)), by = .(path, wk)]
D <- merge(D, OB, by = c("path", "wk"), all.x = TRUE); D[, yb := but - fifelse(is.na(offb), 0, offb)]
D <- D[is.finite(y) & ws >= 0.5]
TPY <- TPY_PER_GS
pmean <- function(v, p, set) { k <- p %in% set & is.finite(v); if (sum(k) == 0) NA_real_ else mean(v[k]) }
FENCE <- list(west = c("D1", "D2", "E1", "E2"), east = c("B1"), north = c("A1", "A2"), south = c("C2"))
S <- D[, .(west = pmean(y, path, FENCE$west), east = pmean(y, path, FENCE$east), north = pmean(y, path, FENCE$north), south = pmean(y, path, FENCE$south),
           fSw = pmean(fS, path, FENCE$west), fSe = pmean(fS, path, FENCE$east), fSn = pmean(fS, path, FENCE$north), fSs = pmean(fS, path, FENCE$south),
           fHw = pmean(fH, path, FENCE$west), fHe = pmean(fH, path, FENCE$east), fHn = pmean(fH, path, FENCE$north), fHs = pmean(fH, path, FENCE$south),
           bw = pmean(yb, path, FENCE$west), be = pmean(yb, path, FENCE$east), bn = pmean(yb, path, FENCE$north), bs = pmean(yb, path, FENCE$south),
           wd = wd[1], ws = ws[1], period = period[1], season = season[1], day = day[1], wk = wk[1]), by = t_unix]
# downwind fence minus upwind fence for winds that cross the refinery; Hite is upwind of both fences only in W wind
CASES <- list(list(name = "E wind (60-120): west fence - east fence", lo = 60, hi = 120, dn = "west", up = "east"),
              list(name = "N wind (330-30): south fence - north fence", lo = 330, hi = 30, dn = "south", up = "north"),
              list(name = "S wind (150-210): north fence - south fence", lo = 150, hi = 210, dn = "north", up = "south"),
              list(name = "W wind (240-300): east fence - west fence", lo = 240, hi = 300, dn = "east", up = "west"))
inwd <- function(wd, lo, hi) if (lo < hi) wd >= lo & wd <= hi else wd >= lo | wd <= hi
k1 <- function(x) substr(x, 1, 1)
est <- function(d, cs) { dC <- d[[cs$dn]] - d[[cs$up]]; dFS <- d[[paste0("fS", k1(cs$dn))]] - d[[paste0("fS", k1(cs$up))]]; dFH <- d[[paste0("fH", k1(cs$dn))]] - d[[paste0("fH", k1(cs$up))]]
  dB <- d[[paste0("b", k1(cs$dn))]] - d[[paste0("b", k1(cs$up))]]; ok <- is.finite(dC) & is.finite(dFS)
  list(dC = mean(dC[ok]), dB = mean(dB[ok & is.finite(dB)]), Q = sum(dC[ok])/sum(dFS[ok])*TPY, dFS = mean(dFS[ok]), dFH = mean(dFH[ok]), n = sum(ok),
       slope_cb = { kk <- ok & is.finite(dB); if (sum(kk) > 50) unname(coef(lm(dC[kk] ~ dB[kk]))[2]) else NA_real_ }) }
R1 <- rbindlist(lapply(CASES, function(cs) rbindlist(lapply(c("all hours", "day (09-17 MST)", "night (20-06 MST)", "transition"), function(pp) {
  d <- S[inwd(wd, cs$lo, cs$hi) & ws >= 1 & (pp == "all hours" | period == pp)]; if (nrow(d) < 100) return(NULL); e <- est(d, cs)
  ww <- split(seq_len(nrow(d)), d$wk); b <- t(replicate(300, { e2 <- est(d[unlist(ww[sample(length(ww), replace = TRUE)])], cs); c(e2$dC, e2$Q) }))
  data.table(case = cs$name, period = pp, H_sun_m = H_SUN, n_steps = e$n, weeks = length(ww), dCH4_ppb = e$dC, dCH4_lo = quantile(b[, 1], .025), dCH4_hi = quantile(b[, 1], .975),
             dButane_ppb = e$dB, model_dF_suncor = e$dFS, model_dF_hite = e$dFH, Q_suncor_tpy = e$Q, Q_lo = quantile(b[, 2], .025), Q_hi = quantile(b[, 2], .975), slope_dCH4_per_dButane = e$slope_cb) }))))
print(R1[, .(case, period, n_steps, weeks, dCH4_ppb = round(dCH4_ppb), dCH4_lo = round(dCH4_lo), dCH4_hi = round(dCH4_hi), dBut = round(dButane_ppb), Q = round(Q_suncor_tpy), Q_lo = round(Q_lo), Q_hi = round(Q_hi), dFH = signif(model_dF_hite, 2))])
# same contrasts by season (E and N/S winds, all hours)
R1s <- rbindlist(lapply(CASES[1:3], function(cs) rbindlist(lapply(c("DJF", "MAM", "JJA", "SON"), function(ss) for (pp in "x") { d <- S[inwd(wd, cs$lo, cs$hi) & ws >= 1 & season == ss]; if (nrow(d) < 100) return(NULL); e <- est(d, cs)
  return(data.table(case = cs$name, season = ss, n_steps = e$n, dCH4_ppb = e$dC, dButane_ppb = e$dB, Q_suncor_tpy = e$Q)) }))))
print(R1s)
# fictitious upwind sources: replace the Suncor footprint contrast with the footprint contrast of a point 2-4 km away in the same wind sector
R1n <- rbindlist(lapply(CASES[1:3], function(cs) rbindlist(lapply(names(NULLP), function(n) { d <- S[inwd(wd, cs$lo, cs$hi) & ws >= 1]
  tt <- D[t_unix %in% d$t_unix, .(fn_dn = pmean(get(paste0("f", n)), path, FENCE[[cs$dn]]), fn_up = pmean(get(paste0("f", n)), path, FENCE[[cs$up]])), by = t_unix]
  d <- merge(d, tt, by = "t_unix"); dC <- d[[cs$dn]] - d[[cs$up]]; dF <- d$fn_dn - d$fn_up; ok <- is.finite(dC) & is.finite(dF)
  data.table(case = cs$name, null_point = n, mean_dF_null = mean(dF[ok]), Q_null_tpy = sum(dC[ok])/sum(dF[ok])*TPY) }))))
print(R1n)
# sensitivity: two-way fixed effects (step + path-week), point estimates
D[, pw := paste(path, wk)]
twfe <- function(d, vars, it = 25) { X <- as.matrix(d[, ..vars]); i1 <- match(d$t_unix, unique(d$t_unix)); i2 <- match(d$pw, unique(d$pw)); n1 <- tabulate(i1); n2 <- tabulate(i2)
  for (k in seq_len(it)) { X <- X - (rowsum(X, i1, reorder = TRUE)/n1)[i1, , drop = FALSE]; X <- X - (rowsum(X, i2, reorder = TRUE)/n2)[i2, , drop = FALSE] }; X }
fitQ <- function(d) { v <- c("y", "fS", "fH"); X <- twfe(d, v); b <- coef(lm.fit(X[, -1, drop = FALSE], X[, 1])); setNames(b*TPY, v[-1]) }
R2 <- rbindlist(lapply(c("all hours", "day (09-17 MST)", "night (20-06 MST)"), function(pp) { d <- D[pp == "all hours" | period == pp]; q <- fitQ(d)
  data.table(method = "two-way FE (step + path-week), Suncor area + Hite split", period = pp, H_sun_m = H_SUN, Q_suncor_tpy = q[["fS"]], Q_hite_tpy = q[["fH"]]) }))
print(R2)
tag <- sprintf("_H%g%s", H_SUN, if (is.null(ALT)) "" else paste0("_", sub("\\.rds$", "", ALT$file), "_", ALT$col))
fwrite(R1, file.path(OUT, paste0("suncor_ch4_fence_contrast", tag, ".csv"))); fwrite(R1s, file.path(OUT, paste0("suncor_ch4_fence_contrast_by_season", tag, ".csv")))
fwrite(R1n, file.path(OUT, paste0("suncor_ch4_null_sources", tag, ".csv"))); fwrite(R2, file.path(OUT, paste0("suncor_ch4_twfe", tag, ".csv")))
