import pickle, time
import numpy as np, pandas as pd
from feat import *
from simcore import make_patients, Engine, calibrate, N

A = load(); FO = folds()
SD = [pickle.load(open(f"S_fold{f}.pkl", "rb")) for f in range(5)]
RF = pickle.load(open("resF.pkl", "rb"))["R"]
rmse = lambda a, b: float(np.sqrt(np.mean((a - b) ** 2)))
S = {}


def cqr_Q(lo, hi, y, alpha=0.2):
    s = np.maximum(lo - y, y - hi); n = len(s)
    return np.quantile(s, min(1.0, np.ceil((n + 1) * (1 - alpha)) / n))


# kalibrasyon: kat başına, tüm düzenler birlikte
Q = {}
for f in range(5):
    for hi_ in range(2):
        lo, hi, y = [], [], []
        for p in FO[f]["cal"]:
            for s in SCHED:
                d = SD[f][("cal", p, s)]
                lo.append(d["pred"][:, 3 * hi_ + 1]); hi.append(d["pred"][:, 3 * hi_ + 2]); y.append(d["y"][:, hi_])
        Q[(f, hi_)] = cqr_Q(np.concatenate(lo), np.concatenate(hi), np.concatenate(y))

rows = {s: dict(y=[], c=[], pred=[], age=[], lo30=[], hi30=[], lo120=[], hi120=[], p=[]) for s in SCHED}
for f in range(5):
    for p in FO[f]["test"]:
        for s in SCHED:
            d = SD[f][("test", p, s)]
            r = rows[s]
            r["y"].append(d["y"]); r["c"].append(d["c"]); r["pred"].append(d["pred"]); r["age"].append(d["age"])
            r["lo30"].append(d["pred"][:, 1] - Q[(f, 0)]); r["hi30"].append(d["pred"][:, 2] + Q[(f, 0)])
            r["lo120"].append(d["pred"][:, 4] - Q[(f, 1)]); r["hi120"].append(d["pred"][:, 5] + Q[(f, 1)])
            r["p"].append(np.full(len(d["c"]), p))
for s in SCHED:
    for k in rows[s]:
        rows[s][k] = np.concatenate(rows[s][k]) if k not in ("y", "pred") else np.vstack(rows[s][k])

NAME = {"h15": "15 dk'da bir", "h30": "30 dk'da bir", "h60": "60 dk'da bir", "g8": "Günde 8 (2 saatte bir)",
        "g6": "Günde 6", "g4": "Günde 4 (öğün öncesi + yatış)"}
R = {"name": NAME}
R["sched"] = {}
for s in SCHED:
    r = rows[s]
    y30 = r["y"][:, 0]; y120 = r["y"][:, 1]
    cov30 = ((y30 >= r["lo30"]) & (y30 <= r["hi30"]))
    cov120 = ((y120 >= r["lo120"]) & (y120 <= r["hi120"]))
    R["sched"][s] = dict(rmse30=rmse(r["pred"][:, 0], y30), pers30=rmse(r["c"], y30), rmse120=rmse(r["pred"][:, 3], y120),
                         pers120=rmse(r["c"], y120), cov30=float(cov30.mean()), w30=float((r["hi30"] - r["lo30"]).mean()),
                         cov120=float(cov120.mean()), w120=float((r["hi120"] - r["lo120"]).mean()), age=float(r["age"].mean()),
                         mae30=float(np.mean(np.abs(r["pred"][:, 0] - y30))))
# F modu aynı örnekler için
ysF = np.concatenate([RF and 0 for _ in []]) if False else None
R["F"] = dict(rmse30=RF["pt"][("Sinir ağı (asimetrik kayıp)", 30)]["rmse"], pers30=RF["pt"][("Son değeri sürdürme", 30)]["rmse"],
              cov30=RF["interval"][("konformal", 30)]["cov"], w30=RF["interval"][("konformal", 30)]["width"])

