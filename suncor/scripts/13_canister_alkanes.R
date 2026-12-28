# CCND planned Summa canisters (1-h samples, ~06:00-08:30 MST, all 10 CM sites the same morning; values transcribed
# from the report result tables, processed/ccnd_canister_planned_transcribed.csv). Question: on each morning, are
# butane and the other light alkanes higher at the sites the model puts downwind of Suncor?
# Footprint per site = mean over 06:00-09:00 MST of the 5-min Suncor area-source footprint with that site's own wind.
suppressMessages(library(data.table))
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(.repo, "R", "mobile_osse.R"))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); OUT <- file.path(BASE, "results"); H_SUN <- 3; set.seed(13)
poly <- matrix(c(-104.9504217742732,39.80993596916467,-104.951129855736,39.80888162638696,-104.9497890166989,39.80728905856763,-104.949787635057,39.80537616010483,-104.9520601104563,39.80537869135538,-104.9521797790558,39.8048584345692,-104.9528319158806,39.80420910614856,-104.9535574963524,39.80367134015449,-104.9542093402778,39.80255561620797,-104.9550052492852,39.8020568134741,-104.955489232298,39.80192691282866,-104.9555108562623,39.80127765741008,-104.9545661647464,39.80103693041438,-104.9547120971629,39.80046187729612,-104.9541564579976,39.79983148813272,-104.9536605128155,39.79872547993104,-104.9533115909869,39.79834797226059,-104.9525785066974,39.79829858324175,-104.9517798025105,39.79824601993752,-104.9512006961458,39.79780343926262,-104.952292073385,39.79716666283401,-104.9506529873277,39.79624000864251,-104.9488657994744,39.79567814319133,-104.9468683821988,39.79830216016205,-104.9455193594377,39.80005818470849,-104.9419835493803,39.79993022997353,-104.9418898381865,39.79836031355305,-104.9402272929083,39.79834027471153,-104.9387688764059,39.80033413712174,-104.9404107586066,39.80185279766469,-104.9404055866312,39.80490907856299,-104.9409564080305,39.80528153804573,-104.9504217742732,39.80993596916467), ncol = 2, byrow = TRUE)
inpoly <- function(x, y, P) { n <- nrow(P); ins <- rep(FALSE, length(x)); j <- n
  for (i in seq_len(n)) { xi <- P[i,1]; yi <- P[i,2]; xj <- P[j,1]; yj <- P[j,2]
    ins <- xor(ins, ((yi > y) != (yj > y)) & (x < (xj - xi)*(y - yi)/(yj - yi) + xi)); j <- i }; ins }
GR <- CJ(lat = seq(39.7955, 39.8100, by = 0.0011), lon = seq(-104.9560, -104.9385, by = 0.0014)); GR <- GR[inpoly(lon, lat, poly)]
for (i in seq_len(nrow(GR))) SOURCES[[sprintf("SunG%02d", i)]] <- c(GR$lat[i], GR$lon[i], H_SUN)
SUNPARTS <- setNames(as.list(rep(1/nrow(GR), nrow(GR))), sprintf("SunG%02d", seq_len(nrow(GR))))
C <- fread(file.path(BASE, "processed", "ccnd_canister_planned_transcribed.csv"))
L <- melt(C, id.vars = c("quarter", "sample_date", "compound"), variable.name = "site", value.name = "ppb")[grepl("^CM", site) & is.finite(ppb)]
L[, sample_date := as.Date(sample_date)]
Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"))[, t := as.POSIXct(t_mst, tz = "UTC")][as.Date(t) %in% unique(L$sample_date)]
Wd <- Wd[as.POSIXlt(t, tz = "UTC")$hour %in% 6:8]
FPd <- rbindlist(lapply(paste0("CM", 1:10), function(s) { u <- Wd[[paste0("u_", s)]]; v <- Wd[[paste0("v_", s)]]; k <- is.finite(u) & is.finite(v)
  if (!any(k)) { u <- Wd$u_CM2; v <- Wd$v_CM2; k <- is.finite(u) & is.finite(v) }   # fall back to CM2 wind
  n <- sum(k); hr <- as.POSIXlt(Wd$t[k], tz = "UTC")$hour
  data.table(site = s, sample_date = as.Date(Wd$t[k]), wd = wind_from(u[k], v[k]), ws = sqrt(u[k]^2 + v[k]^2),
    fS = fp_points(rep(SITES[[s]][1], n), rep(SITES[[s]][2], n), u[k], v[k], hr, parts = SUNPARTS, zr = 3),
    fH = fp_points(rep(SITES[[s]][1], n), rep(SITES[[s]][2], n), u[k], v[k], hr, parts = HITE_SPLIT, zr = 3),
    fP = fp_points(rep(SITES[[s]][1], n), rep(SITES[[s]][2], n), u[k], v[k], hr, parts = list(P66 = 1), zr = 3)) }))
FP <- FPd[, .(fS = mean(fS), fH = mean(fH), fP = mean(fP), wd_med = round(median(wd)), ws = round(mean(ws), 1)), by = .(site, sample_date)]
print(FP[site == "CM2", .(sample_date, CM2_wind_from = wd_med, ws)])
D <- merge(L, FP, by = c("site", "sample_date"))
D[, rel := ppb/median(ppb), by = .(sample_date, compound)]
D[, downwind := fS >= 0.2*max(fS) & fS > 0.05, by = .(sample_date, compound)]
S <- D[, .(dates = uniqueN(sample_date), spearman_fS = round(cor(rel, fS, method = "spearman"), 2),
           within_date_spearman = round(mean(sapply(split(.SD, sample_date), function(x) if (var(x$fS) > 0) cor(x$ppb, x$fS, method = "spearman") else NA), na.rm = TRUE), 2),
           rel_downwind = round(median(rel[downwind]), 2), rel_other = round(median(rel[!downwind]), 2), n_downwind = sum(downwind)), by = compound]
# permutation: shuffle site labels within each date
perm <- function(cmp) { x <- D[compound == cmp]; obs <- mean(sapply(split(x, x$sample_date), function(z) if (var(z$fS) > 0) cor(z$ppb, z$fS, method = "spearman") else NA), na.rm = TRUE)
  nul <- replicate(2000, mean(sapply(split(x, x$sample_date), function(z) if (var(z$fS) > 0) cor(sample(z$ppb), z$fS, method = "spearman") else NA), na.rm = TRUE)); mean(nul >= obs) }
S[, perm_p := sapply(compound, perm)]; print(S)
TOP <- D[compound == "butane", .SD[order(-ppb)][1:3, .(site, ppb, rel = round(rel, 1), fS = signif(fS, 2), wd_med)], by = sample_date]; print(TOP)
fwrite(S, file.path(OUT, "canister_suncor_footprint_test.csv")); fwrite(D, file.path(OUT, "canister_alkanes_with_footprints.csv"))
