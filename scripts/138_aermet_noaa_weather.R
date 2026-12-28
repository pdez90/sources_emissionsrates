# Step 138: weather for AERMOD, rebuilt from public NOAA files. Downloads (if absent) and AERMET runs; step 127 then runs AERMOD.
# Why (20 Dec 2026): the first 2025 files ran short. (a) NOAA's ISD hourly file for Denver International stops on 29 Aug 2025, when ISD was
#    replaced by GHCNh; AERMET v26135 reads ISHD only to that date and GHCN after it. (b) North Platte (72562) launched almost no 12Z
#    balloon after early May 2025, so there was no morning sounding and no daytime mixing height. Denver (72469) has no launches after
#    July 2022, which is why North Platte was first used. The station is chosen by the rule below from the 12Z counts.
# Sources (NOAA NCEI): GHCNh USW00003017 (Denver International) 2024 and 2025; IGRA v2 period-of-record soundings.
# On-site wind: hourly CM8 and CM10 wind, as in the first runs (files onsite_<MET>_<YEAR>.txt; their values are kept in the .pfl files).
# Station rule: of the candidates, all interior-west or High Plains sites, the nearest to Denver with a 12Z sounding on >= 90% of days
#    in EVERY month of both years (Dodge City). A first version of the rule asked for 90% of the days of each year and gave Riverton, which
#    has only 12 to 19 morning launches in each of March and April 2025 and loses half the daytime hours of those months. The rule was
#    changed on 20 Dec 2026 on the valid-hour counts, before any emission result was computed. Riverton is kept as the sensitivity case.
# Cases: A0 the first files again with this machine's AERMET (must equal the committed files); B only the sounding station changed;
#    C station and surface file changed (used for all AERMOD results, both years, both winds); D as C with Riverton.
# Env: NOAA_DIR (default ~/Downloads/Suncor/noaa_met), AERMET_EXE, AERMET_WORK, AERMET_ONSITE. Set NOAA_DOWNLOAD=1 to fetch absent files.
# Outputs: data/aermod/met/hite_<MET>_<YEAR>.sfc/.pfl (case C), data/reference/noaa_downloads.csv (URL, date, size, sha256),
#    results/aermod_weather/soundings_12z_by_month.csv, valid_hours_by_month.csv.
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
ND <- path.expand(envpath("NOAA_DIR", "~/Downloads/Suncor/noaa_met")); dir.create(ND, showWarnings = FALSE, recursive = TRUE); OUT <- file.path(RESULTS, "aermod_weather"); dir.create(OUT, showWarnings = FALSE)
PKG <- envpath("AERMET_ONSITE", file.path(dirname(REPO), "aermod_package")); EXE <- envpath("AERMET_EXE", file.path(PKG, "bin", "aermet")); WORK <- envpath("AERMET_WORK", file.path(tempdir(), "aermet")); dir.create(WORK, showWarnings = FALSE, recursive = TRUE)
ST <- data.table(id = c("72469", "72476", "72562", "72451", "72365", "72672", "72662", "72572"), name = c("Denver", "Grand Junction", "North Platte", "Dodge City", "Albuquerque", "Riverton", "Rapid City", "Salt Lake City"),
  lat = c(39.7675, 39.1200, 41.1328, 37.7614, 35.0378, 43.0647, 44.0453, 40.7722), lon = c(-104.8694, -108.5250, -100.7000, -99.9686, -106.6219, -108.4767, -103.0569, -111.9552), elev = c(1611, 1474, 849, 786, 1619, 1699, 1030, 1289))
ST[, km_to_denver := round(6371*2*asin(sqrt(sin((lat - 39.80)*pi/360)^2 + cos(lat*pi/180)*cos(39.80*pi/180)*sin((lon + 104.95)*pi/360)^2)))]
NC <- "https://www.ncei.noaa.gov"
FILES <- rbind(ST[, .(file = sprintf("USM000%s-data.txt.zip", id), url = sprintf("%s/data/integrated-global-radiosonde-archive/access/data-por/USM000%s-data.txt.zip", NC, id))],
  data.table(file = sprintf("GHCNh_USW00003017_%d.psv", 2024:2025), url = sprintf("%s/oa/global-historical-climatology-network/hourly/access/by-year/%d/psv/GHCNh_USW00003017_%d.psv", NC, 2024:2025, 2024:2025)))
options(timeout = 1800); man <- file.path(REPO, "data", "reference", "noaa_downloads.csv")
for (i in seq_len(nrow(FILES))) { f <- file.path(ND, FILES$file[i]); if (!file.exists(f)) { if (envpath("NOAA_DOWNLOAD", "0") != "1") stop("missing ", f, "; set NOAA_DOWNLOAD=1 to fetch it"); stopifnot(download.file(FILES$url[i], paste0(f, ".part"), mode = "wb", quiet = TRUE) == 0); file.rename(paste0(f, ".part"), f) } }
FILES[, `:=`(bytes = file.size(file.path(ND, file)), downloaded = format(file.mtime(file.path(ND, file)), "%Y-%m-%d"), sha256 = sapply(file.path(ND, file), function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))))]
fwrite(FILES, man); print(FILES[, .(file, bytes, downloaded)])