# okuma yaşına göre (tüm düzenler birlikte)
edges = [0, 5, 15, 30, 60, 120, 240, 601]
lab = ["0–5", "5–15", "15–30", "30–60", "60–120", "120–240", "240+"]
cat = {k: np.concatenate([rows[s][k] for s in SCHED]) for k in ["age", "c", "lo30", "hi30", "p"]}
cat["y"] = np.vstack([rows[s]["y"] for s in SCHED]); cat["pred"] = np.vstack([rows[s]["pred"] for s in SCHED])
R["age"] = []
y30 = cat["y"][:, 0]
for i in range(len(lab)):
    m = (cat["age"] >= edges[i]) & (cat["age"] < edges[i + 1])
    w = cat["hi30"][m] - cat["lo30"][m]
    cov = ((y30[m] >= cat["lo30"][m]) & (y30[m] <= cat["hi30"][m])).mean()
    hyp = y30[m] < 70
    rec = (cat["lo30"][m][hyp] < 70).mean() if hyp.sum() > 30 else np.nan
    fpr = (cat["lo30"][m][~hyp] < 70).mean()
    R["age"].append(dict(bin=lab[i], n=int(m.sum()), rmse=rmse(cat["pred"][m, 0], y30[m]), pers=rmse(cat["c"][m], y30[m]),
                         width=float(w.mean()), wmed=float(np.median(w)), cov=float(cov), recall=float(rec), fpr=float(fpr),
                         p_w60=float((w > 60).mean()), p_w80=float((w > 80).mean())))
# yaşa göre eğri (ince) — şekil için
ag = np.array([0, 5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 360, 480, 601])
curve = []
for i in range(len(ag) - 1):
    m = (cat["age"] >= ag[i]) & (cat["age"] < ag[i + 1])
    if m.sum() > 200:
        w = cat["hi30"][m] - cat["lo30"][m]
        curve.append(((ag[i] + ag[i + 1]) / 2, rmse(cat["pred"][m, 0], y30[m]), rmse(cat["c"][m], y30[m]), float(np.median(w)), int(m.sum())))
R["curve"] = curve

# öğün sonrası 2 saatlik beklenen aralık (öğün anında, seyrek girişle)
R["meal120"] = {}
for s in ["g4", "g8", "h60"]:
    r = rows[s]
    carbs = np.concatenate([bins(A["cho_beyan_g"][p], KS, 1)[:, 0] for p in range(30) if True]) if False else None
# öğün anı örnekleri: hasta sırasına göre yeniden hizala
def meal_mask():
    out = []
    for f in range(5):
        for p in FO[f]["test"]:
            out.append(bins(A["cho_beyan_g"][p], KS, 2).sum(1) >= 20)
    return np.concatenate(out)
mm = meal_mask()
for s in ["g4", "g8", "h60"]:
    r = rows[s]
    y = r["y"][mm, 1]
    cov = ((y >= r["lo120"][mm]) & (y <= r["hi120"][mm]))
    R["meal120"][s] = dict(n=int(mm.sum()), rmse=rmse(r["pred"][mm, 3], y), pers=rmse(r["c"][mm], y),
                           width=float((r["hi120"][mm] - r["lo120"][mm]).mean()), cov=float(cov.mean()))

# ---------- simülatörle gerçek duyarlılık: +10 g karbonhidratın etkisi (aynı doz) ----------
P = make_patients(); isf, cr = calibrate(P)
def run(extra, T=240):
    eng = Engine(P); idx = np.arange(N)
    eng.meal(idx, 50.0 + extra); eng.bolus(idx, 50.0 / cr)
    G = np.zeros((T + 1, N)); G[0] = eng.G
    for t in range(T):
        eng.step(np.zeros(N), 0.0, np.ones(N), 0.0); G[t + 1] = eng.G
    return G
G0, G1 = run(0.0), run(10.0)
d = G1 - G0
R["simtruth"] = {t: (float(d[t].mean()), float(d[t][P["group"] == "cocuk"].mean()), float(d[t][P["group"] == "ergen"].mean()),
                     float(d[t][P["group"] == "yetiskin"].mean())) for t in [10, 20, 30, 45, 60, 90, 120, 180]}
