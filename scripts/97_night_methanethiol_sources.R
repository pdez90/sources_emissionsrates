# Step 97: is Suncor a methanethiol source? Extends step 84 (night PTR unit-mass methanethiol) with the step-69 sector frame.
# Inputs (not in git): the step-84 aligned PTR table <project>/cdphe_evening_deployments/hite_night_ptr/night_ptr_aligned_R.csv
#   (1-s MST, methanethiol = CH5S+ unit mass m/z 49, DMS/ethanethiol m/z 63, PTR-file H2S) and the night workbook (NIGHT_XLSX:
#   H2S, HCN, benzene, toluene, CH4, GPS, van met), joined on the second.
# Wind: Birch St 1-min (10-min centred vector mean; ends 2026-06-30, so 8 Dec, 9 Mar, 8 Jun); CM8-scaled regional wind as a
#   sensitivity (8 Dec, 9 Mar only: the CCND panels end with Q1 2026); the van's own (apparent) wind as a second sensitivity
#   on every night and the only wind on 24 Aug (CDPHE flags most of it QW: concentration evidence only). HRRR is not fetched
#   for the night hours, so it is not used.
# 5-s bins (GPS required), excess over a 20-min rolling 10th percentile (as step 69). Sectors (wind-from within 20 deg of the
#   bearing to the source, 300 m - 3 km, other sources > 30 deg off): Suncor only, Hite only, Delgany (Metro odour-control
#   site, 6450 York St, approximate; 100 m - 2 km, Hite and Suncor > 30 deg off), control (> 60 deg off all three, 300 m - 3 km
#   of Hite or Suncor). Intervals: 10-min block bootstrap, 1000 draws.
# Per sector: excess of methanethiol, H2S (workbook), CH4 (ppb), benzene, toluene, HCN; excess minus control; methanethiol:H2S
#   as ratio of mean excesses and as the OLS slope over the sector's 5-s bins.
# Detection limit: 3 x SD of the 5-s methanethiol in control bins, per night (an empirical noise floor, not a CDPHE MDL).
# Peak coincidence: the top 1% of 5-s methanethiol excess per night, with the mean co-located excess of every other tracer
#   and the share of those bins in each sector; correlations of the 5-s excesses.
# Caveat: unit-mass m/z 49 is CH5S+ plus any other ion at nominal mass 49; without the high-resolution fit every methanethiol
#   value is an upper bound on methanethiol and ratios are provisional (as step 84).
# Outputs: results/night_mobile/night_methanethiol_sectors.csv, night_methanethiol_peaks.csv, night_methanethiol_cor.csv,
#   night_methanethiol_dl.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R"))
OUT <- file.path(RESULTS, "night_mobile"); set.seed(97); NB <- 1000
NIGHT_XLSX <- envpath("NIGHT_XLSX", file.path(PROJECT, "cdphe_evening_deployments", "2025_2026_CommerceCityNight.xlsx"))
ALN <- file.path(PROJECT, "cdphe_evening_deployments", "hite_night_ptr", "night_ptr_aligned_R.csv")
if (!file.exists(NIGHT_XLSX) || !file.exists(ALN)) { cat("SKIP step 97: night workbook or step-84 aligned table missing\n"); quit(save = "no") }
DELGANY <- c(39.8132, -104.9596)    # as step 69
NM <- c("Asset", "time", "hcn", "hcn_f", "h2s", "h2s_f", "benz", "benz_f", "tol", "tol_f", "tmb", "tmb_f", "xyl", "xyl_f", "ch4", "ch4_f",
        "lat", "lon", "gps_f", "ws_mph", "wd", "rh", "p_mb", "t_F", "met_f")
rd <- function(sh) { x <- suppressWarnings(as.data.table(readxl::read_excel(NIGHT_XLSX, sheet = sh, guess_max = 1e5))); stopifnot(ncol(x) == length(NM)); setnames(x, NM)
  x[, t := as.POSIXct(substr(time, 1, 19), format = "%Y-%m-%dT%H:%M:%S", tz = TZ_MST)][, night := sh][] }
