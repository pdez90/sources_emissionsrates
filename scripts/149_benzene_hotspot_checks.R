# Step 149: is the south-fence benzene hotspot an artefact of choosing the samplers after seeing the record, and why does the modelled Suncor source
# reproduce only about a fifth of it? (owner's review of the submission draft, 21 Dec 2026). No new data.
# FIXED BEFORE ANY RESULT WAS SEEN
#   (a) Out of sample. Training years 2018-2020: the hotspot group is the four Regular Monitor samplers with the highest mean benzene. Test years 2021-2026:
#       per two-week period, mean of the group against the mean of all other samplers; share of periods higher (exact binomial 95% interval) and median
#       ratio (period bootstrap, 2000 resamples). Reference: the same statistics for every one of the 1,820 possible four-sampler groups.
#   (b) The gap. Hotspot excess = mean(FL6, FL7, FL8, FL10) - mean(low group FL1-FL5, FL9, FL13-FL15), as step 101, 2024-2025 sampler means.
#       For each candidate source (step 101 footprints): the rate needed to reproduce the excess, and the fit to all 16 samplers at that rate.
#       Release height: Plant 1 south tanks at 3, 9.1 and 15 m. Location: south tanks, uniform fence area, Plant 2 tanks, OSM cluster b, P66, NuStar.
#       Intermittency: distribution of the per-period excess 2018-2026 (share positive, CV, share of the cumulative excess in the top tenth of periods,
#       lag-1 autocorrelation). Wind: 2024-2025 per-period excess predicted for a steady 1 t/yr south-tank source (9.1 m) with the regional wind and with
#       the fence meteorological station; Spearman correlation with the observed excess and the per-period rate implied (observed / predicted).
#       The Suncor fixed-effects fit (0.57 t/yr, WebFIRE-based record; R/p66.R suncor_m325_fit): suncor/scripts/08 (period and sampler fixed effects) recomputed here without and with sampler effects.
# Env: SUNCOR_M325_CSV (method325_benzene_samples_combined_webfire2026.csv), SUNCOR_FENCE_RDS (fenceline_5min.rds), M325_TAG (e.g. _noblankfix: sensitivity, output folder and key section get the tag). Output: results/benzene_hotspot/.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "p66.R")); T0 <- Sys.time(); set.seed(149); M325_TAG <- envpath("M325_TAG", ""); OUT <- file.path(RESULTS, paste0("benzene_hotspot", M325_TAG)); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
M <- fread(envpath("SUNCOR_M325_CSV", file.path(REPO, "suncor", "results", "method325_benzene_samples_combined_webfire2026.csv")))[SamplerType == "Regular Monitor" & skipped == "no" & is.finite(benz)]; M[, `:=`(start = as.Date(start), end = as.Date(end))]
FL <- P66_REF("suncor_method325_sampler_means.csv"); PUB <- c("FL6", "FL7", "FL8", "FL10"); LOW <- FL[group == "low"]$sampler; SAMP <- sort(unique(M$SamplerName)); stopifnot(length(SAMP) == 16, setequal(SAMP, FL$sampler))
pstat <- function(D, hot) { P <- D[, .(hot = mean(benz[SamplerName %in% hot]), oth = mean(benz[!SamplerName %in% hot])), by = .(PeriodId, start)][is.finite(hot) & is.finite(oth)]
  P[, `:=`(higher = hot > oth, ratio = hot/oth)]; b <- replicate(2000, median(sample(P$ratio, replace = TRUE))); ci <- binom.test(sum(P$higher), nrow(P))$conf.int
  data.table(n_periods = nrow(P), n_higher = sum(P$higher), share_higher = mean(P$higher), share_lo = ci[1], share_hi = ci[2], median_ratio = median(P$ratio), ratio_lo = quantile(b, .025), ratio_hi = quantile(b, .975)) }
# ---- (a) ----
TRN <- M[start < as.Date("2021-01-01")]; TST <- M[start >= as.Date("2021-01-01")]
RK <- TRN[, .(train_mean = mean(benz), train_n = .N), by = SamplerName][order(-train_mean)][, train_rank := .I]; HOT_TR <- RK$SamplerName[1:4]
A <- rbind(cbind(group = "published (FL6, FL7, FL8, FL10)", period = "2018-2026, full record", pstat(M, PUB)),
  cbind(group = "published (FL6, FL7, FL8, FL10)", period = "2018-2020 (training)", pstat(TRN, PUB)),
  cbind(group = "published (FL6, FL7, FL8, FL10)", period = "2021-2026 (test)", pstat(TST, PUB)),
  cbind(group = paste0("chosen from 2018-2020 (", paste(HOT_TR, collapse = ", "), ")"), period = "2021-2026 (test)", pstat(TST, HOT_TR)))
