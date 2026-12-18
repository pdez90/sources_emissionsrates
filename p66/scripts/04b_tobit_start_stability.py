# Optimizer-stability check for the section 11 Tobit held-out comparison (script 04, notebook cell 103).
# The Tobit fits use L-BFGS-B from one fixed start; under different library versions some multi-source comparisons moved
# by tens of log-likelihood units. Here every Tobit fit of cell 103 is repeated from five starts, with the same folds and
# the same subsamples as script 04, so only the optimizer start differs:
#   s0 = script 04's start (log q = log 1e-4, background 0, log sigma = log 0.3)
#   s1, s2 = log q = log 1e-6 and log 1e-2
#   s3, s4 = script 04's start plus N(0, 0.5) jitter on every parameter (seeds 1, 2), clipped to the bounds
# dLL_best_of_starts: in each fold the start with the highest training likelihood is kept (for every configuration,
# bg_only included), then held-out dLL and a day-bootstrap interval as script 04.
# Reads script 04's definitions (cells 83-85 and the Tobit functions of cells 101/103) from 04's own source, so nothing
# is copied by hand. Output: results/p66_tobit_start_stability.csv (dLL by start; min, max, spread; whether the sign is
# the same from every start) and results/p66_tobit_start_fits.csv (final objective and convergence of each fit).
import numpy as np, pandas as pd, time, re, os
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = open(os.path.join(HERE, "04_source_config_heldout_section11.py")).read()
cells = re.split(r"(?m)^# ---- notebook cell (\d+)\n", SRC)
head = cells[0]; body = {cells[i]: cells[i + 1] for i in range(1, len(cells), 2)}
exec(head + body["83"] + body["85"], globals())               # setup, footprints, design()
S = SOURCES
exec(re.search(r"(?m)^WIND=.*$", body["89"]).group(0), globals())   # the four wind settings of script 04
c101 = body["101"].split("Pt=prepL")[0]; exec(c101, globals())  # prepL, tobit, fitL
c103 = body["103"].split("outT=[]")[0]; exec(c103, globals())   # perobs_tobit, CONF2
from scipy.optimize import minimize
NG = 12
def starts(k):
    base = np.r_[np.full(k, np.log(1e-4)), np.zeros(NG), np.full(NG, np.log(0.3))]
    lo = np.r_[[-25.0] * k, [-5.0] * NG, [-5.0] * NG]; hi = np.r_[[0.0] * k, [5.0] * NG, [3.0] * NG]
    out = {"s0": base, "s1": np.r_[np.full(k, np.log(1e-6)), base[k:]], "s2": np.r_[np.full(k, np.log(1e-2)), base[k:]]}
    for j, sd in ((3, 1), (4, 2)):
        out[f"s{j}"] = np.clip(base + np.random.default_rng(sd).normal(0, 0.5, base.size), lo, hi)
    return out, list(zip(lo, hi))
def fit_from(P_, th0, bnds):
    r = minimize(tobit, th0, args=(P_, None), jac=True, method="L-BFGS-B", bounds=bnds, options=dict(maxiter=3000))
    return r.x, r
rows = []; fits = []; t0 = time.time()
for site, rot, wsc in WIND:
    tag = site + ("" if rot == 0 else f"+{int(rot)}"); D = design(site, rot, wsc); days = np.unique(D["day"]); rng_ = np.random.default_rng(7)
    fold_of = dict(zip(days, rng_.integers(0, 5, len(days)))); fold = np.array([fold_of[d] for d in D["day"]])
    res = {}
    for name, cl in CONF2.items():
        cols = [S.index(c) for c in cl]; st, bnds = starts(len(cols)); ll = {s: np.zeros(len(fold)) for s in st}; ll["best"] = np.zeros(len(fold))
        for f in range(5):
            P_ = prepL(D, fold != f, cols, f); te = fold == f
            best = np.inf
            for s, th0 in st.items():
                th, r = fit_from(P_, th0, bnds); ll[s][te] = perobs_tobit(D, te, cols, th)
                if r.fun < best: best = r.fun; ll["best"][te] = ll[s][te]      # the training-likelihood maximum over the starts
                fits.append(dict(wind=tag, config=name, fold=f, start=s, objective=float(r.fun), converged=bool(r.success), nit=int(r.nit)))
        for s in ll: res[(name, s)] = pd.Series(ll[s]).groupby(D["day"]).sum()
    for name in CONF2:
        if name == "bg_only": continue
        ref = "full(rackNE)" if name == "full(rackNE)-rackNE" else "bg_only"
        d = {s: float((res[(name, s)] - res[(ref, s)]).sum()) for s in ["s0", "s1", "s2", "s3", "s4"]}
        v = np.array(list(d.values())); diff = (res[(name, "best")] - res[(ref, "best")]).values
        bs = [diff[rng.integers(0, len(diff), len(diff))].sum() for _ in range(2000)]
        rows.append(dict(wind=tag, config=name, vs=ref, **{f"dLL_{k}": round(x, 1) for k, x in d.items()}, dLL_min=round(v.min(), 1), dLL_max=round(v.max(), 1),
                         spread=round(v.max() - v.min(), 1), dLL_best_of_starts=round(diff.sum(), 1),
                         ci95_best=f"{np.percentile(bs, 2.5):.1f} to {np.percentile(bs, 97.5):.1f}", frac_days_better_best=round((diff > 0).mean(), 3), sign_same_all_starts=bool((v > 0).all() or (v < 0).all())))
    print(tag, f"{(time.time() - t0) / 60:.1f} min", flush=True)
R = pd.DataFrame(rows); print(R.to_string(index=False)); R.to_csv(OUT + "/p66_tobit_start_stability.csv", index=False)
F = pd.DataFrame(fits); F.to_csv(OUT + "/p66_tobit_start_fits.csv", index=False)
# best objective per (wind, config, fold) and how far each start's optimum is from it
F["gap_to_best"] = F.objective - F.groupby(["wind", "config", "fold"]).objective.transform("min")
print(F.groupby("start").agg(converged=("converged", "mean"), median_gap=("gap_to_best", "median"), max_gap=("gap_to_best", "max")).round(2).to_string())
