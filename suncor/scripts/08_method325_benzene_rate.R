# Suncor benzene emission rate from the EPA Method 325 two-week fenceline samples (07_method325_benzene.R output).
# Model, sampler s and period p:  C_sp = b_p + Q_S * F_S,sp + Q_P * F_P,sp + e_sp
#   b_p   period background (fixed effect, removed by demeaning across samplers within each period)
#   F_S   period-mean modelled concentration (ug/m3 per g/s) at the sampler from a uniform area source over the Suncor
#         perimeter (75 interior points, release height H); F_P the same for a Phillips 66 point source
#   wind  CCND CM2 5-min wind (2022-2025; nearest anemometer with full coverage); fenceline Met1 used as a check
# Uncertainty: period-block bootstrap. Placebo: shuffle which period's footprints go with which period's samples.
suppressMessages({ library(data.table); library(nnls) })
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(.repo, "R", "mobile_osse.R"))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); set.seed(8)
ARGS <- commandArgs(TRUE); H_SUN <- if (length(ARGS)) as.numeric(ARGS[1]) else 3; WIND <- if (length(ARGS) > 1) ARGS[2] else "CM2"
SAMPLES <- Sys.getenv("SAMPLES", "method325_benzene_samples.csv"); R <- fread(file.path(OUT, SAMPLES))[SamplerType == "Regular Monitor" & is.finite(benz) & skipped != "yes"]
R[, `:=`(start = as.Date(start), end = as.Date(end))]
MIN_DATE <- Sys.getenv("MIN_DATE", ""); if (nzchar(MIN_DATE)) R <- R[start >= as.Date(MIN_DATE)]
MAX_DATE <- Sys.getenv("MAX_DATE", ""); if (nzchar(MAX_DATE)) R <- R[end <= as.Date(MAX_DATE)]   # e.g. the fence-Met1 era
SMP <- unique(R[, .(SamplerName, lat, lon)])
# Suncor area points (same perimeter polygon as 03/05)
poly <- matrix(c(-104.9504217742732,39.80993596916467,-104.951129855736,39.80888162638696,-104.9497890166989,39.80728905856763,-104.949787635057,39.80537616010483,-104.9520601104563,39.80537869135538,-104.9521797790558,39.8048584345692,-104.9528319158806,39.80420910614856,-104.9535574963524,39.80367134015449,-104.9542093402778,39.80255561620797,-104.9550052492852,39.8020568134741,-104.955489232298,39.80192691282866,-104.9555108562623,39.80127765741008,-104.9545661647464,39.80103693041438,-104.9547120971629,39.80046187729612,-104.9541564579976,39.79983148813272,-104.9536605128155,39.79872547993104,-104.9533115909869,39.79834797226059,-104.9525785066974,39.79829858324175,-104.9517798025105,39.79824601993752,-104.9512006961458,39.79780343926262,-104.952292073385,39.79716666283401,-104.9506529873277,39.79624000864251,-104.9488657994744,39.79567814319133,-104.9468683821988,39.79830216016205,-104.9455193594377,39.80005818470849,-104.9419835493803,39.79993022997353,-104.9418898381865,39.79836031355305,-104.9402272929083,39.79834027471153,-104.9387688764059,39.80033413712174,-104.9404107586066,39.80185279766469,-104.9404055866312,39.80490907856299,-104.9409564080305,39.80528153804573,-104.9504217742732,39.80993596916467), ncol = 2, byrow = TRUE)
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i,1]; yi <- P[i,2]; xj <- P[j,1]; yj <- P[j,2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
GR <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); GR <- GR[inpoly(lon, lat, poly)]
for (i in seq_len(nrow(GR))) SOURCES[[sprintf("SunG%02d", i)]] <- c(GR$lat[i], GR$lon[i], H_SUN)
SUNPARTS <- setNames(as.list(rep(1/nrow(GR), nrow(GR))), sprintf("SunG%02d", seq_len(nrow(GR))))
# wind
if (WIND == "CM2") { Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "u_CM2", "v_CM2"))
  Wd <- Wd[, .(t = as.POSIXct(t_mst, tz = "UTC"), U = u_CM2, V = v_CM2)]
} else if (grepl("^aqs", WIND)) { A <- fread(file.path(BASE, "processed", "aqs_wind_hourly_2018_2021.csv"))[site == sub("^aqs", "", WIND)]
  A[, ws := ws_raw*fifelse(ws_unit == "Knots", 0.514444, 1)]
  Wd <- A[, .(t = as.POSIXct(t_lst, tz = "UTC"), U = -ws*sin(wd*pi/180), V = -ws*cos(wd*pi/180))]
} else { F <- readRDS(file.path(BASE, "processed", "fenceline_5min.rds"))[path == "A1", .(t = as.POSIXct(t_mst, tz = "UTC"), wd, ws = ws_mph*0.44704)]
  Wd <- F[, .(t, U = -ws*sin(wd*pi/180), V = -ws*cos(wd*pi/180))] }
Wd <- Wd[is.finite(U) & is.finite(V)][, hr := as.POSIXlt(t, tz = "UTC")$hour][, d := as.Date(t)]
PER <- unique(R[, .(PeriodId, start, end)])
Wd <- Wd[d >= min(PER$start) & d <= max(PER$end)]
cat("wind:", WIND, " steps:", nrow(Wd), " area points:", nrow(GR), " H:", H_SUN, "\n")
UGM3 <- 1/PPB_PER_UGM3                                   # fp_points returns ug/m3 * PPB_PER_UGM3
FP <- rbindlist(lapply(seq_len(nrow(SMP)), function(i) { s <- SMP[i]; n <- nrow(Wd)
  data.table(SamplerName = s$SamplerName, d = Wd$d,
             fS = fp_points(rep(s$lat, n), rep(s$lon, n), Wd$U, Wd$V, Wd$hr, parts = SUNPARTS, zr = 2)*UGM3,
             fP = fp_points(rep(s$lat, n), rep(s$lon, n), Wd$U, Wd$V, Wd$hr, parts = list(P66 = 1), zr = 2)*UGM3,
             fH = fp_points(rep(s$lat, n), rep(s$lon, n), Wd$U, Wd$V, Wd$hr, parts = HITE_SPLIT, zr = 2)*UGM3) }))
