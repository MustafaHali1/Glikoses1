import pickle, time
import numpy as np
from scipy.stats import wilcoxon
from feat import *
from nn import MLP, SC

A = load(); FO = folds()
R = {}                       # sonuçlar
HZ = {20: 4, 30: 6}
fold_of = {}
for f, fo in enumerate(FO):
    for p in fo["test"]:
        fold_of[p] = f
FD = [pickle.load(open(f"F_fold{f}.pkl", "rb")) for f in range(5)]


def clarke(ref, pred):
    ref = np.asarray(ref, float); pred = np.asarray(pred, float)
    z = np.full(ref.shape, "B", dtype="<U1")
    A_ = ((ref <= 70) & (pred <= 70)) | ((pred <= 1.2 * ref) & (pred >= 0.8 * ref))
    E_ = ((ref >= 180) & (pred <= 70)) | ((ref <= 70) & (pred >= 180))
    C_ = (((ref >= 70) & (ref <= 290)) & (pred >= ref + 110)) | (((ref >= 130) & (ref <= 180)) & (pred <= (7 / 5) * ref - 182))
    D_ = ((ref >= 240) & ((pred >= 70) & (pred <= 180))) | ((ref <= 175 / 3) & (pred <= 180) & (pred >= 70)) | \
         (((ref >= 175 / 3) & (ref <= 70)) & (pred >= (6 / 5) * ref))
    z[D_] = "D"; z[C_] = "C"; z[E_] = "E"; z[A_] = "A"
    return z


def linear_pred(c, ks, h, n=5):
    t = np.arange(n) - (n - 1)
    X = np.stack([c[ks - (n - 1) + i] for i in range(n)], 1)
    xm = X.mean(1, keepdims=True); tm = t.mean()
    slope = ((X - xm) * (t - tm)).sum(1) / ((t - tm) ** 2).sum()
    return c[ks] + slope * h


# ---------- tüm hastalar için OOF tahmin dizileri ----------
P = {}
for p in range(30):
    d = FD[fold_of[p]][("test", p)]
    c = A["cgm"][p]
    P[p] = dict(y=d["y"], c=d["c"], sym=d["sym"], asy=d["asy"], ridge=d["ridge"],
                lin20=linear_pred(c, KS, 4), lin30=linear_pred(c, KS, 6), g=A["gercek_glikoz"][p],
                grp=A["grup"][p])

# ---------- konformal kalibrasyon (CQR, %80) ----------
def cqr_Q(lo, hi, y, alpha=0.2):
    s = np.maximum(lo - y, y - hi)
    n = len(s)
    return np.quantile(s, min(1.0, np.ceil((n + 1) * (1 - alpha)) / n))


Qf = {}
for f in range(5):
    for hi_, hz in enumerate([20, 30]):
        lo = []; hi = []; y = []
        for p in FO[f]["cal"]:
            d = FD[f][("cal", p)]
            lo.append(d["asy"][:, 3 * hi_ + 1]); hi.append(d["asy"][:, 3 * hi_ + 2]); y.append(d["y"][:, hi_])
        Qf[(f, hz)] = cqr_Q(np.concatenate(lo), np.concatenate(hi), np.concatenate(y))
for p in range(30):
    f = fold_of[p]
    for hi_, hz in enumerate([20, 30]):
        P[p][f"lo{hz}"] = P[p]["asy"][:, 3 * hi_ + 1] - Qf[(f, hz)]
        P[p][f"hi{hz}"] = P[p]["asy"][:, 3 * hi_ + 2] + Qf[(f, hz)]
        P[p][f"rlo{hz}"] = P[p]["asy"][:, 3 * hi_ + 1]
        P[p][f"rhi{hz}"] = P[p]["asy"][:, 3 * hi_ + 2]
R["Q"] = {k: float(v) for k, v in Qf.items()}


def pool(key, hz=None, sel=None):
    xs = []
    for p in range(30):
        if sel is not None and p not in sel:
            continue
        xs.append(P[p][key])
    return np.concatenate(xs)


rmse = lambda a, b: float(np.sqrt(np.mean((a - b) ** 2)))
mae = lambda a, b: float(np.mean(np.abs(a - b)))

