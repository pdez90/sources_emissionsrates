# Usage: python 05b_location_map_multistart.py CM8   (repeat for CM10, CM6, CM6+15)
# Section 12 location map, Tobit only, with the optimizer-start check of 04b (18 Dec 2026): every Tobit fit of script 05
# (background and each candidate cell, each of 5 day folds) is run from five starts and the start with the lowest training
# objective is kept. Starts: s0 = script 05's own start (log q 1e-4, warm background from the best-of-starts background fit, so it can differ slightly from 05 where a background fold chose another start), s1/s2 = log q
# 1e-6 / 1e-2 (same background), s3/s4 = s0 jittered N(0, 0.5) (seeds 1, 2), clipped to the bounds. Folds, subsamples and
# footprints are those of script 05 (its code is executed up to the run loop). The censored-lognormal arrays are copied
# from results/locmap/<WIND>.npz (that model was stable). Output: results/locmap_multistart/<WIND>.npz with the keys of 05
# plus the per-start Tobit held-out arrays (ll_tb_s0..s4, bg_tb_s0..s4) and the chosen start per cell and fold.
import sys, numpy as np, time, os
from pathlib import Path
from scipy.optimize import minimize
HERE = Path(__file__).resolve().parent
src = open(HERE / "05_location_map_heldout_job.py").read()
exec(src[:src.index('cells=[(a,b) for a in LATS for b in LONS]')] + 'cells=[(a,b) for a in LATS for b in LONS]\n')
OUT2 = OUT + "/locmap_multistart"; os.makedirs(OUT2, exist_ok=True)
LB = lambda k: np.array([-25.0] * k + [-5.0] * 12 + [-5.0] * 12); UB = lambda k: np.array([0.0] * k + [5.0] * 12 + [3.0] * 12)
def fit_tb(P_, th0):
    k = P_["X"].shape[1]; b = list(zip(LB(k), UB(k)))
    r = minimize(nll_tb, th0, args=(P_,), jac=True, method="L-BFGS-B", bounds=b, options=dict(maxiter=3000))
    return r.x, r.fun
def starts(th0, k):
    S_ = [th0.copy()]
    for lq in (np.log(1e-6), np.log(1e-2)):
        t = th0.copy(); t[:k] = lq; S_.append(t)
    for sd in (1, 2):
        t = th0 + np.random.default_rng(sd).normal(0, 0.5, th0.size); S_.append(np.clip(t, LB(k), UB(k)))
    return S_
NS = 5
def heldout_ms(x, warm):
    ll = np.zeros((NS + 1, len(fold))); ch = np.zeros(5, int); qs = []
    for f in range(5):
        P_ = mk(M, fold != f, x, sub=True, seed=f); k = P_["X"].shape[1]
        th0 = np.r_[np.full(k, np.log(1e-4)), np.zeros(12), np.full(12, np.log(0.3))] if x is None else np.r_[np.log(1e-4), warm[f]]
        fits = [fit_tb(P_, s) for s in starts(th0, k)]; j = int(np.argmin([o for _, o in fits])); ch[f] = j
        te = fold == f; Pt = mk(M, te, x)
        for s in range(NS): ll[s, te] = ll_tb(fits[s][0], Pt)
        ll[NS, te] = ll_tb(fits[j][0], Pt)
        if x is not None: qs.append(np.exp(fits[j][0][0]))
        else: warm[f] = fits[j][0]
    agg = np.stack([np.bincount(dayidx, weights=l, minlength=len(days)) for l in ll])
    return agg, ch, (np.mean(qs) if qs else np.nan)
z0 = np.load(f"{OUT}/locmap/{tag}.npz"); assert int(z0["done"]) == len(cells) and np.array_equal(z0["days"].astype("datetime64[D]"), days.astype("datetime64[D]"))
warm = {}; BG, bgch, _ = heldout_ms(None, warm)
D = np.zeros((NS + 1, len(cells), len(days))); CH = np.zeros((len(cells), 5), int); Q = np.zeros(len(cells))
out = f"{OUT2}/{tag}.npz"; t0 = time.time()
def save(done):
    kw = dict(lats=np.array([c[0] for c in cells]), lons=np.array([c[1] for c in cells]), done=done, bg_ln=z0["bg_ln"], ll_ln=z0["ll_ln"], q_ln=z0["q_ln"],
              bg_tb=BG[NS], ll_tb=D[NS], q_tb=Q, days=days.astype("datetime64[D]"), start_chosen=CH, bg_start_chosen=bgch)
    for s in range(NS): kw[f"ll_tb_s{s}"] = D[s]; kw[f"bg_tb_s{s}"] = BG[s]
    np.savez(out, **kw)
NLIM = int(os.environ.get("P66_NCELLS", len(cells)))   # smoke test only
for i, (la, lo) in enumerate(cells[:NLIM]):
    x0, y0 = [float(v) for v in xy(la, lo)]
    G6 = {(p, s): foot_pt(x0, y0, recv[p], s) for p in recv for s in range(4)}
    D[:, i], CH[i], Q[i] = heldout_ms(xcol(M, G6), warm)
    if i % 20 == 0: print(tag, i, round(time.time() - t0), flush=True); save(i + 1)
save(NLIM); print(tag, "done", round(time.time() - t0), flush=True)
