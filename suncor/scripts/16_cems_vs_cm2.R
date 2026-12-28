# Do CM2's H2S (and SO2) excesses in the Suncor wind sector follow Suncor's stack/flare CEMS signals?
# CEMS: raw/cems monthly CSVs (local clock time, hour-ending) -> hourly MST. CM2 excess = CM2 - CM8, hourly mean.
suppressMessages(library(data.table))
.repo <- Sys.getenv("EMIS_REPO", getwd()); setwd(.repo); source(file.path(.repo, "R", "config.R")); src_files()
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor")); set.seed(7)
C <- rbindlist(lapply(list.files(file.path(BASE, "raw/cems"), full.names = TRUE), fread, encoding = "UTF-8"))
setnames(C, 1, "PVName")
keep <- list(F1 = c("F1_CEMS_H2SVDF", "3 Hour Rolling Average"), F2 = c("F2_CEMS_H2SVDF", "3 Hour Rolling Average"),
  P1FG = c("P1FG_CEMS_H2SVDF", "3 Hour Rolling Average"), P2FG = c("P2FG_CEMS_H2SVDF", "3 Hour Rolling Average"),
  C005 = c("C005_CEMS_H2SVDF", "3 Hour Rolling Average"), FCC1op = c("1FCC_COMS_OPVDF", "3 Hour Rolling Average"),
  FCC2op = c("2FCC_COMS_OPVDF", "3 Hour Rolling Average"), FCC1co = c("1FCC_CEMS_COVDF", "1 Hour Calc"),
  H25so2 = c("H25_SO2_E", "1 Hour Calc"), SRUso2 = c("3SRU_CEMS_SO2VDF0", "12 Hour Roll Avg - 1 Hr"))
H <- rbindlist(lapply(names(keep), function(k) C[PVName == keep[[k]][1] & AggName == keep[[k]][2] & Quality == "Good",
  .(var = k, tl = as.POSIXct(substr(Timestamp, 1, 16), tz = "America/Denver"), Value)]))
H[, t_mst := as.POSIXct(format(tl - 1, tz = "Etc/GMT+7", "%Y-%m-%d %H:00"), tz = "UTC")]   # hour beginning, MST
W <- dcast(H, t_mst ~ var, value.var = "Value", fun.aggregate = mean)
P <- fread(file.path(PROCESSED, "ccnd_5min_h2s.csv.gz"), select = c("t_mst", "h2s_CM2", "h2s_CM8"))
G <- fread(file.path(PROCESSED, "ccnd_5min_gases.csv.gz"), select = c("t_mst", "so2_CM2", "so2_CM8"))
Wd <- fread(file.path(PROCESSED, "ccnd_5min_wind.csv.gz"), select = c("t_mst", "u_CM2", "v_CM2"))
D <- Reduce(function(a, b) merge(a, b, by = "t_mst"), list(P, G, Wd))
D[, t_mst := as.POSIXct(format(t_mst, "%Y-%m-%d %H:00"), tz = "UTC")]
D <- D[, .(dH2S = mean(h2s_CM2 - h2s_CM8, na.rm = TRUE), dSO2 = mean(so2_CM2 - so2_CM8, na.rm = TRUE),
           u = mean(u_CM2, na.rm = TRUE), v = mean(v_CM2, na.rm = TRUE), n = .N), by = t_mst][n >= 9]
D[, wd := wind_from(u, v)]
M <- merge(D, W, by = "t_mst")
M[, sector := fcase(wd >= 25 & wd <= 75, "Suncor (NE 25-75)", wd > 75 & wd <= 110, "P66 (E)", wd >= 340 | wd < 25, "Hite (N)", default = "other")]
cat("hours matched:", nrow(M), " range:", format(range(M$t_mst)), "\n"); print(M[, .N, by = sector])
vars <- names(keep)
res <- rbindlist(lapply(c("Suncor (NE 25-75)", "other"), function(s) { X <- M[sector == s]
  rbindlist(lapply(vars, function(v) { ok <- is.finite(X[[v]]) & is.finite(X$dH2S)
    ct <- cor.test(X$dH2S[ok], X[[v]][ok], method = "spearman", exact = FALSE)
    ct2 <- cor.test(X$dSO2[ok & is.finite(X$dSO2)], X[[v]][ok & is.finite(X$dSO2)], method = "spearman", exact = FALSE)
    xv <- X[[v]][ok]; yv <- X$dH2S[ok]; hi <- mean(yv[xv >= quantile(xv, 0.9)]); lo <- mean(yv[xv <= quantile(xv, 0.5)])
    data.table(sector = s, cems = v, n = sum(ok), rho_H2S = round(ct$estimate, 3), p_H2S = signif(ct$p.value, 2),
               rho_SO2 = round(ct2$estimate, 3), p_SO2 = signif(ct2$p.value, 2), dH2S_top10 = round(hi, 2), dH2S_below_median = round(lo, 2)) })) }))
print(res)
fwrite(res, file.path(BASE, "results", "cems_vs_cm2_h2s.csv"))
# Share of Suncor-sector excess H2S occurring in hours with any stack/flare H2S signal in its top decile
S <- M[sector == "Suncor (NE 25-75)" & is.finite(dH2S)]
for (v in c("F1", "F2", "P1FG", "P2FG", "C005")) { q <- quantile(M[[v]], 0.9, na.rm = TRUE); set(S, j = paste0("top_", v), value = S[[v]] >= q) }
S[, anytop := rowSums(.SD, na.rm = TRUE) > 0, .SDcols = patterns("^top_")]
cat(sprintf("Suncor sector: %d h; hours with any flare/fuel-gas H2S in top decile: %.0f%%; their share of summed positive excess: %.0f%%\n",
    nrow(S), 100*mean(S$anytop), 100*S[anytop == TRUE, sum(pmax(dH2S, 0))]/S[, sum(pmax(dH2S, 0))]))
