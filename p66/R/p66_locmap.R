# Shared code of the section 12 location-map R ports (scripts 05, 05b): R translation of 05_location_map_heldout_job.py up
# to its run loop. A single point source is placed on each cell of a 176-cell grid; for each wind setting its held-out
# (5-fold, by day) censored-lognormal and Tobit log-likelihoods are computed per day.
# Random draws (folds, non-detect subsamples, 05b's jittered starts): R's generator, or the numpy draws with
# P66_PY_DRAWS=<dir> (tools/export_numpy_draws.py), as in R/p66_model.R.
suppressPackageStartupMessages(library(data.table))
.here <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))
P66 <- dirname(.here); DATA <- file.path(P66, "data"); OUT <- file.path(P66, "results")
PY_DRAWS <- Sys.getenv("P66_PY_DRAWS", "")
unif_draws <- function(seed, n) {
  if (nzchar(PY_DRAWS)) return(readBin(file.path(PY_DRAWS, sprintf("unif_seed%d.bin", seed)), "double", n, size = 8, endian = "little"))
  set.seed(100000 + seed); runif(n) }
fold_draws <- function(n) {
  if (nzchar(PY_DRAWS)) return(readBin(file.path(PY_DRAWS, "folds_seed7.bin"), "integer", n, size = 4, endian = "little"))
  set.seed(100007); sample.int(5, n, replace = TRUE) - 1L }
normal_draws <- function(seed, n) {
  if (nzchar(PY_DRAWS)) return(readBin(file.path(PY_DRAWS, sprintf("normal05_seed%d.bin", seed)), "double", n, size = 8, endian = "little"))
  set.seed(200000 + seed); rnorm(n, 0, 0.5) }

m <- fread(file.path(DATA, "p66_benzene_with_wind.csv.gz"), colClasses = list(character = "datetime_local"))
m <- m[!is.na(mdl_ppb) & mdl_ppb > 0]
UGC <- 1e6/2.79; LAT0 <- 39.7966; LON0 <- -104.9420; KX <- 85400; KY <- 111000; ZR <- 2.0; DIRS <- seq(0, 359, by = 1)
paths <- fread(file.path(DATA, "p66_fenceline_paths.csv"))
xy <- function(lat, lon) cbind((lon - LON0)*KX, (lat - LAT0)*KY)
sig <- function(x, st) switch(st + 1,
  list(0.32*x/sqrt(1 + 0.0004*x), 0.24*x*sqrt(1 + 0.001*x)),
  list(0.22*x/sqrt(1 + 0.0004*x), 0.20*x),
  list(0.16*x/sqrt(1 + 0.0004*x), 0.14*x/sqrt(1 + 0.0003*x)),
  list(0.11*x/sqrt(1 + 0.0004*x), 0.08*x/sqrt(1 + 0.0015*x)))
TH <- DIRS*pi/180; DXW <- -sin(TH); DYW <- -cos(TH)
# vectorised over all 360 wind-from directions: path-mean conc per g/s at u = 1
foot_pt <- function(x0, y0, rec, st, H = 2.0, sy0 = 10.0, sz0 = 2.0) {
  X <- matrix(rec[, 1] - x0, length(DIRS), nrow(rec), byrow = TRUE); Y <- matrix(rec[, 2] - y0, length(DIRS), nrow(rec), byrow = TRUE)
  xd <- X*DXW + Y*DYW; yc <- -X*DYW + Y*DXW; ok <- xd > 1.0; xx <- ifelse(ok, xd, 1.0)
  s <- sig(xx, st); sy <- sqrt(s[[1]]^2 + sy0^2); sz <- sqrt(s[[2]]^2 + sz0^2)
  cc <- exp(-0.5*(yc/sy)^2)/(2*pi*sy*sz)*(exp(-0.5*((ZR - H)/sz)^2) + exp(-0.5*((ZR + H)/sz)^2))
  cc[!ok] <- 0; rowMeans(cc) }
