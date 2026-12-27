# Step 80: virtual campaigns compared on equal budgets and on five objectives (extends step 75; review item 4).
# Record and frame as step 75 (2025 CCND, CM8-scaled wind, sites CM1-5/7/8/10, CM8 masked Q1, instrument gain).
# Designs: daytime (weekdays 08-18 MST), night (18-06), random hours, seasonal (days spread over the four seasons, all hours),
# triggered (5-min steps when any site's enhancement/gain >= 5 ppb, on consecutive days).
# Budgets (each design keeps adding its sampling units - a day window, a night, an hour, a seasonal day, a triggered day -
# from a random start until the budget is reached):
#   obs_hours       sampled clock hours (5-min steps x 5/60)
#   receptor_hours  sampled site-hours with valid data
#   downwind_obs    sampled Hite-dominated site-steps (the observations the estimator uses)
#   deployments     sampling sessions (a day window, a night, a random 24-h day, a seasonal day, a triggered day)
# Objectives per campaign:
#   a detect     any sampled site-hour with hourly mean > 10 ppb while the site is Hite-downwind (hotspot found)
#   b attribute  the source with the largest mean enhancement on its own dominated steps (Hite, Suncor, asphalt; sampled
#                transport steps; >= 20 steps per source) is the same as in the full record
#   c rate       zeros-retained estimate / full-record estimate: within +/-50%, and |log ratio|
#   d distrib.   mean |log ratio| of the 50th, 90th and 99th percentiles of sampled site-hour concentrations vs the year,
#                and the median duration of > 5 ppb episodes (consecutive sampled hours) vs the year's
#   e capture    share of the year's top-5% site-hours (pooled over sites) that the campaign sampled
# References: the full-record zeros-retained estimate with the q10_6h background (primary, 20.68) and, as a rerun, with
# matched crosswind controls (step 65/77 definition) as both the campaign estimator and the reference.
# Outputs: results/campaign_objectives/*. Env: CO_NCAMP (300), CO_CORES (8).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R"))
OUT <- file.path(RESULTS, "campaign_objectives"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); FIG <- file.path(RESULTS, "paper_figs")
NCAMP <- as.integer(envpath("CO_NCAMP", "300")); CORES <- as.integer(envpath("CO_CORES", "8")); T0 <- Sys.time()
fr <- osse_frames(); A <- fr$A; S <- A$sites; n <- length(A$t)
sp <- sqrt(A$U^2 + A$V^2); base <- !is.na(sp) & sp >= TRANSPORT_MIN_WS
dd <- as.integer(as.Date(format(A$t - 1, "%Y-%m-%d", tz = TZ_MST))) - as.integer(as.Date("2025-01-01")) + 1L
hr <- A$hr; wd <- as.integer(format(A$t - 1, "%u", tz = TZ_MST)) <= 5; mon <- as.integer(format(A$t - 1, "%m", tz = TZ_MST))
seas <- c(1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 1)[mon]; hidx <- floor((as.numeric(A$t) - 1)/3600); hu <- sort(unique(hidx)); hrow <- match(hidx, hu)
nightid <- ifelse(hr >= 18, dd, ifelse(hr < 6, dd - 1L, NA_integer_))

# ---- enhancement definitions and per-step matrices --------------------------------------------------------------------
totfp <- sapply(S, function(s) Reduce(`+`, A$FP[[s]])); isctl <- !is.na(totfp) & totfp < 0.01
ctl_enh <- function(M) { off <- sapply(seq_along(S), function(j) median(M[isctl[, j], j], na.rm = TRUE)); off[!is.finite(off)] <- 0
  X <- sweep(M, 2, off); X[!isctl] <- NA; E <- M
  for (j in seq_along(S)) { Xo <- X[, -j, drop = FALSE]; k <- rowSums(is.finite(Xo)); b <- apply(Xo, 1, median, na.rm = TRUE); b[k < 2] <- NA; E[, j] <- M[, j] - (b + off[j]) }
  E }
