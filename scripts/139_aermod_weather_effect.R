# Step 139: how much do the rebuilt weather files change the AERMOD-based Hite estimate? (extends step 138; 20 Dec 2026)
# Cases, all with CM8 wind, 2025:  A first files (ISD surface, North Platte soundings; not in the repo, run folder A)
#   B only the sounding station changed (Dodge City)    C both files changed (used)    D as C with Riverton soundings
# Estimator as step 52/86: zeros-retained ratio on hourly means, 2025 transport hours, median over the sites, AERMOD footprints for Hite,
#   Gaussian footprints for the other sources. "zeros" = the missing hours of case A read as zero concentration cannot affect this ratio
#   (they fall below the footprint threshold); they mattered only where AERMOD was the truth in a simulation (steps 63, 87).
# Compared on: every hour the case has; January-August hours valid in all cases; the same split by day and night.
# Input: AERMOD_WORK with run folders A_CM8_2025, B_CM8_2025, CM8_2025, D_CM8_2025. Output: results/aermod_weather/estimate_by_case.csv
# The run folders are AERMOD runs of data/aermod/aermod_CM8_2025.inp with the .sfc/.pfl of each case (step 138, AERMET_WORK; case A: the
# first .sfc/.pfl files, AERMET_FIRST_FILES in step 138).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "osse.R")); OUT <- file.path(RESULTS, "aermod_weather"); W <- envpath("AERMOD_WORK", ""); NB <- 500
CS <- c(A = "A_CM8_2025", B = "B_CM8_2025", C = "CM8_2025", D = "D_CM8_2025"); LAB <- c(A = "A first files (ISD, North Platte)", B = "B sounding station only (ISD, Dodge City)", C = "C both changed (GHCNh, Dodge City), used", D = "D other station (GHCNh, Riverton)")
RC <- fread(file.path(AERMOD_DIR, "receptors_ccnd.csv"), colClasses = list(character = c("from", "to")))
RC[, `:=`(from_t = fifelse(is.na(from) | from == "", "00000000", format(as.Date(from), "%y%m%d00")), to_t = fifelse(is.na(to) | to == "", "99999999", format(as.Date(to), "%y%m%d00")))]
rd <- function(d, g) { x <- fread(cmd = sprintf("grep -v '^\\*' '%s'", file.path(W, d, sprintf("post_CM8_2025_%s.plt", g))), header = FALSE)[, .(x = round(V1, 1), y = round(V2, 1), v = V3, date = sprintf("%08d", as.integer(V9)))]
  x <- merge(x, RC[, .(x = round(utm_x, 1), y = round(utm_y, 1), site, from_t, to_t)], by = c("x", "y"), allow.cartesian = TRUE)[date > from_t & date <= to_t]; x[, .(group = g, site, date, v)] }
AW <- lapply(CS, function(d) { w <- dcast(rbindlist(lapply(c("HMAIN", "HNORTH", "SUNCOR"), function(g) rd(d, g))), date + site ~ group, value.var = "v"); w[, bad := all(HMAIN + HNORTH + SUNCOR == 0), by = date]
  w[bad == TRUE, c("HMAIN", "HNORTH", "SUNCOR") := NA]; w[, t := as.numeric(as.POSIXct(sprintf("20%s-%s-%s", substr(date, 1, 2), substr(date, 3, 4), substr(date, 5, 6)), tz = TZ_MST)) + as.integer(substr(date, 7, 8))*3600][] })