# ---- soundings ----
hd <- rbindlist(lapply(seq_len(nrow(ST)), function(i) { x <- fread(cmd = sprintf("unzip -p %s | grep -E '^#USM000%s (2024|2025) '", shQuote(file.path(ND, sprintf("USM000%s-data.txt.zip", ST$id[i]))), ST$id[i]), header = FALSE, fill = TRUE, colClasses = "character")
  if (!nrow(x)) NULL else data.table(id = ST$id[i], year = as.integer(x$V2), month = as.integer(x$V3), day = as.integer(x$V4), hour = as.integer(x$V5)) }))
S12 <- hd[hour == 12, .(days_12z = uniqueN(paste(month, day))), by = .(id, year, month)]
tot <- merge(CJ(id = ST$id, year = 2024:2025), S12[, .(days_12z = sum(days_12z)), by = .(id, year)], by = c("id", "year"), all.x = TRUE); tot[is.na(days_12z), days_12z := 0][, share := days_12z/fifelse(year == 2024, 366, 365)]
CH <- merge(ST, dcast(tot, id ~ year, value.var = "share"), by = "id")[order(km_to_denver)]; setnames(CH, c("2024", "2025"), c("share_days_12z_2024", "share_days_12z_2025")); MN <- merge(CJ(id = ST$id, year = 2024:2025, month = 1:12), S12, by = c("id", "year", "month"), all.x = TRUE)[is.na(days_12z), days_12z := 0]
MN[, dm := as.integer(format(as.Date(sprintf("%d-%02d-01", year + (month == 12), month %% 12 + 1)) - 1, "%d"))]; CH <- merge(CH, MN[, .(lowest_month_share = min(days_12z/dm)), by = id], by = "id")[order(km_to_denver)]; CH[, chosen := FALSE][which(lowest_month_share >= .9)[1], chosen := TRUE]
fwrite(CH, file.path(OUT, "sounding_station_choice.csv")); W12 <- dcast(S12, id + year ~ month, value.var = "days_12z", fill = 0); W12 <- merge(ST[, .(id, name)], W12, by = "id"); fwrite(W12, file.path(OUT, "soundings_12z_by_month.csv")); print(CH); print(W12)
if (envpath("AERMET_STOP", "") == "choice") quit(status = 0)

# ---- AERMET ----
CHO <- CH[chosen == TRUE]; NXT <- CH[id == "72672"]; NPL <- CH[id == "72562"]
for (k in unique(c(CHO$id, NXT$id, NPL$id))) { f <- sprintf("USM000%s-data.txt", k); if (!file.exists(file.path(WORK, f))) system(sprintf("unzip -p %s | awk '/^#/{k=($2>=2023&&$2<=2025)} k' > %s", shQuote(file.path(ND, paste0(f, ".zip"))), shQuote(file.path(WORK, f)))) }
run_met <- function(case, met, yr, st, sfc) { d <- file.path(WORK, paste(case, met, yr, sep = "_")); unlink(d, recursive = TRUE); dir.create(d); out <- sprintf("hite_%s_%d", met, yr)
  ua <- sprintf("USM000%s-data.txt", st$id); ln <- function(a, b) stopifnot(file.symlink(normalizePath(a), file.path(d, b))); ln(file.path(WORK, ua), ua)
  os <- sprintf("onsite_%s_%d.txt", met, yr); ln(file.path(PKG, os), os); sf <- if (sfc == "GHCN") sprintf("GHCNh_USW00003017_%d.psv", yr) else sprintf("725650-03017-%d", yr); ln(if (sfc == "GHCN") file.path(ND, sf) else file.path(PKG, "data", sf), sf)
  x <- readLines(file.path(PKG, sprintf("aermet_%s_%d.inp", met, yr)))      # the first runs' control file; only the two data files and the sounding site change
  x[grep("IGRA", x)] <- sprintf("   DATA      %s IGRA", ua); x[grep("ISHD", x)] <- sprintf("   DATA      %s %s ASOS", sf, sfc)
  x[grep("LOCATION +00072562", x)] <- sprintf("   LOCATION  000%s %.2fN %.2fW 7 %d", st$id, st$lat, -st$lon, st$elev)
  writeLines(x, file.path(d, "aermet.inp")); owd <- setwd(d); on.exit(setwd(owd)); system2(EXE, "aermet.inp", stdout = "screen.txt", stderr = "screen.txt")
  if (!file.exists(paste0(out, ".sfc")) || !length(readLines(paste0(out, ".sfc"), 3)) ) stop("AERMET failed: ", d); data.table(case, met, year = yr, station = st$name, surface = sfc, dir = d, sfc = file.path(d, paste0(out, ".sfc"))) }
