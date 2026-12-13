import sys, pickle, time
import numpy as np
from sklearn.linear_model import Ridge
from feat import *
from nn import train, SC

fl = [int(x) for x in sys.argv[1:]]
A = load(); FO = folds()
LATE = 54 * 288
w_sym = lambda y: np.ones_like(y)
w_asy = lambda y: 1.0 + 2.0 / (1.0 + np.exp(-(75.0 - y) / 6.0))


def prep(ps, kmask=None, stride=1):
    X, Y, C = [], [], []
    for p in ps:
        ks = KS if kmask is None else KS[kmask(KS)]
        ks = ks[::stride]
        X.append(F_features(A, p, ks)); Y.append(F_targets(A, p, ks)); C.append(A["cgm"][p][ks])
    return np.vstack(X), np.vstack(Y), np.concatenate(C)


def tgt(Y, C):
    return (Y - C[:, None]) / SC


def to_mgdl(out, c):
    r = np.empty_like(out)
    for j in range(out.shape[1]):
        r[:, j] = c + SC * out[:, j]
    return r


for f in fl:
    t0 = time.time()
    fo = FO[f]
    Xtr, Ytr, Ctr = prep(fo["train"], lambda k: k < LATE - 7)
    Xva, Yva, Cva = prep(fo["val"], None, 3)
    res = {}
    for name, wf in [("sym", w_sym), ("asy", w_asy)]:
        Ttr, Tva = tgt(Ytr, Ctr), tgt(Yva, Cva)
        net = train(Xtr, Ttr, wf(Ytr), Xva, Tva, wf(Yva), epochs=16, seed=f)
        res[name] = net
        print("fold", f, name, round(time.time() - t0), "sn", flush=True)
    rd = Ridge(alpha=1.0).fit((Xtr - Xtr.mean(0)) / (Xtr.std(0) + 1e-6), tgt(Ytr, Ctr)[:, :2])
    rmu, rsd = Xtr.mean(0), Xtr.std(0) + 1e-6
    out = dict(fold=f)
    for role in ["test", "cal"]:
        for p in fo[role]:
            ks = KS
            X = F_features(A, p, ks); c = A["cgm"][p][ks]
            d = dict(y=F_targets(A, p, ks), c=c)
            d["sym"] = to_mgdl(res["sym"].predict(X), c)
            d["asy"] = to_mgdl(res["asy"].predict(X), c)
            rr = rd.predict((X - rmu) / rsd)
            d["ridge"] = np.stack([c + SC * rr[:, 0], c + SC * rr[:, 1]], 1)
            out[(role, p)] = d
    # zamansal doğrulama: eğitim hastalarının son 9 günü
    for p in fo["train"]:
        ks = KS[KS >= LATE]
        X = F_features(A, p, ks); c = A["cgm"][p][ks]
        out[("late", p)] = dict(y=F_targets(A, p, ks), c=c, asy=to_mgdl(res["asy"].predict(X), c),
                                sym=to_mgdl(res["sym"].predict(X), c))
    pickle.dump(out, open(f"F_fold{f}.pkl", "wb"))
    pickle.dump({k: v.get() + (v.mu, v.sd) for k, v in res.items()}, open(f"Fnets{f}.pkl", "wb"))
    print("fold", f, "bitti", round(time.time() - t0), "sn", flush=True)
