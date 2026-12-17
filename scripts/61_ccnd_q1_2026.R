# Step 61: Q1 2026 CCND workbook (public, ccnd-air.com, "CCND Q1 2026 Data.xlsx", downloaded 2026-12-17, sha256 7e66d41c...).
# Parsed with the repo's own reader (extract_workbook / quarter_frames, cached in data/interim). The main 5-min panel in
# data/processed (to 2025-12-31) is left unchanged: a separate Q1 2026 panel is built here. Estimator as step 53
# (ratio_by_site, area split, gain 1 at T101 sites from 2025, CCND_GAIN elsewhere, dominance 0.3, day-block bootstrap,
# no event mask), Birch wind (CM8-scaled fallback), CCND + Birch receptors and Birch only, plus CM8 wind for comparison.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
OUT <- file.path(RESULTS, "ccnd_q1_2026"); dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
f <- file.path(RAW_CCND, "CCND Q1 2026 Data.xlsx"); stopifnot(file.exists(f))
tag <- extract_workbook(f); Q <- quarter_frames(tag)
tt <- seq(as.POSIXct("2026-01-01 00:05:00", tz = TZ_MST), as.POSIXct("2026-04-01 00:00:00", tz = TZ_MST), by = 300); n <- length(tt)
mat <- function(d, val = NULL) { M <- matrix(NA_real_, n, 10, dimnames = list(NULL, SITE_LIST)); if (is.null(d)) return(M); i <- match(as.numeric(d$t_mst), as.numeric(tt)); ok <- !is.na(i)
  for (s in intersect(SITE_LIST, names(d))) M[i[ok], s] <- d[[s]][ok]; M }
P2 <- list(t = tt, h2s = mat(Q$gases$h2s))
W <- Q$wind; for (k in c("u", "v", "ws")) { M <- matrix(NA_real_, n, 10, dimnames = list(NULL, SITE_LIST)); i <- match(as.numeric(W$t5), as.numeric(tt)); j <- match(as.character(W$site), SITE_LIST)
  ok <- !is.na(i) & !is.na(j); M[cbind(i[ok], j[ok])] <- W[[k]][ok]; P2[[k]] <- M }
# parse / coverage check
COV <- data.table(site = SITE_LIST, h2s_coverage = round(colMeans(is.finite(P2$h2s)), 3), h2s_mean_ppb = round(colMeans(P2$h2s, na.rm = TRUE), 2),
                  h2s_p99_ppb = round(apply(P2$h2s, 2, function(x) if (any(is.finite(x))) quantile(x, .99, na.rm = TRUE) else NA), 1),
                  share_zero = round(colMeans(P2$h2s == 0, na.rm = TRUE), 3), wind_coverage = round(colMeans(is.finite(P2$u)), 3), t101 = SITE_LIST %in% T101_SITES)
fwrite(COV, file.path(OUT, "q1_2026_parse_check.csv")); print(COV)
cat("gases parsed:", paste(names(Q$gases), collapse = ", "), "; H2S time range:", format(range(Q$gases$h2s$t_mst)), "\n")
b1 <- birch_load_1min(); b5 <- birch_five_min(b1)
H <- cbind(P2$h2s, BIRCH = roll_mean(series_at(b5$t, b5$h2s, tt), 12, 9)); enh <- enhancement(H); hr <- mst_hour(tt); day <- day_of(tt)
h2s_sites <- SITE_LIST[COV$h2s_coverage > 0.2]
winds <- list(birch = regional_wind(P2, tt, birch5 = b5), cm8 = regional_wind(P2, tt))
sets <- list(ccnd_birch = c(setdiff(h2s_sites, "CM6"), "BIRCH"), ccnd_birch_incl_CM6 = c(h2s_sites, "BIRCH"), ccnd_only = setdiff(h2s_sites, "CM6"), birch_only = "BIRCH")
set.seed(61); rows <- list(); persite <- list()
for (wn in names(winds)) { U <- winds[[wn]]$U; V <- winds[[wn]]$V; sp <- sqrt(U^2 + V^2)
  for (st in names(sets)) { FP <- footprints(sets[[st]], U, V, hr)
    for (rg in c("transport", "all")) { base <- !is.na(sp) & (if (rg == "transport") sp >= TRANSPORT_MIN_WS else TRUE)
      for (tg in c("Hite", "Suncor")) { r <- ratio_by_site(enh, FP, tg, base, day, tt); keep <- setdiff(names(r$q), "CM9"); if (!length(keep)) next
        ci <- boot_site_median(r$daily[keep], nb = 1000)
        rows[[length(rows) + 1]] <- data.table(wind = wn, receptors = st, regime = rg, target = tg, Q_tpy = median(r$q[keep]), ci_lo = ci[1], ci_hi = ci[3],
          n_sites = length(keep), sites = paste(keep, collapse = ","), birch_Q = unname(r$q["BIRCH"]), wind_coverage = mean(!is.na(sp)))
        if (st == "ccnd_birch_incl_CM6" && rg == "transport") persite[[length(persite) + 1]] <- data.table(wind = wn, target = tg, site = names(r$q), Q_tpy = round(r$q, 2)) } } } }
R <- rbindlist(rows); fwrite(R[, lapply(.SD, function(x) if (is.numeric(x)) round(x, 2) else x)], file.path(OUT, "q1_2026_estimates.csv"))
fwrite(rbindlist(persite), file.path(OUT, "q1_2026_by_site.csv"))
print(R[, .(wind, receptors, regime, target, Q = round(Q_tpy, 1), lo = round(ci_lo, 1), hi = round(ci_hi, 1), n_sites, birch_Q = round(birch_Q, 1), cov = round(wind_coverage, 2))], nrows = 100)
print(dcast(rbindlist(persite), wind + site ~ target, value.var = "Q_tpy"))