# ---------- 1) nokta tahmin metrikleri ----------
models = {"Son değeri sürdürme": lambda p, i, h: P[p]["c"],
          "Doğrusal ekstrapolasyon": lambda p, i, h: P[p][f"lin{h}"],
          "Ridge (doğrusal, aynı girdiler)": lambda p, i, h: P[p]["ridge"][:, i],
          "Sinir ağı (simetrik kayıp)": lambda p, i, h: P[p]["sym"][:, 3 * i],
          "Sinir ağı (asimetrik kayıp)": lambda p, i, h: P[p]["asy"][:, 3 * i]}
R["pt"] = {}; R["pt_pat"] = {}; R["clarke"] = {}; R["zone"] = {}; R["tg"] = {}
for i, h in enumerate([20, 30]):
    y = np.concatenate([P[p]["y"][:, i] for p in range(30)])
    for nm, fn in models.items():
        pr = np.concatenate([fn(p, i, h) for p in range(30)])
        z = clarke(y, pr)
        R["pt"][(nm, h)] = dict(rmse=rmse(pr, y), mae=mae(pr, y),
                                rmse_hipo=rmse(pr[y < 70], y[y < 70]), rmse_norm=rmse(pr[(y >= 70) & (y <= 180)], y[(y >= 70) & (y <= 180)]),
                                rmse_hiper=rmse(pr[y > 180], y[y > 180]),
                                rmse_l54=rmse(pr[y < 54], y[y < 54]) if (y < 54).sum() > 50 else np.nan,
                                A=float((z == "A").mean()), AB=float(np.isin(z, ["A", "B"]).mean()),
                                zones={k: float((z == k).mean()) for k in "ABCDE"})
        R["pt_pat"][(nm, h)] = np.array([rmse(fn(p, i, h), P[p]["y"][:, i]) for p in range(30)])
        # zaman kazancı
        tgs = []
        for p in range(30):
            c = A["cgm"][p]; hs = HZ[h]; tau = KS + hs; pp = fn(p, i, h)
            best, bs = -2, 0
            for s in range(0, 2 * hs + 1):
                r_ = c[tau - s]
                cc = np.corrcoef(pp, r_)[0, 1]
                if cc > best:
                    best, bs = cc, s
            tgs.append((hs - bs) * 5)
        R["tg"][(nm, h)] = float(np.mean(tgs))
    R["n_hipo"] = int((y < 70).sum()); R["n_l54"] = int((y < 54).sum()); R["n_hiper"] = int((y > 180).sum()); R["n"] = int(len(y))
# gerçek (sensörsüz) glikoza karşı hata
for i, h in enumerate([20, 30]):
    yt = np.concatenate([P[p]["g"][KS + HZ[h]] for p in range(30)])
    pr = pool("asy")[:, 3 * i]
    R[f"rmse_true_{h}"] = rmse(pr, yt)
# gruplara göre
R["grp"] = {}
for g in ["cocuk", "ergen", "yetiskin"]:
    ps = [p for p in range(30) if P[p]["grp"] == g]
    for i, h in enumerate([20, 30]):
        y = np.concatenate([P[p]["y"][:, i] for p in ps])
        R["grp"][(g, h)] = dict(model=rmse(np.concatenate([P[p]["asy"][:, 3 * i] for p in ps]), y),
                                persist=rmse(np.concatenate([P[p]["c"] for p in ps]), y))
# Wilcoxon (hasta bazlı)
R["wilcoxon"] = {}
for h in [20, 30]:
    for ref in ["Son değeri sürdürme", "Doğrusal ekstrapolasyon", "Ridge (doğrusal, aynı girdiler)", "Sinir ağı (simetrik kayıp)"]:
        a = R["pt_pat"][("Sinir ağı (asimetrik kayıp)", h)]; b = R["pt_pat"][(ref, h)]
        R["wilcoxon"][(ref, h)] = float(wilcoxon(a, b).pvalue)
# hipo bölgesi, hasta bazlı sim vs asy
for h, i in [(30, 1)]:
    a, b = [], []
    for p in range(30):
        y = P[p]["y"][:, i]; m = y < 70
        if m.sum() > 100:
            a.append(rmse(P[p]["asy"][m, 3 * i], y[m])); b.append(rmse(P[p]["sym"][m, 3 * i], y[m]))
    R["wilcoxon_hipo_sym_asy"] = (float(wilcoxon(a, b).pvalue), len(a), float(np.mean(a)), float(np.mean(b)))

