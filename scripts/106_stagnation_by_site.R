# Step 106: how much of the H2S burden at each monitor falls in stagnant hours (owner's review, 18 Dec 2026: extend the CM8
# stagnation result to every monitor). Frame: step 68 (copied from scripts/99, which copies 68 unchanged): CCND CM1-CM10 for
# 2025 with CM8-scaled regional wind (CM8 Q1 2025 masked), Birch St Oct 2025 - Jun 2026 with Birch wind; hourly means; CCND
# values / instrument gain; enhancement = value minus the centred 6-h 10th percentile, floored at 0. Regimes as step 68:
# stagnation = hourly vector-mean wind < 0.8 m/s; variable = >= 0.8 but circular SD of 5-min directions > 45 deg;
# missing wind; transport = the rest. Q1 2025 CCND wind exists only 05-16 MST (step 104), so its night hours are "missing
# wind": every CCND metric is also given for Apr-Dec 2025 (the CM8 Apr-Dec values reproduce cm8_top5_by_regime.csv).
# Per site, window (all, daytime 08-18 MST, night) and period: share of hours, of cumulative concentration, of cumulative
# enhancement, and of the site's top 5% and top 1% hours (ranked by hourly concentration within the site and period, as
# step 68) in each regime. Network: pooled over the 8 primary sites (CM6, CM9 flagged: excluded from every estimate).
# Output: results/community_burden/stagnation_by_site.csv, stagnation_network.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "community_burden")
K <- jsonlite::fromJSON(file.path(RESULTS, "key_numbers.json"))$invert_2024_2025
QH <- K$hite_2025_transport; QS <- K$suncor_2025_transport; QA <- K$asphalt_2025_transport
P <- apply_conc_exclusions(load_panel()); b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
# ---- step 68 frame (copied unchanged from scripts/68_community_burden.R) ----
circsd <- function(wf) { ok <- is.finite(wf); if (sum(ok) < 3) return(NA_real_); r <- sqrt(mean(sin(wf[ok]*pi/180))^2 + mean(cos(wf[ok]*pi/180))^2); sqrt(-2*log(max(r, 1e-9)))*180/pi }
frame <- function(tt, sites, birch) {
  W <- regional_wind(P, tt, birch5 = if (birch) b5 else NULL); hr <- mst_hour(tt); FP <- footprints(sites, W$U, W$V, hr, t = tt)
  M <- if (birch) matrix(series_at(b5$t, b5$h2s, tt), ncol = 1, dimnames = list(NULL, "BIRCH")) else P$h2s[match(as.numeric(tt), as.numeric(P$t)), sites, drop = FALSE]
  E <- enhancement(M)
  rbindlist(lapply(sites, function(s) { g <- site_gain(s, tt); h <- floor((as.numeric(tt) - 1)/3600)
    d <- data.table(h, obs = M[, s]/g, enh = E[, s]/g, u = W$U, v = W$V, wf = wind_from(W$U, W$V), hite = QH*FP[[s]]$Hite/TPY_PER_GS, suncor = QS*FP[[s]]$Suncor/TPY_PER_GS, asphalt = QA*FP[[s]]$Asphalt/TPY_PER_GS)
    if (s == "CM8" && !birch) d[tt < as.POSIXct("2025-04-01", tz = TZ_MST), obs := NA]
    d <- d[, .(obs = mean(obs, na.rm = TRUE), enh = mean(enh, na.rm = TRUE), u = mean(u, na.rm = TRUE), v = mean(v, na.rm = TRUE), wsd = circsd(wf),
              hite = mean(hite, na.rm = TRUE), suncor = mean(suncor, na.rm = TRUE), asphalt = mean(asphalt, na.rm = TRUE)), by = h][is.finite(obs)]
    d[, `:=`(site = s, t = as.POSIXct(h*3600 + 3600, origin = "1970-01-01", tz = TZ_MST), ws = sqrt(u^2 + v^2))]
    d[, regime := fifelse(!is.finite(ws), "missing wind", fifelse(ws < TRANSPORT_MIN_WS, "stagnation", fifelse(is.finite(wsd) & wsd > 45, "variable", "transport")))]
    d[regime != "transport", c("hite", "suncor", "asphalt") := 0]; d })) }
