# Usage: python 05_location_map_heldout_job.py CM8   (repeat for CM10, CM6, CM6+15; ~30 min each)
import numpy as np, pandas as pd, sys, time, os
from scipy.optimize import minimize
from scipy.special import log_ndtr
from scipy.stats import norm
from pathlib import Path
HERE=Path(__file__).resolve().parent; DATA=str(HERE.parent/"data"); OUT=str(HERE.parent/"results"); os.makedirs(OUT+"/locmap",exist_ok=True)
m=pd.read_csv(DATA+"/p66_benzene_with_wind.csv.gz",parse_dates=["datetime_local"])
m=m[m.mdl_ppb.notna()&(m.mdl_ppb>0)].reset_index(drop=True)
UGC=1e6/2.79; LAT0,LON0=39.7966,-104.9420; KX,KY=85400.0,111000.0; ZR=2.0; DIRS=np.arange(0,360,1.0)
paths=pd.read_csv(DATA+"/p66_fenceline_paths.csv")
def xy(lat,lon): return (np.asarray(lon)-LON0)*KX, (np.asarray(lat)-LAT0)*KY

def sig(x,st):
    if st==0: return 0.32*x/np.sqrt(1+0.0004*x), 0.24*x*np.sqrt(1+0.001*x)
    if st==1: return 0.22*x/np.sqrt(1+0.0004*x), 0.20*x
    if st==2: return 0.16*x/np.sqrt(1+0.0004*x), 0.14*x/np.sqrt(1+0.0003*x)
    return 0.11*x/np.sqrt(1+0.0004*x), 0.08*x/np.sqrt(1+0.0015*x)

def foot_pt(x0,y0,rec,st,H=2.0,sy0=10.0,sz0=2.0):
    """vectorised over all 360 wind-from directions: path-mean conc per g/s at u=1"""
    th=np.deg2rad(DIRS)[:,None]; dx,dy=-np.sin(th),-np.cos(th)
    X=rec[:,0][None,:]-x0; Y=rec[:,1][None,:]-y0
    xd=X*dx+Y*dy; yc=-X*dy+Y*dx; ok=xd>1.0; xx=np.where(ok,xd,1.0)
    sy,sz=sig(xx,st); sy=np.sqrt(sy**2+sy0**2); sz=np.sqrt(sz**2+sz0**2)
    c=np.exp(-0.5*(yc/sy)**2)/(2*np.pi*sy*sz)*(np.exp(-0.5*((ZR-H)/sz)**2)+np.exp(-0.5*((ZR+H)/sz)**2))
    return np.where(ok,c,0).mean(1)

def met(site,rot,wsc):
    d=m[m[f"{site}_wd"].notna()&m[f"{site}_ws"].notna()]
    wd=((d[f"{site}_wd"].values+rot)%360); ws=np.maximum(d[f"{site}_ws"].values*wsc,0.5)
    hr=d.datetime_local.dt.hour.values; dayf=(hr>=9)&(hr<17)
    st=np.where(dayf,np.where(ws<2,0,np.where(ws<5,1,2)),np.where(ws<3,3,2))
    P=d.path.values; grp=(P-1)*2+(d.datetime_local>="2025-08-01").values.astype(int)
    y=d.conc_ppb_or_NA_if_below_MDL.values; det=~np.isnan(y)
    return dict(di=np.rint(wd).astype(int)%360,ws=ws,st=st,P=P,grp=grp,y=np.where(det,y,np.nan),det=det,mdl=d.mdl_ppb.values,day=d.datetime_local.dt.normalize().values)

def xcol(M,G6):
    x=np.zeros(len(M["P"]))
    for p in range(1,7):
        for s_ in range(4):
            sel=(M["P"]==p)&(M["st"]==s_)
            if sel.any(): x[sel]=G6[(p,s_)][M["di"][sel]]/M["ws"][sel]*UGC
    return x

