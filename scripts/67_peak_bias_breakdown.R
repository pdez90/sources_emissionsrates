# Step 67: where does the mobile peak-chain inflation come from? On the step-55 harness (real CDPHE van routes and times,
# HRRR wind, Hite 25 t/yr steady, area split, repo kernel as truth) the estimate is decomposed into estimator choices and
# data factors, added one at a time and then all together.
# Estimator ladder (all on P06 points: 0.5-5 km, <= 10 deg off the HRRR axis, P-G class B-D, as the chain uses):
#   A_repo   sum(excess)/sum(repo kernel) over every axis point                  (= 1 with perfect data, by construction)
#   A_p08    sum(excess)/sum(P08 kernel) over every axis point                   -> inversion-model (kernel) factor = A_p08/A_repo
#   B_max    P08 inversion at the 1-s maximum of every encounter, mean           -> max-within-encounter factor = B_max/A_p08
#   C_chain  the full Toxics chain (script-10 flags, P07 acceptance, P08)        -> plume-selection factor = C_chain/B_max
#   C_10min  as C_chain, but the peak excess replaced by the centred 10-min mean -> 1-s vs 10-min factor = C_chain/C_10min
# Data factors (applied to all estimators): background = the van's own H2S record at that site-day (circularly shifted),
# dithered by U(-0.5, 0.5) so it carries offset and noise but no quantisation; rounding = the same record undithered with the
# signal rounded to integer ppb (the instrument resolution); wind = true wind != HRRR (AR(1) 15 deg hourly + 10 deg 5-min
# meander, log speed SD 0.3, as step 55). Scenarios: perfect; each factor alone; background + rounding; all three.
# Env: PB_NREP (20), PB_CORES (8). Outputs: results/peak_bias/ and results/paper_figs/peak_bias_waterfall.png.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R")); source(TOX_P00)
OUT <- file.path(RESULTS, "peak_bias"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE); FIG <- file.path(RESULTS, "paper_figs")
NREP <- as.integer(envpath("PB_NREP", "20")); CORES <- as.integer(envpath("PB_CORES", "8")); QT <- 25; T0 <- Sys.time()
e <- new.env(); load(file.path(dirname(RAW_MOBILE), "mobile_hrrr.RData"), e); D <- as.data.table(e$res); rm(e); gc()
D <- D[, .(Asset, AssetSiteDay, date, Latitude, Longitude, H2S_raw = as.numeric(H2S_raw), u10 = as.numeric(u10), v10 = as.numeric(v10),
           windspd = as.numeric(windspd), winddir = as.numeric(winddir), hpbl = as.numeric(hpbl), tcdc = as.numeric(tcdc),
           Temperature_F = as.numeric(Temperature_F), Pressure_mb = as.numeric(Pressure_mb))]
setorder(D, AssetSiteDay, date); D[, grp := AssetSiteDay]
D[, `:=`(dist_wwtp = hav_km(Latitude, Longitude, WWTF["lat"], WWTF["lon"]), wfd = wind_from_dir(Latitude, Longitude, WWTF["lat"], WWTF["lon"]))]
D[, Stab := determine_stability_class_daytime(windspd, pmin(pmax(tcdc, 0), 100))]
D[, t := as.POSIXct(format(date, "%Y-%m-%d %H:%M:%S", tz = "UTC"), tz = TZ_MST)][, hr := mst_hour(t, 0)]
D[, fp_model := fp_points(Latitude, Longitude, u10, v10, hr)]
avail <- is.finite(D$H2S_raw)

# P08 baseline inversion factor per row: Q (t/yr) = dH2S (ppb) x f
p08_f <- function(C) { th <- pmin(abs(((C$winddir - C$wfd + 180) %% 360) - 180), 89.9); d <- C$dist_wwtp*1000
  y <- d*sin(th*pi/180); x <- pmax(d/1000*cos(th*pi/180), 0.05); g <- sig_pg(C$Stab, x)
  u <- pmax(C$windspd, 0.5); L <- pmax(C$hpbl, 50, 12.2 + 10); den <- exp(-0.5*y^2/g$sy^2)*vert(1.5, 12.2, g$sz, L)
  molm3 <- (C$Pressure_mb*100)/(8.314462618*((C$Temperature_F - 32)*5/9 + 273.15)); molm3[!is.finite(molm3) | molm3 <= 0] <- (830*100)/(8.314462618*298.15)
  f <- (1/1000*u*2*pi*g$sy*g$sz)/den*molm3*1e-6*MW_H2S/1000*SEC_YR/1000; f[!(is.finite(f) & den > 1e-20)] <- NA; f }
