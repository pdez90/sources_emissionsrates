# Step 75: virtual monitoring campaigns (manuscript 3.4, what daytime monitoring misses).
# The continuous 2025 CCND record (Part B frame of the primary estimate: CM8-scaled wind, sites CM1-5/7/8/10, CM8 masked Q1,
# instrument gain, dominance filter) is subsampled to imitate campaigns. Birch has no 2025 H2S before Q4 and is not used.
# Designs (campaign = D sampling days):
#   daytime     D consecutive weekdays (from a random start), 08:00-18:00 MST
#   night       D consecutive nights, 18:00-06:00
#   random      D x 24 hours drawn at random across the year
#   seasonal    D/4 consecutive days (rounded up) in each season, all hours
#   triggered   D consecutive days, only 5-min steps when any site's enhancement (/gain) >= 5 ppb (plume-conditioned sampling)
# Durations 5, 10, 20, 30, 60, 90, 180 days; NCAMP (500) campaigns per design x duration.
# Estimators on the sampled steps (transport hours, Hite-dominated steps as in ratio_by_site; median over sites with >= 20 steps):
#   zeros-retained  sum(obs)/sum(model) (the primary estimator)
#   plume-cond.     the same over steps with obs >= 2 ppb only
#   peak            per site, obs/model at the step of the largest obs (> 0), x TPY_PER_GS; median over sites
# Reference = the full-record zeros-retained estimate (20.68 t/yr), not the truth. The same campaigns are drawn on OSSE
# synthetic years (S5 of R/osse.R, Hite 25 t/yr, steady and a half-duty on/off source) where the truth is known.
# Episode capture: Hite-attributable steps (dominance as above) with obs >= 5 / 10 ppb, merged into episodes (gap <= 15 min);
# the share of episodes and of the Hite-attributable concentration burden each design's time window holds over the whole year.
# Hybrid: daytime campaign x (continuous monitor's full-record estimate / the same monitor's estimate over the campaign steps),
# with the monitor = the site with the most Hite-dominated steps (no Q1 mask).
# Outputs: results/virtual_campaigns/, results/paper_figs/virtual_campaigns.png. Env: VC_NCAMP (500), VC_OSSE_REPS (3), VC_CORES (10).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "virtual_campaigns"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); FIG <- file.path(RESULTS, "paper_figs")
NCAMP <- as.integer(envpath("VC_NCAMP", "500")); OREPS <- as.integer(envpath("VC_OSSE_REPS", "3")); CORES <- as.integer(envpath("VC_CORES", "10")); T0 <- Sys.time()
DUR <- c(5, 10, 20, 30, 60, 90, 180); DES <- c("daytime", "night", "random", "seasonal", "triggered")
fr <- osse_frames(); A <- fr$A; S <- A$sites; n <- length(A$t)
sp <- sqrt(A$U^2 + A$V^2); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
dd <- as.integer(as.Date(format(A$t - 1, "%Y-%m-%d", tz = TZ_MST))) - as.integer(as.Date("2025-01-01")) + 1L   # day of year 1..365
hr <- A$hr; wd <- as.integer(format(A$t - 1, "%u", tz = TZ_MST)) <= 5; mon <- as.integer(format(A$t - 1, "%m", tz = TZ_MST))
seas <- c(1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 1)[mon]; hidx <- floor((as.numeric(A$t) - 1)/3600); hu <- unique(hidx)
# site-step matrices: obs/gain, model, valid (Hite-dominated, as ratio_by_site)
prep <- function(M) { enh <- enhancement(M); O <- Pm <- matrix(0, n, length(S), dimnames = list(NULL, S)); V <- matrix(FALSE, n, length(S), dimnames = list(NULL, S))
  for (s in S) { ts <- target_split(A$FP[[s]], "Hite"); pt <- ts$pt; oth <- ts$oth; m <- base & (ifelse(is.na(oth), 0, oth) < 0.3*ifelse(is.na(pt), 0, pt))
    if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]; o <- enh[, s]/site_gain(s, A$t); v <- m & is.finite(o) & is.finite(pt) & pt > 0.05
    O[v, s] <- o[v]; Pm[v, s] <- pt[v]; V[, s] <- v }
  list(O = O, P = Pm, V = V, enh_g = sapply(S, function(s) enh[, s]/site_gain(s, A$t))) }