met <- function(site, rot, wsc) {
  d <- m[!is.na(get(paste0(site, "_wd"))) & !is.na(get(paste0(site, "_ws")))]
  wd <- (d[[paste0(site, "_wd")]] + rot) %% 360; ws <- pmax(d[[paste0(site, "_ws")]]*wsc, 0.5)
  hr <- as.integer(substr(d$datetime_local, 12, 13)); dayf <- hr >= 9 & hr < 17
  st <- ifelse(dayf, ifelse(ws < 2, 0L, ifelse(ws < 5, 1L, 2L)), ifelse(ws < 3, 3L, 2L))
  P <- d$path; y <- d$conc_ppb_or_NA_if_below_MDL; det <- !is.na(y)
  list(di = as.integer(round(wd)) %% 360L, ws = ws, st = st, P = P, grp = (P - 1L)*2L + as.integer(d$datetime_local >= "2025-08-01"),
       y = y, det = det, mdl = d$mdl_ppb, day = substr(d$datetime_local, 1, 10)) }
xcol <- function(M, G6) {
  x <- numeric(length(M$P))
  for (p in 1:6) for (s_ in 0:3) { sel <- which(M$P == p & M$st == s_)
    if (length(sel)) x[sel] <- G6[[paste(p, s_)]][M$di[sel] + 1L]/M$ws[sel]*UGC }
  x }
bincount <- function(g, w, n = 12) { r <- numeric(n); s <- rowsum(w, g); r[as.integer(rownames(s)) + 1L] <- s; r }
nll_ln <- function(th, P_, ng = 12) {
  k <- ncol(P_$X); q <- exp(th[seq_len(k)]); b <- exp(th[k + 1:ng]); s <- exp(th[length(th)])
  C <- drop(P_$X %*% q) + b[P_$grp + 1L]; mu <- log(C); z <- ifelse(P_$det, (P_$ly - mu)/s, (P_$lmdl - mu)/s)
  llc <- pnorm(z, log.p = TRUE); ll <- ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, llc)
  mills <- exp(dnorm(z, log = TRUE) - llc); dmu <- ifelse(P_$det, z/s, -mills/s); ds <- ifelse(P_$det, z^2 - 1, -mills*z); gm <- P_$w*dmu/C
  list(f = -sum(P_$w*ll), g = -c(colSums(P_$X*gm)*q, bincount(P_$grp, gm, ng)*b, sum(P_$w*ds))) }
ll_ln <- function(th, P_, ng = 12) {
  k <- ncol(P_$X); C <- drop(P_$X %*% exp(th[seq_len(k)])) + exp(th[k + 1:ng])[P_$grp + 1L]; mu <- log(C); s <- exp(th[length(th)])
  z <- ifelse(P_$det, (P_$ly - mu)/s, (P_$lmdl - mu)/s); ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, pnorm(z, log.p = TRUE)) }
nll_tb <- function(th, P_, ng = 12) {
  k <- ncol(P_$X); q <- exp(th[seq_len(k)]); b <- th[k + 1:ng]; s <- exp(th[k + ng + 1:ng])[P_$grp + 1L]
  C <- drop(P_$X %*% q) + b[P_$grp + 1L]; z <- ifelse(P_$det, (P_$y0 - C)/s, (P_$mdl - C)/s)
  llc <- pnorm(z, log.p = TRUE); ll <- ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, llc)
  mills <- exp(dnorm(z, log = TRUE) - llc); gC <- P_$w*ifelse(P_$det, z/s, -mills/s); dls <- ifelse(P_$det, z^2 - 1, -mills*z)
  list(f = -sum(P_$w*ll), g = -c(colSums(P_$X*gC)*q, bincount(P_$grp, gC, ng), bincount(P_$grp, P_$w*dls, ng))) }
ll_tb <- function(th, P_, ng = 12) {
  k <- ncol(P_$X); C <- drop(P_$X %*% exp(th[seq_len(k)])) + th[k + 1:ng][P_$grp + 1L]; s <- exp(th[k + ng + 1:ng])[P_$grp + 1L]
  z <- ifelse(P_$det, (P_$y0 - C)/s, (P_$mdl - C)/s); ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, pnorm(z, log.p = TRUE)) }