D[, f08 := p08_f(D)]
AX <- with(D, dist_wwtp > 0.5 & dist_wwtp <= 5 & abs(((winddir - wfd + 180) %% 360) - 180) <= 10 & Stab %in% c("B", "C", "D") & is.finite(f08))
D[, enc := { ix <- which(AX); id <- rep(NA_integer_, .N); if (length(ix)) { dt <- c(Inf, diff(as.numeric(date[ix]))); nw <- dt > 120 | c(TRUE, Asset[ix][-1] != Asset[ix][-length(ix)]) | c(TRUE, diff(ix) > 1 & dt[-1] > 120)
  id[ix] <- cumsum(nw) }; id }]
cat(sprintf("rows %d; axis rows (P06 + class B-D) %d; encounters %d\n", nrow(D), sum(AX), uniqueN(D$enc[AX])))

# Toxics chain with the kept peak rows returned (same steps as peak_pipeline() in R/mobile_osse.R)
chain <- function(S) {
  S[, ri := .I]; P <- S[dist_wwtp > 0.5 & dist_wwtp <= 5 & abs(((winddir - wfd + 180) %% 360) - 180) <= 10]
  P <- P[is.finite(obs) & is.finite(base) & obs >= 0 & base >= 0][, dH2S := obs - base]
  pts <- P[plume == TRUE][order(Asset, date)]; if (!nrow(pts)) return(integer())
  pts[, newp := { dt <- c(NA, diff(as.numeric(date))); is.na(dt) | dt > 120 | c(TRUE, Asset[-1] != Asset[-.N]) }][, pid := cumsum(newp)]
  pts <- pts[pid %in% pts[, .N, by = pid][N >= 3, pid]]; if (!nrow(pts)) return(integer())
  E <- pts[order(pid, date), { k <- which.max(dH2S); x <- dH2S[is.finite(dH2S)]; st <- Stab[!is.na(Stab)]
    .(duration_s = as.numeric(max(date)) - as.numeric(min(date)), n_pts = .N, peak = max(dH2S), med = median(dH2S),
      el = if (length(x) >= 2) median(head(x, 2)) else NA_real_, er = if (length(x) >= 2) median(tail(x, 2)) else NA_real_,
      wsd = circ_sd_deg(winddir), nwv = uniqueN(winddir[is.finite(winddir)]),
      stab = if (length(st)) names(sort(table(st), decreasing = TRUE))[1] else NA_character_, ri = ri[k]) }, by = pid]
  E[, keep := peak >= 1 & fifelse(n_pts >= 5, is.finite(peak - el) & peak - el >= 0.3, TRUE) & fifelse(n_pts >= 5, is.finite(peak - er) & peak - er >= 0.3, TRUE) &
      (peak - med) >= 0.2 & duration_s >= 10 & duration_s <= 180 & fifelse(nwv >= 2, is.finite(wsd) & wsd <= 15, TRUE) & !is.na(stab) & stab %in% c("B", "C", "D")]
  E[keep == TRUE, ri] }

estimators <- function(S) {
  ex <- S$obs - S$base; ok <- AX & is.finite(ex)
  A_repo <- sum(ex[ok])/sum(S$fp_model[ok])*TPY_PER_GS
  A_p08 <- sum(ex[ok])/sum(1/S$f08[ok])
  M <- data.table(enc = S$enc[ok], ex = ex[ok], f = S$f08[ok])[, .SD[which.max(ex)], by = enc][ex > 0]
  B_max <- mean(M$ex*M$f)
  ri <- chain(S); f <- S$f08[ri]; okc <- is.finite(f)
  ex10 <- S[, { v <- obs - base; v[!is.finite(v)] <- NA; as.numeric(frollmean(v, 601, align = "center", na.rm = TRUE)) }, by = grp]$V1
  C_chain <- if (sum(okc)) mean(ex[ri][okc]*f[okc]) else NA_real_; C_10 <- if (sum(okc)) mean(ex10[ri][okc]*f[okc]) else NA_real_
  data.table(A_repo, A_p08, B_max, C_chain, C_10min = C_10, n_enc = nrow(M), n_kept = sum(okc)) }