# period means (sample runs from start date to end date)
FP[, PeriodId := PER$PeriodId[findInterval(as.numeric(d), as.numeric(PER$start))]]
FPm <- FP[!is.na(PeriodId), .(fS = mean(fS, na.rm = TRUE), fP = mean(fP, na.rm = TRUE), fH = mean(fH, na.rm = TRUE), cover = .N/(14*fifelse(grepl("^aqs", WIND), 24, 288))), by = .(PeriodId, SamplerName)]
D <- merge(R[, .(PeriodId, SamplerName, benz, start)], FPm, by = c("PeriodId", "SamplerName"))[cover > 0.5]
cat("sampler-periods:", nrow(D), " periods:", uniqueN(D$PeriodId), "\n")
# FE = "period": period backgrounds only (spatial pattern + wind both identify Q)
# FE = "twoway": period + sampler effects (only wind-driven changes in each sampler's footprint identify Q; a fixed
#                 near-sampler source or sampler bias is absorbed)
FE <- if (length(ARGS) > 2) ARGS[3] else "twoway"
dm <- function(x, g, h = NULL) { if (is.null(h)) return(x - ave(x, g)); for (i in 1:30) { x <- x - ave(x, g); x <- x - ave(x, h) }; x }
fit <- function(d, vars = c("fS", "fP")) { h <- if (FE == "twoway") d$SamplerName else NULL
  y <- dm(d$benz, d$PeriodId, h); X <- sapply(vars, function(v) dm(d[[v]], d$PeriodId, h)); X <- matrix(X, ncol = length(vars))
  b <- nnls(X, y)$x; setNames(b*TPY_PER_GS, vars) }
boot <- function(d, vars, B = 500) { g <- split(seq_len(nrow(d)), d$PeriodId); m <- t(matrix(replicate(B, fit(d[unlist(g[sample(length(g), replace = TRUE)])], vars)), nrow = length(vars))); colnames(m) <- vars; m }
shuffle <- function(d, vars, B = 500) { per <- unique(d$PeriodId); t(matrix(replicate(B, { m <- setNames(sample(per), per)
  dd <- merge(d[, .(PeriodId, SamplerName, benz)], d[, c("PeriodId", "SamplerName", vars), with = FALSE][, PeriodId := names(m)[match(PeriodId, m)]], by = c("PeriodId", "SamplerName"))
  fit(dd, vars) }), nrow = length(vars))) -> m; colnames(m) <- vars; m }
RES <- list()
for (vars in list(c("fS"), c("fS", "fP"), c("fS", "fP", "fH"))) { q <- fit(D, vars); b <- boot(D, vars); s <- shuffle(D, vars)
  RES[[length(RES) + 1]] <- data.table(model = paste(vars, collapse = "+"), H_sun_m = H_SUN, wind = WIND, n = nrow(D), periods = uniqueN(D$PeriodId),
    Q_suncor_tpy = q[["fS"]], Q_lo = quantile(b[, "fS"], .025), Q_hi = quantile(b[, "fS"], .975),
    Q_p66_tpy = if ("fP" %in% vars) q[["fP"]] else NA_real_, Q_hite_tpy = if ("fH" %in% vars) q[["fH"]] else NA_real_,
    shuffled_median = median(s[, "fS"]), shuffled_p95 = quantile(s[, "fS"], .95), fe = FE, r_within = { h <- if (FE == "twoway") D$SamplerName else NULL; cor(dm(D$benz, D$PeriodId, h), dm(D$fS, D$PeriodId, h)) }) }
RES <- rbindlist(RES); print(RES[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)])
# by year (Suncor + P66 model)
BY <- rbindlist(lapply(sort(unique(year(D$start))), function(y) { d <- D[year(start) == y]; if (uniqueN(d$PeriodId) < 8) return(NULL); q <- fit(d, c("fS", "fP")); b <- boot(d, c("fS", "fP"), 300)
  data.table(year = y, periods = uniqueN(d$PeriodId), Q_suncor_tpy = q[["fS"]], Q_lo = quantile(b[, 1], .025), Q_hi = quantile(b[, 1], .975)) }))
print(BY[, lapply(.SD, signif, 4)])
# sampler means vs modelled mean footprint
SM <- D[, .(benz = mean(benz), fS = mean(fS), fP = mean(fP)), by = SamplerName][order(-benz)]; print(SM[, lapply(.SD, function(x) if (is.numeric(x)) signif(x, 3) else x)])
tag <- sprintf("_H%g_%s_%s%s%s%s%s", H_SUN, WIND, FE, if (nzchar(MIN_DATE)) paste0("_from", MIN_DATE) else "", if (grepl("combined", SAMPLES)) "_combined" else "", if (grepl("webfire2026", SAMPLES)) "_webfire2026" else "", if (nzchar(MAX_DATE)) paste0("_to", MAX_DATE) else "")
fwrite(RES, file.path(OUT, paste0("method325_suncor_benzene_rate", tag, ".csv"))); fwrite(BY, file.path(OUT, paste0("method325_suncor_benzene_rate_by_year", tag, ".csv")))
fwrite(SM, file.path(OUT, paste0("method325_sampler_means_footprints", tag, ".csv")))
