# Extracted verbatim from the analysis notebook (cells run in this order); only file paths were changed.
from pathlib import Path
import numpy as np, pandas as pd, os, time
HERE=Path(__file__).resolve().parent; DATA=str(HERE.parent/"data"); OUT=str(HERE.parent/"results"); os.makedirs(OUT,exist_ok=True)
os.chdir(OUT)
import glob, datetime as dtm
# Input: CCND public quarterly workbooks (CCND Qn YYYY Data*.xlsx) placed in data/ccnd_xlsx/
C=DATA+"/ccnd_xlsx"; SITES=["CM6","CM8","CM10"]

# ---- notebook cell 47
def tod(v):
    if isinstance(v,(dtm.datetime,pd.Timestamp)) and not pd.isna(v): return v.hour*3600+v.minute*60+v.second
    if isinstance(v,dtm.time): return v.hour*3600+v.minute*60+v.second
    return np.nan
def ts(x):
    d=pd.to_datetime(x["Date"],errors="coerce").dt.normalize()
    return d+pd.to_timedelta(x["Time"].map(tod),unit="s")
out=[]
for f in sorted(glob.glob(f"{C}/*.xlsx")):
    t0=time.time(); d={}
    for sh in ["WS","WD"]:
        x=pd.read_excel(f,sheet_name=sh,engine="openpyxl")
        x.index=ts(x); x=x[x.index.notna()]
        x=x[[s for s in SITES if s in x.columns]].apply(pd.to_numeric,errors="coerce")
        x.columns=[f"{c}_{sh}" for c in x.columns]
        d[sh]=x[~x.index.duplicated()]
    m=d["WS"].join(d["WD"],how="outer")
    out.append(m); print(os.path.basename(f), m.index.min(), m.index.max(), len(m), round(time.time()-t0))
w1=pd.concat(out).sort_index(); w1=w1[~w1.index.duplicated()]
w1.to_csv(f"{C}/ccnd_wind1min_cm6_cm8_cm10.csv.gz")
print(len(w1), w1.notna().mean().round(3).to_dict())

# ---- notebook cell 49
q=w1.loc["2024-12-31":"2025-04-01"]
print(q.resample("MS").size().to_dict())
print(q.index.to_series().diff().value_counts().head(5).to_dict())
def vec5(w,site):
    ws=w[f"{site}_WS"]; wd=np.deg2rad(w[f"{site}_WD"]); ok=ws.notna()&wd.notna()
    u=(-ws*np.sin(wd)).where(ok); v=(-ws*np.cos(wd)).where(ok)
    g=pd.DataFrame({"u":u,"v":v,"ws":ws.where(ok),"n":ok.astype(int)}).resample("5min",label="left",closed="left")
    a=g.agg({"u":"mean","v":"mean","ws":"mean","n":"sum"})
    wdr=(np.rad2deg(np.arctan2(-a.u,-a.v))+360)%360
    return pd.DataFrame({f"{site}_ws":a.ws.where(a.n>=3),f"{site}_wd":wdr.where(a.n>=3)})
w5=pd.concat([vec5(w1,s) for s in SITES],axis=1)
w5.to_csv(f"{C}/ccnd_wind5_cm6_cm8_cm10.csv.gz")
print(w5.notna().mean().round(3).to_dict())
for a,b in [("CM8","CM10"),("CM8","CM6"),("CM10","CM6")]:
    ok=(w5[f"{a}_ws"]>1.5)&(w5[f"{b}_ws"]>1.5)
    dd=((w5.loc[ok,f"{a}_wd"]-w5.loc[ok,f"{b}_wd"]+180)%360-180)
    print(a,b,"median dWD",round(dd.median(),1),"median|dWD|",round(dd.abs().median(),1),"n",int(ok.sum()))