# zamansal (yeni zaman dilimi, görülmüş hasta)
R["late"] = {}
for h, i in [(20, 0), (30, 1)]:
    ys = []; pa = []; ps_ = []; cs = []
    for f in range(5):
        for p in FO[f]["train"]:
            d = FD[f][("late", p)]
            ys.append(d["y"][:, i]); pa.append(d["asy"][:, 3 * i]); cs.append(d["c"])
    y = np.concatenate(ys)
    R["late"][h] = dict(model=rmse(np.concatenate(pa), y), persist=rmse(np.concatenate(cs), y))
y_t = {h: pool("y")[:, i] for i, h in enumerate([20, 30])}
R["test_new_patient"] = {h: rmse(pool("asy")[:, 3 * i], y_t[h]) for i, h in enumerate([20, 30])}

# ---------- 2) aralıklar ----------
R["interval"] = {}
for i, h in enumerate([20, 30]):
    y = y_t[h]
    for tag, lo_k, hi_k in [("ham", f"rlo{h}", f"rhi{h}"), ("konformal", f"lo{h}", f"hi{h}")]:
        lo = pool(lo_k); hi = pool(hi_k)
        cov = (y >= lo) & (y <= hi)
        R["interval"][(tag, h)] = dict(cov=float(cov.mean()), width=float((hi - lo).mean()),
                                       cov_hipo=float(cov[y < 70].mean()), cov_hiper=float(cov[y > 180].mean()),
                                       cov_norm=float(cov[(y >= 70) & (y <= 180)].mean()),
                                       w_hipo=float((hi - lo)[y < 70].mean()), w_norm=float((hi - lo)[(y >= 70) & (y <= 180)].mean()))
    # hasta bazlı kapsama dağılımı
    pcov = [float(((P[p]["y"][:, i] >= P[p][f"lo{h}"]) & (P[p]["y"][:, i] <= P[p][f"hi{h}"])).mean()) for p in range(30)]
    R["interval"][("hasta_kapsama", h)] = (float(np.min(pcov)), float(np.median(pcov)), float(np.max(pcov)))
# karbonhidrat/insülin bağlamına göre genişlik (30 dk)
cob = np.concatenate([bins(A["cho_beyan_g"][p], KS, 8).sum(1) for p in range(30)])      # son 2 saat beyan edilen karbonhidrat
w30 = pool("hi30") - pool("lo30"); lo30 = pool("lo30"); hi30 = pool("hi30")
rs = np.abs(pool("asy")[:, 3] - y_t[30])
R["width_by_cob"] = {}
for nm, m in [("Son 2 saatte öğün yok", cob < 1), ("1–30 g", (cob >= 1) & (cob < 30)), ("30–60 g", (cob >= 30) & (cob < 60)), ("60 g ve üstü", cob >= 60)]:
    R["width_by_cob"][nm] = dict(n=int(m.sum()), width=float(w30[m].mean()), mae=float(rs[m].mean()),
                                 cov=float(((y_t[30][m] >= lo30[m]) & (y_t[30][m] <= hi30[m])).mean()))

# ---------- 3) olay bazlı kriz uyarısı ----------
def run_onsets(x, thr, below, minlen=3):
    b = (x < thr) if below else (x > thr)
    r = np.convolve(b.astype(int), np.ones(minlen), "valid") == minlen
    return np.flatnonzero(r & ~np.r_[False, r[:-1]])


def eval_alarm(rule, thr, below, win=8, after=9):
    cap = tot = 0; leads = []; ep_true = ep_false = 0
    for p in range(30):
        c = A["cgm"][p]
        on = run_onsets(c, thr, below)
        on = on[(on >= KS[0] + 1) & (on < KS[-1])]
        al = rule(p) & ((c[KS] >= thr) if below else (c[KS] <= thr))
        first = np.flatnonzero(al)
        ai = np.flatnonzero(al)
        for s in on:
            tot += 1
            idx = (np.arange(s - win, s) - KS[0])
            idx = idx[(idx >= 0)]
            hit = idx[al[idx]]
            if len(hit):
                cap += 1; leads.append((s - (hit[0] + KS[0])) * 5)
        starts = ai[np.r_[True, np.diff(ai) > 1]] if len(ai) else np.array([], int)
        for st in starts:
            k = st + KS[0]
            if np.any((on > k) & (on <= k + after)):
                ep_true += 1
            else:
                ep_false += 1
    days = 30 * 63
    n_ep = ep_true + ep_false
    return dict(events=tot, capture=cap / max(tot, 1), lead=float(np.mean(leads)) if leads else np.nan,
                fa_per_day=ep_false / days, precision=ep_true / max(n_ep, 1), alarms_per_day=n_ep / days)


