# Validation helper only (not part of the analysis): writes the numpy random draws that scripts 04/04b/05 use, so that the R
# ports can be run on exactly the same folds and subsamples (env P66_PY_DRAWS=<dir>) and compared with the Python outputs.
# Usage: python -I export_numpy_draws.py <out_dir>
import sys, os, numpy as np
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
N = 2_000_000
for s in [0, 1, 2, 3, 4, 5, 7, 99]:
    np.random.default_rng(s).random(N).astype("<f8").tofile(f"{out}/unif_seed{s}.bin")
f = np.random.default_rng(7).integers(0, 5, 5000)
assert all(np.array_equal(np.random.default_rng(7).integers(0, 5, n), f[:n]) for n in (300, 463, 539, 1000))   # prefix property
f.astype("<i4").tofile(f"{out}/folds_seed7.bin")
for s in (1, 2):   # script 04b jittered starts: default_rng(s).normal(0, 0.5, n), n = number of Tobit parameters (<= 31)
    z = np.random.default_rng(s).normal(0, 0.5, 64); assert np.array_equal(np.random.default_rng(s).normal(0, 0.5, 31), z[:31])
    z.astype("<f8").tofile(f"{out}/normal05_seed{s}.bin")
print("ok", N)