GR <- combn(SAMP, 4, simplify = FALSE); PT <- dcast(TST, PeriodId ~ SamplerName, value.var = "benz", fun.aggregate = mean); X <- as.matrix(PT[, ..SAMP])
NUL <- rbindlist(lapply(GR, function(g) { h <- rowMeans(X[, g, drop = FALSE], na.rm = TRUE); o <- rowMeans(X[, setdiff(SAMP, g), drop = FALSE], na.rm = TRUE); k <- is.finite(h) & is.finite(o)
  data.table(group = paste(g, collapse = ","), share_higher = mean(h[k] > o[k]), median_ratio = median(h[k]/o[k])) }))
pct <- function(g) { k <- NUL$group == paste(sort(g), collapse = ","); c(share_pct = 100*mean(NUL$share_higher <= NUL$share_higher[k]), ratio_pct = 100*mean(NUL$median_ratio <= NUL$median_ratio[k])) }
NUL[, group := sapply(strsplit(group, ","), function(z) paste(sort(z), collapse = ","))]
A[, `:=`(test_share_percentile_among_1820 = c(NA, NA, pct(PUB)[1], pct(HOT_TR)[1]), test_ratio_percentile_among_1820 = c(NA, NA, pct(PUB)[2], pct(HOT_TR)[2]))]
fwrite(A, file.path(OUT, "out_of_sample.csv")); fwrite(RK, file.path(OUT, "training_ranks.csv")); fwrite(NUL[order(-median_ratio)][1:20], file.path(OUT, "top20_groups_test.csv"))
# ---- (b) the gap ----
S24 <- M[start >= as.Date("2024-01-01") & end <= as.Date("2026-01-01")]; OBS <- S24[, .(m = mean(benz)), by = SamplerName]; obs <- setNames(OBS$m, OBS$SamplerName)[FL$sampler]
chk <- max(abs(obs - FL$mean_2024_2025_ugm3)); cat(sprintf("2024-2025 sampler means recomputed; largest difference from the reference file %.3f ug/m3\n", chk))
FP <- fread(file.path(RESULTS, "benzene_fenceline", "sampler_footprints.csv")); FM <- dcast(FP, sampler ~ shape, value.var = "ugm3_per_gs")[match(FL$sampler, sampler)]; GS <- 1/TPY_PER_GS
obs_ex <- mean(obs[PUB]) - mean(obs[LOW]); QFE <- suncor_m325_fit()$Q_suncor_tpy; cat(sprintf("Suncor fixed-effects fit used: %.3f t/yr\n", QFE))
CAND <- c("suncor_southtanks_3m", "suncor_southtanks_9m", "suncor_southtanks_15m", "suncor_uniform_3m", "suncor_uniform_20m", "suncor_plant2tanks_9m", "osm_cluster_b_9m", "p66_tanks_9m", "p66_vcu", "nustar_tanks_9m", "nustar_vcu")
B <- rbindlist(lapply(CAND, function(s) { f <- setNames(FM[[s]], FM$sampler)*GS; ex1 <- mean(f[PUB]) - mean(f[LOW]); q <- obs_ex/ex1; pr <- q*f; b0 <- max(0, mean(obs - pr)); p <- pr + b0
  data.table(source = s, excess_per_tpy = ex1, rate_to_match_excess_tpy = if (ex1 > 0) q else NA_real_, fit_tpy = QFE, excess_at_fit = QFE*ex1, share_of_excess_at_fit = QFE*ex1/obs_ex,
    R2_at_that_rate = if (ex1 > 0) 1 - sum((obs - p)^2)/sum((obs - mean(obs))^2) else NA_real_, cor_within_hot4 = if (ex1 > 0) cor(f[PUB], obs[PUB]) else NA_real_) }))
fwrite(B, file.path(OUT, "rate_needed_by_source.csv"))
# intermittency
P <- M[, .(hot = mean(benz[SamplerName %in% PUB]), low = mean(benz[SamplerName %in% LOW])), by = .(PeriodId, start)][order(start)][, ex := hot - low]
srt <- sort(P$ex, decreasing = TRUE); I <- data.table(n_periods = nrow(P), share_positive = mean(P$ex > 0), median_excess = median(P$ex), p10 = quantile(P$ex, .1), p90 = quantile(P$ex, .9), cv = sd(P$ex)/mean(P$ex),
  top10pct_share_of_cumulative = sum(srt[seq_len(ceiling(nrow(P)/10))])/sum(P$ex), lag1_autocorrelation = cor(P$ex[-1], P$ex[-nrow(P)]), median_ratio_hot_low = median(P$hot/P$low))