JB <- list(list("A0", "CM8", 2025, NPL, "ISHD"), list("B", "CM8", 2025, CHO, "ISHD"), list("D", "CM8", 2025, NXT, "GHCN"), list("C", "CM8", 2024, CHO, "GHCN"), list("C", "CM8", 2025, CHO, "GHCN"), list("C", "CM10", 2024, CHO, "GHCN"), list("C", "CM10", 2025, CHO, "GHCN"))
RUNS <- rbindlist(parallel::mclapply(JB, function(j) do.call(run_met, j), mc.cores = 4, mc.preschedule = FALSE))
rs <- function(f) { x <- fread(f, skip = 1, header = FALSE, fill = TRUE); x[, .(month = V2, hour = V5, H = V6, ustar = V7, wstar = V8, zic = V10, zim = V11, L = V12, ws = V16, wd = V17, valid = !(V16 == 0 | V16 > 90 | V7 < 0 | (V6 > 0 & (V8 < 0 | V10 < 0))))] }
old <- function(met, yr) file.path(REPO, "data", "aermod", "met", sprintf("hite_%s_%d.sfc", met, yr))
# The first weather files (case A) are not in the repo. Set AERMET_FIRST_FILES to a folder that holds them (hite_<MET>_<YEAR>.sfc)
# to rebuild the comparison tables of results/aermod_weather; without it only the files used (case C) are built and installed.
FST <- envpath("AERMET_FIRST_FILES", "")
install_c <- function() if (envpath("AERMET_INSTALL", "0") == "1") for (i in which(RUNS$case == "C")) for (e in c("sfc", "pfl")) stopifnot(file.copy(sub("sfc$", e, RUNS$sfc[i]), file.path(REPO, "data", "aermod", "met", sprintf("hite_%s_%d.%s", RUNS$met[i], RUNS$year[i], e)), overwrite = TRUE))
if (!file.exists(file.path(FST, "hite_CM8_2025.sfc"))) { install_c(); cat("AERMET_FIRST_FILES not set: comparison with the first files skipped\n"); quit(status = 0) }
a <- rs(RUNS[case == "A0"]$sfc); b <- rs(file.path(FST, "hite_CM8_2025.sfc")); cat("first files reproduced by this AERMET:", isTRUE(all.equal(a, b)), "\n")
VH <- rbind(rbindlist(lapply(c("CM8", "CM10"), function(m) rbindlist(lapply(2024:2025, function(y) rs(file.path(FST, sprintf("hite_%s_%d.sfc", m, y)))[, .(case = "A first files", met = m, year = y, hours = .N, valid = sum(valid), day_valid = sum(valid & hour %in% 9:17)), by = month])))),
  rbindlist(lapply(which(RUNS$case != "A0"), function(i) rs(RUNS$sfc[i])[, .(case = paste(RUNS$case[i], RUNS$station[i], RUNS$surface[i]), met = RUNS$met[i], year = RUNS$year[i], hours = .N, valid = sum(valid), day_valid = sum(valid & hour %in% 9:17)), by = month])))
fwrite(VH, file.path(OUT, "valid_hours_by_month.csv")); print(dcast(VH, case + met + year ~ month, value.var = "valid")); print(dcast(VH, case + met + year ~ month, value.var = "day_valid")); fwrite(RUNS[, !c("dir", "sfc")], file.path(OUT, "aermet_runs.csv"))
install_c()
x <- merge(cbind(k = 1:8760, rs(file.path(FST, "hite_CM8_2025.sfc"))), cbind(k = 1:8760, rs(RUNS[case == "B"]$sfc)), by = "k", suffixes = c("_A", "_B")); y <- cbind(k = 1:8760, rs(RUNS[case == "C" & met == "CM8" & year == 2025]$sfc)); setnames(y, names(y)[-1], paste0(names(y)[-1], "_C")); x <- merge(x, y, by = "k")
CMP <- function(p, q) { d <- x[month_A <= 8 & get(paste0("valid_", p)) & get(paste0("valid_", q))]; rbindlist(lapply(c("ws", "ustar", "H", "zic", "zim", "L"), function(v) { a <- d[[paste0(v, "_", p)]]; b <- d[[paste0(v, "_", q)]]; k <- a > -900 & b > -900 & (v != "zic" | (a > 0 & b > 0)); data.table(pair = paste(p, "to", q), variable = v, hours = sum(k), median_first = median(a[k]), median_second = median(b[k]), share_changed = mean(abs(a[k] - b[k]) > 1e-6), correlation = cor(a[k], b[k], method = "spearman")) })) }
CM <- rbind(CMP("A", "B"), CMP("B", "C")); fwrite(CM, file.path(OUT, "met_change_2025_jan_aug.csv")); print(CM)