tA <- seq(as.POSIXct("2025-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-01-01 00:00:00", tz = TZ_MST), by = 300)
tB <- seq(as.POSIXct("2025-10-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-07-01 00:00:00", tz = TZ_MST), by = 300)
H <- rbind(frame(tA, SITE_LIST, FALSE)[, period := "2025"], frame(tB, "BIRCH", TRUE)[, period := "Oct 2025 - Jun 2026"])
H[, hr := as.integer(format(t - 1800, "%H", tz = TZ_MST))]

H <- rbind(H, H[site != "BIRCH" & t > as.POSIXct("2025-04-01", tz = TZ_MST)][, period := "Apr-Dec 2025"])
H[, `:=`(enh0 = pmax(enh, 0), day = hr >= 8 & hr < 18)]; H[!is.finite(enh0), enh0 := 0]
H[, `:=`(top5 = obs >= quantile(obs, .95), top1 = obs >= quantile(obs, .99)), by = .(site, period)]
REG <- c("stagnation", "transport", "variable", "missing wind")
saveRDS(H, file.path(INTERIM, "s106_hourly_frame.rds"))   # cache for steps 108 and 111 (not committed)
met <- function(d) rbindlist(lapply(REG, function(r) { k <- d$regime == r; data.table(regime = r, hours = sum(k), share_of_hours = mean(k), share_of_conc = sum(d$obs[k])/sum(d$obs),
  share_of_enh = sum(d$enh0[k])/sum(d$enh0), share_of_top5 = sum(k & d$top5)/sum(d$top5), share_of_top1 = sum(k & d$top1)/sum(d$top1), n_top5 = sum(d$top5), n_top1 = sum(d$top1)) }))
W <- list("all hours" = function(d) rep(TRUE, nrow(d)), "daytime 08-18" = function(d) d$day, "night" = function(d) !d$day)
S <- rbindlist(lapply(names(W), function(w) H[W[[w]](H), met(.SD), by = .(site, period)][, window := w]))
S[, flag := fifelse(site %in% c("CM6", "CM9"), "excluded from every estimate", "")]; setcolorder(S, c("site", "period", "window", "regime", "flag"))
c8 <- S[site == "CM8" & period == "Apr-Dec 2025" & window == "all hours" & regime == "stagnation"]; ref <- fread(file.path(OUT, "cm8_top5_by_regime.csv"))[regime == "stagnation"]
stopifnot(abs(c8$share_of_hours - ref$share_of_hours) < 1e-3, abs(c8$share_of_top5 - ref$share_of_top5) < 2e-3); cat("CM8 Apr-Dec 2025 reproduces cm8_top5_by_regime.csv\n")
PRIM <- setdiff(SITE_LIST, c("CM6", "CM9"))
N <- rbindlist(lapply(c("2025", "Apr-Dec 2025"), function(pn) rbindlist(lapply(names(W), function(w) { d <- H[site %in% PRIM & period == pn]; d <- d[W[[w]](d)]
  rbind(met(d)[, summary := "pooled over the 8 primary CCND sites (each site's own top 5%/1%)"], S[site %in% PRIM & period == pn & window == w, lapply(.SD, median), by = regime, .SDcols = c("share_of_hours", "share_of_conc", "share_of_enh", "share_of_top5", "share_of_top1")][, summary := "median over the 8 primary sites"], fill = TRUE)[, `:=`(period = pn, window = w)] }))))
setcolorder(N, c("summary", "period", "window", "regime"))
num <- function(d) { d <- copy(d); k <- names(d)[sapply(d, is.double)]; d[, (k) := lapply(.SD, signif, 3), .SDcols = k]; d }
fwrite(num(S), file.path(OUT, "stagnation_by_site.csv")); fwrite(num(N), file.path(OUT, "stagnation_network.csv"))
options(width = 220); print(num(S[regime == "stagnation" & window == "all hours", .(site, period, flag, share_of_hours, share_of_conc, share_of_enh, share_of_top5, share_of_top1)]))
print(num(N[regime == "stagnation"]))
