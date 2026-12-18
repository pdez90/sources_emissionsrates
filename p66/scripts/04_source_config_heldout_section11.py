# Extracted verbatim from the analysis notebook (cells run in this order); only file paths were changed.
from pathlib import Path
import numpy as np, pandas as pd, os, time
HERE=Path(__file__).resolve().parent; DATA=str(HERE.parent/"data"); OUT=str(HERE.parent/"results"); os.makedirs(OUT,exist_ok=True)
os.chdir(OUT)
# NOTE: cell 93 also runs an inventory-rate likelihood test whose output is NOT a valid result (degenerate lognormal background); ignore p66_inventory_rate_consistency.csv.
rng=np.random.default_rng(20261218)

# ---- notebook cell 83
import numpy as np, pandas as pd, json
LAT0,LON0=39.7966,-104.9420; KX,KY=85400.0,111000.0
def xy(lat,lon): return (np.asarray(lon)-LON0)*KX, (np.asarray(lat)-LAT0)*KY
paths=pd.read_csv(DATA+"/p66_fenceline_paths.csv")
NP=25
recv={}
for r in paths.itertuples():
    t=np.linspace(0,1,NP); la=r.analyzer_lat+(r.reflector_lat_est-r.analyzer_lat)*t; lo=r.analyzer_lon+(r.reflector_lon_est-r.analyzer_lon)*t
    recv[r.path]=np.c_[xy(la,lo)]
ZR=2.0  # assumed beam height (not published)
tk=pd.read_csv(DATA+"/p66_tanks_individual.csv")
w=tk.benz_PTE_shortton.values; w=w/w.sum()
def grid(lat0,lat1,lon0,lon1,n=6,exclude=None):
    la,lo=np.meshgrid(np.linspace(lat0,lat1,n),np.linspace(lon0,lon1,n)); la,lo=la.ravel(),lo.ravel()
    if exclude is not None: keep=~exclude(la,lo); la,lo=la[keep],lo[keep]
    return la,lo
# NuStar parallelogram (from nustar_sources_for_simulation.csv)
nla,nlo=grid(39.79853,39.79982,-104.94446,-104.94069,6)
inNu=lambda la,lo: (la>=39.79853)&(la<=39.79982)&(lo>=-104.9445)&(lo<=-104.9407)
sla,slo=grid(39.7995,39.8060,-104.9500,-104.9400,7,exclude=inNu)
SRC={
 "tanks":   dict(lat=tk.lat.values,lon=tk.lon.values,wt=w,H=9.1,sy0=tk.diam_m_est.values/4.3,sz0=9.1/2.15),
 "rackNE":  dict(lat=[39.797649],lon=[-104.938393],wt=[1.0],H=2.0,sy0=10.0,sz0=2.0),
 "rackNC":  dict(lat=[39.79712],lon=[-104.94133],wt=[1.0],H=2.0,sy0=10.0,sz0=2.0),
 "additive":dict(lat=[39.79745,39.79745],lon=[-104.94190,-104.94160],wt=[.5,.5],H=4.0,sy0=3.0,sz0=2.0),
 "NuStar":  dict(lat=nla,lon=nlo,wt=np.ones(len(nla))/len(nla),H=9.1,sy0=15.0,sz0=4.2),
 "Suncor":  dict(lat=sla,lon=slo,wt=np.ones(len(sla))/len(sla),H=5.0,sy0=40.0,sz0=2.5),
}
for k,s in SRC.items():
    s["x"],s["y"]=xy(s["lat"],s["lon"]); s["sy0"]=np.broadcast_to(np.asarray(s["sy0"],float),len(s["x"])); s["wt"]=np.asarray(s["wt"],float)
def sig(x,st):
    if st==0: return 0.32*x/np.sqrt(1+0.0004*x), 0.24*x*np.sqrt(1+0.001*x)
    if st==1: return 0.22*x/np.sqrt(1+0.0004*x), 0.20*x
    if st==2: return 0.16*x/np.sqrt(1+0.0004*x), 0.14*x/np.sqrt(1+0.0003*x)
    return 0.11*x/np.sqrt(1+0.0004*x), 0.08*x/np.sqrt(1+0.0015*x)
