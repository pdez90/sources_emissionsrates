# Shared code of the P66 R ports (scripts 04, 04b): R translation of notebook cells 83 (beam geometry, sources, Gaussian
# footprints), 85 (design matrix), 87 (censored lognormal with analytic gradient), 101 (Tobit) and 103 (per-observation
# Tobit log-likelihood) of 04_source_config_heldout_section11.py.
# Random draws: by default R's generator. With env P66_PY_DRAWS=<dir> (written by tools/export_numpy_draws.py) the numpy
# draws of the Python scripts are used instead, so the two versions can be compared on identical folds and subsamples.
suppressPackageStartupMessages(library(data.table))
.here <- dirname(normalizePath(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])))
P66 <- dirname(.here); DATA <- file.path(P66, "data"); OUT <- file.path(P66, "results"); dir.create(OUT, showWarnings = FALSE)
PY_DRAWS <- Sys.getenv("P66_PY_DRAWS", "")

# ---- random draws
unif_draws <- function(seed, n) {            # numpy: default_rng(seed).random(n)
  if (nzchar(PY_DRAWS)) return(readBin(file.path(PY_DRAWS, sprintf("unif_seed%d.bin", seed)), "double", n, size = 8, endian = "little"))
  set.seed(100000 + seed); runif(n) }
fold_draws <- function(n) {                  # numpy: default_rng(7).integers(0, 5, n)
  if (nzchar(PY_DRAWS)) return(readBin(file.path(PY_DRAWS, "folds_seed7.bin"), "integer", n, size = 4, endian = "little"))
  set.seed(100007); sample.int(5, n, replace = TRUE) - 1L }
normal_draws <- function(seed, n) {         # numpy: default_rng(seed).normal(0, 0.5, n)
  if (nzchar(PY_DRAWS)) return(readBin(file.path(PY_DRAWS, sprintf("normal05_seed%d.bin", seed)), "double", n, size = 8, endian = "little"))
  set.seed(200000 + seed); rnorm(n, 0, 0.5) }
day_folds <- function(D) { days <- sort(unique(D$day)); f <- fold_draws(length(days)); f[match(D$day, days)] }

# ---- notebook cell 83: geometry, sources, footprints
LAT0 <- 39.7966; LON0 <- -104.9420; KX <- 85400; KY <- 111000
xy <- function(lat, lon) cbind((lon - LON0)*KX, (lat - LAT0)*KY)
paths <- fread(file.path(DATA, "p66_fenceline_paths.csv"))
NP <- 25; tt <- seq(0, 1, length.out = NP)
recv <- lapply(seq_len(nrow(paths)), function(i) with(paths[i], xy(analyzer_lat + (reflector_lat_est - analyzer_lat)*tt, analyzer_lon + (reflector_lon_est - analyzer_lon)*tt)))
names(recv) <- paths$path
ZR <- 2.0   # assumed beam height (not published)
tk <- fread(file.path(DATA, "p66_tanks_individual.csv"))
grid_pts <- function(lat0, lat1, lon0, lon1, n = 6, exclude = NULL) {
  A <- seq(lat0, lat1, length.out = n); B <- seq(lon0, lon1, length.out = n)
  la <- rep(A, times = n); lo <- rep(B, each = n)                      # numpy meshgrid(A, B) raveled
  if (!is.null(exclude)) { keep <- !exclude(la, lo); la <- la[keep]; lo <- lo[keep] }
  list(la = la, lo = lo) }
nu <- grid_pts(39.79853, 39.79982, -104.94446, -104.94069, 6)
inNu <- function(la, lo) la >= 39.79853 & la <= 39.79982 & lo >= -104.9445 & lo <= -104.9407
su <- grid_pts(39.7995, 39.8060, -104.9500, -104.9400, 7, exclude = inNu)
mk <- function(lat, lon, wt, H, sy0, sz0) { p <- xy(lat, lon); list(x = p[, 1], y = p[, 2], wt = as.numeric(wt), H = H, sy0 = rep_len(as.numeric(sy0), length(lat)), sz0 = sz0) }
SRC <- list(
  tanks    = mk(tk$lat, tk$lon, tk$benz_PTE_shortton/sum(tk$benz_PTE_shortton), 9.1, tk$diam_m_est/4.3, 9.1/2.15),
  rackNE   = mk(39.797649, -104.938393, 1, 2.0, 10.0, 2.0),
  rackNC   = mk(39.79712, -104.94133, 1, 2.0, 10.0, 2.0),
  additive = mk(c(39.79745, 39.79745), c(-104.94190, -104.94160), c(.5, .5), 4.0, 3.0, 2.0),
  NuStar   = mk(nu$la, nu$lo, rep(1/length(nu$la), length(nu$la)), 9.1, 15.0, 4.2),
  Suncor   = mk(su$la, su$lo, rep(1/length(su$la), length(su$la)), 5.0, 40.0, 2.5))