SC <- list(perfect = c(bg = 0, rnd = 0, wind = 0), background = c(1, 0, 0), rounding = c(1, 1, 0), wind = c(0, 0, 1),
           background_wind = c(1, 0, 1), all = c(1, 1, 1))
SC <- lapply(SC, function(v) setNames(v, c("bg", "rnd", "wind")))
hrs_ar1 <- function(n, phi, sd) { e <- rnorm(n)*sd*sqrt(1 - phi^2); e[1] <- rnorm(1)*sd; as.numeric(stats::filter(e, phi, "recursive")) }
gidx <- split(seq_len(nrow(D)), D$grp)
one_rep <- function(r) {
  set.seed(6700 + r); n <- nrow(D); dirE <- numeric(n); spdE <- numeric(n); carrier <- rep(NA_real_, n)
  for (ix in gidx) { m <- length(ix)
    dirE[ix] <- hrs_ar1(m, 0.8^(1/3600), 15) + hrs_ar1(m, exp(-1/300), 10); spdE[ix] <- hrs_ar1(m, 0.8^(1/3600), 0.3)
    x <- D$H2S_raw[ix]; lag <- if (m > 7200) sample(1800:(m - 1800), 1) else max(1, m %/% 2); y <- x[((seq_len(m) - 1 + lag) %% m) + 1]
    y[!is.finite(y)] <- round(median(x, na.rm = TRUE)); carrier[ix] <- y }
  W <- rotate_wind(D$u10, D$v10, dirE, exp(spdE)); fp_true <- fp_points(D$Latitude, D$Longitude, W$U, W$V, D$hr); dith <- runif(n, -0.5, 0.5)
  rbindlist(lapply(names(SC), function(sn) { if (sn == "perfect" && r > 1) return(NULL); s <- SC[[sn]]
    conc <- QT/TPY_PER_GS*(if (s["wind"] == 1) fp_true else D$fp_model); conc[!is.finite(conc)] <- 0
    obs <- if (s["bg"] == 0) conc else if (s["rnd"] == 1) round(carrier + conc) else carrier + dith + conc; obs[!avail] <- NA
    S <- D[, .(grp, Asset, date, dist_wwtp, wfd, winddir, windspd, hpbl, Stab, Temperature_F, Pressure_mb, fp_model, f08, enc)][, obs := obs]
    S <- add_baseline(S, "obs"); cbind(data.table(scenario = sn, replicate = r), estimators(S)) })) }
R <- if (nzchar(Sys.getenv("PB_FROM_REPS"))) fread(file.path(OUT, "peak_bias_reps.csv")) else rbindlist(parallel::mclapply(seq_len(NREP), function(r) tryCatch(one_rep(r), error = function(e) data.table(scenario = "ERROR", replicate = r, err = conditionMessage(e))),
                                  mc.cores = CORES, mc.preschedule = FALSE), fill = TRUE)
if ("err" %in% names(R)) { print(R[!is.na(err)]); R <- R[scenario != "ERROR"][, err := NULL] }
fwrite(R, file.path(OUT, "peak_bias_reps.csv"))