G <- sapply(S, function(s) site_gain(s, A$t)); M <- A$real
for (s in names(A$site_mask)) M[!A$site_mask[[s]], s] <- NA
prep <- function(enh) { O <- Pm <- matrix(0, n, length(S), dimnames = list(NULL, S)); V <- matrix(FALSE, n, length(S), dimnames = list(NULL, S))
  for (s in S) { ts <- target_split(A$FP[[s]], "Hite"); pt <- ts$pt; oth <- ts$oth; m <- base & (ifelse(is.na(oth), 0, oth) < 0.3*ifelse(is.na(pt), 0, pt))
    if (!is.null(A$site_mask[[s]])) m <- m & A$site_mask[[s]]; o <- enh[, s]/G[, s]; v <- m & is.finite(o) & is.finite(pt) & pt > 0.05
    O[v, s] <- o[v]; Pm[v, s] <- pt[v]; V[, s] <- v }
  list(O = O, P = Pm, V = V) }
XQ <- prep(enhancement(M)); XC <- prep(ctl_enh(M))
zr <- function(X, idx) { O <- X$O[idx, , drop = FALSE]; P <- X$P[idx, , drop = FALSE]; k <- colSums(X$V[idx, , drop = FALSE]); q <- (colSums(O)/colSums(P))[k >= 20]
  if (length(q)) median(q)*TPY_PER_GS else NA_real_ }
REF <- c(q10_6h = zr(XQ, seq_len(n)), crosswind = zr(XC, seq_len(n))); print(REF)
# attribution: per source, dominated transport steps (others < 0.3 x target, target fp > 0.05) and control steps
EG <- enhancement(M)/G
dom <- lapply(c(Hite = "Hite", Suncor = "Suncor", Asphalt = "Asphalt"), function(src) sapply(S, function(s) { ts <- target_split(A$FP[[s]], src)
  base & is.finite(ts$pt) & ts$pt > 0.05 & ifelse(is.na(ts$oth), 0, ts$oth) < 0.3*ts$pt }))
attr_top <- function(idx) { ctl <- isctl[idx, , drop = FALSE] & base[idx]; e <- EG[idx, , drop = FALSE]; c0 <- mean(e[ctl], na.rm = TRUE); if (!is.finite(c0)) c0 <- 0
  x <- sapply(dom, function(D) { d <- D[idx, , drop = FALSE] & is.finite(e); if (sum(d) < 20) NA_real_ else mean(e[d]) - c0 })
  if (all(is.na(x))) NA_character_ else names(which.max(x)) }
TOP_FULL <- attr_top(seq_len(n)); cat("full-record attribution:", TOP_FULL, "\n")
# hourly site concentrations (obs/gain), downwind flag, top-5%, episodes
# hourly value = the published value at the hour-end stamp, already the clock-hour mean (R/hourly.R; averaging the 5-min values again was a two-hour smoothing)
ke <- match((hu + 1)*3600, as.numeric(A$t)); Hh <- sapply(S, function(s) as.numeric((M[, s]/G[, s])[ke]))
Hdw <- sapply(S, function(s) as.numeric(tapply(XQ$V[, s], hrow, any)))
q_full <- quantile(Hh, c(.5, .9, .99), na.rm = TRUE); top5 <- !is.na(Hh) & Hh >= quantile(Hh, .95, na.rm = TRUE)
ep_dur <- function(hrs) { d <- c(); for (j in seq_along(S)) { x <- Hh[hrs, j]; a <- !is.na(x) & x > 5; con <- c(FALSE, diff(hrs) == 1); r <- cumsum(a & !(con & c(FALSE, head(a, -1))))
  if (any(a)) d <- c(d, as.numeric(table(r[a]))) }; if (length(d)) median(d) else NA_real_ }
ep_full <- ep_dur(seq_along(hu))

# ---- sampling units per design ----------------------------------------------------------------------------------------
U <- list(daytime = split(which(wd & hr >= 8 & hr < 18), dd[wd & hr >= 8 & hr < 18]),
          night = split(which(!is.na(nightid)), nightid[!is.na(nightid)]),
          random = split(seq_len(n), hidx), seasonal = split(seq_len(n), dd), triggered = { tg <- rowSums(EG >= 5, na.rm = TRUE) > 0; split(which(tg), dd[tg]) })