def foot(src,rec,wd_from,st,H=None,u=1.0):
    """path-average conc (g/m3) per g/s at wind speed u for one wind-from dir (deg)"""
    th=np.deg2rad(wd_from); dx,dy=-np.sin(th),-np.cos(th)   # downwind unit vector
    X=(rec[:,0][:,None]-src["x"][None,:]); Y=(rec[:,1][:,None]-src["y"][None,:])
    xd=X*dx+Y*dy; yc=-X*dy+Y*dx
    out=np.zeros_like(xd); m_=xd>1.0
    xx=np.where(m_,xd,1.0); sy,sz=sig(xx,st)
    sy=np.sqrt(sy**2+src["sy0"][None,:]**2); sz=np.sqrt(sz**2+src["sz0"]**2)
    h=src["H"] if H is None else H
    c=np.exp(-0.5*(yc/sy)**2)/(2*np.pi*sy*sz*u)*(np.exp(-0.5*((ZR-h)/sz)**2)+np.exp(-0.5*((ZR+h)/sz)**2))
    out[m_]=c[m_]
    return (out*src["wt"][None,:]).sum(1).mean()
DIRS=np.arange(0,360,1.0)
G={}
for k,s in SRC.items():
    for p,rec in recv.items():
        for st in range(4):
            G[(k,p,st)]=np.array([foot(s,rec,d,st) for d in DIRS])
# VCU: final buoyant plume rise (Briggs) depends on u; precompute on u grid
g=9.81; Ts=807.; Ta=283.; v=7.25; d=1.66
Fb=g*v*(d/2)**2*(Ts-Ta)/Ts
UGRID=np.array([0.5,0.75,1,1.5,2,3,4,6,8,12.])
vcu=dict(SRC["rackNE"]); vcu["sy0"]=np.array([1.0]); vcu["sz0"]=1.0
GV={}
for p,rec in recv.items():
    for st in range(4):
        arr=np.zeros((len(UGRID),len(DIRS)))
        for iu,u in enumerate(UGRID):
            # distance-dependent transitional rise capped at final rise; use x ~ 150 m typical source-receptor distance
            dh_final=(21.425*Fb**0.75/u) if Fb<55 else (38.71*Fb**0.6/u)
            dh=min(1.6*Fb**(1/3)*150**(2/3)/u, dh_final)
            arr[iu]=np.array([foot(vcu,rec,dd,st,H=37.5+dh,u=u) for dd in DIRS])*u
        GV[(p,st)]=arr
print("Fb",round(Fb,1))
for k in SRC: print(k, {p: float(f"{max(G[(k,p,st)].max() for st in range(4)):.2e}") for p in recv})
print("VCU", {p: float(f"{GV[(p,3)].max():.2e}") for p in recv})
np.savez(OUT+"/p66_footprints.npz", **{f"{k}|{p}|{st}":v for (k,p,st),v in G.items()}, **{f"VCU|{p}|{st}":v for (p,st),v in GV.items()})

