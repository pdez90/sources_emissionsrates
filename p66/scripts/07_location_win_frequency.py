# Bootstrap win frequency per candidate cell (item F, 18 Dec 2026): for each wind source and model, resample days 2000 times
# (seed 20261218, as 06) and record which cell has the largest held-out gain over background; a cell's win frequency is the
# share of draws it wins. Reads results/locmap/<wind>.npz from 05. The Tobit held-out gain maps for the four wind
# sources on one shared colour scale (07b_tobit_maps.R). Output: results/p66_source_location_win_frequency.csv
from pathlib import Path
import numpy as np, pandas as pd, os
HERE=Path(__file__).resolve().parent; OUT=str(HERE.parent/"results")
LM=os.environ.get("P66_LOCMAP","locmap"); SFX=os.environ.get("P66_SUFFIX","")   # 05b: P66_LOCMAP=locmap_multistart P66_SUFFIX=_multistart
RACK=(39.797649,-104.938393); WINDS=["CM8","CM10","CM6","CM6+15"]
def dist_m(la,lo): return np.hypot((la-RACK[0])*111000,(lo-RACK[1])*85400)
rng=np.random.default_rng(20261218); rows=[]; Z={}
for tag in WINDS:
    z=np.load(f"{OUT}/{LM}/{tag}.npz"); assert int(z["done"])==len(z["lats"]); Z[tag]=z
    nd=z["bg_ln"].size; B=rng.integers(0,nd,(2000,nd)); cnt=np.stack([np.bincount(b,minlength=nd) for b in B])
    for mo in ["ln","tb"]:
        L=z[f"ll_{mo}"]-z[f"bg_{mo}"][None,:]; tot=L.sum(1); win=np.bincount(np.argmax(cnt@L.T,axis=1),minlength=len(tot))/len(B)
        for i in range(len(tot)):
            rows.append(dict(wind=tag,model={"ln":"censored lognormal","tb":"Tobit"}[mo],lat=z["lats"][i],lon=z["lons"][i],
                heldout_dLL_vs_background=round(tot[i],1),win_frequency=round(win[i],4),dist_to_plan_rack_m=round(dist_m(z["lats"][i],z["lons"][i]))))
R=pd.DataFrame(rows); R.to_csv(OUT+f"/p66_source_location_win_frequency{SFX}.csv",index=False)
S=R[R.win_frequency>0].sort_values(["wind","model","win_frequency"],ascending=[True,True,False]).groupby(["wind","model"]).head(5)
pd.set_option("display.width",250); print(S.to_string(index=False))
