import numpy as np, pandas as pd

NB = 63 * 288
K0, K1 = 47, NB - 25          # geçerli "şimdi" indeksleri
KS = np.arange(K0, K1)


def load():
    df = pd.read_csv("veri.csv.gz")
    A = {}
    for c in ["cgm", "gercek_glikoz", "cho_beyan_g", "cho_gercek_g", "bolus_u", "egzersiz_e", "saat"]:
        A[c] = df[c].values.reshape(30, NB).astype(np.float64)
    A["grup"] = df.groupby("hasta_id").grup.first().values
    A["senaryo"] = df["senaryo"].values.reshape(30, NB)
    return A


def bins(x, ks, nb=16, mean=False):
    C = np.concatenate([[0.0], np.cumsum(x)])
    out = np.empty((len(ks), nb))
    for j in range(nb):
        end = ks - 3 * j; start = end - 2
        out[:, j] = C[end + 1] - C[start]
    return out / 3.0 if mean else out


def events_block(A, p, ks):
    return np.hstack([bins(A["cho_beyan_g"][p], ks), bins(A["bolus_u"][p], ks),
                      bins(A["egzersiz_e"][p], ks, mean=True)])


def time_block(A, p, ks):
    h = A["saat"][p][ks]
    return np.stack([np.sin(2 * np.pi * h / 24), np.cos(2 * np.pi * h / 24)], 1)


def F_features(A, p, ks=KS):
    c = A["cgm"][p]
    hist = np.stack([c[ks - j] - c[ks] for j in range(1, 24)], 1)
    return np.hstack([c[ks][:, None], hist, events_block(A, p, ks), time_block(A, p, ks)])


def F_targets(A, p, ks=KS, hz=(4, 6)):
    c = A["cgm"][p]
    return np.stack([c[ks + h] for h in hz], 1)


# ---- seyrek giriş (S) modu ----
SCHED = ["g4", "g6", "g8", "h60", "h30", "h15"]


def make_mask(kind, r):
    """Bir hasta için 63 günlük okuma maskesi (5 dk'lık kutular)."""
    M = np.zeros(NB, bool)
    for d in range(63):
        if kind == "g4":
            ts = [7.5, 12.5, 19.0, 22.5]
        elif kind == "g6":
            ts = [7.5, 10.0, 12.5, 15.0, 19.0, 22.5]
        elif kind == "g8":
            ts = [7.0, 9.0, 11.0, 13.0, 15.0, 17.0, 19.0, 21.0]
        elif kind == "h60":
            ts = list(np.arange(0, 24, 1.0))
        elif kind == "h30":
            ts = list(np.arange(0, 24, 0.5))
        else:
            ts = list(np.arange(0, 24, 0.25))
        jit = r.normal(0, 0.2, len(ts)) if kind in ("g4", "g6", "g8") else r.normal(0, 0.02, len(ts))
        for t, j in zip(ts, jit):
            b = int(d * 288 + np.clip((t + j) * 12, 0, 287))
            M[min(b, NB - 1)] = True
    M[:3] = True
    return M


def S_features(A, p, M, ks=KS):
    c = A["cgm"][p]
    ar = np.arange(NB)
    last = np.maximum.accumulate(np.where(M, ar, -1))
    j1 = last[ks]
    j2 = last[np.maximum(j1 - 1, 0)]
    j3 = last[np.maximum(j2 - 1, 0)]
    j1 = np.maximum(j1, 0); j2 = np.maximum(j2, 0); j3 = np.maximum(j3, 0)
    ag = lambda j: np.minimum((ks - j) * 5.0, 600.0)
    rd = np.stack([c[j1], c[j2], c[j3], ag(j1), ag(j2), ag(j3)], 1)
    return np.hstack([rd, events_block(A, p, ks), time_block(A, p, ks)])


def S_targets(A, p, ks=KS, hz=(6, 24)):
    c = A["cgm"][p]
    return np.stack([c[ks + h] for h in hz], 1)


def folds():
    """5 kat; her katta 18 eğitim / 3 doğrulama / 3 kalibrasyon / 6 test hastası (gruplara dengeli)."""
    out = []
    for f in range(5):
        te, ca, va, tr = [], [], [], []
        for g in range(3):
            ids = list(range(g * 10, g * 10 + 10))
            r = np.roll(ids, -2 * f)
            te += list(r[0:2]); ca += [r[2]]; va += [r[3]]; tr += list(r[4:])
        out.append(dict(test=sorted(te), cal=sorted(ca), val=sorted(va), train=sorted(tr)))
    # basit düzeltme: ca/va sayıları 3'er
    return out