# ---- notebook cell 85
from scipy.optimize import minimize
from scipy.special import log_ndtr
from scipy.stats import norm
import time
m=pd.read_csv(DATA+"/p66_benzene_with_wind.csv.gz",parse_dates=["datetime_local"])
m=m[m.mdl_ppb.notna()&(m.mdl_ppb>0)]
UGC=1e6/2.79   # g/m3 -> ppb at Denver (~840 hPa, 10 C)
SOURCES=["tanks","rackNE","rackNC","additive","VCU","NuStar","Suncor"]
def design(site,rot=0.0,wscale=1.0):
    d=m[m[f"{site}_wd"].notna()&m[f"{site}_ws"].notna()].copy()
    wd=((d[f"{site}_wd"].values+rot)%360); ws=np.maximum(d[f"{site}_ws"].values*wscale,0.5)
    hr=d.datetime_local.dt.hour.values; day=(hr>=9)&(hr<17)
    st=np.where(day,np.where(ws<2,0,np.where(ws<5,1,2)),np.where(ws<3,3,2))
    di=np.rint(wd).astype(int)%360; P=d.path.values
    X=np.zeros((len(d),len(SOURCES)))
    for j,k in enumerate(SOURCES):
        for p in range(1,7):
            for s_ in range(4):
                sel=(P==p)&(st==s_)
                if not sel.any(): continue
                if k=="VCU":
                    A=GV[(p,s_)]  # conc*u at UGRID
                    iu=np.clip(np.searchsorted(UGRID,ws[sel]),1,len(UGRID)-1); f=(ws[sel]-UGRID[iu-1])/(UGRID[iu]-UGRID[iu-1])
                    val=(A[iu-1,di[sel]]*(1-f)+A[iu,di[sel]]*f)/ws[sel]
                else:
                    val=G[(k,p,s_)][di[sel]]/ws[sel]
                X[sel,j]=val*UGC
    period=(d.datetime_local>="2025-08-01").values.astype(int)
    grp=(P-1)*2+period
    y=d.conc_ppb_or_NA_if_below_MDL.values; det=~np.isnan(y)
    return dict(X=X,grp=grp,y=np.where(det,y,np.nan),det=det,mdl=d.mdl_ppb.values,day=d.datetime_local.dt.normalize().values,path=P)
def nll(theta,X,grp,ly,det,lmdl,ng):
    k=X.shape[1]; q=np.exp(theta[:k]); b=np.exp(theta[k:k+ng]); s=np.exp(theta[-1])
    mu=np.log(X@q+b[grp]); z=(ly-mu)/s
    ll=np.where(det,norm.logpdf(np.where(det,z,0))-np.log(s),log_ndtr((lmdl-mu)/s))
    return -ll.sum()
def fit(D,cols,idx):
    X=D["X"][idx][:,cols] if len(cols) else np.zeros((idx.sum(),0))
    grp=D["grp"][idx]; det=D["det"][idx]; ly=np.log(np.where(det,D["y"][idx],1.0)); lmdl=np.log(D["mdl"][idx]); ng=12
    th0=np.r_[np.full(len(cols),np.log(1e-3)),np.full(ng,np.log(0.05)),np.log(1.0)]
    r=minimize(nll,th0,args=(X,grp,ly,det,lmdl,ng),method="L-BFGS-B",options=dict(maxiter=500))
    return r.x, r
def score(D,cols,idx,theta):
    X=D["X"][idx][:,cols] if len(cols) else np.zeros((idx.sum(),0))
    grp=D["grp"][idx]; det=D["det"][idx]; ly=np.log(np.where(det,D["y"][idx],1.0)); lmdl=np.log(D["mdl"][idx])
    ll=-nll(theta,X,grp,ly,det,lmdl,12)/idx.sum()
    k=len(cols); mu=np.log(X@np.exp(theta[:k])+np.exp(theta[k:k+12])[grp]); pdet=1-norm.cdf((lmdl-mu)/np.exp(theta[-1]))
    # AUC
    from scipy.stats import rankdata
    r_=rankdata(pdet); n1=det.sum(); n0=len(det)-n1
    auc=(r_[det].sum()-n1*(n1+1)/2)/(n1*n0)
    return ll,auc
t0=time.time(); D8=design("CM8",wscale=1/0.37); print("design",round(time.time()-t0,1),D8["X"].shape, D8["det"].mean().round(4))
allidx=np.ones(len(D8["det"]),bool)
t0=time.time(); th,r=fit(D8,list(range(len(SOURCES))),allidx); print("fit s",round(time.time()-t0,1),r.success,r.message)
print(dict(zip(SOURCES,np.round(np.exp(th[:7]),5))), "sigma",round(np.exp(th[-1]),2))

