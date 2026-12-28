# Build a 5-min panel from raw/<path>/<day>.csv.gz: one row per time x path, selected compounds (ppb), plus Met1.
# Values flagged MD (below detection) are kept as reported (signed); any other flag -> NA (column *_bad marks it).
suppressMessages(library(data.table))
BASE <- Sys.getenv("SUNCOR_BASE", file.path(Sys.getenv("EMIS_REPO", getwd()), "suncor"))
P <- c("A1","A2","B1","B2","C1","C2","D1","D2","E1","E2")
KEEP <- c("Methane (ppm)" = "ch4", "Butane (ppm)" = "but", "n-Butane (ppm)" = "but", "Propane (ppm)" = "prop", "Hydrogen sulfide (ppm)" = "h2s", "Benzene (ppm)" = "benz",
          "Toluene (ppm)" = "tol", "Carbon monoxide (ppm)" = "co", "Ethylene (ppm)" = "eth", "Ammonia (ppm)" = "nh3", "Water (ppm)" = "h2o")
rd <- function(p) { f <- list.files(file.path(BASE, "raw", p), full.names = TRUE)
  rbindlist(lapply(f, function(x) { d <- fread(x, colClasses = list(character = c("compound", "flags", "instrument")))
    if (!nrow(d)) return(NULL); d }), use.names = TRUE) }
L <- rbindlist(lapply(P, function(p) { d <- rd(p)[compound %in% names(KEEP)]; d[, path := p] }))
L[, val := suppressWarnings(as.numeric(value))][, bad := !(flags %in% c("", "MD"))]
L[bad == TRUE, val := NA_real_]
L[, sp := KEEP[compound]]; L[sp != "h2o", val := val*1000]                # ppb
W <- dcast(L, t_unix + path ~ sp, value.var = "val", fun.aggregate = function(x) x[1])
M <- rd("Met1"); M[, val := suppressWarnings(as.numeric(value))][!(flags %in% c("", "MD")), val := NA_real_]
M <- dcast(M[compound %in% c("WindDir", "WindSpeed", "Sigma Theta", "Temperature", "Delta Temperature", "Wind Gust")], t_unix ~ compound, value.var = "val", fun.aggregate = function(x) x[1])
setnames(M, c("WindDir", "WindSpeed", "Sigma Theta", "Temperature", "Delta Temperature", "Wind Gust"), c("wd", "ws_mph", "sigth", "temp_f", "dT", "gust_mph"), skip_absent = TRUE)
W <- merge(W, M, by = "t_unix", all.x = TRUE)
W[, t_mst := as.POSIXct(t_unix - 7*3600, origin = "1970-01-01", tz = "UTC")]   # MST wall clock (labelled UTC)
saveRDS(W, file.path(BASE, "processed", "fenceline_5min.rds"))
cat("rows", nrow(W), " times", uniqueN(W$t_unix), " range", format(range(W$t_mst)), "\n")
print(W[, .(n = .N, ch4_ok = mean(is.finite(ch4)), but_ok = mean(is.finite(but)), h2s_ok = mean(is.finite(h2s))), by = path])
print(M[, .(n = .N, wd_ok = mean(is.finite(wd)))])
