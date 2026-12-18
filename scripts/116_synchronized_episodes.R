# Step 116: synchronized H2S episodes at the original-sensor sites CM3, CM4, CM5 (owner's review, 18 Dec 2026).
# Data: the step-106 hourly frame (2025, CCND hourly means / instrument gain, CM8-scaled regional wind, regimes as step 68;
# cached by scripts/106 to data/interim/s106_hourly_frame.rds).
# Episodes: each of the target site's top-1% hours (ranked within the site, 2025); top-1% hours within 6 h of each other are
# one episode, represented by its peak hour. Onset = the first hour in [peak - 6 h, peak] from which the target stays above
# its own 95th percentile up to the peak. Another monitor is "elevated" if above its own 2025 95th percentile at any hour in
# [peak - 6 h, peak + 6 h]; its onset = its first such hour. Classes (first that applies):
#   regional        >= 2/3 of the other monitors with data are elevated within +-2 h of the peak
#   CM8 first       CM8 elevated, onset before the target's onset (CM8 is downwind of Hite in S-SE flow)
#   CM2 first       CM2 elevated, onset before the target's onset (refinery side)
#   neighbouring    exactly one of the other two original-sensor sites (CM3/CM4/CM5) elevated, and at most one further monitor
#   single site     no other monitor elevated
#   other           anything else
# Run for 2025, Feb-Dec 2025 (without January) and Apr-Dec 2025 (top-1% and 95th percentiles recomputed within each period): every CM3 top-1% hour of
# 2025 falls in January 2025 (CCND Q1 2025 workbook; see step 104 and step 115's offset check).
# Reported per class: count, median regional wind speed and direction at the peak, share of peaks in stagnation, share at night
# (19-07 MST). Outputs: results/synchronized_episodes/{episodes.csv, class_summary.csv, lead_counts.csv}
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "synchronized_episodes"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
H0 <- readRDS(file.path(INTERIM, "s106_hourly_frame.rds"))[period == "2025" & site %in% SITE_LIST]
ALLE <- list(); for (PN in c("2025", "Feb-Dec 2025", "Apr-Dec 2025")) {
H <- switch(PN, "2025" = H0, "Feb-Dec 2025" = H0[t >= as.POSIXct("2025-02-01 01:00:00", tz = TZ_MST)], H0[t >= as.POSIXct("2025-04-01 01:00:00", tz = TZ_MST)])
W <- dcast(H, h ~ site, value.var = "obs"); hrs <- W$h; X <- as.matrix(W[, -1]); S <- colnames(X)
MET <- unique(H[, .(h, ws, u = u, v = v, regime, hr)], by = "h")[match(hrs, h)]
p95 <- apply(X, 2, quantile, 0.95, na.rm = TRUE); p99 <- apply(X, 2, quantile, 0.99, na.rm = TRUE)
EL <- sweep(X, 2, p95, ">"); EL[is.na(EL)] <- FALSE
circmean <- function(u, v) (atan2(-mean(u, na.rm = TRUE), -mean(v, na.rm = TRUE))*180/pi) %% 360
rows <- list()
for (tg in c("CM3", "CM4", "CM5")) {
  top <- which(X[, tg] > p99[tg]); if (!length(top)) next
  grp <- cumsum(c(1, diff(hrs[top]) > 6)); pk <- sapply(split(top, grp), function(ii) ii[which.max(X[ii, tg])])
  for (i in pk) {
    win <- which(hrs >= hrs[i] - 6 & hrs <= hrs[i] + 6); near <- which(abs(hrs - hrs[i]) <= 2)
    j <- i; while (j > 1 && hrs[j - 1] >= hrs[i] - 6 && EL[j - 1, tg]) j <- j - 1; on_t <- hrs[j]
    oth <- setdiff(S, tg); avail <- oth[colSums(!is.na(X[win, oth, drop = FALSE])) > 0]
    el <- avail[colSums(EL[win, avail, drop = FALSE]) > 0]; el2 <- avail[colSums(EL[near, avail, drop = FALSE]) > 0]
    on <- sapply(el, function(s) hrs[win][which(EL[win, s])[1]])
    nb <- intersect(setdiff(c("CM3", "CM4", "CM5"), tg), el)
    cls <- if (length(avail) && length(el2) >= 2/3*length(avail)) "regional" else if ("CM8" %in% el && on[["CM8"]] < on_t) "CM8 first" else
      if ("CM2" %in% el && on[["CM2"]] < on_t) "CM2 first" else if (length(nb) == 1 && length(el) <= 2) "neighbouring" else if (!length(el)) "single site" else "other"
    lead <- if (length(el)) paste(names(on)[on < on_t], collapse = " ") else ""
    rows[[length(rows) + 1]] <- data.table(target = tg, peak_hour_end = hrs[i], t_peak = format(as.POSIXct(hrs[i]*3600, origin = "1970-01-01", tz = TZ_MST), "%Y-%m-%d %H:%M"),
      peak_ppb = X[i, tg], onset_h_before_peak = (hrs[i] - on_t), n_other_available = length(avail), n_elevated = length(el), n_elevated_pm2h = length(el2),
      elevated = paste(el, collapse = " "), leaders = lead, class = cls, ws = MET$ws[i], wind_from = circmean(MET$u[i], MET$v[i]), regime = MET$regime[i], hour_mst = MET$hr[i]) } }
ALLE[[PN]] <- rbindlist(rows)[, period := PN] }
E <- rbindlist(ALLE); E[, night := hour_mst >= 19 | hour_mst < 7]
fwrite(E[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "episodes.csv"))
CS <- E[, .(episodes = .N, median_ws = median(ws, na.rm = TRUE), mean_wind_from = circmean(-sin(wind_from*pi/180), -cos(wind_from*pi/180)),
  share_stagnation = mean(regime == "stagnation"), share_night = mean(night), median_peak_ppb = median(peak_ppb)), by = .(period, target, class)][order(period, target, -episodes)]
CS <- rbind(CS, E[, .(target = "CM3-CM5", episodes = .N, median_ws = median(ws, na.rm = TRUE), mean_wind_from = circmean(-sin(wind_from*pi/180), -cos(wind_from*pi/180)),
  share_stagnation = mean(regime == "stagnation"), share_night = mean(night), median_peak_ppb = median(peak_ppb)), by = .(period, class)][order(period, -episodes)])
fwrite(CS[, lapply(.SD, function(x) if (is.double(x)) signif(x, 3) else x)], file.path(OUT, "class_summary.csv"))
LC <- E[, .(site = unlist(strsplit(paste(elevated, collapse = " "), " "))), by = .(period, target)][site != "", .(elevated_in_n_episodes = .N), by = .(period, target, site)]
LD <- E[, .(site = unlist(strsplit(paste(leaders, collapse = " "), " "))), by = .(period, target)][site != "", .(leads_in_n_episodes = .N), by = .(period, target, site)]
LC <- merge(LC, LD, all.x = TRUE)[is.na(leads_in_n_episodes), leads_in_n_episodes := 0][E[, .(n_episodes = .N), by = .(period, target)], on = .(period, target)]
fwrite(LC[order(period, target, -elevated_in_n_episodes)], file.path(OUT, "lead_counts.csv"))
MO <- E[, .(episodes = .N), by = .(period, target, month = substr(t_peak, 1, 7))]; fwrite(MO, file.path(OUT, "episodes_by_month.csv"))
print(dcast(MO, period + target ~ month, value.var = "episodes", fill = 0))
options(width = 200); print(CS); print(LC[period == "Apr-Dec 2025"][order(target, -elevated_in_n_episodes)])
