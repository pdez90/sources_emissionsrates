# Summarise the four runs of 05_location_map_heldout_job.py: held-out gain per cell, best cell, cells indistinguishable from best (day bootstrap).
from pathlib import Path
import numpy as np, pandas as pd, os
HERE=Path(__file__).resolve().parent; OUT=str(HERE.parent/"results")
LM=os.environ.get("P66_LOCMAP","locmap"); SFX=os.environ.get("P66_SUFFIX","")   # 05b: P66_LOCMAP=locmap_multistart P66_SUFFIX=_multistart
RACK=(39.797649,-104.938393)
def dist_m(la,lo,la0=RACK[0],lo0=RACK[1]): return np.hypot((la-la0)*111000,(lo-lo0)*85400)
rows=[]; summ=[]
rngb=np.random.default_rng(20261218)
for tag in ["CM8","CM10","CM6","CM6+15"]:
    z=np.load(f"{OUT}/{LM}/{tag}.npz"); assert int(z["done"])==len(z["lats"])
    nd=z["bg_ln"].size; B=rngb.integers(0,nd,(2000,nd))
    cnt=np.stack([np.bincount(b,minlength=nd) for b in B])   # bootstrap day counts
    for mo in ["ln","tb"]:
        L=z[f"ll_{mo}"]-z[f"bg_{mo}"][None,:]            # per cell x day held-out gain over background
        tot=L.sum(1); ib=int(np.argmax(tot))
        bs_best=cnt@L[ib]                                  # bootstrap of best cell's gain
        diff=L[ib][None,:]-L                               # best minus each cell, per day
        bsd=cnt@diff.T                                     # 2000 x cells
        lo_=np.percentile(bsd,2.5,axis=0)
        indist=lo_<=0                                      # 95% CI of (best - cell) includes 0
        beats_bg=np.percentile(cnt@L.T,2.5,axis=0)>0
        for i in range(len(tot)):
            rows.append(dict(wind=tag,model={"ln":"censored lognormal","tb":"Tobit"}[mo],lat=z["lats"][i],lon=z["lons"][i],
                             heldout_dLL_vs_background=round(tot[i],1),beats_background_95=bool(beats_bg[i]),
                             indistinguishable_from_best_95=bool(indist[i]),q_g_s_mean_folds=z[f"q_{mo}"][i],dist_to_plan_rack_m=round(dist_m(z["lats"][i],z["lons"][i]))))
        d_ind=dist_m(z["lats"][indist],z["lons"][indist])
        summ.append(dict(wind=tag,model={"ln":"censored lognormal","tb":"Tobit"}[mo],best_lat=z["lats"][ib],best_lon=z["lons"][ib],
             best_dLL=round(tot[ib],1),best_ci95=f"{np.percentile(bs_best,2.5):.1f} to {np.percentile(bs_best,97.5):.1f}",
             best_dist_to_rack_m=round(dist_m(z["lats"][ib],z["lons"][ib])),n_cells=len(tot),n_beat_background=int(beats_bg.sum()),
             n_indistinguishable=int(indist.sum()),indist_dist_to_rack_m=f"{d_ind.min():.0f}-{d_ind.max():.0f}",
             rack_cell_indistinguishable=bool(indist[np.argmin(dist_m(z["lats"],z["lons"]))]),n_days=nd))
R=pd.DataFrame(rows); Sm=pd.DataFrame(summ)
R.to_csv(OUT+f"/p66_source_location_heldout_map{SFX}.csv",index=False); Sm.to_csv(OUT+f"/p66_source_location_heldout_summary{SFX}.csv",index=False)
pd.set_option("display.width",250); print(Sm.to_string(index=False))