# ---- notebook cell 87
from scipy.special import ndtr
def prep(D,idx,cols,rng_seed=0,keep=0.25):
    rng_=np.random.default_rng(rng_seed)
    det=D["det"][idx]; sub=det|(rng_.random(det.size)<keep); wt=np.where(det,1.0,1/keep)[sub]
    X=D["X"][idx][:,cols][sub] if len(cols) else np.zeros((sub.sum(),0))
    return dict(X=X,grp=D["grp"][idx][sub],det=det[sub],ly=np.log(np.where(det,D["y"][idx],1.0))[sub],lmdl=np.log(D["mdl"][idx])[sub],w=wt)
def nll_g(theta,P_,ng=12):
    X,grp,det,ly,lmdl,w=P_["X"],P_["grp"],P_["det"],P_["ly"],P_["lmdl"],P_["w"]
    k=X.shape[1]; q=np.exp(theta[:k]); b=np.exp(theta[k:k+ng]); s=np.exp(theta[-1])
    C=X@q+b[grp]; mu=np.log(C)
    z=np.where(det,(ly-mu)/s,(lmdl-mu)/s)
    ll_det=-0.5*z**2-np.log(s)-0.9189385
    ll_cen=log_ndtr(z)
    ll=np.where(det,ll_det,ll_cen)
    # d ll / d mu
    mills=np.exp(norm.logpdf(z)-ll_cen)          # phi/Phi
    dmu=np.where(det,z/s,-mills/s)
    ds=np.where(det,z**2-1,-mills*z)              # d ll / d log s
    g_mu=w*dmu/C
    gq=(X*g_mu[:,None]).sum(0)*q
    gb=np.bincount(grp,weights=g_mu,minlength=ng)*b
    gs=(w*ds).sum()
    return -(w*ll).sum(), -np.r_[gq,gb,gs]
def fit2(P_,ng=12):
    k=P_["X"].shape[1]
    th0=np.r_[np.full(k,np.log(1e-3)),np.full(ng,np.log(0.05)),0.0]
    r=minimize(nll_g,th0,args=(P_,),jac=True,method="L-BFGS-B",bounds=[(-25,3)]*k+[(-12,3)]*ng+[(-3,3)],options=dict(maxiter=2000))
    return r.x,r
def score2(D,idx,cols,theta):
    P_=dict(X=D["X"][idx][:,cols] if len(cols) else np.zeros((idx.sum(),0)),grp=D["grp"][idx],det=D["det"][idx],
            ly=np.log(np.where(D["det"][idx],D["y"][idx],1.0)),lmdl=np.log(D["mdl"][idx]),w=np.ones(idx.sum()))
    f,_=nll_g(theta,P_); k=len(cols)
    mu=np.log(P_["X"]@np.exp(theta[:k])+np.exp(theta[k:k+12])[P_["grp"]]); pdet=1-ndtr((P_["lmdl"]-mu)/np.exp(theta[-1]))
    from scipy.stats import rankdata
    r_=rankdata(pdet); det=P_["det"]; n1=det.sum(); n0=det.size-n1
    return -f/idx.sum(), (r_[det].sum()-n1*(n1+1)/2)/(n1*n0)
# gradient check on small subset
Pt=prep(D8,np.arange(len(D8["det"]))<20000,list(range(7)))
th=np.r_[np.full(7,-6.0),np.full(12,-3.0),0.1]
from scipy.optimize import approx_fprime
f0,g0=nll_g(th,Pt); gn=approx_fprime(th,lambda t: nll_g(t,Pt)[0],1e-6)
print("grad check max rel err", np.max(np.abs(g0-gn)/(np.abs(gn)+1e-3)).round(4))
t0=time.time(); P8=prep(D8,np.ones(len(D8["det"]),bool),list(range(7))); th8,r8=fit2(P8)
print("fit s",round(time.time()-t0,1),r8.success,r8.nit,"n",len(P8["w"]))
print({k:float(f"{v:.3g}") for k,v in zip(SOURCES,np.exp(th8[:7]))},"sigma",round(np.exp(th8[-1]),2))