dseas <- sapply(split(seas, dd), `[`, 1)
units_per_day <- c(daytime = 1, night = 1, random = 24, seasonal = 1, triggered = 1)
cost <- function(idx, type) switch(type, obs_hours = length(idx)*5/60, receptor_hours = sum(is.finite(M[idx, ]))*5/60, downwind_obs = sum(XQ$V[idx, ]), deployments = 1)
draw <- function(des, type, budget) {
  u <- U[[des]]; nu <- length(u)
  ord <- if (des == "random") { if (type == "deployments") { days <- sample(unique(dd), budget); return(which(dd %in% days)) } else sample(nu) }
         else if (des == "seasonal") { st <- lapply(1:4, function(q) { k <- which(dseas[names(u)] == q); k[((sample(length(k), 1) - 1 + seq_along(k) - 1) %% length(k)) + 1] })
           as.vector(t(sapply(st, function(k) k[seq_len(min(lengths(st)))]))) }
         else { s0 <- sample(nu, 1); ((s0 - 1 + seq_len(nu) - 1) %% nu) + 1 }
  out <- integer(); tot <- 0
  for (k in ord) { out <- c(out, u[[k]]); tot <- tot + cost(u[[k]], type); if (tot >= budget) break }
  out }
LEV <- list(obs_hours = c(60, 120, 240, 480, 720, 1440, 2160), receptor_hours = 8*c(60, 120, 240, 480, 720, 1440, 2160),
            downwind_obs = c(100, 250, 500, 1000, 2000, 4000, 8000), deployments = c(5, 10, 20, 30, 60, 90, 180))
DES <- names(U)
objectives <- function(idx) { hrs <- sort(unique(hrow[idx])); h <- Hh[hrs, , drop = FALSE]; q <- quantile(h, c(.5, .9, .99), na.rm = TRUE)
  c(detect = as.numeric(any(h > 10 & Hdw[hrs, , drop = FALSE] == 1, na.rm = TRUE)), attr_ok = as.numeric(identical(attr_top(idx), TOP_FULL)),
    zr_q = zr(XQ, idx), zr_c = zr(XC, idx), distr_err = mean(abs(log(pmax(q, 0.01)/pmax(q_full, 0.01)))), ep_med = ep_dur(hrs),
    capture = sum(top5[hrs, ], na.rm = TRUE)/sum(top5), obs_hours = length(idx)*5/60, downwind_obs = sum(XQ$V[idx, ])) }
grid <- rbindlist(lapply(names(LEV), function(ty) CJ(design = DES, type = ty, budget = LEV[[ty]])))
R <- rbindlist(parallel::mclapply(seq_len(nrow(grid)), function(g) { set.seed(8000 + g); gg <- grid[g]
  rbindlist(lapply(seq_len(NCAMP), function(i) { idx <- draw(gg$design, gg$type, gg$budget); if (!length(idx)) return(NULL); as.data.table(as.list(objectives(idx))) }))[, `:=`(design = gg$design, type = gg$type, budget = gg$budget)] },
  mc.cores = CORES, mc.preschedule = FALSE))
fwrite(R[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 4) else z)], file.path(OUT, "campaigns_objectives_all.csv.gz"))

SM <- R[, .(n = .N, P_detect = mean(detect), P_attr_correct = mean(attr_ok, na.rm = TRUE),
            within50_q10 = mean(abs(zr_q/REF[["q10_6h"]] - 1) <= 0.5, na.rm = TRUE), med_ratio_q10 = median(zr_q/REF[["q10_6h"]], na.rm = TRUE),
            p05_q10 = quantile(zr_q/REF[["q10_6h"]], .05, na.rm = TRUE, names = FALSE), p95_q10 = quantile(zr_q/REF[["q10_6h"]], .95, na.rm = TRUE, names = FALSE),
            mal_q10 = median(abs(log(zr_q/REF[["q10_6h"]])), na.rm = TRUE), no_est_q10 = mean(!is.finite(zr_q) | zr_q <= 0),
            within50_cw = mean(abs(zr_c/REF[["crosswind"]] - 1) <= 0.5, na.rm = TRUE), med_ratio_cw = median(zr_c/REF[["crosswind"]], na.rm = TRUE),
            p05_cw = quantile(zr_c/REF[["crosswind"]], .05, na.rm = TRUE, names = FALSE), p95_cw = quantile(zr_c/REF[["crosswind"]], .95, na.rm = TRUE, names = FALSE),
            distr_err = median(distr_err), ep_ratio = median(ep_med/ep_full, na.rm = TRUE), capture_top5 = median(capture),
            obs_hours = median(obs_hours), downwind_obs = median(downwind_obs)), by = .(type, budget, design)]