SH <- grep("^20[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}$", readxl::excel_sheets(NIGHT_XLSX), value = TRUE); V <- setNames(lapply(SH, rd), SH)
A <- fread(ALN, colClasses = list(character = "t_mst"))[, t := as.POSIXct(t_mst, tz = TZ_MST)][, night := sprintf("%s.%s.%s", substr(night, 1, 4), substr(night, 5, 6), substr(night, 7, 8))]
A <- A[, .(mt = mean(methanethiol_ppb_umr, na.rm = TRUE), dms = mean(dms_ethanethiol_ppb_umr, na.rm = TRUE)), by = .(night, t)]
# wind (as step 69)
b1 <- birch_load_1min(); P <- load_panel(); cen <- function(x, k = 10) as.numeric(frollmean(x, k, align = "center", na.rm = TRUE))
nd <- as.POSIXct(gsub("\\.", "-", SH), tz = TZ_MST); B1 <- b1[Reduce(`|`, lapply(nd, function(d) t >= d - 86400 & t < d + 2*86400))]; setorder(B1, t); B1[, `:=`(us = cen(u), vs = cen(v))]
q1 <- local({ f <- file.path(RAW_CCND, "CCND Q1 2026 Data.xlsx"); if (!file.exists(f)) return(NULL); tag <- extract_workbook(f); Q <- quarter_frames(tag)
  tt <- seq(as.POSIXct("2026-03-07 00:05:00", tz = TZ_MST), as.POSIXct("2026-03-12 00:00:00", tz = TZ_MST), by = 300); n <- length(tt); out <- list(t = tt)
  W <- Q$wind; for (k in c("u", "v")) { M <- matrix(NA_real_, n, 10, dimnames = list(NULL, SITE_LIST)); i <- match(as.numeric(W$t5), as.numeric(tt)); j <- match(as.character(W$site), SITE_LIST)
    ok <- !is.na(i) & !is.na(j); M[cbind(i[ok], j[ok])] <- W[[k]][ok]; out[[k]] <- M }; out })
panel_for <- function(nt) if (nt == "2025.12.08") P else if (nt == "2026.03.09") q1 else NULL
geo <- function(p, lat, lon) { dx <- (p[2] - lon)*111320*cos(p[1]*pi/180); dy <- (p[1] - lat)*111320; list(d = sqrt(dx^2 + dy^2), b = (atan2(dx, dy)*180/pi) %% 360) }
rq <- function(x, k = 241) { if (all(!is.finite(x))) return(x); y <- nafill(nafill(x, "locf"), "nocb")
  if (length(y) >= k) as.numeric(caTools::runquantile(y, k, 0.1, endrule = "quantile")) else rep(quantile(y, .1, names = FALSE), length(y)) }
TR <- c("mt", "h2s", "ch4", "benz", "tol", "hcn", "dms")
J <- rbindlist(lapply(SH, function(nt) { x <- merge(V[[nt]], A[night == nt, .(t, mt, dms)], by = "t", all.x = TRUE)
  m <- match(floor(as.numeric(x$t)/60)*60, as.numeric(B1$t)); x[, `:=`(u = B1$us[m], v = B1$vs[m])]
  PP <- panel_for(nt); if (!is.null(PP)) { W <- regional_wind(PP, bin_end(x$t, 300)); x[, `:=`(u8 = W$U, v8 = W$V)] } else x[, `:=`(u8 = NA_real_, v8 = NA_real_)]
  x[, `:=`(uvan = -ws_mph*0.44704*sin(wd*pi/180), vvan = -ws_mph*0.44704*cos(wd*pi/180))]
  b <- x[is.finite(lat) & lat != 0, c(list(lat = mean(lat), lon = mean(lon)), lapply(.SD, function(z) { z <- mean(z, na.rm = TRUE); if (is.nan(z)) NA_real_ else z })),
         by = .(t5 = as.POSIXct(floor(as.numeric(t)/5)*5, origin = "1970-01-01", tz = TZ_MST)), .SDcols = c(TR, "u", "v", "u8", "v8", "uvan", "vvan")]
  b[, ch4 := 1000*ch4]; for (k in TR) b[, (paste0("d", k)) := get(k) - rq(get(k))]; b[, `:=`(night = nt, blk = floor(as.numeric(t5)/600))]
  for (s in list(c("H", "HitePoint"), c("S", "Suncor"))) { g <- geo(SOURCES[[s[2]]], b$lat, b$lon); b[, (paste0("d", s[1])) := g$d][, (paste0("b", s[1])) := g$b] }
  g <- geo(DELGANY, b$lat, b$lon); b[, `:=`(dD = g$d, bD = g$b)][] }))