est <- function(X, idx) { if (!length(idx)) return(c(zr = NA, pc = NA, peak = NA, n_sites = 0))
  O <- X$O[idx, , drop = FALSE]; P <- X$P[idx, , drop = FALSE]; V <- X$V[idx, , drop = FALSE]; k <- colSums(V)
  zr <- (colSums(O)/colSums(P))[k >= 20]
  pcm <- V & O >= 2; pc <- (colSums(O*pcm)/colSums(P*pcm))[colSums(pcm) >= 3]
  pk <- sapply(which(k >= 20), function(j) { o <- ifelse(V[, j], O[, j], -Inf); i <- which.max(o); if (o[i] > 0) O[i, j]/P[i, j] else NA_real_ })
  c(zr = if (length(zr)) median(zr)*TPY_PER_GS else NA, pc = if (length(pc)) median(pc)*TPY_PER_GS else NA, peak = if (length(pk)) median(pk, na.rm = TRUE)*TPY_PER_GS else NA, n_sites = sum(k >= 20)) }
# campaign step indices
win_day <- function(d0, D) dd >= d0 & dd < d0 + D
campaign <- function(des, D, trig) {
  if (des == "daytime") { days <- which(tabulate(dd[wd], 365) > 0); s0 <- sample(length(days) - D + 1, 1); dsel <- days[s0:(s0 + D - 1)]
    return(which(dd %in% dsel & hr >= 8 & hr < 18)) }
  if (des == "night") { d0 <- sample(1:(365 - D), 1); return(which((dd >= d0 & dd < d0 + D & hr >= 18) | (dd > d0 & dd <= d0 + D & hr < 6))) }
  if (des == "random") { h <- sample(hu, min(length(hu), D*24)); return(which(hidx %in% h)) }
  if (des == "seasonal") { k <- ceiling(D/4); return(which(Reduce(`|`, lapply(1:4, function(q) { ds <- sort(unique(dd[seas == q])); s0 <- sample(max(1, length(ds) - k + 1), 1); dd %in% ds[s0:(s0 + k - 1)] })))) }
  if (des == "triggered") { d0 <- sample(1:(365 - D + 1), 1); return(which(win_day(d0, D) & trig)) }
}
run_campaigns <- function(X, label, seed, ref, mon_site = NULL) {
  trig <- rowSums(X$enh_g >= 5, na.rm = TRUE) > 0
  full_mon <- if (!is.null(mon_site)) sum(X$O[, mon_site])/sum(X$P[, mon_site])*TPY_PER_GS else NA
  grid <- CJ(design = DES, D = DUR)
  rbindlist(parallel::mclapply(seq_len(nrow(grid)), function(g) { set.seed(seed + g); des <- grid$design[g]; D <- grid$D[g]
    rbindlist(lapply(seq_len(NCAMP), function(i) { idx <- campaign(des, D, trig); e <- est(X, idx)
      hyb <- if (!is.null(mon_site) && des == "daytime") { k <- idx[X$V[idx, mon_site]]; if (length(k) >= 20 && sum(X$O[k, mon_site]) > 0) e[["zr"]]*full_mon/(sum(X$O[k, mon_site])/sum(X$P[k, mon_site])*TPY_PER_GS) else NA_real_ } else NA_real_
      data.table(record = label, design = des, D = D, camp = i, zr = e[["zr"]], pc = e[["pc"]], peak = e[["peak"]], hybrid = hyb, n_sites = e[["n_sites"]], n_steps = length(idx)) })) }, mc.cores = CORES, mc.preschedule = FALSE))[, ref := ref][] }

# ---------------- real 2025 record ----------------
XR <- prep(A$real); ref <- est(XR, seq_len(n))[["zr"]]; cat(sprintf("full-record zeros-retained %.2f t/yr (primary 20.68)\n", ref))
mon_site <- names(which.max(colSums(XR$V)[setdiff(S, names(A$site_mask))])); cat("hybrid monitor:", mon_site, "\n")
CR <- run_campaigns(XR, "real 2025", 7500, ref, mon_site)