R["alarm_hipo"] = {
    "Sensör değeri < 80 (eşik uyarısı)": eval_alarm(lambda p: P[p]["c"] < 80, 70, True),
    "Doğrusal öngörü (30 dk) < 70": eval_alarm(lambda p: P[p]["lin30"] < 70, 70, True),
    "Model öngörüsü (30 dk) < 70": eval_alarm(lambda p: P[p]["asy"][:, 3] < 70, 70, True),
    "Model öngörüsü (30 dk) < 80": eval_alarm(lambda p: P[p]["asy"][:, 3] < 80, 70, True),
    "Aralığın alt ucu (30 dk) < 70": eval_alarm(lambda p: P[p]["lo30"] < 70, 70, True),
}
R["alarm_hiper"] = {
    "Sensör değeri > 220 (eşik uyarısı)": eval_alarm(lambda p: P[p]["c"] > 220, 250, False),
    "Doğrusal öngörü (30 dk) > 250": eval_alarm(lambda p: P[p]["lin30"] > 250, 250, False),
    "Model öngörüsü (30 dk) > 250": eval_alarm(lambda p: P[p]["asy"][:, 3] > 250, 250, False),
    "Model öngörüsü (30 dk) > 230": eval_alarm(lambda p: P[p]["asy"][:, 3] > 230, 250, False),
    "Aralığın üst ucu (30 dk) > 250": eval_alarm(lambda p: P[p]["hi30"] > 250, 250, False),
}
# eşik taraması (hipo): model öngörüsü eşiği
R["roc"] = []
for th in [60, 65, 70, 75, 80, 85, 90, 100]:
    e = eval_alarm(lambda p, th=th: P[p]["asy"][:, 3] < th, 70, True)
    R["roc"].append((th, e["capture"], e["fa_per_day"], e["lead"]))
R["roc_base"] = []
for th in [70, 75, 80, 85, 90, 100]:
    e = eval_alarm(lambda p, th=th: P[p]["c"] < th, 70, True)
    R["roc_base"].append((th, e["capture"], e["fa_per_day"], e["lead"]))

# ---------- 4) karbonhidrat belirsizliği ve duyarlılık (ağ Jacobian'ı) ----------
W, b, mu, sd = pickle.load(open("Fnets0.pkl", "rb"))["asy"][0:4] if False else (None, None, None, None)
nets = pickle.load(open("Fnets0.pkl", "rb"))["asy"]
net = MLP(74, (64, 32), 6)
net.W = nets[0]; net.b = nets[1]; net.mu = nets[2]; net.sd = nets[3]
te = FO[0]["test"]
Xs = np.vstack([F_features(A, p, KS[::3]) for p in te])
# empirik oran: gerçek / beyan
cb = A["cho_beyan_g"].ravel(); cg = A["cho_gercek_g"].ravel()
m = (cb >= 10)
ratio = cg[m] / cb[m]
R["ratio"] = dict(n=int(m.sum()), q10=float(np.quantile(ratio, .1)), q50=float(np.median(ratio)), q90=float(np.quantile(ratio, .9)),
                  sd=float(ratio.std()), mean=float(ratio.mean()),
                  abs_err_sd=float((cg[m] - cb[m]).std()), within10=float((np.abs(cg[m] - cb[m]) <= 10).mean()),
                  within20=float((np.abs(cg[m] - cb[m]) <= 20).mean()))
bands = [(10, 25), (25, 45), (45, 65), (65, 90), (90, 400)]
R["carb_band"] = []
for lo_, hi_ in bands:
    mm = (cb >= lo_) & (cb < hi_)
    R["carb_band"].append((lo_, hi_, int(mm.sum()), float(np.quantile(cg[mm], .1)), float(np.median(cg[mm])), float(np.quantile(cg[mm], .9)), float(cb[mm].mean())))
# Jacobian: öğün kutusu j için ∂ŷ30/∂CHO_j (mg/dL / g), bolus kutusu için ∂ŷ30/∂U
Jc = {}; Ji = {}
J = net.jac(Xs, 4 - 1 + 0) if False else None
Jall = net.jac(Xs, 3)           # 30 dk nokta çıkışı
for j in range(10):
    mc = Xs[:, 24 + j] >= 15
    mi = Xs[:, 40 + j] >= 0.8
    Jc[j] = (float(Jall[mc, 24 + j].mean()) if mc.sum() > 20 else np.nan, int(mc.sum()))
    Ji[j] = (float(Jall[mi, 40 + j].mean()) if mi.sum() > 20 else np.nan, int(mi.sum()))
