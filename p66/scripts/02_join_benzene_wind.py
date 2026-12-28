# Extracted verbatim from the analysis notebook (cells run in this order); only file paths were changed.
from pathlib import Path
import numpy as np, pandas as pd, os, time
HERE=Path(__file__).resolve().parent; DATA=str(HERE.parent/"data"); OUT=str(HERE.parent/"results"); os.makedirs(OUT,exist_ok=True)
os.chdir(OUT)
C=DATA

# ---- notebook cell 55
import numpy as np, pandas as pd
P=DATA
b=pd.read_csv(f"{P}/p66_fenceline_5min_valid_2024Q3_2026Q3.csv.gz",parse_dates=["datetime_local"])
b=b[b.compound.str.lower()=="benzene"].copy()
b["det"]=b.conc_ppb_or_NA_if_below_MDL.notna()
print(len(b), b.groupby("path").det.mean().round(4).to_dict())
# DST check on P66 stamps: duplicates on fall-back night?
for d in ["2024-11-03","2025-11-02"]:
    s=b[(b.datetime_local>=d+" 00:30")&(b.datetime_local<d+" 02:30")&(b.path==1)]
    print(d, "rows path1 00:30-02:30:", len(s), "dups:", s.datetime_local.duplicated().sum())
for d in ["2025-03-09"]:
    s=b[(b.datetime_local>=d+" 01:30")&(b.datetime_local<d+" 03:30")&(b.path==1)]
    print(d, "spring rows path1 01:30-03:30:", len(s), sorted(s.datetime_local.dt.hour.unique()))
# wind
w5=pd.read_csv(f"{C}/ccnd_wind5_cm6_cm8_cm10.csv.gz",index_col=0,parse_dates=True)
bad=(w5.index>="2025-01-01")&(w5.index<"2025-04-01")   # Q1 2025 file: hours 06-17 missing, night minutes duplicated -> unusable
w5.loc[bad,:]=np.nan
m=b.merge(w5,left_on="datetime_local",right_index=True,how="left")
print("benzene rows with CM8 wind:", m.CM8_wd.notna().mean().round(3), "period", m.loc[m.CM8_wd.notna(),"datetime_local"].min(), m.loc[m.CM8_wd.notna(),"datetime_local"].max())
m.to_csv(f"{C}/p66_benzene_with_wind.csv.gz",index=False)