mk <- function(M, idx, x, sub = FALSE, keep = 0.25, seed = 0) {
  det <- M$det[idx]
  if (!sub) { s_ <- rep(TRUE, length(det)); w <- rep(1, length(det)) } else { s_ <- det | (unif_draws(seed, length(det)) < keep); w <- ifelse(det, 1.0, 1/keep) }
  X <- (if (!is.null(x)) matrix(x[idx], ncol = 1) else matrix(0, sum(idx), 0))[s_, , drop = FALSE]
  list(X = X, grp = M$grp[idx][s_], det = det[s_], ly = log(ifelse(det, M$y[idx], 1.0))[s_], lmdl = log(M$mdl[idx])[s_],
       y0 = ifelse(det, M$y[idx], 0.0)[s_], mdl = M$mdl[idx][s_], w = w[s_]) }
optim_lbfgsb <- function(par, fn, lower, upper, maxit) {   # scipy L-BFGS-B defaults (m = 10, factr 1e7, pgtol 1e-5)
  e <- new.env(); e$x <- NULL
  fg <- function(th) { if (!identical(th, e$x)) { e$x <- th; e$v <- fn(th) }; e$v }
  optim(par, function(th) fg(th)$f, function(th) fg(th)$g, method = "L-BFGS-B", lower = lower, upper = upper,
        control = list(maxit = maxit, lmm = 10, factr = 1e7, pgtol = 1e-5)) }
LB_ln <- function(k) c(rep(-25, k), rep(-12, 12), -3); UB_ln <- function(k) c(rep(3, k), rep(3, 12), 3)
LB_tb <- function(k) c(rep(-25, k), rep(-5, 12), rep(-5, 12)); UB_tb <- function(k) c(rep(0, k), rep(5, 12), rep(3, 12))
fit <- function(model, P_, th0 = NULL) {
  k <- ncol(P_$X)
  if (model == "ln") { if (is.null(th0)) th0 <- c(rep(log(1e-4), k), rep(log(0.05), 12), 0.0)
    optim_lbfgsb(th0, function(t) nll_ln(t, P_), LB_ln(k), UB_ln(k), 3000)$par
  } else { if (is.null(th0)) th0 <- c(rep(log(1e-4), k), rep(0, 12), rep(log(0.3), 12))
    optim_lbfgsb(th0, function(t) nll_tb(t, P_), LB_tb(k), UB_tb(k), 3000)$par } }

recv <- lapply(seq_len(nrow(paths)), function(i) with(paths[i], { t <- seq(0, 1, length.out = 25)
  xy(analyzer_lat + (reflector_lat_est - analyzer_lat)*t, analyzer_lon + (reflector_lon_est - analyzer_lon)*t) }))
names(recv) <- paths$path
WIND <- list(CM8 = list("CM8", 0.0, 1/0.37), CM10 = list("CM10", 0.0, 1.0), CM6 = list("CM6", 0.0, 1.0), `CM6+15` = list("CM6", 15.0, 1.0))
tag <- commandArgs(trailingOnly = TRUE)[1]; stopifnot(tag %in% names(WIND))
M <- do.call(met, WIND[[tag]])
days <- sort(unique(M$day)); fold <- fold_draws(length(days))[match(M$day, days)]
dayidx <- match(M$day, days)
LATS <- round(seq(39.7950, 39.80001, by = 0.0005), 5); LONS <- round(seq(-104.9465, -104.93599, by = 0.0007), 5)
cells <- expand.grid(lon = LONS, lat = LATS)[, c("lat", "lon")]   # numpy order: latitude outer, longitude inner
cell_G6 <- function(i) { p0 <- xy(cells$lat[i], cells$lon[i]); G6 <- list()
  for (p in names(recv)) for (s in 0:3) G6[[paste(p, s)]] <- foot_pt(p0[1], p0[2], recv[[p]], s)
  G6 }
day_sum <- function(ll) as.numeric(tapply(ll, factor(dayidx, levels = seq_along(days)), sum, default = 0))