# ---- notebook cell 89
import itertools, json
S=SOURCES
CONF={"bg_only":[], "tanks":["tanks"], "rackNE":["rackNE"], "rackNC":["rackNC"], "additive":["additive"], "VCU":["VCU"],
 "offsite(NuStar+Suncor)":["NuStar","Suncor"],
 "P66_all(rackNE)":["tanks","rackNE","additive","VCU"], "P66_all(rackNC)":["tanks","rackNC","additive","VCU"],
 "full(rackNE)":["tanks","rackNE","additive","VCU","NuStar","Suncor"], "full(rackNC)":["tanks","rackNC","additive","VCU","NuStar","Suncor"],
 "full(both racks)":S}
for drop in ["tanks","rackNE","additive","VCU","NuStar","Suncor"]:
    CONF[f"full(rackNE)-{drop}"]=[x for x in CONF["full(rackNE)"] if x!=drop]
WIND=[("CM8",0.0,1/0.37),("CM10",0.0,1.0),("CM6",0.0,1.0),("CM6",15.0,1.0)]
rows=[]; QF=[]
for site,rot,wsc in WIND:
    tag=site+("" if rot==0 else f"+{int(rot)}")
    D=design(site,rot,wsc); days=np.unique(D["day"]); rng_=np.random.default_rng(7)
    fold_of=dict(zip(days,rng_.integers(0,5,len(days)))); fold=np.array([fold_of[d] for d in D["day"]])
    for name,cl in CONF.items():
        cols=[S.index(c) for c in cl]; lls=[];aucs=[]
        for f in range(5):
            tr=fold!=f; te=fold==f
            th,_=fit2(prep(D,tr,cols,rng_seed=f))
            ll,auc=score2(D,te,cols,th); lls.append(ll*te.sum()); aucs.append(auc)
        th,_=fit2(prep(D,np.ones(len(fold),bool),cols,rng_seed=99))
        rows.append(dict(wind=tag,config=name,heldout_ll_per_obs=sum(lls)/len(fold),auc=np.mean(aucs),n=len(fold)))
        QF.append(dict(wind=tag,config=name,**{c:float(np.exp(th[i])) for i,c in enumerate(cl)},sigma=float(np.exp(th[-1]))))
    pd.DataFrame(rows).to_csv(OUT+"/p66_cv_rows.csv",index=False)
    pd.DataFrame(QF).to_csv(OUT+"/p66_cv_Q.csv",index=False)
    print(tag,"done",time.strftime("%H:%M:%S"),flush=True)
R=pd.DataFrame(rows)
R["dLL_vs_bg_x1000"]=R.groupby("wind").heldout_ll_per_obs.transform(lambda s: (s-s[R.loc[s.index,"config"]=="bg_only"].iloc[0])*1000)
print(R.pivot(index="config",columns="wind",values="dLL_vs_bg_x1000").round(2).to_string())
print(R.pivot(index="config",columns="wind",values="auc").round(3).to_string())

# ---- notebook cell 91
Q=pd.read_csv(OUT+"/p66_cv_Q.csv")
print(Q[Q.config.isin(["full(rackNE)","rackNE","tanks","offsite(NuStar+Suncor)","full(both racks)"])].round(6).to_string())
def perday_ll(D,idx,cols,th):
    P_=dict(X=D["X"][idx][:,cols] if len(cols) else np.zeros((idx.sum(),0)),grp=D["grp"][idx],det=D["det"][idx],
            ly=np.log(np.where(D["det"][idx],D["y"][idx],1.0)),lmdl=np.log(D["mdl"][idx]),w=np.ones(idx.sum()))
    k=len(cols); q=np.exp(th[:k]); b=np.exp(th[k:k+12]); s=np.exp(th[-1])
    mu=np.log(P_["X"]@q+b[P_["grp"]]); z=np.where(P_["det"],(P_["ly"]-mu)/s,(P_["lmdl"]-mu)/s)
    return np.where(P_["det"],-0.5*z**2-np.log(s)-0.9189385,log_ndtr(z))