fwrite(I, file.path(OUT, "intermittency.csv")); fwrite(P, file.path(OUT, "period_excess.csv"))
# wind test, 2024-2025
for (s in FL$sampler) ALL_SITES[[s]] <- c(FL[sampler == s]$lat, FL[sampler == s]$lon)
tt <- seq(as.POSIXct("2024-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
PN <- load_panel(); WR <- regional_wind(PN, tt); rm(PN); gc()
FW <- readRDS(envpath("SUNCOR_FENCE_RDS", file.path(REPO, "suncor", "processed", "fenceline_5min.rds")))[is.finite(ws_mph) & is.finite(wd), .(t_unix, ws = ws_mph*0.44704, wd)][, .(U = mean(-ws*sin(wd*pi/180)), V = mean(-ws*cos(wd*pi/180))), by = t_unix]
iw <- match(as.numeric(tt), FW$t_unix); WF <- list(U = FW$U[iw], V = FW$V[iw]); cat(sprintf("fence station wind: %.0f%% of 2024-2025 steps\n", 100*mean(is.finite(WF$U))))
SRC <- cluster_points("a", 9.1); hr <- mst_hour(tt)
pfp <- function(W) sapply(FL$sampler, function(s) fp_table(ALL_SITES[[s]], W$U, W$V, hr, SRC)/PPB_PER_UGM3*GS)   # ug/m3 per t/yr, time x sampler
FR <- pfp(WR); FF <- pfp(WF); d <- as.Date(tt - 1, tz = TZ_MST)
PER <- unique(S24[, .(PeriodId, start, end)])
pm <- function(Fx) rbindlist(lapply(seq_len(nrow(PER)), function(k) { i <- which(d >= PER$start[k] & d < PER$end[k]); v <- colMeans(Fx[i, , drop = FALSE], na.rm = TRUE)
  data.table(PeriodId = PER$PeriodId[k], pred_ex = mean(v[PUB]) - mean(v[LOW]), coverage = mean(is.finite(Fx[i, 1]))) }))
WT <- merge(P[, .(PeriodId, start, obs_ex = ex)], merge(pm(FR)[, .(PeriodId, pred_regional = pred_ex, cov_regional = coverage)], pm(FF)[, .(PeriodId, pred_fence = pred_ex, cov_fence = coverage)], by = "PeriodId"), by = "PeriodId")
WT[, `:=`(implied_regional = obs_ex/pred_regional, implied_fence = obs_ex/pred_fence)]; fwrite(WT, file.path(OUT, "wind_test_periods.csv"))
wsum <- function(p, cv) { k <- WT[[cv]] >= 0.8 & is.finite(WT[[p]]); data.table(wind = p, periods = sum(k), spearman = cor(WT$obs_ex[k], WT[[p]][k], method = "spearman"),
  spearman_p = suppressWarnings(cor.test(WT$obs_ex[k], WT[[p]][k], method = "spearman")$p.value), median_pred_ex_per_tpy = median(WT[[p]][k]), median_implied_tpy = median(WT$obs_ex[k]/WT[[p]][k]),
  implied_p10 = quantile(WT$obs_ex[k]/WT[[p]][k], .1), implied_p90 = quantile(WT$obs_ex[k]/WT[[p]][k], .9)) }
WS <- rbind(wsum("pred_regional", "cov_regional"), wsum("pred_fence", "cov_fence")); fwrite(WS, file.path(OUT, "wind_test_summary.csv"))
# the fixed-effects fit: period effects only vs period + sampler effects, fence wind, south tanks 9.1 m (shape differs from script 08's uniform area; reported for the contrast)
SP <- rbindlist(lapply(seq_len(nrow(PER)), function(k) { i <- which(d >= PER$start[k] & d < PER$end[k]); v <- colMeans(FF[i, , drop = FALSE], na.rm = TRUE); data.table(PeriodId = PER$PeriodId[k], SamplerName = names(v), f = v, cov = mean(is.finite(FF[i, 1]))) }))
D <- merge(S24[, .(PeriodId, SamplerName, benz)], SP[cov >= 0.8], by = c("PeriodId", "SamplerName"))
dm <- function(x, g) x - ave(x, g); q1 <- with(D, { y <- dm(benz, PeriodId); x <- dm(f, PeriodId); sum(x*y)/sum(x^2) })
q2 <- with(D, { y <- dm(benz, PeriodId); x <- dm(f, PeriodId); for (it in 1:50) { y <- dm(dm(y, SamplerName), PeriodId); x <- dm(dm(x, SamplerName), PeriodId) }; sum(x*y)/sum(x^2) })
FE <- data.table(model = c("period effects only (between- and within-sampler contrasts)", "period + sampler effects (within-sampler changes only, as script 08)"), rate_tpy = c(q1, q2), n = nrow(D), periods = uniqueN(D$PeriodId))
fwrite(FE, file.path(OUT, "fixed_effects_contrast.csv"))
do.call(record, c(list(paste0("benzene_hotspot", M325_TAG)), list(full_periods = A$n_periods[1], full_higher = A$n_higher[1], test_share_pub = A$share_higher[3], test_ratio_pub = A$median_ratio[3], train_group = paste(HOT_TR, collapse = ","),
  test_share_train = A$share_higher[4], test_ratio_train = A$median_ratio[4], obs_excess = obs_ex, fit_tpy = QFE, share_at_fit_southtanks9 = B[source == "suncor_southtanks_9m"]$share_of_excess_at_fit,
  rate_needed_southtanks9 = B[source == "suncor_southtanks_9m"]$rate_to_match_excess_tpy, fe_period_only = q1, fe_twoway = q2)))
options(width = 250); print(A); print(RK); print(B); print(I); print(WS); print(FE); cat(sprintf("runtime %.1f min\n", as.numeric(Sys.time() - T0, units = "mins")))