cat("5-s bins by night:\n"); print(J[, .(bins = .N, with_mt = sum(is.finite(mt)), birch = sum(is.finite(u)), cm8 = sum(is.finite(u8)), van = sum(is.finite(uvan))), by = night])
classify <- function(wf, a = 20) { aH <- abs(angdiff(wf, J$bH)); aS <- abs(angdiff(wf, J$bS)); aD <- abs(angdiff(wf, J$bD))
  fifelse(J$dS >= 300 & J$dS <= 3000 & aS <= a & aH > 30 & aD > 30, "Suncor only",
  fifelse(J$dH >= 300 & J$dH <= 3000 & aH <= a & aS > 30 & aD > 30, "Hite only",
  fifelse(J$dD >= 100 & J$dD <= 2000 & aD <= a & aH > 30 & aS > 30, "Delgany",
  fifelse(pmin(J$dH, J$dS) >= 300 & pmin(J$dH, J$dS) <= 3000 & aH > 60 & aS > 60 & aD > 60, "control", NA_character_)))) }
WINDS <- list(birch = wind_from(J$u, J$v), cm8 = wind_from(J$u8, J$v8), van_apparent = wind_from(J$uvan, J$vvan))
bmean <- function(x, k) { bb <- split(k, J$blk[k]); if (length(bb) < 2) return(c(NA, NA)); quantile(replicate(NB, mean(x[unlist(bb[sample(length(bb), replace = TRUE)])], na.rm = TRUE)), c(.025, .975), names = FALSE, na.rm = TRUE) }
DL <- J[, { s <- classify(WINDS$birch)[.I]; k <- !is.na(s) & s == "control" & is.finite(dmt); if (sum(k) < 30) { k <- is.finite(dmt) & dmt <= quantile(dmt, .5, na.rm = TRUE) }
  .(dl_3sd_ppb = 3*sd(mt[k] - median(mt[k])), noise_basis = if (sum(!is.na(s) & s == "control" & is.finite(dmt)) >= 30) "control bins (Birch wind)" else "lower half of excess (no Birch control)", n = sum(k)) }, by = night]
SEC <- list()
for (w in names(WINDS)) { sec <- classify(WINDS[[w]])
  for (nt in c(SH, "all nights")) { inn <- if (nt == "all nights") rep(TRUE, nrow(J)) else J$night == nt
    kc <- which(inn & !is.na(sec) & sec == "control")
    for (s in c("Suncor only", "Hite only", "Delgany", "control")) { k <- which(inn & !is.na(sec) & sec == s); if (length(k) < 5) { SEC[[length(SEC) + 1]] <- data.table(wind = w, night = nt, sector = s, n_5s = length(k)); next }
      r <- data.table(wind = w, night = nt, sector = s, n_5s = length(k), blocks = length(unique(J$blk[k])), n_mt = sum(is.finite(J$dmt[k])))
      for (v in TR) { x <- J[[paste0("d", v)]]; ci <- bmean(x, k); r[, (paste0(v, "_excess")) := mean(x[k], na.rm = TRUE)][, (paste0(v, "_lo")) := ci[1]][, (paste0(v, "_hi")) := ci[2]]
        r[, (paste0(v, "_minus_control")) := if (length(kc) >= 5 && s != "control") mean(x[k], na.rm = TRUE) - mean(x[kc], na.rm = TRUE) else NA_real_] }
      kk <- k[is.finite(J$dmt[k]) & is.finite(J$dh2s[k])]
      r[, `:=`(mt_h2s_ratio_of_means = mean(J$dmt[kk])/mean(J$dh2s[kk]), mt_h2s_slope = if (length(kk) >= 10 && sd(J$dh2s[kk]) > 0) coef(lm(J$dmt[kk] ~ J$dh2s[kk]))[2] else NA_real_,
               mt_h2s_r = if (length(kk) >= 10) suppressWarnings(cor(J$dmt[kk], J$dh2s[kk])) else NA_real_, mt_bins_above_dl = if (nt != "all nights") mean(J$dmt[k] > DL[night == nt]$dl_3sd_ppb, na.rm = TRUE) else NA_real_)]
      SEC[[length(SEC) + 1]] <- r } } }