A <- osse_frames()$A; sA <- A$sites; he <- ceiling(as.numeric(A$t)/3600)*3600; H <- sort(unique(he)); ih <- match(he, H)
# hourly values = hour-end stamps, as step 86 (R/hourly.R hour_end()): the published value and the footprint of the trailing-hour
# wind there are clock-hour means; averaging the 12 stamps again was a two-hour smoothing (code audit 27-28 Dec 2026; rule
# committed before the rerun)
nH <- length(H); at_end <- (as.numeric(A$t) %% 3600) == 0
hmean <- function(x) { o <- rep(NA_real_, nH); o[ih[at_end]] <- x[at_end]; o }
E <- enhancement(A$real); Eh <- sapply(sA, function(s) hmean(E[, s])); U <- hmean(A$U); V <- hmean(A$V); th <- as.POSIXct(H, origin = "1970-01-01", tz = TZ_MST); dh <- day_of(th - 1); hr <- as.integer(format(th - 1800, "%H", tz = TZ_MST)); mo <- as.integer(format(th - 1800, "%m", tz = TZ_MST))
sp <- sqrt(U^2 + V^2); tr <- !is.na(sp) & sp >= TRANSPORT_MIN_WS; mk <- list(CM8 = th > as.POSIXct("2025-04-01 00:30:00", tz = TZ_MST)); G <- lapply(A$FP, function(f) lapply(f, hmean))
FP <- lapply(AW, function(a) setNames(lapply(sA, function(s) { w <- a[site == s][match(H, t)]; list(Hite = PPB_PER_UGM3*(HITE_SPLIT$HiteMain*w$HMAIN + HITE_SPLIT$HiteNorth*w$HNORTH), Suncor = PPB_PER_UGM3*w$SUNCOR, Asphalt = G[[s]]$Asphalt) }), sA)); FP$Gaussian <- G
val <- sapply(names(CS), function(k) is.finite(FP[[k]][[1]]$Hite)); com <- rowSums(val) == 4; day <- hr >= 8 & hr < 18
SET <- list("all hours the case has" = NULL, "January-August, hours valid in all cases" = com & mo <= 8, "January-August common hours, 08-18" = com & mo <= 8 & day, "January-August common hours, 18-08" = com & mo <= 8 & !day, "hours valid in the used files, all 2025" = val[, "C"], "September-December" = mo >= 9)
R <- rbindlist(lapply(names(SET), function(n) rbindlist(lapply(names(FP), function(k) { v <- if (k == "Gaussian") rep(TRUE, length(H)) else val[, k]; m <- tr & v; if (!is.null(SET[[n]])) m <- m & SET[[n]]; if (sum(m) < 100) return(NULL)
  r <- ratio_by_site(Eh, FP[[k]], "Hite", m, dh, th, site_mask = mk); if (!length(r$q)) return(NULL); ci <- boot_site_median(r$daily, nb = NB); data.table(hours_used = n, case = if (k == "Gaussian") "Gaussian footprints, same hours" else LAB[[k]], transport_hours = sum(m), Q_tpy = median(r$q), ci_lo = ci[1], ci_hi = ci[3], n_sites = length(r$q)) }))))
sg <- function(d) { d <- copy(d); n <- names(d)[sapply(d, is.double)]; d[, (n) := lapply(.SD, signif, 4), .SDcols = n][] }; fwrite(sg(R), file.path(OUT, "estimate_by_case.csv")); print(sg(R), nrows = 40)
FC <- rbindlist(lapply(sA, function(s) { i <- which(com & tr & mo <= 8); a <- FP$A[[s]]$Hite[i]; f <- function(k) { b <- FP[[k]][[s]]$Hite[i]; c(ratio = sum(b)/sum(a), cor = cor(a, b)) }; b <- f("B"); cc <- f("C"); d <- f("D"); data.table(site = s, hours = length(i), B_over_A = b[[1]], cor_AB = b[[2]], C_over_A = cc[[1]], cor_AC = cc[[2]], D_over_A = d[[1]], cor_AD = d[[2]]) })); fwrite(sg(FC), file.path(OUT, "footprint_change_by_site.csv")); print(sg(FC))
pk <- function(n, k) R[hours_used == n & case == k]$Q_tpy
record("aermod_weather", all_first = pk(names(SET)[1], LAB[["A"]]), all_used = pk(names(SET)[1], LAB[["C"]]), common_first = pk(names(SET)[2], LAB[["A"]]), common_station_only = pk(names(SET)[2], LAB[["B"]]), common_used = pk(names(SET)[2], LAB[["C"]]), common_riverton = pk(names(SET)[2], LAB[["D"]]), sep_dec_used = pk(names(SET)[6], LAB[["C"]]), valid_hours_first = sum(val[, "A"]), valid_hours_used = sum(val[, "C"]))