# ---------------- OSSE synthetic years (truth 25 t/yr) ----------------
half_duty <- function(r) { set.seed(7600 + r); nh <- length(hu); on <- logical(nh); on[1] <- TRUE; u <- runif(nh)
  for (h in 2:nh) on[h] <- if (on[h - 1]) u[h] > 1/6 else u[h] < 1/6           # duty 0.5, mean spell 6 h
  m <- as.numeric(on)[match(hidx, hu)]; m/mean(m) }
CO <- rbindlist(lapply(seq_len(OREPS), function(r) { rnd <- osse_draw(fr, r); TF <- truth_fp(A, rnd, 15, "A")
  old <- CCND_GAIN; assign("CCND_GAIN", 0.70, envir = globalenv()); on.exit(assign("CCND_GAIN", old, envir = globalenv()))
  rbindlist(lapply(c("steady", "half_duty"), function(cs) { rnd$ln <- if (cs == "steady") rep(1, n) else half_duty(r)
    sc <- list(name = "S5", noise = TRUE, instr = TRUE, dsd = 15, var = "lognorm", bg = TRUE, Q = 25); pub <- osse_synth(fr, rnd, sc, TF, fr$B$FP)$pubA
    X <- prep(pub); r0 <- est(X, seq_len(n))[["zr"]]; z <- run_campaigns(X, sprintf("OSSE %s, rep %d", cs, r), 7700 + 100*r + (cs == "half_duty")*50, 25, mon_site)
    z[, `:=`(case = cs, full_record_est = r0)] })) }))
ALL <- rbind(CR[, case := "real"][, full_record_est := ref], CO)
fwrite(ALL[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)], file.path(OUT, "campaigns_all.csv.gz"))

# ---------------- summaries ----------------
summ <- function(x, r) { y <- x/r; y <- y[is.finite(y) & y > 0]; m <- sum(is.finite(x))
  list(n_valid = m, median_ratio = median(y), p05 = quantile(y, .05, names = FALSE), p95 = quantile(y, .95, names = FALSE), cv = sd(x, na.rm = TRUE)/mean(x, na.rm = TRUE),
    within_50pct = mean(abs(y - 1) <= 0.5), over2 = mean(y >= 2), under2 = mean(y <= 0.5), over5 = mean(y >= 5), under5 = mean(y <= 0.2), over10 = mean(y >= 10), under10 = mean(y <= 0.1)) }
SM <- rbindlist(lapply(c("zr", "pc", "peak", "hybrid"), function(e) ALL[, c(list(estimator = e, share_no_estimate = mean(!is.finite(get(e)))), summ(get(e), ref[1])), by = .(case, design, D)]))
SM <- SM[!(estimator == "hybrid" & design != "daytime")]
fwrite(SM[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)], file.path(OUT, "campaign_summary.csv"))
NEED <- SM[within_50pct >= 0.9, .(days_for_90pct_within_50pct = min(D)), by = .(case, design, estimator)]
NEED <- merge(CJ(case = unique(SM$case), design = DES, estimator = c("zr", "pc", "peak", "hybrid")), NEED, all.x = TRUE)[!(estimator == "hybrid" & design != "daytime")]
NEED[is.na(days_for_90pct_within_50pct), days_for_90pct_within_50pct := Inf]
fwrite(NEED, file.path(OUT, "days_needed.csv")); print(SM[case == "real" & estimator == "zr"]); print(dcast(NEED, design + estimator ~ case, value.var = "days_for_90pct_within_50pct"))

# episode / burden capture by design time window (whole year, real data)
EP <- rbindlist(lapply(c(5, 10), function(th) rbindlist(lapply(S, function(s) { v <- XR$V[, s] & XR$O[, s] >= th; if (!any(v)) return(NULL); i <- which(v)
  g <- cumsum(c(1, diff(i) > 3)); data.table(site = s, thr = th, ep = g, i = i) })))) [, .(i0 = i[1], i_all = list(i)), by = .(site, thr, ep)]