fwrite(SM[, lapply(.SD, function(z) if (is.numeric(z)) signif(z, 3) else z)], file.path(OUT, "campaign_objectives_summary.csv"))
NEED <- rbindlist(lapply(c("q10", "cw"), function(e) SM[, .(estimator = e, budget_for_90pct_within50 = { w <- get(paste0("within50_", e)); if (any(w >= 0.9, na.rm = TRUE)) min(budget[which(w >= 0.9)]) else Inf }), by = .(type, design)]))
fwrite(NEED, file.path(OUT, "campaign_budget_needed.csv")); print(dcast(NEED, type + design ~ estimator, value.var = "budget_for_90pct_within50"))
# score: rank of each design on each objective within a budget, averaged over budgets
SC <- SM[, .(design, r_detect = frank(-P_detect, ties.method = "min"), r_attr = frank(-P_attr_correct, ties.method = "min"), r_rate = frank(mal_q10, ties.method = "min", na.last = "keep"),
             r_distr = frank(distr_err, ties.method = "min"), r_capture = frank(-capture_top5, ties.method = "min")), by = .(type, budget)]
SCm <- SC[, lapply(.SD, mean, na.rm = TRUE), by = .(type, design), .SDcols = patterns("^r_")][, overall := rowMeans(.SD), .SDcols = patterns("^r_")][order(type, overall)]
fwrite(SCm[, lapply(.SD, function(z) if (is.numeric(z)) round(z, 2) else z)], file.path(OUT, "campaign_design_scores.csv")); print(SCm)
print(SM[(type == "deployments" & budget == 30) | (type == "obs_hours" & budget == 720)])

png(file.path(FIG, "campaign_objectives.png"), width = 3000, height = 2200, res = 220); par(mfrow = c(4, 5), mar = c(3.6, 3.8, 2, 0.6), mgp = c(2.2, 0.6, 0))
cols <- c(daytime = "#e67e22", night = "#2c3e50", random = "#1b6ca8", seasonal = "#2e8b57", triggered = "#c0392b")
obj <- c(P_detect = "P(detect hotspot)", P_attr_correct = "P(correct attribution)", within50_q10 = "P(rate within +/-50%)", distr_err = "distribution error (mean |log|)", capture_top5 = "share of top-5% hours")
for (ty in names(LEV)) for (o in names(obj)) { d <- SM[type == ty]
  plot(NA, xlim = range(LEV[[ty]]), ylim = if (o == "distr_err") c(0, max(d$distr_err, na.rm = TRUE)) else c(0, 1), log = "x", xlab = ty, ylab = "", main = obj[o], cex.main = 0.8)
  for (de in DES) lines(d[design == de]$budget, d[design == de][[o]], col = cols[de], lwd = 2, type = "b", pch = 16, cex = 0.6)
  if (ty == "obs_hours" && o == "P_detect") legend("bottomright", names(cols), col = cols, lwd = 2, cex = 0.6, bg = "white") }
dev.off()
k <- function(ty, b, de, c) SM[type == ty & budget == b & design == de][[c]]
record("campaign_objectives", ref_q10 = REF[["q10_6h"]], ref_crosswind = REF[["crosswind"]], attribution_full = TOP_FULL,
       day30_within50_q10 = k("deployments", 30, "daytime", "within50_q10"), day30_within50_cw = k("deployments", 30, "daytime", "within50_cw"),
       random30_within50_q10 = k("deployments", 30, "random", "within50_q10"), night30_within50_q10 = k("deployments", 30, "night", "within50_q10"),
       hours720_daytime_within50 = k("obs_hours", 720, "daytime", "within50_q10"), hours720_random_within50 = k("obs_hours", 720, "random", "within50_q10"), ncamp = NCAMP)
cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
