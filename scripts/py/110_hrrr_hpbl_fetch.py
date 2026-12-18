# Step 110 (fetch): HRRR planetary boundary-layer height (HPBL, surface product, analysis fxx = 0) at the nearest HRRR grid
# cell to each CCND site and Birch St, every hour of 2025 MST (2025-01-01 07 UTC .. 2026-01-01 06 UTC). Public NOAA HRRR
# archive on AWS via Herbie (the same package and environment as step 93); only the HPBL message is downloaded (byte range),
# read, and deleted. Owner approved the download on 18 Dec 2026. Output: data/processed/hrrr_hpbl_2025_sites.csv.gz.
# Usage: python 110_hrrr_hpbl_fetch.py <shard> <nshard> <sites.csv> <outdir>
import sys, os, numpy as np, pandas as pd, warnings, time
warnings.filterwarnings("ignore")
from herbie import Herbie
sh, ns, sites_csv, outdir = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]
S = pd.read_csv(sites_csv)
hours = pd.date_range("2025-01-01 07:00", "2026-01-01 06:00", freq="h")
hours = [h for i, h in enumerate(hours) if i % ns == sh]
out = os.path.join(outdir, f"hpbl_shard{sh:02d}.csv"); done = set()
if os.path.exists(out): done = set(pd.read_csv(out)["hour_utc"])
idx = None; t0 = time.time()
with open(out, "a") as f:
    if not done: f.write("hour_utc,site,hpbl_m,grid_lat,grid_lon\n")
    for k, h in enumerate(hours):
        hs = h.strftime("%Y-%m-%d %H:%M")
        if hs in done: continue
        try:
            H = Herbie(h, model="hrrr", product="sfc", fxx=0, verbose=False)
            ds = H.xarray(":HPBL:", remove_grib=True)
            if isinstance(ds, list): ds = ds[0]
            v = [x for x in ds.data_vars if x.lower() in ("blh", "hpbl")][0]
            if idx is None:
                la, lo = ds.latitude.values, ds.longitude.values; lo = np.where(lo > 180, lo - 360, lo); idx = []
                for _, r in S.iterrows():
                    j = np.unravel_index(np.argmin((la - r.lat)**2 + ((lo - r.lon)*np.cos(np.radians(r.lat)))**2), la.shape); idx.append((j, la[j], lo[j]))
            a = ds[v].values
            for (_, r), (j, gla, glo) in zip(S.iterrows(), idx): f.write(f"{hs},{r.site},{float(a[j]):.1f},{gla:.4f},{glo:.4f}\n")
        except Exception as e:
            for _, r in S.iterrows(): f.write(f"{hs},{r.site},,,\n")
            print("fail", hs, repr(e)[:120], flush=True)
        f.flush()
        if k % 100 == 0: print(sh, k, len(hours), round(time.time() - t0), flush=True)
