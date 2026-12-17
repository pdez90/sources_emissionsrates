# Step 88: independent meteorological evidence on night-time stability (review follow-up to step 86's neutral-night kernel).
# No H2S is used. Night = 20-06 MST; transport = hourly CM8-scaled wind >= 0.8 m/s (as the estimator). Three sources:
#  (1) AERMET 2025 surface file (CM8 on-site wind at 3 m, Denver airport ASOS clouds/temperature, DNR sounding; the file AERMOD
#      used; ../aermod_package/results_linux_build/CM8_2025/hite_CM8_2025.sfc): Monin-Obukhov length L, friction velocity u*,
#      mechanical mixing height. Classes by L for z0 ~ 0.4 m (Golder 1972): 0 < L <= 50 m stable (E-F), 50 < L <= 200 slightly
#      stable, |L| > 200 m near-neutral (D), L < 0 unstable. Also zm/L, the stability parameter at the 3-m receptor height.
#      AERMET L is not independent of the base kernel's ideas (it rests on wind speed and cloud cover, as Turner does), but it is
#      a different, physically based scheme with measured site wind.
#  (2) AERMOD's urban option (URBANOPT, population 2.9 M): at night AERMOD replaces the rural stable layer with an urban
#      convective-like layer of height z_iuc = 400 (P/2e6)^0.25 m when urban-rural temperature contrast applies. We report that
#      height and note that AERMOD's 14.9 t/yr already includes this urban night enhancement.
#  (3) Birch St 1-min wind (Oct 2025 - Jun 2026): hourly sigma-theta of the 60 one-minute directions (Yamartino), classified with
#      the unadjusted sigma-theta bounds (< 3.8 deg F, 3.8-7.5 E, 7.5-12.5 D, 12.5-17.5 C, 17.5-22.5 B, > 22.5 A; the EPA
#      sigma-theta method also applies a night-time wind-speed adjustment, not applied here). One-minute averaging smooths
#      sigma-theta, which pushes classes towards stable; reported with that caveat and with sigma-theta x1.2 as a sensitivity.
# Output: results/transport_plausibility/night_stability_evidence.csv
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "transport_plausibility")
f <- file.path(PROJECT, "aermod_package", "results_linux_build", "CM8_2025", "hite_CM8_2025.sfc")
S <- fread(f, skip = 1, header = FALSE, fill = TRUE)
setnames(S, 1:16, c("yr", "mo", "dy", "jd", "hr", "H", "ustar", "wstar", "vptg", "zic", "zim", "L", "z0", "bowen", "albedo", "ws"))
S[, wd := V17][, zref := V18]
S[, t := as.POSIXct(sprintf("%04d-%02d-%02d", yr, mo, dy), tz = TZ_MST) + hr*3600][, hmid := hr - 1]   # hour ending -> hour of day
S[, night := hmid >= 20 | hmid < 6]
S[, cls := fifelse(L < 0 & L > -9000, "unstable", fifelse(L > 0 & L <= 50, "stable (0<L<=50)", fifelse(L > 50 & L <= 200, "slightly stable (50<L<=200)", fifelse(abs(L) > 200 & abs(L) < 8888, "near-neutral (|L|>200)", "missing"))))]
S[ws < 0 | ws > 900, ws := NA]; S[, transport := is.finite(ws) & ws >= TRANSPORT_MIN_WS]
A1 <- S[night == TRUE & cls != "missing", .N, by = .(subset = fifelse(transport, "night, transport hours", "night, calm/low-wind hours"), cls)][, share := N/sum(N), by = subset]
A1 <- rbind(A1, S[night == TRUE & cls != "missing", .N, by = cls][, `:=`(subset = "night, all hours", share = N/sum(N))])
UAZ <- 400*(2.9e6/2e6)^0.25
Z <- S[night == TRUE & transport & cls != "missing", .(median_L = median(L[L > 0]), median_ustar = median(ustar), median_mech_mixing_height = median(zim[zim > 0 & zim < 9000]), share_zm_over_L_gt_1 = mean(L > 0 & L < 3))]
cat("AERMET 2025, night (20-06 MST):\n"); print(A1[order(subset, -share)]); print(Z); cat(sprintf("AERMOD urban night boundary-layer height (URBANOPT 2.9 M): %.0f m\n", UAZ))
# Birch sigma-theta
b1 <- birch_load_1min(); b1 <- b1[is.finite(u) & is.finite(v)]
b1[, `:=`(hk = floor(as.numeric(t - 60)/3600), wd = (atan2(-u, -v)*180/pi) %% 360)]
yam <- function(wd) { s <- mean(sin(wd*pi/180)); c <- mean(cos(wd*pi/180)); e <- sqrt(1 - pmin(1, s^2 + c^2)); asin(e)*(1 + 0.1547*e^3)*180/pi }
BH <- b1[, .(n = .N, ws = sqrt(mean(u)^2 + mean(v)^2), sth = yam(wd)), by = hk][n >= 45]
BH[, t := as.POSIXct(hk*3600 + 1800, origin = "1970-01-01", tz = TZ_MST)][, hod := as.integer(format(t, "%H", tz = TZ_MST))][, night := hod >= 20 | hod < 6]
sth_cls <- function(sth) as.character(cut(sth, c(-Inf, 3.8, 7.5, 12.5, 17.5, 22.5, Inf), labels = c("F", "E", "D", "C", "B", "A"), right = FALSE))
A2 <- rbindlist(lapply(c(1, 1.2), function(k) BH[night == TRUE & ws >= TRANSPORT_MIN_WS, .(cls = sth_cls(sth*k))][, .N, by = cls][, `:=`(share = N/sum(N), subset = sprintf("Birch night transport hours, sigma-theta x%.1f", k))]))
cat("Birch 1-min wind, hourly sigma-theta classes (unadjusted):\n"); print(A2[order(subset, cls)]); print(BH[night == TRUE & ws >= TRANSPORT_MIN_WS, .(median_sigma_theta = median(sth), median_ws = median(ws), n_hours = .N)])
OUTT <- rbind(A1[, .(source = "AERMET 2025 (CM8 on-site wind, DEN ASOS)", subset, class = cls, n = N, share = round(share, 3))],
              A2[, .(source = "Birch 1-min wind, Oct 2025 - Jun 2026", subset, class = cls, n = N, share = round(share, 3))])
fwrite(OUTT, file.path(OUT, "night_stability_evidence.csv"))
st <- function(s) sum(A1[subset == "night, transport hours" & grepl(s, cls)]$share)
record("night_stability", aermet_night_tr_stable = st("^stable"), aermet_night_tr_slightly = st("slightly"), aermet_night_tr_neutral = st("near-neutral"),
       aermod_urban_night_zi_m = UAZ, birch_night_tr_EF = sum(A2[grepl("x1.0", subset) & cls %in% c("E", "F")]$share), birch_night_tr_EF_x12 = sum(A2[grepl("x1.2", subset) & cls %in% c("E", "F")]$share))