SEC <- rbindlist(SEC, fill = TRUE)
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.numeric)]; d[, (k) := lapply(.SD, signif, 4), .SDcols = k]; d }
fwrite(num(SEC), file.path(OUT, "night_methanethiol_sectors.csv")); fwrite(num(DL), file.path(OUT, "night_methanethiol_dl.csv"))
# peaks and correlations
secB <- classify(WINDS$birch); secV <- classify(WINDS$van_apparent)
PK <- J[, { k <- is.finite(dmt); top <- k & dmt >= quantile(dmt[k], .99); sb <- secB[.I][top]; sv <- secV[.I][top]
  c(list(n_top = sum(top), mt_threshold = quantile(dmt[k], .99, names = FALSE), mt_top_mean = mean(dmt[top])),
    setNames(lapply(c("dh2s", "dch4", "dbenz", "dtol", "dhcn", "ddms"), function(v) mean(get(v)[top], na.rm = TRUE)), paste0(c("h2s", "ch4", "benz", "tol", "hcn", "dms"), "_at_top")),
    setNames(lapply(c("dh2s", "dch4", "dbenz", "dtol", "dhcn", "ddms"), function(v) mean(get(v)[k], na.rm = TRUE)), paste0(c("h2s", "ch4", "benz", "tol", "hcn", "dms"), "_all_bins")),
    list(share_suncor_birch = mean(sb %in% "Suncor only"), share_hite_birch = mean(sb %in% "Hite only"), share_delgany_birch = mean(sb %in% "Delgany"), share_unassigned_birch = mean(is.na(sb)),
         share_suncor_van = mean(sv %in% "Suncor only"), share_hite_van = mean(sv %in% "Hite only"), share_delgany_van = mean(sv %in% "Delgany"),
         median_km_to_suncor = median(dS[top])/1000, median_km_to_hite = median(dH[top])/1000, median_km_to_delgany = median(dD[top])/1000)) }, by = night]
CR <- J[, { k <- is.finite(dmt); as.list(setNames(sapply(c("dh2s", "dch4", "dbenz", "dtol", "dhcn", "ddms"), function(v) { m <- k & is.finite(get(v)); if (sum(m) > 30) cor(dmt[m], get(v)[m], method = "spearman") else NA_real_ }),
  paste0("spearman_mt_", c("h2s", "ch4", "benz", "tol", "hcn", "dms")))) }, by = night]
fwrite(num(PK), file.path(OUT, "night_methanethiol_peaks.csv")); fwrite(num(CR), file.path(OUT, "night_methanethiol_cor.csv"))
print(num(DL)); print(num(SEC[, .(wind, night, sector, n_5s, n_mt, mt_excess, mt_lo, mt_hi, mt_minus_control, h2s_excess, h2s_minus_control, benz_excess, tol_excess, hcn_excess, ch4_excess, mt_h2s_ratio_of_means, mt_h2s_slope, mt_bins_above_dl)]), nrows = 200)
print(num(PK)); print(num(CR))
record("night_methanethiol_sources", dl = paste(DL$night, signif(DL$dl_3sd_ppb, 3), collapse = "; "))
# Suncor-sector bins by distance from Hite: does the Suncor-sector signal come from bins that are also close to Hite?
NEAR <- rbindlist(lapply(names(WINDS), function(w) { sec <- classify(WINDS[[w]]); k <- which(!is.na(sec) & sec == "Suncor only")
  J[k][, .(wind = w, bins = .N, mt_excess = mean(dmt, na.rm = TRUE), h2s_excess = mean(dh2s, na.rm = TRUE), benz_excess = mean(dbenz, na.rm = TRUE), tol_excess = mean(dtol, na.rm = TRUE),
           hcn_excess = mean(dhcn, na.rm = TRUE), km_to_suncor = median(dS)/1000), by = .(night, hite_distance = fifelse(dH < 1000, "< 1 km from Hite", ">= 1 km from Hite"))] }))
fwrite(num(NEAR), file.path(OUT, "night_methanethiol_suncor_by_hite_distance.csv")); print(num(NEAR))