def nll_ln(th,P_,ng=12):
    X,grp,det,ly,lmdl,w=P_["X"],P_["grp"],P_["det"],P_["ly"],P_["lmdl"],P_["w"]
    k=X.shape[1]; q=np.exp(th[:k]); b=np.exp(th[k:k+ng]); s=np.exp(th[-1])
    C=X@q+b[grp]; mu=np.log(C); z=np.where(det,(ly-mu)/s,(lmdl-mu)/s)
    llc=log_ndtr(z); ll=np.where(det,-0.5*z**2-np.log(s)-0.9189385,llc)
    mills=np.exp(norm.logpdf(z)-llc); dmu=np.where(det,z/s,-mills/s); ds=np.where(det,z**2-1,-mills*z); gm=w*dmu/C
    return -(w*ll).sum(), -np.r_[(X*gm[:,None]).sum(0)*q, np.bincount(grp,weights=gm,minlength=ng)*b, (w*ds).sum()]

def ll_ln(th,P_,ng=12):
    X,grp,det,ly,lmdl=P_["X"],P_["grp"],P_["det"],P_["ly"],P_["lmdl"]; k=X.shape[1]
    C=X@np.exp(th[:k])+np.exp(th[k:k+ng])[grp]; mu=np.log(C); s=np.exp(th[-1]); z=np.where(det,(ly-mu)/s,(lmdl-mu)/s)
    return np.where(det,-0.5*z**2-np.log(s)-0.9189385,log_ndtr(z))

def nll_tb(th,P_,ng=12):
    X,grp,det,y,mdl,w=P_["X"],P_["grp"],P_["det"],P_["y0"],P_["mdl"],P_["w"]
    k=X.shape[1]; q=np.exp(th[:k]); b=th[k:k+ng]; s=np.exp(th[k+ng:k+2*ng])[grp]
    C=X@q+b[grp]; z=np.where(det,(y-C)/s,(mdl-C)/s); llc=log_ndtr(z); ll=np.where(det,-0.5*z**2-np.log(s)-0.9189385,llc)
    mills=np.exp(norm.logpdf(z)-llc); gC=w*np.where(det,z/s,-mills/s); dls=np.where(det,z**2-1,-mills*z)
    return -(w*ll).sum(), -np.r_[(X*gC[:,None]).sum(0)*q, np.bincount(grp,weights=gC,minlength=ng), np.bincount(grp,weights=w*dls,minlength=ng)]

def ll_tb(th,P_,ng=12):
    X,grp,det,y,mdl=P_["X"],P_["grp"],P_["det"],P_["y0"],P_["mdl"]; k=X.shape[1]
    C=X@np.exp(th[:k])+th[k:k+ng][grp]; s=np.exp(th[k+ng:k+2*ng])[grp]; z=np.where(det,(y-C)/s,(mdl-C)/s)
    return np.where(det,-0.5*z**2-np.log(s)-0.9189385,log_ndtr(z))

def mk(M,idx,x,sub=None,keep=0.25,seed=0):
    det=M["det"][idx]
    if sub is None: sub=np.ones(det.size,bool); w=np.ones(det.size)
    else:
        rng_=np.random.default_rng(seed); sub=det|(rng_.random(det.size)<keep); w=np.where(det,1.0,1/keep)
    X=(x[idx][:,None] if x is not None else np.zeros((idx.sum(),0)))[sub]
    return dict(X=X,grp=M["grp"][idx][sub],det=det[sub],ly=np.log(np.where(det,M["y"][idx],1.0))[sub],lmdl=np.log(M["mdl"][idx])[sub],
                y0=np.where(det,M["y"][idx],0.0)[sub],mdl=M["mdl"][idx][sub],w=w[sub])