wins <- list(daytime = wd & hr >= 8 & hr < 18, night = hr >= 18 | hr < 6, random = rep(TRUE, n), seasonal = rep(TRUE, n), triggered = rowSums(XR$enh_g >= 5, na.rm = TRUE) > 0)
burden <- rowSums(XR$O*XR$V)
CAP <- rbindlist(lapply(names(wins), function(w) { W <- wins[[w]]; data.table(design = w, time_share = mean(W),
  episodes5_share = mean(sapply(EP[thr == 5]$i_all, function(i) any(W[i]))), episodes10_share = mean(sapply(EP[thr == 10]$i_all, function(i) any(W[i]))),
  burden_share = sum(burden[W])/sum(burden), hite_dominated_step_share = sum(rowSums(XR$V)[W])/sum(XR$V)) }))
CAP[, burden_per_time := burden_share/time_share]; fwrite(CAP[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 3) else z)], file.path(OUT, "episode_capture.csv")); print(CAP)

# ---------------- figure ----------------
png(file.path(FIG, "virtual_campaigns.png"), width = 3000, height = 1900, res = 220); par(mfrow = c(2, 3), mar = c(4, 4.3, 2.5, 0.8), mgp = c(2.4, 0.6, 0))
cols <- c(zr = "#1b6ca8", pc = "#e67e22", peak = "#c0392b")
for (des in DES) { d <- ALL[case == "real" & design == des]
  plot(NA, xlim = c(0.5, length(DUR) + 0.5), ylim = c(0.05, 50), log = "y", xaxt = "n", xlab = "Campaign length (sampling days)", ylab = "Estimate / full-record estimate", main = des)
  axis(1, seq_along(DUR), DUR); abline(h = c(0.5, 1, 2), lty = c(3, 1, 3), col = "grey50"); rect(0, 0.5, 9, 1.5, col = adjustcolor("grey80", 0.3), border = NA)
  for (k in seq_along(DUR)) for (j in seq_along(cols)) { y <- d[D == DUR[k]][[names(cols)[j]]]/ref; y <- y[is.finite(y) & y > 0]; if (length(y) < 5) next
    q <- quantile(y, c(.05, .25, .5, .75, .95)); x <- k + (j - 2)*0.25
    segments(x, q[1], x, q[5], col = cols[j]); rect(x - 0.1, q[2], x + 0.1, q[4], col = adjustcolor(cols[j], 0.4), border = cols[j]); points(x, q[3], pch = 16, col = cols[j], cex = 0.7) }
  if (des == "daytime") { h <- d[, .(m = median(hybrid/ref, na.rm = TRUE)), by = D]; points(match(h$D, DUR) + 0.38, h$m, pch = 4, lwd = 2) }
  if (des == "daytime") legend("topright", c("zeros-retained", "plume-conditioned", "peak", "hybrid (median)"), col = c(cols, "black"), pch = c(15, 15, 15, 4), cex = 0.75, bg = "white") }
nd <- NEED[case == "real" & estimator != "hybrid"]; m <- dcast(nd, estimator ~ design, value.var = "days_for_90pct_within_50pct")[match(names(cols), estimator)]
mm <- as.matrix(m[, DES, with = FALSE]); mm[!is.finite(mm)] <- 365
barplot(mm, beside = TRUE, col = cols, log = "y", ylim = c(3, 500), ylab = "Days for 90% of campaigns within +/-50%", main = "Days needed (real record; 365 = not reached by 180)", las = 2, cex.names = 0.85)
abline(h = 180, lty = 3); dev.off()

k <- function(des, dur, e = "zr", cs = "real") SM[case == cs & design == des & D == dur & estimator == e]
record("virtual_campaigns", ref = round(ref, 2), hybrid_monitor = mon_site,
  day10_zr_median = round(k("daytime", 10)$median_ratio, 2), day10_zr_p05 = round(k("daytime", 10)$p05, 2), day10_zr_p95 = round(k("daytime", 10)$p95, 2),
  day10_peak_median = round(k("daytime", 10, "peak")$median_ratio, 2), day10_hybrid_within50 = round(k("daytime", 10, "hybrid")$within_50pct, 2), day10_zr_within50 = round(k("daytime", 10)$within_50pct, 2),
  daytime_burden_share = round(CAP[design == "daytime"]$burden_share, 3), daytime_time_share = round(CAP[design == "daytime"]$time_share, 3))
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
