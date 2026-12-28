# Extracted verbatim from the analysis notebook (cells run in this order); only file paths were changed.
from pathlib import Path
import numpy as np, pandas as pd, os, time
HERE=Path(__file__).resolve().parent; DATA=str(HERE.parent/"data"); OUT=str(HERE.parent/"results"); os.makedirs(OUT,exist_ok=True)
os.chdir(OUT)
P=DATA
m=pd.read_csv(DATA+"/p66_benzene_with_wind.csv.gz",parse_dates=["datetime_local"])
w5=pd.read_csv(DATA+"/ccnd_wind5_cm6_cm8_cm10.csv.gz",index_col=0,parse_dates=True)

# ---- notebook cell 57
paths=pd.read_csv(f"{P}/p66_fenceline_paths.csv")
paths["mlat"]=(paths.analyzer_lat+paths.reflector_lat_est)/2; paths["mlon"]=(paths.analyzer_lon+paths.reflector_lon_est)/2
SRC={"P66 tanks":(39.7964,-104.9431),"P66 rack/VCU":(39.797649,-104.938393),"NuStar":(39.799177,-104.942325),
     "Suncor (model pt)":(39.803333,-104.945556),"Colorado Asphalt":(39.7979,-104.9408)}
def brg(lat0,lon0,lat1,lon1):
    dx=(lon1-lon0)*85400; dy=(lat1-lat0)*111000
    return (np.degrees(np.arctan2(dx,dy))+360)%360, np.hypot(dx,dy)
rows=[]
for _,p in paths.iterrows():
    for k,(la,lo) in SRC.items():
        bb,dd=brg(p.mlat,p.mlon,la,lo); rows.append(dict(path=p.path,source=k,bearing_deg=round(bb),dist_m=round(dd)))