out=[]
for site,rot,wsc in WIND:
    tag=site+("" if rot==0 else f"+{int(rot)}")
    D=design(site,rot,wsc); days=np.unique(D["day"]); rng_=np.random.default_rng(7)
    fold_of=dict(zip(days,rng_.integers(0,5,len(days)))); fold=np.array([fold_of[d] for d in D["day"]])
    res={}
    for name in ["bg_only","rackNE","tanks","rackNC","offsite(NuStar+Suncor)","full(rackNE)"]:
        cols=[S.index(c) for c in CONF[name]]; ll=np.zeros(len(fold))
        for f in range(5):
            th,_=fit2(prep(D,fold!=f,cols,rng_seed=f)); te=fold==f; ll[te]=perday_ll(D,te,cols,th)
        res[name]=pd.Series(ll).groupby(D["day"]).sum()
    dd=pd.DataFrame(res); 
    for name in ["rackNE","tanks","rackNC","offsite(NuStar+Suncor)","full(rackNE)"]:
        diff=(dd[name]-dd["bg_only"]).values
        bs=[diff[rng.integers(0,len(diff),len(diff))].sum() for _ in range(2000)]
        out.append(dict(wind=tag,config=name,dLL_total=round(diff.sum(),1),ci95=f"{np.percentile(bs,2.5):.1f} to {np.percentile(bs,97.5):.1f}",
                        frac_days_better=round((diff>0).mean(),3),n_days=len(diff)))
    print(tag,"ok",flush=True)
B=pd.DataFrame(out); print(B.to_string(index=False)); B.to_csv("p66_source_config_heldout_bootstrap.csv",index=False)

# ---- notebook cell 93
def fit_off(P_,off,ng=12):
    k=P_["X"].shape[1]
    def f(th):
        q=np.exp(th[:k]); b=np.exp(th[k:k+ng]); s=np.exp(th[-1])
        X,grp,det,ly,lmdl,w=P_["X"],P_["grp"],P_["det"],P_["ly"],P_["lmdl"],P_["w"]
        C=X@q+off+b[grp]; mu=np.log(C); z=np.where(det,(ly-mu)/s,(lmdl-mu)/s)
        llc=log_ndtr(z); ll=np.where(det,-0.5*z**2-np.log(s)-0.9189385,llc)
        mills=np.exp(norm.logpdf(z)-llc); dmu=np.where(det,z/s,-mills/s); ds=np.where(det,z**2-1,-mills*z); gm=w*dmu/C
        return -(w*ll).sum(), -np.r_[(X*gm[:,None]).sum(0)*q, np.bincount(grp,weights=gm,minlength=ng)*b, (w*ds).sum()]
    th0=np.r_[np.full(k,np.log(1e-3)),np.full(ng,np.log(0.05)),0.0]
    r=minimize(f,th0,jac=True,method="L-BFGS-B",bounds=[(-25,3)]*k+[(-12,3)]*ng+[(-3,3)])
    return r.x,-r.fun
# --- inventory-rate test (full data, weighted subsample), rackNE free
INV={"tanks":0.003283,"NuStar":0.015512,"Suncor":1.58e6/365.25/86400}
inv_rows=[]
for site,rot,wsc in WIND:
    tag=site+("" if rot==0 else f"+{int(rot)}"); D=design(site,rot,wsc); idx=np.ones(len(D["det"]),bool)
    P_=prep(D,idx,[S.index("rackNE")],rng_seed=5)
    rng_=np.random.default_rng(5); sub=D["det"]|(rng_.random(D["det"].size)<0.25)
    base_th,base_ll=fit_off(P_,np.zeros(len(P_["w"])))
    for k_,q_ in INV.items():
        off=D["X"][sub][:,S.index(k_)]*q_
        _,ll=fit_off(P_,off); inv_rows.append(dict(wind=tag,fixed_source=k_,rate_g_s=round(q_,5),dLL_vs_zero=round(ll-base_ll,1)))
    offall=sum(D["X"][sub][:,S.index(k_)]*q_ for k_,q_ in INV.items()); _,ll=fit_off(P_,offall)
    inv_rows.append(dict(wind=tag,fixed_source="all three",rate_g_s=np.nan,dLL_vs_zero=round(ll-base_ll,1)))
    print(tag,flush=True)