# ---------- testler ----------
from uret import uret
t0 = time.time()
d1, _ = uret(days=3, seed=7); d2, _ = uret(days=3, seed=7); d3, _ = uret(days=3, seed=8)
R["test_repro"] = dict(same=bool(d1.equals(d2)), diff_seed=bool(not d1.equals(d3)), rows=len(d1))
df = pd.read_csv("veri.csv.gz")
# eşik testi: 70 ve 54 sınırları
def level(g):
    return np.where(g < 54, 2, np.where(g < 70, 1, 0))
chk = np.array([53.9, 54.0, 69.9, 70.0, 180.0, 180.1, 250.0, 250.1])
exp = np.array([2, 1, 1, 0, 0, 0, 0, 0])
R["test_thr"] = bool((level(chk) == exp).all())
# olay sayımı: en az 15 dk
def onsets(x, thr):
    b = (x < thr).astype(int); r_ = np.convolve(b, np.ones(3), "valid") == 3
    return int((r_ & ~np.r_[False, r_[:-1]]).sum())
t1 = onsets(np.array([100, 65, 66, 100, 60, 60, 60, 100.]), 70)
R["test_event15"] = (t1 == 1)
R["sim_vs_cgm"] = dict(rmse=float(np.sqrt(((df.cgm - df.gercek_glikoz) ** 2).mean())))
# veri seti özeti
g = df.gercek_glikoz.values; c = df.cgm.values
R["data"] = dict(n=len(df), tir=float(((g >= 70) & (g <= 180)).mean()), l70=float((g < 70).mean()), l54=float((g < 54).mean()),
                 h180=float((g > 180).mean()), h250=float((g > 250).mean()), mean=float(g.mean()), sd=float(g.std()),
                 cv=float(g.std() / g.mean() * 100))
R["data_grp"] = df.groupby("grup").gercek_glikoz.agg(["mean", "std", lambda x: ((x >= 70) & (x <= 180)).mean(), lambda x: (x < 70).mean(),
                                                    lambda x: (x > 180).mean()]).round(3).to_dict("index")
R["data_scn"] = df.groupby("senaryo").apply(lambda s: dict(gun=int(len(s) / 288), mean=float(s.gercek_glikoz.mean()),
                                                           l70=float((s.gercek_glikoz < 70).mean()), h180=float((s.gercek_glikoz > 180).mean()))).to_dict()
R["data_daily"] = dict(cho=float(df.groupby(["hasta_id", "gun"]).cho_gercek_g.sum().mean()), bolus=float(df.groupby(["hasta_id", "gun"]).bolus_u.sum().mean()),
                       ex_days=float((df.groupby(["hasta_id", "gun"]).egzersiz_e.max() > 0).mean()),
                       meals=int((df.cho_gercek_g > 0).sum()), boluses=int((df.bolus_u > 0).sum()))
# hipo epizod sayısı (CGM, >=15 dk)
ep70 = ep54 = ep250 = 0
for pid, s in df.groupby("hasta_id"):
    x = s.cgm.values
    ep70 += onsets(x, 70); ep54 += onsets(x, 54)
    b = (x > 250).astype(int); r_ = np.convolve(b, np.ones(3), "valid") == 3; ep250 += int((r_ & ~np.r_[False, r_[:-1]]).sum())
R["episodes"] = dict(l70=ep70, l54=ep54, h250=ep250)
pickle.dump(R, open("resS.pkl", "wb"))
pickle.dump(dict(rows=rows), open("rowsS.pkl", "wb"))
print({k: v for k, v in R["sched"].items()})
print(R["F"])
for a in R["age"]: print(a)
print(R["meal120"]); print(R["simtruth"]); print(R["test_repro"], R["test_thr"], R["test_event15"])
print(R["data"]); print(R["data_grp"]); print(R["data_scn"]); print(R["data_daily"]); print(R["episodes"])
print(curve)
