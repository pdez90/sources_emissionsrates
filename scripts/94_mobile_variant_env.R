# Step 94: input folder for rerunning steps 55 and 82 on a step-91 record variant (e.g. the read-me-delay sensitivity), unchanged
# code, by pointing EMIS_RAW_MOBILE at ~/Downloads/Suncor/mobile_ext/env_<variant>/mobile.RData. Builds mobile_hrrr.RData there
# with the columns steps 55/82 read (object `res`, as the Toxics P04 output): the variant's 1-s record, HRRR looked up by
# (UTC hour, position) from the stored Toxics join and step 93 (same rule as step 92), and the script-10 baseline recomputed
# with the repo port (R/mobile_osse.R add_baseline; step 55 reports 99.8% flag agreement with the stored Toxics flags).
# Primary delays are 21/17 s (supplied by CDPHE for the whole period, pers. comm. to P. deSouza); the *_readme variants use the
# quarterly read-me delays as a sensitivity. Nothing in the published inputs is overwritten. Env: MX94_VARIANT (orig_readme).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R")); src_files()
source(file.path(REPO, "R", "mobile_osse.R"))
VAR <- Sys.getenv("MX94_VARIANT", "orig_readme"); SUN <- dirname(RAW_MOBILE); MXD <- file.path(SUN, "mobile_ext"); ENV <- file.path(MXD, paste0("env_", VAR))
dir.create(ENV, showWarnings = FALSE)
# rows whose (hour, position) is not in the HRRR table (a delay variant keeps other 1-s met rows): take the HRRR value of the
# nearest row in time within the same vehicle-day and UTC hour that has one (HRRR cells are 3 km; the van moves < 30 m/s)
hrrr_fill <- function(D) { D[, .ri := .I]; K <- D[is.finite(u10), .(AssetSiteDay, hour_utc, tk = as.numeric(date), fu = u10, fv = v10, fh = hpbl, ft = tcdc, fl = if ("lcc" %in% names(D)) lcc else NA_real_)]
  Q <- D[!is.finite(u10), .(.ri, AssetSiteDay, hour_utc, tk = as.numeric(date))]
  if (nrow(Q)) { m <- K[Q, on = .(AssetSiteDay, hour_utc, tk), roll = "nearest"]
    D[m$.ri, `:=`(u10 = m$fu, v10 = m$fv, hpbl = m$fh, tcdc = m$ft, hrrr_filled = TRUE)]; if ("lcc" %in% names(D)) D[m$.ri, lcc := m$fl] }
  D[, .ri := NULL]; D }
hour_of <- function(date) as.POSIXct(trunc(as.numeric(date) + 1800) %/% 3600 * 3600 + 7*3600, origin = "1970-01-01", tz = "UTC")
e <- new.env(); load(file.path(SUN, "mobile_hrrr.RData"), e); R0 <- as.data.table(e$res); rm(e); gc()
HL <- unique(R0[, .(hour_utc = hour_of(date), Latitude, Longitude, u10 = as.numeric(u10), v10 = as.numeric(v10), hpbl = as.numeric(hpbl), lcc = as.numeric(lcc), tcdc = as.numeric(tcdc))],
             by = c("hour_utc", "Latitude", "Longitude")); rm(R0); gc()
fnew <- Sys.glob(file.path(MXD, "hrrr_new_*.rds"))
if (length(fnew)) HL <- unique(rbind(HL, rbindlist(lapply(fnew, readRDS))[, .(hour_utc, Latitude, Longitude, u10, v10, hpbl, lcc, tcdc)]), by = c("hour_utc", "Latitude", "Longitude"))
e <- new.env(); load(file.path(MXD, sprintf("mobile_%s.RData", VAR)), e); df_out <- e$df_out; rm(e); gc()
D <- as.data.table(df_out)[, .(Asset, Site, AssetSiteDay, date, Latitude, Longitude, Temperature_F, Pressure_mb, H2S_raw = Hydrogen_Sulfide_ppb_raw)]
D[, hour_utc := hour_of(date)][HL, on = .(hour_utc, Latitude, Longitude), `:=`(u10 = i.u10, v10 = i.v10, hpbl = i.hpbl, lcc = i.lcc, tcdc = i.tcdc)]
D[, hrrr_filled := FALSE]; D <- hrrr_fill(D)
D[, `:=`(windspd = sqrt(u10^2 + v10^2), winddir = (270 - atan2(v10, u10)*180/pi) %% 360)]
setorder(D, AssetSiteDay, date); D[, grp := AssetSiteDay]; D <- add_baseline(D, "H2S_raw")
setnames(D, c("base", "sdv", "plume"), c("baseline_H2S_raw", "sd_H2S_raw", "plume_H2S_raw")); D[, c("grp", "hour_utc") := NULL]
NFILL <- sum(D$hrrr_filled); D[, hrrr_filled := NULL]
cat(sprintf("%s: %d rows, HRRR on %.4f of rows (%d from the nearest row in the hour), H2S on %d rows\n", VAR, nrow(D), mean(is.finite(D$u10)), NFILL, sum(is.finite(D$H2S_raw))))
res <- as.data.frame(D); save(res, file = file.path(ENV, "mobile_hrrr.RData")); save(df_out, file = file.path(ENV, "mobile.RData"))
fwrite(data.table(variant = VAR, rows = nrow(D), hrrr_share = mean(is.finite(D$u10)), hrrr_from_neighbour = NFILL, h2s_rows = sum(is.finite(D$H2S_raw))), file.path(RESULTS, "mobile_extend", sprintf("s94_env_%s.csv", VAR)))