def fit(model,P_,th0=None):
    k=P_["X"].shape[1]
    if model=="ln":
        th0=np.r_[np.full(k,np.log(1e-4)),np.full(12,np.log(0.05)),0.0] if th0 is None else th0
        b=[(-25,3)]*k+[(-12,3)]*12+[(-3,3)]; f=nll_ln
    else:
        th0=np.r_[np.full(k,np.log(1e-4)),np.zeros(12),np.full(12,np.log(0.3))] if th0 is None else th0
        b=[(-25,0)]*k+[(-5,5)]*12+[(-5,3)]*12; f=nll_tb
    r=minimize(f,th0,args=(P_,),jac=True,method="L-BFGS-B",bounds=b,options=dict(maxiter=3000)); return r.x

recv={}
for r in paths.itertuples():
    t=np.linspace(0,1,25); la=r.analyzer_lat+(r.reflector_lat_est-r.analyzer_lat)*t; lo=r.analyzer_lon+(r.reflector_lon_est-r.analyzer_lon)*t
    recv[r.path]=np.c_[xy(la,lo)]
WIND={"CM8":("CM8",0.0,1/0.37),"CM10":("CM10",0.0,1.0),"CM6":("CM6",0.0,1.0),"CM6+15":("CM6",15.0,1.0)}
tag=sys.argv[1]; M=met(*WIND[tag])
days=np.unique(M["day"]); rng_=np.random.default_rng(7); fold_of=dict(zip(days,rng_.integers(0,5,len(days)))); fold=np.array([fold_of[d] for d in M["day"]])
dayidx=np.searchsorted(days,M["day"])
LATS=np.round(np.arange(39.7950,39.80001,0.0005),5); LONS=np.round(np.arange(-104.9465,-104.93599,0.0007),5)
cells=[(a,b) for a in LATS for b in LONS]
out=OUT+f"/locmap/{tag}.npz"
def heldout(x,model,warm):
    ll=np.zeros(len(fold)); qs=[]
    for f in range(5):
        P_=mk(M,fold!=f,x,sub=True,seed=f)
        th=fit(model,P_,None if x is None else np.r_[np.log(1e-4),warm[f]])
        te=fold==f; Pt=mk(M,te,x); ll[te]=(ll_ln if model=="ln" else ll_tb)(th,Pt)
        if x is not None: qs.append(np.exp(th[0]))
        else: warm[f]=th
    return np.bincount(dayidx,weights=ll,minlength=len(days)), (np.mean(qs) if qs else np.nan)
warm={"ln":{},"tb":{}}
bg={mo:heldout(None,mo,warm[mo])[0] for mo in ["ln","tb"]}
D={mo:np.zeros((len(cells),len(days))) for mo in ["ln","tb"]}; Q={mo:np.zeros(len(cells)) for mo in ["ln","tb"]}
t0=time.time()
for i,(la,lo) in enumerate(cells):
    x0,y0=[float(v) for v in xy(la,lo)]
    G6={(p,s):foot_pt(x0,y0,recv[p],s) for p in recv for s in range(4)}
    x=xcol(M,G6)
    for mo in ["ln","tb"]:
        D[mo][i],Q[mo][i]=heldout(x,mo,warm[mo])
    if i%20==0:
        print(tag,i,round(time.time()-t0),flush=True)
        np.savez(out,lats=np.array([c[0] for c in cells]),lons=np.array([c[1] for c in cells]),done=i+1,bg_ln=bg["ln"],bg_tb=bg["tb"],ll_ln=D["ln"],ll_tb=D["tb"],q_ln=Q["ln"],q_tb=Q["tb"],days=days.astype("datetime64[D]").astype(str))
np.savez(out,lats=np.array([c[0] for c in cells]),lons=np.array([c[1] for c in cells]),done=len(cells),bg_ln=bg["ln"],bg_tb=bg["tb"],ll_ln=D["ln"],ll_tb=D["tb"],q_ln=Q["ln"],q_tb=Q["tb"],days=days.astype("datetime64[D]").astype(str))
print(tag,"done",round(time.time()-t0),flush=True)