sig <- function(x, st) switch(st + 1,
  list(0.32*x/sqrt(1 + 0.0004*x), 0.24*x*sqrt(1 + 0.001*x)),
  list(0.22*x/sqrt(1 + 0.0004*x), 0.20*x),
  list(0.16*x/sqrt(1 + 0.0004*x), 0.14*x/sqrt(1 + 0.0003*x)),
  list(0.11*x/sqrt(1 + 0.0004*x), 0.08*x/sqrt(1 + 0.0015*x)))
# path-average conc (g/m3) per g/s at wind speed u for one wind-from direction (deg)
foot <- function(src, rec, wd_from, st, H = NULL, u = 1.0) {
  th <- wd_from*pi/180; dx <- -sin(th); dy <- -cos(th)
  X <- outer(rec[, 1], src$x, "-"); Y <- outer(rec[, 2], src$y, "-")
  xd <- X*dx + Y*dy; yc <- -X*dy + Y*dx
  m_ <- xd > 1.0; xx <- ifelse(m_, xd, 1.0); s <- sig(xx, st)
  sy <- sqrt(s[[1]]^2 + matrix(src$sy0^2, nrow(xd), ncol(xd), byrow = TRUE)); sz <- sqrt(s[[2]]^2 + src$sz0^2)
  h <- if (is.null(H)) src$H else H
  cc <- exp(-0.5*(yc/sy)^2)/(2*pi*sy*sz*u)*(exp(-0.5*((ZR - h)/sz)^2) + exp(-0.5*((ZR + h)/sz)^2))
  cc[!m_] <- 0
  mean(cc %*% src$wt) }
DIRS <- seq(0, 359, by = 1)
G <- list()
for (k in names(SRC)) for (p in names(recv)) for (st in 0:3) G[[paste(k, p, st, sep = "|")]] <- vapply(DIRS, function(d) foot(SRC[[k]], recv[[p]], d, st), 0)
# VCU: final buoyant plume rise (Briggs) depends on u; precompute on a u grid
g <- 9.81; Ts <- 807; Ta <- 283; v <- 7.25; dd <- 1.66
Fb <- g*v*(dd/2)^2*(Ts - Ta)/Ts
UGRID <- c(0.5, 0.75, 1, 1.5, 2, 3, 4, 6, 8, 12)
vcu <- SRC$rackNE; vcu$sy0 <- 1.0; vcu$sz0 <- 1.0
GV <- list()
for (p in names(recv)) for (st in 0:3) {
  arr <- matrix(0, length(UGRID), length(DIRS))
  for (iu in seq_along(UGRID)) { u <- UGRID[iu]
    # distance-dependent transitional rise capped at final rise; x ~ 150 m typical source-receptor distance
    dh_final <- if (Fb < 55) 21.425*Fb^0.75/u else 38.71*Fb^0.6/u
    dh <- min(1.6*Fb^(1/3)*150^(2/3)/u, dh_final)
    arr[iu, ] <- vapply(DIRS, function(d0) foot(vcu, recv[[p]], d0, st, H = 37.5 + dh, u = u), 0)*u }
  GV[[paste(p, st, sep = "|")]] <- arr }

# ---- notebook cell 85: design matrix
m <- fread(file.path(DATA, "p66_benzene_with_wind.csv.gz"), colClasses = list(character = "datetime_local"))
m <- m[!is.na(mdl_ppb) & mdl_ppb > 0]
UGC <- 1e6/2.79   # g/m3 -> ppb at Denver (~840 hPa, 10 C)
SOURCES <- c("tanks", "rackNE", "rackNC", "additive", "VCU", "NuStar", "Suncor")
design <- function(site, rot = 0.0, wscale = 1.0) {
  d <- m[!is.na(get(paste0(site, "_wd"))) & !is.na(get(paste0(site, "_ws")))]
  wd <- (d[[paste0(site, "_wd")]] + rot) %% 360; ws <- pmax(d[[paste0(site, "_ws")]]*wscale, 0.5)
  hr <- as.integer(substr(d$datetime_local, 12, 13)); day <- hr >= 9 & hr < 17
  st <- ifelse(day, ifelse(ws < 2, 0L, ifelse(ws < 5, 1L, 2L)), ifelse(ws < 3, 3L, 2L))
  di <- as.integer(round(wd)) %% 360L; P <- d$path                         # round(): half to even, as numpy rint
  X <- matrix(0, nrow(d), length(SOURCES), dimnames = list(NULL, SOURCES))
  for (j in seq_along(SOURCES)) { k <- SOURCES[j]
    for (p in 1:6) for (s_ in 0:3) { sel <- which(P == p & st == s_); if (!length(sel)) next
      if (k == "VCU") { A <- GV[[paste(p, s_, sep = "|")]]                  # conc*u on UGRID
        iu <- pmin(pmax(findInterval(ws[sel], UGRID, left.open = TRUE), 1L), length(UGRID) - 1L)   # numpy searchsorted (left), clipped
        f <- (ws[sel] - UGRID[iu])/(UGRID[iu + 1] - UGRID[iu])
        val <- (A[cbind(iu, di[sel] + 1L)]*(1 - f) + A[cbind(iu + 1L, di[sel] + 1L)]*f)/ws[sel]
      } else val <- G[[paste(k, p, s_, sep = "|")]][di[sel] + 1L]/ws[sel]
      X[sel, j] <- val*UGC } }
  period <- as.integer(d$datetime_local >= "2025-08-01")
  y <- d$conc_ppb_or_NA_if_below_MDL; det <- !is.na(y)
  list(X = X, grp = (P - 1L)*2L + period, y = y, det = det, mdl = d$mdl_ppb, day = substr(d$datetime_local, 1, 10), path = P) }