IR=pd.DataFrame(inv_rows); print(IR.to_string(index=False)); IR.to_csv("p66_inventory_rate_consistency.csv",index=False)

# ---- notebook cell 101
def prepL(D,idx,cols,rng_seed=0,keep=0.25):
    rng_=np.random.default_rng(rng_seed); det=D["det"][idx]; sub=det|(rng_.random(det.size)<keep)
    return dict(X=(D["X"][idx][:,cols] if len(cols) else np.zeros((idx.sum(),0)))[sub],grp=D["grp"][idx][sub],det=det[sub],
                y=np.where(det,D["y"][idx],0.0)[sub],mdl=D["mdl"][idx][sub],w=np.where(det,1.0,1/keep)[sub])
def tobit(theta,P_,off=None,ng=12):
    X,grp,det,y,mdl,w=P_["X"],P_["grp"],P_["det"],P_["y"],P_["mdl"],P_["w"]
    k=X.shape[1]; q=np.exp(theta[:k]); b=theta[k:k+ng]; ls=theta[k+ng:k+2*ng]; s=np.exp(ls)[grp]
    C=X@q+b[grp]+(0 if off is None else off)
    z=np.where(det,(y-C)/s,(mdl-C)/s)
    llc=log_ndtr(z); ll=np.where(det,-0.5*z**2-np.log(s)-0.9189385,llc)
    mills=np.exp(norm.logpdf(z)-llc)
    dC=np.where(det,z/s,-mills/s)            # d ll / dC
    dls=np.where(det,z**2-1,-mills*z)        # d ll / d log s
    gC=w*dC
    g=np.r_[(X*gC[:,None]).sum(0)*q, np.bincount(grp,weights=gC,minlength=ng), np.bincount(grp,weights=w*dls,minlength=ng)]
    return -(w*ll).sum(), -g
def fitL(P_,off=None,ng=12):
    k=P_["X"].shape[1]; th0=np.r_[np.full(k,np.log(1e-4)),np.zeros(ng),np.full(ng,np.log(0.3))]
    r=minimize(tobit,th0,args=(P_,off),jac=True,method="L-BFGS-B",bounds=[(-25,0)]*k+[(-5,5)]*ng+[(-5,3)]*ng,options=dict(maxiter=3000))
    return r.x,-r.fun,r
Pt=prepL(D,np.arange(len(D["det"]))<20000,[0,1,5])
th=np.r_[np.full(3,-8.),np.zeros(12)-0.2,np.full(12,-1.)]
f0,g0=tobit(th,Pt); gn=approx_fprime(th,lambda t: tobit(t,Pt)[0],1e-6); print("grad rel err",np.max(np.abs(g0-gn)/(np.abs(gn)+1e-3)).round(4))
for cl in [[],["rackNE"],["tanks"],["tanks","rackNE","rackNC","additive","VCU","NuStar","Suncor"]]:
    cols=[S.index(c) for c in cl]; P_=prepL(D,np.ones(len(D["det"]),bool),cols,5)
    th,ll,r=fitL(P_); k=len(cols)
    print(cl, r.success, round(ll,1), {c:f"{np.exp(th[i]):.2e}" for i,c in enumerate(cl)}, "b",np.round(th[k:k+12],2)[:4],"s",np.round(np.exp(th[k+12:]),2)[:4])

# ---- notebook cell 103
def perobs_tobit(D,idx,cols,th):
    P_=dict(X=(D["X"][idx][:,cols] if len(cols) else np.zeros((idx.sum(),0))),grp=D["grp"][idx],det=D["det"][idx],y=np.where(D["det"][idx],D["y"][idx],0.0),mdl=D["mdl"][idx],w=np.ones(idx.sum()))
    k=len(cols); q=np.exp(th[:k]); b=th[k:k+12]; s=np.exp(th[k+12:])[P_["grp"]]
    C=P_["X"]@q+b[P_["grp"]]; z=np.where(P_["det"],(P_["y"]-C)/s,(P_["mdl"]-C)/s)
    return np.where(P_["det"],-0.5*z**2-np.log(s)-0.9189385,log_ndtr(z))
