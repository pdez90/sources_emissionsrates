# Step 93: HRRR (NOAA High-Resolution Rapid Refresh, analysis fxx = 0) at every CDPHE mobile-lab position, for the extended
# record (step 91). A port of the Toxics HRRR join (AirToxics_Colorado_new/plume_scripts/P03_code_to_download_hrrr.R and
# P04_join_with_mobile_toxics_data.R; read only): same Herbie call (model hrrr, product sfc, fxx 0, search pattern
# 'u10|v10|tcc|lcc|blh|UGRD:10 m|VGRD:10 m|TCDC|LCDC|HPBL|ugrd|vgrd', nat/prs fallback for blh), same nearest-grid-cell rule
# (squared lat/lon distance within a 0.5-deg box), same hour (fixed-MST clock rounded to the hour, then MST -> UTC).
# Only change: positions are de-duplicated within each hour before the lookup (the nearest cell of a position does not
# depend on the other positions), then joined back to every row.
# Data: public NOAA HRRR archive via Herbie (r-reticulate virtualenv); Herbie deletes each GRIB subset after reading
# (only its .idx index files stay in ~/data/hrrr). Values are written outside git: ~/Downloads/Suncor/mobile_ext/hrrr_<SET>_<shard>.rds.
# Env: HR_SET = check (10 original-period vehicle-days, to verify against the stored mobile_hrrr.RData) | new (2025-07 .. 2026-06);
#      HR_SHARD / HR_NSHARD (split hours across processes; reticulate must not be forked).
.repo <- normalizePath(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1])), "..")); source(file.path(.repo, "R", "config.R"))
suppressPackageStartupMessages({ library(data.table); library(reticulate) })
SET <- Sys.getenv("HR_SET", "check"); SH <- as.integer(Sys.getenv("HR_SHARD", "1")); NS <- as.integer(Sys.getenv("HR_NSHARD", "1"))
SUN <- dirname(RAW_MOBILE); MXD <- file.path(SUN, "mobile_ext")
e <- new.env(); load(file.path(MXD, "mobile_ext.RData"), e); X <- as.data.table(e$df_out)[, .(AssetSiteDay, date, Latitude, Longitude)]; rm(e); gc()
X <- X[is.finite(Latitude) & is.finite(Longitude)]
if (SET == "check") { set.seed(93); d0 <- unique(X[date < as.POSIXct("2025-07-01", tz = "UTC"), .(AssetSiteDay, y = year(date))])
  days <- d0[, .SD[sample(.N, min(.N, if (y[1] == 2023) 3L else if (y[1] == 2024) 4L else 3L))], by = y]$AssetSiteDay; X <- X[AssetSiteDay %in% days]
} else X <- X[date >= as.POSIXct("2025-07-01", tz = "UTC")]
# P04: hour = round(date, "hour") on the fixed-MST clock, asserted MST, converted to UTC (MST = UTC-7)
X[, hour_utc := as.POSIXct(trunc(as.numeric(date) + 1800) %/% 3600 * 3600 + 7*3600, origin = "1970-01-01", tz = "UTC")]
hrs <- sort(unique(X$hour_utc)); hrs <- hrs[seq_along(hrs) %% NS == (SH - 1) %% NS]
cat(sprintf("set %s shard %d/%d: %d rows, %d hours in shard\n", SET, SH, NS, nrow(X[hour_utc %in% hrs]), length(hrs)))
Sys.setenv(PYTHONIOENCODING = "utf-8", LANG = "en_US.UTF-8", LC_ALL = "en_US.UTF-8")   # Herbie prints emoji; an ASCII locale under Rscript makes every call fail
use_virtualenv("r-reticulate", required = TRUE)
py_run_string("
from herbie import Herbie
import numpy as np
def _grid(d):
    la = next((c for c in ('latitude','lat','gridlat','gridlat_0') if c in d), None); lo = next((c for c in ('longitude','lon','gridlon','gridlon_0') if c in d), None)
    if la is None or lo is None: return None
    la2 = np.asarray(d[la].values); lo2 = np.asarray(d[lo].values); dims = d[la].dims
    if la2.ndim != 2 or len(dims) != 2: return None
    return la2, lo2, dims
def _nearest(d, lats, lons):
    g = _grid(d); n = len(lats)
    if g is None: return [None]*n
    la2, lo2, dims = g; qla = np.asarray(lats, float); qlo = np.asarray(lons, float)
    if np.nanmin(lo2) >= -180.0 and np.nanmax(lo2) <= 180.0: qlo = ((qlo + 180.0) % 360.0) - 180.0
    else: qlo = qlo % 360.0
    M = 0.5; ok = ((la2 >= np.nanmin(qla)-M) & (la2 <= np.nanmax(qla)+M) & (lo2 >= np.nanmin(qlo)-M) & (lo2 <= np.nanmax(qlo)+M))
    if not ok.any(): ok = np.ones(la2.shape, bool)
    iy, ix = np.nonzero(ok); cla = la2[iy, ix]; clo = lo2[iy, ix]; out = []
    for k in range(n):
        dd = (cla - qla[k])**2 + (clo - qlo[k])**2
        if np.all(np.isnan(dd)): out.append(None); continue
        j = int(np.nanargmin(dd)); out.append({dims[0]: int(iy[j]), dims[1]: int(ix[j])})
    return out
def _scalar(da):
    try:
        da = da.squeeze(drop=True)
        if getattr(da, 'ndim', None) and da.ndim > 0: da = da.isel(**{d: 0 for d in da.dims})
        return float(da.values.item())
    except Exception: return np.nan
def _first(pt, names):
    for nm in names:
        if nm in pt.data_vars: return _scalar(pt[nm])
        lc = [k for k in pt.data_vars if k.lower() == nm.lower()]
        if lc: return _scalar(pt[lc[0]])
    return np.nan
def _cubes(dt, product, pattern):
    try:
        H = Herbie(dt, model='hrrr', product=product, fxx=0); ds = H.xarray(pattern)
    except Exception as e:
        print('HERBIE_FAIL', dt, product, repr(e)[:200]); return []
    return ds if isinstance(ds, list) else [ds]
def fetch(dt, lats, lons):
    sfc = _cubes(dt, 'sfc', 'u10|v10|tcc|lcc|blh|UGRD:10 m|VGRD:10 m|TCDC|LCDC|HPBL|ugrd|vgrd')
    have = any(any(v in d.data_vars for v in ('blh','HPBL')) for d in sfc)
    nat = _cubes(dt, 'nat', 'blh|HPBL') if not have else []
    prs = _cubes(dt, 'prs', 'blh|HPBL') if (not have and not nat) else []
    ij_s = [_nearest(d, lats, lons) for d in sfc]; ij_x = [_nearest(d, lats, lons) for d in nat + prs]
    out = {k: [] for k in ('u10','v10','lcc','tcdc','hpbl')}
    for i, (la, lo) in enumerate(zip(lats, lons)):
        r = dict(u10=np.nan, v10=np.nan, lcc=np.nan, tcdc=np.nan, hpbl=np.nan)
        for d, idx in zip(sfc, ij_s):
            ij = idx[i]
            try: pt = d.isel(**ij) if ij is not None else d.sel(latitude=la, longitude=lo, method='nearest')
            except Exception: continue
            if np.isnan(r['u10']): r['u10'] = _first(pt, ['u10','UGRD:10 m','ugrd'])
            if np.isnan(r['v10']): r['v10'] = _first(pt, ['v10','VGRD:10 m','vgrd'])
            if np.isnan(r['lcc']): r['lcc'] = _first(pt, ['lcc','LCDC'])
            if np.isnan(r['tcdc']): r['tcdc'] = _first(pt, ['tcc','TCDC'])
            if np.isnan(r['hpbl']): r['hpbl'] = _first(pt, ['blh','HPBL'])
            if all(np.isfinite(list(r.values()))): break
        if np.isnan(r['hpbl']):
            for d, idx in zip(nat + prs, ij_x):
                ij = idx[i]
                try: pt = d.isel(**ij) if ij is not None else d.sel(latitude=la, longitude=lo, method='nearest')
                except Exception: continue
                r['hpbl'] = _first(pt, ['blh','HPBL'])
                if np.isfinite(r['hpbl']): break
        for k in out: out[k].append(r[k])
    return out
")
main <- import_main(convert = TRUE); res <- list(); T0 <- Sys.time()
for (i in seq_along(hrs)) { h <- hrs[i]; P <- unique(X[hour_utc == h, .(Latitude, Longitude)])
  v <- main$fetch(format(h, "%Y-%m-%d %H:%M", tz = "UTC"), as.list(P$Latitude), as.list(P$Longitude))
  res[[i]] <- P[, `:=`(hour_utc = h, u10 = unlist(v$u10), v10 = unlist(v$v10), hpbl = unlist(v$hpbl), lcc = unlist(v$lcc), tcdc = unlist(v$tcdc))]
  if (i %% 10 == 0 || i == length(hrs)) cat(sprintf("[HRRR] %d/%d hours, %.1f min\n", i, length(hrs), as.numeric(Sys.time() - T0, units = "mins"))) }
R <- merge(X[hour_utc %in% hrs], rbindlist(res), by = c("hour_utc", "Latitude", "Longitude"), all.x = TRUE)
saveRDS(R, file.path(MXD, sprintf("hrrr_%s_%d.rds", SET, SH)))
if (all(!is.finite(R$u10))) stop("no HRRR values retrieved")
cat("rows", nrow(R), "missing u10", sum(!is.finite(R$u10)), "missing hpbl", sum(!is.finite(R$hpbl)), "\n")
