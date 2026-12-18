# Did the fence paths see more VOC/H2S/CO during Suncor's 2026 flaring/startup alert windows?
# Fence-wide signal each 5 min = max over paths - median over paths (spatial excess; removes shared background/drift).
# Compare alert windows vs other days with fixed effects for hour x wind sector (16) and calendar month; day-block bootstrap.
suppressMessages(library(data.table)); set.seed(11)
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor"))
F <- readRDS(file.path(BASE, "processed", "fenceline_5min.rds"))[t_mst >= as.POSIXct("2026-01-01", tz = "UTC")]
W <- data.table(start = as.POSIXct(c("2026-04-14 14:00","2026-05-08 12:00","2026-05-11 00:00","2026-07-22 17:00","2026-07-28 09:00",
                                     "2026-09-25 08:00","2026-10-19 07:00","2026-11-04 13:00","2026-11-13 09:00","2026-12-02 11:00"), tz = "UTC"),
                days = c(5, 3, 7, 4, 8, 7, 7, 7, 7, 7),
                alert = c("Apr 14 shutdown/startup flare smoke","May 8 startup flaring","May 11 power-outage shutdown and startup",
                          "Jul 22 maintenance smoke","Jul 28-Aug 1 startup smoke","Sep 25 maintenance flaring","Oct 19 maintenance flaring",
                          "Nov 4 maintenance flaring","Nov 13 maintenance flaring","Dec 2 maintenance flaring"))
W[, end := start + days*86400]
vars <- c("but", "prop", "benz", "tol", "h2s", "co", "ch4")
S <- F[, c(lapply(.SD, function(x) if (sum(is.finite(x)) >= 5) max(x, na.rm = TRUE) - median(x, na.rm = TRUE) else NA_real_),
           .(wd = wd[1], ws = ws_mph[1])), by = t_mst, .SDcols = vars]
S[, win := NA_character_]; for (i in seq_len(nrow(W))) S[t_mst >= W$start[i] & t_mst < W$end[i], win := W$alert[i]]
S[, flag := !is.na(win)][, day := as.Date(t_mst)][, hr := as.integer(format(t_mst, "%H"))][, sec := floor(((wd + 11.25) %% 360)/22.5)][, mon := format(t_mst, "%m")]
S <- S[is.finite(wd)]
fe <- function(d, v) { y <- d[[v]]; ok <- is.finite(y); d <- d[ok]; y <- y[ok]; g1 <- paste(d$hr, d$sec); g2 <- d$mon; x <- as.numeric(d$flag)
  for (k in 1:20) { y <- y - ave(y, g1); y <- y - ave(y, g2); x <- x - ave(x, g1); x <- x - ave(x, g2) }; sum(x*y)/sum(x*x) }
days <- unique(S$day)
res <- rbindlist(lapply(vars, function(v) { b <- fe(S, v)
  bs <- replicate(300, { dd <- sample(days, replace = TRUE); fe(S[data.table(day = dd), on = "day", allow.cartesian = TRUE], v) })
  data.table(gas = v, base_mean = round(S[flag == FALSE, mean(get(v), na.rm = TRUE)], 1), alert_minus_other = round(b, 1),
             lo = round(quantile(bs, .025, na.rm = TRUE), 1), hi = round(quantile(bs, .975, na.rm = TRUE), 1), pct = round(100*b/S[flag == FALSE, mean(get(v), na.rm = TRUE)])) }))
cat("5-min steps:", nrow(S), " in alert windows:", S[flag == TRUE, .N], "\n"); print(res)
byw <- S[flag == TRUE, lapply(.SD, function(x) round(mean(x, na.rm = TRUE), 1)), by = win, .SDcols = vars]
base <- S[flag == FALSE, lapply(.SD, function(x) round(mean(x, na.rm = TRUE), 1)), .SDcols = vars][, win := "all other 2026 days"]
print(rbind(byw, base, fill = TRUE))
fwrite(res, file.path(BASE, "results", "fence_flaring_alerts_2026.csv")); fwrite(rbind(byw, base, fill = TRUE), file.path(BASE, "results", "fence_flaring_alerts_2026_by_window.csv"))
