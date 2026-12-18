# Fence (Oct 2024+) and CDPHE van days against the sulfur event table from 18_flare_event_table.R
suppressMessages(library(data.table)); BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); set.seed(12)
E <- fread(file.path(BASE, "processed/suncor_sulfur_event_table.csv"))
E[, s := as.POSIXct(start_mst, tz = "UTC")][, e := as.POSIXct(end_mst, tz = "UTC")]
EH <- unique(rbindlist(lapply(seq_len(nrow(E)), function(i) data.table(t = seq(trunc(E$s[i], "hours"), trunc(E$e[i], "hours"), by = 3600)))))
F <- readRDS(file.path(BASE, "processed/fenceline_5min.rds"))
F[, t := as.POSIXct(format(t_mst, "%Y-%m-%d %H:00"), tz = "UTC")]
S <- F[, .(h2s = max(h2s, na.rm = TRUE) - median(h2s, na.rm = TRUE), but = max(but, na.rm = TRUE) - median(but, na.rm = TRUE),
           benz = max(benz, na.rm = TRUE) - median(benz, na.rm = TRUE), co = max(co, na.rm = TRUE) - median(co, na.rm = TRUE), wd = median(wd, na.rm = TRUE)), by = .(t_mst, t)]
S <- S[, lapply(.SD, function(x) mean(x[is.finite(x)])), by = t, .SDcols = c("h2s", "but", "benz", "co", "wd")]
S[, event := t %in% EH$t][, hod := hour(t)][, ym := format(t, "%Y-%m")][, day := as.Date(t)][, sec := floor(((wd + 11.25) %% 360)/22.5)]
S <- S[ym %in% unique(S[event == TRUE, ym])]
R <- rbindlist(lapply(c("h2s", "but", "benz", "co"), function(g) { Y <- copy(S); set(Y, j = "y", value = Y[[g]]); Y <- Y[is.finite(y)]
  Y[, r := y - mean(y), by = .(hod, ym, sec)]; obs <- Y[event == TRUE, mean(r)] - Y[event == FALSE, mean(r)]; dd <- unique(Y$day)
  bs <- replicate(300, { k <- Y[data.table(day = sample(dd, replace = TRUE)), on = "day", nomatch = 0]; k[event == TRUE, mean(r)] - k[event == FALSE, mean(r)] })
  data.table(gas = g, event_h = Y[event == TRUE, .N], base = round(Y[event == FALSE, mean(y)], 1), diff = round(obs, 2), lo = round(quantile(bs, .025, na.rm = TRUE), 2), hi = round(quantile(bs, .975, na.rm = TRUE), 2)) }))
cat("Fence spatial excess (max - median over paths), event hours vs same month/hour/wind-sector:\n"); print(R)
fwrite(R, file.path(BASE, "results", "sulfur_events_vs_fence.csv"))
e <- new.env(); load(Sys.getenv("MOBILE_RDATA", "~/Downloads/Suncor/mobile.RData"), e); M <- as.data.table(e$df_out); rm(e)
vd <- unique(as.Date(M$date, tz = "Etc/GMT+7")); ed <- unique(as.Date(unlist(lapply(seq_len(nrow(E)), function(i) as.character(seq(as.Date(E$s[i]), as.Date(E$e[i]), by = "day"))))))
cat("van days:", length(vd), " event days:", length(ed), " overlap:", length(intersect(vd, ed)), "\n"); print(sort(as.Date(intersect(vd, ed))))
# van H2S and benzene within 1 km of the Suncor centroid: event days vs other days (day medians and 95th pct)
M <- M[is.finite(Latitude) & sqrt(((Latitude - 39.8015)*110540)^2 + ((Longitude + 104.9480)*85500)^2) < 1000]
M[, day := as.Date(date, tz = "Etc/GMT+7")][, ev := day %in% ed]
DV <- M[, .(n = .N, h2s_med = median(Hydrogen_Sulfide_ppb, na.rm = TRUE), h2s_p95 = quantile(Hydrogen_Sulfide_ppb, .95, na.rm = TRUE),
            benz_med = median(Benzene_ppb, na.rm = TRUE)), by = .(day, ev)][n > 300]
print(DV[, .(days = .N, h2s_med = round(median(h2s_med, na.rm = TRUE), 2), h2s_p95 = round(median(h2s_p95, na.rm = TRUE), 2), benz_med = round(median(benz_med, na.rm = TRUE), 3)), by = ev])
cat("Wilcoxon p (day H2S p95):", signif(wilcox.test(h2s_p95 ~ ev, DV)$p.value, 2), "\n"); print(DV[ev == TRUE][order(-h2s_p95)])
fwrite(DV, file.path(BASE, "results", "sulfur_events_van_days.csv"))