CONF2={"bg_only":[],"tanks":["tanks"],"rackNE":["rackNE"],"rackNC":["rackNC"],"additive":["additive"],"VCU":["VCU"],
       "NuStar":["NuStar"],"Suncor":["Suncor"],"full(rackNE)":["tanks","rackNE","additive","VCU","NuStar","Suncor"],
       "full(rackNE)-rackNE":["tanks","additive","VCU","NuStar","Suncor"]}
outT=[]; QT=[]
for site,rot,wsc in WIND:
    tag=site+("" if rot==0 else f"+{int(rot)}"); D=design(site,rot,wsc); days=np.unique(D["day"]); rng_=np.random.default_rng(7)
    fold_of=dict(zip(days,rng_.integers(0,5,len(days)))); fold=np.array([fold_of[d] for d in D["day"]])
    res={}
    for name,cl in CONF2.items():
        cols=[S.index(c) for c in cl]; ll=np.zeros(len(fold))
        for f in range(5):
            th,_,_=fitL(prepL(D,fold!=f,cols,f)); te=fold==f; ll[te]=perobs_tobit(D,te,cols,th)
        res[name]=pd.Series(ll).groupby(D["day"]).sum()
        th,_,_=fitL(prepL(D,np.ones(len(fold),bool),cols,99)); QT.append(dict(wind=tag,config=name,**{c:float(np.exp(th[i])) for i,c in enumerate(cl)}))
    dd=pd.DataFrame(res)
    for name in CONF2:
        if name=="bg_only": continue
        ref="full(rackNE)" if name=="full(rackNE)-rackNE" else "bg_only"
        diff=(dd[name]-dd[ref]).values; bs=[diff[rng.integers(0,len(diff),len(diff))].sum() for _ in range(2000)]
        outT.append(dict(model="Tobit",wind=tag,config=name,vs=ref,dLL_heldout=round(diff.sum(),1),ci95=f"{np.percentile(bs,2.5):.1f} to {np.percentile(bs,97.5):.1f}",frac_days_better=round((diff>0).mean(),3)))
    print(tag,time.strftime("%H:%M:%S"),flush=True)
BT=pd.DataFrame(outT); print(BT.to_string(index=False)); BT.to_csv("p66_source_config_heldout_tobit.csv",index=False)
pd.DataFrame(QT).to_csv("p66_source_config_rates_tobit.csv",index=False)

# ---- notebook cell 105
INV2={"tanks (TRI 2025)":("tanks",0.003283),"rack leaks (TRI 2025)":("rackNE",0.000167),"VCU (TRI 2025 stack)":("VCU",0.0046),
      "NuStar (NEI 2020)":("NuStar",0.015512),"Suncor (TRI 2025)":("Suncor",1.58e6/365.25/86400)}
chk=[]
for site,rot,wsc in WIND:
    tag=site+("" if rot==0 else f"+{int(rot)}"); D=design(site,rot,wsc)
    for lab,(k_,q_) in INV2.items():
        C=D["X"][:,S.index(k_)]*q_
        for p in range(1,7):
            sel=D["path"]==p; hit=sel&(C>D["mdl"])
            chk.append(dict(wind=tag,source=lab,path=p,pct_time_pred_above_MDL=round(100*hit.sum()/sel.sum(),2),
                            obs_det_pct_when_pred_above=round(100*D["det"][hit].mean(),1) if hit.sum()>50 else np.nan,
                            obs_det_pct_all=round(100*D["det"][sel].mean(),2), n_pred_above=int(hit.sum())))
CK=pd.DataFrame(chk); CK.to_csv("p66_inventory_detection_check.csv",index=False)
print(CK[CK.wind.isin(["CM8","CM6+15"])].pivot_table(index=["source","path"],columns="wind",values=["pct_time_pred_above_MDL","obs_det_pct_when_pred_above"]).round(1).to_string())