# ---- decomposition ----------------------------------------------------------------------------------------------------
est <- c("A_repo", "A_p08", "B_max", "C_chain", "C_10min")
L <- melt(R, id.vars = c("scenario", "replicate"), measure.vars = est, variable.name = "estimator", value.name = "Q")[, ratio := Q/QT]
SUM <- L[, .(n = sum(is.finite(ratio)), median = median(ratio, na.rm = TRUE), p05 = quantile(ratio, .05, na.rm = TRUE, names = FALSE), p95 = quantile(ratio, .95, na.rm = TRUE, names = FALSE)), by = .(scenario, estimator)]
SUM <- merge(SUM, R[, .(n_enc = as.numeric(median(n_enc)), n_kept_median = as.numeric(median(n_kept)), frac_no_plume = mean(n_kept == 0)), by = scenario], by = "scenario")
fwrite(SUM[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "peak_bias_summary.csv")); print(SUM)
# per replicate step factors, then medians
F <- R[, .(kernel = A_p08/A_repo, max_in_encounter = B_max/A_p08, selection = C_chain/B_max, one_s_vs_10min = C_chain/C_10min, chain = C_chain/QT, A_repo = A_repo/QT), by = .(scenario, replicate)]
FS <- melt(F, id.vars = c("scenario", "replicate"))[, .(median = median(value, na.rm = TRUE), p05 = quantile(value, .05, na.rm = TRUE, names = FALSE), p95 = quantile(value, .95, na.rm = TRUE, names = FALSE)), by = .(scenario, variable)]
fwrite(FS[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "peak_bias_factors.csv"))
g <- function(sn, v) FS[scenario == sn & variable == v, median]
data_f <- sapply(c("background", "rounding", "wind", "background_wind", "all"), function(sn) g(sn, "chain")/g("perfect", "chain"))
WF <- data.table(step = c("estimator: P08 inversion model vs transport kernel", "estimator: 1-s maximum within each encounter", "estimator: plume flags + P07 acceptance",
                          "data: real background (dithered)", "data: + integer rounding (instrument resolution)", "data: wind error (alone)"),
                 factor = c(g("perfect", "kernel"), g("perfect", "max_in_encounter"), g("perfect", "selection"),
                            data_f["background"], data_f["rounding"]/data_f["background"], data_f["wind"]))
WF[, cumulative := cumprod(factor)]
WF <- rbind(WF, data.table(step = c("product of the one-at-a-time factors", "all together (simulated)", "interaction (all together / product)"),
  factor = c(prod(WF$factor), g("all", "chain"), g("all", "chain")/prod(WF$factor)), cumulative = NA_real_))
WF <- rbind(WF, data.table(step = c("1-s vs 10-min peak, perfect data", "1-s vs 10-min peak, all factors"), factor = c(g("perfect", "one_s_vs_10min"), g("all", "one_s_vs_10min")), cumulative = NA_real_))
fwrite(WF[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 3) else x)], file.path(OUT, "peak_bias_waterfall.csv")); print(WF)
record("peak_bias", chain_perfect = round(g("perfect", "chain"), 2), chain_all = round(g("all", "chain"), 2), kernel = round(g("perfect", "kernel"), 2),
       max_in_encounter = round(g("perfect", "max_in_encounter"), 2), selection_perfect = round(g("perfect", "selection"), 2),
       background = round(data_f[["background"]], 2), rounding = round(data_f[["rounding"]]/data_f[["background"]], 2), wind = round(data_f[["wind"]], 2),
       interaction = round(g("all", "chain")/prod(WF$factor[1:6]), 2), one_s_vs_10min_all = round(g("all", "one_s_vs_10min"), 2), nrep = NREP)

png(file.path(FIG, "peak_bias_waterfall.png"), width = 2600, height = 1500, res = 250); par(mar = c(10, 5, 3, 1))
w <- WF[1:6]; lo <- c(1, head(w$cumulative, -1)); hi <- w$cumulative; n <- nrow(w)
plot(NA, xlim = c(0.5, n + 2.5), ylim = range(c(0.5, lo, hi, g("all", "chain"))*c(0.8, 1.3)), log = "y", xaxt = "n", xlab = "", ylab = "Estimate / truth (log)", main = "Mobile peak chain: where the inflation comes from (truth 25 t/yr)")
abline(h = 1, lty = 2, col = "grey40")
rect(seq_len(n) - 0.35, pmin(lo, hi), seq_len(n) + 0.35, pmax(lo, hi), col = ifelse(hi >= lo, "#c0392b", "#2c7fb8"), border = NA)
text(seq_len(n), pmax(lo, hi)*1.12, sprintf("x%.2g", w$factor), cex = 0.8)
rect(n + 1 - 0.35, 1, n + 1 + 0.35, prod(w$factor), col = "grey60", border = NA); text(n + 1, prod(w$factor)*1.12, sprintf("%.1f", prod(w$factor)), cex = 0.8)
rect(n + 2 - 0.35, 1, n + 2 + 0.35, g("all", "chain"), col = "black", border = NA); text(n + 2, g("all", "chain")*1.12, sprintf("%.1f", g("all", "chain")), cex = 0.8)
axis(1, at = 1:(n + 2), labels = c(w$step, "product", "all together"), las = 2, cex.axis = 0.6); dev.off()
cat(sprintf("runtime %.1f min, %d replicates\n", as.numeric(Sys.time() - T0, units = "mins"), NREP))