geo=pd.DataFrame(rows); print(geo.pivot(index="path",columns="source",values="bearing_deg").to_string())
print(geo.pivot(index="path",columns="source",values="dist_m").to_string())
mm=m[m.CM8_wd.notna()&(m.CM8_ws>=0.5)].copy()
mm["sector"]=(((mm.CM8_wd+15)%360)//30*30).astype(int)
tab=mm.groupby(["path","sector"]).agg(n=("det","size"),det_pct=("det","mean")).reset_index()
tab["det_pct"]=(100*tab.det_pct).round(1)
print(tab.pivot(index="sector",columns="path",values="det_pct").to_string())
print("calm (<0.5 m/s) share:", round((m.CM8_wd.notna()&(m.CM8_ws<0.5)).sum()/m.CM8_wd.notna().sum(),3))
calm=m[m.CM8_wd.notna()&(m.CM8_ws<0.5)].groupby("path").det.mean().mul(100).round(1); print("calm det%",calm.to_dict())
print("all-wind det% by path", mm.groupby("path").det.mean().mul(100).round(1).to_dict())
print("sector freq %", (mm[mm.path==6].sector.value_counts(normalize=True).sort_index()*100).round(1).to_dict())

# ---- notebook cell 59
def sect_table(df,site,wsmin=0.5):
    d=df[df[f"{site}_wd"].notna()&(df[f"{site}_ws"]>=wsmin)].copy()
    d["sector"]=(((d[f"{site}_wd"]+15)%360)//30*30).astype(int)
    t=d.groupby(["path","sector"]).det.agg(["size","mean"]).reset_index()
    t["det_pct"]=100*t["mean"]; return t
def peaks(t):
    out={}
    for p,g in t[t["size"]>=300].groupby("path"):
        g=g.sort_values("det_pct",ascending=False); out[p]=f"{g.sector.iloc[0]}° ({g.det_pct.iloc[0]:.1f}%) / min {g.det_pct.min():.1f}%"
    return out
for site in ["CM8","CM10","CM6"]:
    print(site, peaks(sect_table(m,site)))
pre=m[m.datetime_local<"2025-08-01"]; post=m[m.datetime_local>="2025-08-01"]
print("CM8 pre-Aug-2025", peaks(sect_table(pre,"CM8")))
print("CM8 post-Aug-2025", peaks(sect_table(post,"CM8")))
hr=m.datetime_local.dt.hour
print("CM8 night 20-06", peaks(sect_table(m[(hr>=20)|(hr<6)],"CM8")))
print("CM8 day 09-17", peaks(sect_table(m[(hr>=9)&(hr<17)],"CM8")))
print("CM8 ws>=2", peaks(sect_table(m,"CM8",2.0)))
# full table for CM6 and CM10 path 4-6
for site in ["CM10","CM6"]:
    t=sect_table(m,site); print(site); print(t.pivot(index="sector",columns="path",values="det_pct").round(1).to_string())

# ---- notebook cell 65
import numpy as np, pandas as pd
if "m" not in globals():
    m=pd.read_csv(DATA+"/p66_benzene_with_wind.csv.gz",parse_dates=["datetime_local"])
geo=pd.read_csv(DATA+"/p66_path_source_bearings.csv")
def angdiff(a,b): return np.abs((a-b+180)%360-180)
rng=np.random.default_rng(20261218)
res=[]
for site in ["CM8","CM10","CM6"]:
    d=m[m[f"{site}_wd"].notna()&(m[f"{site}_ws"]>=0.5)].copy()
    d["day"]=d.datetime_local.dt.normalize()
    for p in [4,5,6]:
        g=geo[geo.path==p].set_index("source").bearing_deg
        dp=d[d.path==p]
        onsite=angdiff(dp[f"{site}_wd"],g["P66 rack/VCU"])<=30
        offsite=(angdiff(dp[f"{site}_wd"],g["Suncor (model pt)"])<=30)|(angdiff(dp[f"{site}_wd"],g["NuStar"])<=30)
        offsite=offsite&~onsite
        days=dp.day.unique()
        agg=pd.DataFrame({"day":dp.day,"on_n":onsite,"on_d":onsite&dp.det,"off_n":offsite,"off_d":offsite&dp.det}).groupby("day").sum()
        def stat(a): return pd.Series({"on":a.on_d.sum()/a.on_n.sum()*100,"off":a.off_d.sum()/a.off_n.sum()*100})
        s=stat(agg); bs=[]
        for _ in range(1000):
            bs.append(stat(agg.iloc[rng.integers(0,len(agg),len(agg))]))
        bs=pd.DataFrame(bs); ratio=bs.on/bs.off
        res.append(dict(wind=site,path=p,n_days=len(agg),n_on=int(agg.on_n.sum()),n_off=int(agg.off_n.sum()),
            det_onsite_pct=round(s.on,1),onsite_ci=f"{bs.on.quantile(.025):.1f}-{bs.on.quantile(.975):.1f}",
            det_offsite_pct=round(s.off,1),offsite_ci=f"{bs.off.quantile(.025):.1f}-{bs.off.quantile(.975):.1f}",
            ratio=round(s.on/s.off,2),ratio_ci=f"{ratio.quantile(.025):.2f}-{ratio.quantile(.975):.2f}"))
r=pd.DataFrame(res); print(r.to_string(index=False))
r.to_csv("p66_onsite_vs_offsite_sector_detection.csv",index=False)

# ---- notebook cell 75
def lobe_mean(wd,lo=135,hi=270):
    x=wd[(wd>=lo)&(wd<=hi)]; r=np.deg2rad(x); return (np.degrees(np.arctan2(np.sin(r).mean(),np.cos(r).mean()))+360)%360
for a,b in [("2024-10-01","2024-12-31"),("2025-07-01","2025-09-30"),("2025-10-01","2025-12-31")]:
    q=w5.loc[a:b]; print(a,{s:round(lobe_mean(q[f"{s}_wd"].dropna()),1) for s in ["CM6","CM8","CM10"]})
res=[]
for rot in [0,15,22.5]:
    d=m[m["CM6_wd"].notna()&(m["CM6_ws"]>=0.5)].copy(); d["wd"]=(d.CM6_wd+rot)%360; d["day"]=d.datetime_local.dt.normalize()
    for p in [3,4,5,6,1]:
        g=geo[geo.path==p].set_index("source").bearing_deg; dp=d[d.path==p]
        on=angdiff(dp.wd,g["P66 rack/VCU"])<=30
        off=((angdiff(dp.wd,g["Suncor (model pt)"])<=30)|(angdiff(dp.wd,g["NuStar"])<=30))&~on
        tank=angdiff(dp.wd,g["P66 tanks"])<=30
        agg=pd.DataFrame({"day":dp.day,"on_n":on,"on_d":on&dp.det,"off_n":off,"off_d":off&dp.det,"t_n":tank,"t_d":tank&dp.det}).groupby("day").sum()
        st=lambda a: (a.on_d.sum()/a.on_n.sum()*100, a.off_d.sum()/a.off_n.sum()*100, a.t_d.sum()/a.t_n.sum()*100)
        s=st(agg); bs=np.array([st(agg.iloc[rng.integers(0,len(agg),len(agg))]) for _ in range(500)])
        res.append(dict(rot=rot,path=p,rack=round(s[0],1),rack_ci=f"{np.percentile(bs[:,0],2.5):.1f}-{np.percentile(bs[:,0],97.5):.1f}",
                        tanks=round(s[2],1),off_NuStar_Suncor=round(s[1],1),off_ci=f"{np.percentile(bs[:,1],2.5):.1f}-{np.percentile(bs[:,1],97.5):.1f}",
                        ratio_rack_off=round(s[0]/s[1],2),ratio_ci=f"{np.percentile(bs[:,0]/bs[:,1],2.5):.2f}-{np.percentile(bs[:,0]/bs[:,1],97.5):.2f}"))
r6=pd.DataFrame(res); print(r6.to_string(index=False))
t6=sect_table(m.assign(CM6r_wd=(m.CM6_wd+15)%360,CM6r_ws=m.CM6_ws),"CM6r")
print(t6.pivot(index="sector",columns="path",values="det_pct").round(1).to_string())

# ---- notebook cell 77
tanks=pd.read_csv(DATA+"/p66_tanks_individual.csv")
paths=pd.read_csv(DATA+"/p66_fenceline_paths.csv")
paths["mlat"]=(paths.analyzer_lat+paths.reflector_lat_est)/2; paths["mlon"]=(paths.analyzer_lon+paths.reflector_lon_est)/2
res=[]
for site,rot in [("CM8",0),("CM10",0),("CM6",0),("CM6",15)]:
    d=m[m[f"{site}_wd"].notna()&(m[f"{site}_ws"]>=0.5)].copy(); d["wd"]=(d[f"{site}_wd"]+rot)%360; d["day"]=d.datetime_local.dt.normalize()
    for p in [1,3,4,5,6]:
        g=geo[geo.path==p].set_index("source").bearing_deg; dp=d[d.path==p]
        off=(angdiff(dp.wd,g["Suncor (model pt)"])<=30)|(angdiff(dp.wd,g["NuStar"])<=30)
        pr=paths[paths.path==p].iloc[0]
        tb=[brg(pr.mlat,pr.mlon,r.lat,r.lon)[0] for r in tanks.itertuples()]+[g["P66 rack/VCU"]]
        on=np.zeros(len(dp),bool)
        for bb in tb: on|=angdiff(dp.wd.values,bb)<=15
        on&=~off.values
        agg=pd.DataFrame({"day":dp.day,"on_n":on,"on_d":on&dp.det.values,"off_n":off,"off_d":off&dp.det}).groupby("day").sum()
        st=lambda a: (a.on_d.sum()/a.on_n.sum()*100, a.off_d.sum()/a.off_n.sum()*100)
        s=st(agg); bs=np.array([st(agg.iloc[rng.integers(0,len(agg),len(agg))]) for _ in range(500)])
        q=lambda v: f"{np.percentile(v,2.5):.1f}-{np.percentile(v,97.5):.1f}"
        res.append(dict(wind=site+("" if rot==0 else f"+{rot}°"),path=p,det_wind_from_P66_pct=round(s[0],1),ci_P66=q(bs[:,0]),
                        det_wind_from_NuStar_Suncor_pct=round(s[1],1),ci_off=q(bs[:,1]),ratio=round(s[0]/s[1],2),
                        ratio_ci=f"{np.percentile(bs[:,0]/bs[:,1],2.5):.2f}-{np.percentile(bs[:,0]/bs[:,1],97.5):.2f}",
                        n_P66=int(agg.on_n.sum()),n_off=int(agg.off_n.sum()),n_days=len(agg)))
R=pd.DataFrame(res); print(R.to_string(index=False))
R.to_csv("p66_onsite_vs_offsite_sector_detection.csv",index=False)
