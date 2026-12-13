import sys, pickle, time
import numpy as np
from feat import *
from nn import train, SC

fl = [int(x) for x in sys.argv[1:]]
A = load(); FO = folds()
LATE = 54 * 288
w_asy = lambda y: 1.0 + 2.0 / (1.0 + np.exp(-(75.0 - y) / 6.0))
rm = np.random.default_rng(11)
MASKS = {(p, s): make_mask(s, np.random.default_rng(100 * p + i)) for p in range(30) for i, s in enumerate(SCHED)}


def day_mix_mask(p):
    """Eğitim için: her gün rastgele bir giriş düzeni."""
    r = np.random.default_rng(500 + p)
    pick = r.integers(0, len(SCHED), 63)
    M = np.zeros(NB, bool)
    for d in range(63):
        sl = slice(d * 288, (d + 1) * 288)
        M[sl] = MASKS[(p, SCHED[pick[d]])][sl]
    return M


def to_mgdl(out, c):
    r = np.empty_like(out)
    for j in range(out.shape[1]):
        r[:, j] = c + SC * out[:, j]
    return r


def lastread(A, p, M, ks):
    c = A["cgm"][p]
    last = np.maximum.accumulate(np.where(M, np.arange(NB), -1))
    return c[np.maximum(last[ks], 0)]


for f in fl:
    t0 = time.time()
    fo = FO[f]
    X, Y, C = [], [], []
    for p in fo["train"]:
        ks = KS[KS < LATE - 25][::2]
        M = day_mix_mask(p)
        X.append(S_features(A, p, M, ks)); Y.append(S_targets(A, p, ks)); C.append(lastread(A, p, M, ks))
    Xtr, Ytr, Ctr = np.vstack(X), np.vstack(Y), np.concatenate(C)
    X, Y, C = [], [], []
    for p in fo["val"]:
        ks = KS[::5]; M = day_mix_mask(p)
        X.append(S_features(A, p, M, ks)); Y.append(S_targets(A, p, ks)); C.append(lastread(A, p, M, ks))
    Xva, Yva, Cva = np.vstack(X), np.vstack(Y), np.concatenate(C)
    net = train(Xtr, (Ytr - Ctr[:, None]) / SC, w_asy(Ytr), Xva, (Yva - Cva[:, None]) / SC, w_asy(Yva),
                epochs=14, seed=50 + f)
    out = dict(fold=f)
    for role in ["test", "cal"]:
        for p in fo[role]:
            for s in SCHED:
                M = MASKS[(p, s)]
                Xp = S_features(A, p, M, KS); c = lastread(A, p, M, KS)
                out[(role, p, s)] = dict(y=S_targets(A, p, KS), c=c, pred=to_mgdl(net.predict(Xp), c),
                                         age=Xp[:, 3])
    pickle.dump(out, open(f"S_fold{f}.pkl", "wb"))
    print("fold", f, "bitti", round(time.time() - t0), "sn", flush=True)