R["jac_carb"] = Jc; R["jac_ins"] = Ji
# Monte Carlo ve doğrusal yayılım
rng = np.random.default_rng(3)
sel = np.flatnonzero(Xs[:, 24:28].sum(1) >= 20)
sel = rng.choice(sel, min(2500, len(sel)), replace=False)
Xsel = Xs[sel]; M = 120
sd_mc = np.zeros(len(sel)); rng_w = np.zeros(len(sel)); sd_lin = np.zeros(len(sel)); mean_shift = np.zeros(len(sel))
rr = rng.choice(ratio, (M,))
base = net.predict(Xsel)[:, 3] * SC + Xsel[:, 0]
Jsel = Jall[sel][:, 24:40]
cvec = Xsel[:, 24:40]
for i in range(len(sel)):
    Xm = np.repeat(Xsel[i][None, :], M, 0)
    Xm[:, 24:40] = cvec[i][None, :] * rr[:, None]
    out = net.predict(Xm)[:, 3] * SC + Xm[:, 0]
    sd_mc[i] = out.std(); rng_w[i] = np.quantile(out, .9) - np.quantile(out, .1)
    sd_lin[i] = abs((Jsel[i] * cvec[i]).sum()) * rr.std()
R["mc"] = dict(n=len(sel), sd_mc=float(sd_mc.mean()), sd_lin=float(sd_lin.mean()), corr=float(np.corrcoef(sd_mc, sd_lin)[0, 1]),
               width80=float(rng_w.mean()), sd_ratio=float(rr.std()))
R["mc_arr"] = (sd_mc, sd_lin, rng_w, cvec.sum(1))
# Hessian kontrolü (sonlu fark): ŷ30'un (şimdiki glikoz, öğün kutusu 1, bolus kutusu 1) girdilerine göre
Xh = Xs[rng.choice(len(Xs), 400, replace=False)]
idxs = [0, 25, 41]
H = np.zeros((len(Xh), 3, 3)); eps = np.array([2.0, 2.0, 0.05])
for a, ia in enumerate(idxs):
    Xp = Xh.copy(); Xp[:, ia] += eps[a]; Xm_ = Xh.copy(); Xm_[:, ia] -= eps[a]
    gp = net.jac(Xp, 3)[:, idxs]; gm = net.jac(Xm_, 3)[:, idxs]
    H[:, a, :] = (gp - gm) / (2 * eps[a])
R["hess"] = dict(median_abs=np.median(np.abs(H), 0).tolist(), frac_nonzero=float((np.abs(H) > 1e-6).mean()),
                 sym_err=float(np.abs(H - H.transpose(0, 2, 1)).mean()))
# işaret kontrolü
R["sign"] = dict(carb_pos=float((Jall[:, 24:30].sum(1) > 0)[Xs[:, 24:30].sum(1) >= 15].mean()),
                 ins_neg=float((Jall[:, 40:48].sum(1) < 0)[Xs[:, 40:48].sum(1) >= 0.8].mean()))
# çıkarım gecikmesi
import time as _t
x1 = Xs[:1]
t0 = _t.perf_counter()
for _ in range(2000):
    net.predict(x1)
R["latency_ms"] = (_t.perf_counter() - t0) / 2000 * 1000

pickle.dump(dict(R=R, P=P), open("resF.pkl", "wb"))
print("tamam")
for k, v in R["pt"].items():
    print(k, {a: (round(b, 3) if isinstance(b, float) else b) for a, b in v.items() if a != "zones"})
print("TG", R["tg"])
print("wilc", R["wilcoxon"], R["wilcoxon_hipo_sym_asy"])
print("interval", R["interval"])
print("cob", R["width_by_cob"])
for k, v in R["alarm_hipo"].items(): print(k, v)
for k, v in R["alarm_hiper"].items(): print(k, v)
print("ratio", R["ratio"]); print("band", R["carb_band"])
print("jac_carb", R["jac_carb"]); print("jac_ins", R["jac_ins"])
print("mc", R["mc"]); print("hess", R["hess"]); print("sign", R["sign"]); print("lat", R["latency_ms"])
print("late", R["late"], R["test_new_patient"], R["grp"])
print("n", R["n"], R["n_hipo"], R["n_l54"], R["n_hiper"], R["rmse_true_20"], R["rmse_true_30"])