bincount <- function(g, w, n = 12) { r <- numeric(n); s <- rowsum(w, g); r[as.integer(rownames(s)) + 1L] <- s; r }
optim_lbfgsb <- function(par, fn, lower = -Inf, upper = Inf, maxit = 15000) {   # scipy L-BFGS-B defaults (m = 10, factr 1e7, pgtol 1e-5)
  e <- new.env(); e$x <- NULL
  fg <- function(th) { if (!identical(th, e$x)) { e$x <- th; e$v <- fn(th) }; e$v }
  optim(par, function(th) fg(th)$f, function(th) fg(th)$g, method = "L-BFGS-B", lower = lower, upper = upper,
        control = list(maxit = maxit, lmm = 10, factr = 1e7, pgtol = 1e-5)) }
auc_of <- function(score, det) { r_ <- rank(score); n1 <- sum(det); n0 <- length(det) - n1; (sum(r_[det]) - n1*(n1 + 1)/2)/(n1*n0) }
Xcols <- function(D, idx, cols) D$X[idx, cols, drop = FALSE]

# ---- notebook cell 87: censored lognormal, background per path x period, weighted subsample of non-detects
prep <- function(D, idx, cols, rng_seed = 0, keep = 0.25) {
  det <- D$det[idx]; sub <- det | (unif_draws(rng_seed, length(det)) < keep); wt <- ifelse(det, 1.0, 1/keep)[sub]
  list(X = Xcols(D, idx, cols)[sub, , drop = FALSE], grp = D$grp[idx][sub], det = det[sub],
       ly = log(ifelse(det, D$y[idx], 1.0))[sub], lmdl = log(D$mdl[idx])[sub], w = wt) }
nll_g <- function(theta, P_, ng = 12) {
  k <- ncol(P_$X); q <- exp(theta[seq_len(k)]); b <- exp(theta[k + 1:ng]); s <- exp(theta[length(theta)])
  C <- drop(P_$X %*% q) + b[P_$grp + 1L]; mu <- log(C)
  z <- ifelse(P_$det, (P_$ly - mu)/s, (P_$lmdl - mu)/s)
  ll_cen <- pnorm(z, log.p = TRUE)
  ll <- ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, ll_cen)
  mills <- exp(dnorm(z, log = TRUE) - ll_cen)
  dmu <- ifelse(P_$det, z/s, -mills/s); ds <- ifelse(P_$det, z^2 - 1, -mills*z)
  g_mu <- P_$w*dmu/C
  list(f = -sum(P_$w*ll), g = -c(colSums(P_$X*g_mu)*q, bincount(P_$grp, g_mu, ng)*b, sum(P_$w*ds))) }
fit2 <- function(P_, ng = 12) {
  k <- ncol(P_$X)
  r <- optim_lbfgsb(c(rep(log(1e-3), k), rep(log(0.05), ng), 0.0), function(th) nll_g(th, P_, ng),
                    lower = c(rep(-25, k), rep(-12, ng), -3), upper = c(rep(3, k), rep(3, ng), 3), maxit = 2000)
  list(par = r$par, r = r) }
full_P <- function(D, idx, cols) list(X = Xcols(D, idx, cols), grp = D$grp[idx], det = D$det[idx],
  ly = log(ifelse(D$det[idx], D$y[idx], 1.0)), lmdl = log(D$mdl[idx]), w = rep(1, sum(idx)))
score2 <- function(D, idx, cols, theta) {
  P_ <- full_P(D, idx, cols); f <- nll_g(theta, P_)$f; k <- length(cols)
  mu <- log(drop(P_$X %*% exp(theta[seq_len(k)])) + exp(theta[k + 1:12])[P_$grp + 1L])
  pdet <- 1 - pnorm((P_$lmdl - mu)/exp(theta[length(theta)]))
  c(ll = -f/sum(idx), auc = auc_of(pdet, P_$det)) }
perday_ll <- function(D, idx, cols, th) {
  P_ <- full_P(D, idx, cols); k <- length(cols); q <- exp(th[seq_len(k)]); b <- exp(th[k + 1:12]); s <- exp(th[length(th)])
  mu <- log(drop(P_$X %*% q) + b[P_$grp + 1L]); z <- ifelse(P_$det, (P_$ly - mu)/s, (P_$lmdl - mu)/s)
  ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, pnorm(z, log.p = TRUE)) }

# ---- notebook cell 101: Tobit (censored normal on the ppb scale), background and log-sigma per path x period
prepL <- function(D, idx, cols, rng_seed = 0, keep = 0.25) {
  det <- D$det[idx]; sub <- det | (unif_draws(rng_seed, length(det)) < keep)
  list(X = Xcols(D, idx, cols)[sub, , drop = FALSE], grp = D$grp[idx][sub], det = det[sub],
       y = ifelse(det, D$y[idx], 0.0)[sub], mdl = D$mdl[idx][sub], w = ifelse(det, 1.0, 1/keep)[sub]) }
tobit <- function(theta, P_, off = NULL, ng = 12) {
  k <- ncol(P_$X); q <- exp(theta[seq_len(k)]); b <- theta[k + 1:ng]; ls <- theta[k + ng + 1:ng]; s <- exp(ls)[P_$grp + 1L]
  C <- drop(P_$X %*% q) + b[P_$grp + 1L] + (if (is.null(off)) 0 else off)
  z <- ifelse(P_$det, (P_$y - C)/s, (P_$mdl - C)/s)
  llc <- pnorm(z, log.p = TRUE); ll <- ifelse(P_$det, -0.5*z^2 - log(s) - 0.9189385, llc)
  mills <- exp(dnorm(z, log = TRUE) - llc)
  dC <- ifelse(P_$det, z/s, -mills/s); dls <- ifelse(P_$det, z^2 - 1, -mills*z)
  gC <- P_$w*dC
  list(f = -sum(P_$w*ll), g = -c(colSums(P_$X*gC)*q, bincount(P_$grp, gC, ng), bincount(P_$grp, P_$w*dls, ng))) }
tobit_th0 <- function(k, ng = 12) c(rep(log(1e-4), k), rep(0, ng), rep(log(0.3), ng))
fitL <- function(P_, off = NULL, ng = 12, th0 = NULL) {
  k <- ncol(P_$X); if (is.null(th0)) th0 <- tobit_th0(k, ng)
  r <- optim_lbfgsb(th0, function(th) tobit(th, P_, off, ng), lower = c(rep(-25, k), rep(-5, ng), rep(-5, ng)),
                    upper = c(rep(0, k), rep(5, ng), rep(3, ng)), maxit = 3000)
  list(par = r$par, ll = -r$value, r = r) }
perobs_tobit <- function(D, idx, cols, th) {
  X <- Xcols(D, idx, cols); grp <- D$grp[idx]; det <- D$det[idx]; y <- ifelse(det, D$y[idx], 0.0); mdl <- D$mdl[idx]
  k <- length(cols); q <- exp(th[seq_len(k)]); b <- th[k + 1:12]; s <- exp(th[k + 12 + 1:12])[grp + 1L]
  C <- drop(X %*% q) + b[grp + 1L]; z <- ifelse(det, (y - C)/s, (mdl - C)/s)
  ifelse(det, -0.5*z^2 - log(s) - 0.9189385, pnorm(z, log.p = TRUE)) }
CONF2 <- list(bg_only = character(), tanks = "tanks", rackNE = "rackNE", rackNC = "rackNC", additive = "additive", VCU = "VCU",
  NuStar = "NuStar", Suncor = "Suncor", `full(rackNE)` = c("tanks", "rackNE", "additive", "VCU", "NuStar", "Suncor"),
  `full(rackNE)-rackNE` = c("tanks", "additive", "VCU", "NuStar", "Suncor"))
WIND <- list(list("CM8", 0.0, 1/0.37), list("CM10", 0.0, 1.0), list("CM6", 0.0, 1.0), list("CM6", 15.0, 1.0))
wind_tag <- function(w) paste0(w[[1]], if (w[[2]] == 0) "" else paste0("+", as.integer(w[[2]])))
colsof <- function(cl) match(cl, SOURCES)
