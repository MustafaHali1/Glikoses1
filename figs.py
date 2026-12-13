import pickle
import numpy as np, pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Patch
from feat import *

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "axes.spines.top": False, "axes.spines.right": False,
                     "axes.grid": True, "grid.alpha": 0.25, "figure.dpi": 150})
NAVY, TEAL, ORG, RED, GRY = "#1f3a5f", "#2a9d8f", "#e9a03b", "#c0392b", "#8a8f98"
D = pickle.load(open("resF.pkl", "rb")); R = D["R"]; P = D["P"]
RS = pickle.load(open("resS.pkl", "rb"))
df = pd.read_csv("veri.csv.gz")
A = load()
out = ""

# ---- Şekil 1: örnek iki gün ----
pid = 21
s = df[df.hasta_id == pid]
sc = s.groupby("gun").senaryo.first()
cand = [d for d in sc.index if sc[d] == "gece_hipo" and d > 3]
best = None
for d in cand:
    seg = s[s.gun.isin([d, d + 1])]
    if seg.gercek_glikoz.min() < 60:
        best = d; break
d0 = best if best else cand[0]
seg = s[s.gun.isin([d0, d0 + 1])].reset_index(drop=True)
t = (seg.dakika - seg.dakika.iloc[0]) / 60.0
fig, ax = plt.subplots(2, 1, figsize=(7.2, 4.4), sharex=True, gridspec_kw={"height_ratios": [3, 1.1]})
ax[0].axhspan(70, 180, color=TEAL, alpha=0.08)
ax[0].plot(t, seg.gercek_glikoz, color=NAVY, lw=1.3, label="Gerçek glikoz")
ax[0].plot(t, seg.cgm, color=ORG, lw=0.7, alpha=0.9, label="Sensör (CGM)")
ax[0].axhline(70, color=RED, lw=0.8, ls="--"); ax[0].axhline(180, color=GRY, lw=0.8, ls="--")
ex = seg.egzersiz_e > 0
ax[0].fill_between(t, 0, 1, where=ex, transform=ax[0].get_xaxis_transform(), color=GRY, alpha=0.25, label="Egzersiz")
for i in np.flatnonzero(seg.cho_gercek_g > 0):
    ax[0].annotate(f"{seg.cho_gercek_g[i]:.0f} g", (t[i], seg.gercek_glikoz[i]), xytext=(0, 14), textcoords="offset points",
                   ha="center", fontsize=7, color=TEAL, arrowprops=dict(arrowstyle="-", color=TEAL, lw=0.6))
ax[0].set_ylabel("mg/dL"); ax[0].legend(loc="upper right", ncol=3, fontsize=7, frameon=False)
ax[0].set_ylim(20, max(260, seg.gercek_glikoz.max() + 30))
ax[1].bar(t[seg.bolus_u > 0], seg.bolus_u[seg.bolus_u > 0], width=0.25, color=NAVY)
ax[1].set_ylabel("Bolus (U)"); ax[1].set_xlabel("Saat (iki günlük kayıt)")
ax[1].set_xticks(range(0, 49, 6))
plt.tight_layout(); plt.savefig(out + "f1.png"); plt.close()

# ---- Şekil 2: aralıklara göre süre ----
cats = [("<54", lambda g: g < 54, "#7b1e1e"), ("54–69", lambda g: (g >= 54) & (g < 70), RED), ("70–180", lambda g: (g >= 70) & (g <= 180), TEAL),
        ("181–250", lambda g: (g > 180) & (g <= 250), ORG), (">250", lambda g: g > 250, "#a05a00")]
groups = [("Tümü", df), ("Çocuk", df[df.grup == "cocuk"]), ("Ergen", df[df.grup == "ergen"]), ("Yetişkin", df[df.grup == "yetiskin"])]
fig, ax = plt.subplots(figsize=(6.2, 2.7))
left = np.zeros(len(groups))
for nm, f, col in cats:
    v = np.array([f(g.gercek_glikoz.values).mean() * 100 for _, g in groups])
    ax.barh([n for n, _ in groups], v, left=left, color=col, label=nm, height=0.6)
    for i, x in enumerate(v):
        if x > 4: ax.text(left[i] + x / 2, i, f"{x:.0f}".replace(".", ","), ha="center", va="center", color="white", fontsize=7)
    left += v
ax.invert_yaxis(); ax.set_xlim(0, 100); ax.set_xlabel("Süre (%)"); ax.grid(False)
ax.legend(ncol=5, fontsize=7, frameon=False, loc="upper center", bbox_to_anchor=(0.5, 1.2))
plt.tight_layout(); plt.savefig(out + "f2.png"); plt.close()

# ---- Şekil 3: RMSE karşılaştırma ----
names = ["Son değeri sürdürme", "Doğrusal ekstrapolasyon", "Ridge (doğrusal, aynı girdiler)", "Sinir ağı (simetrik kayıp)", "Sinir ağı (asimetrik kayıp)"]
short = ["Son değer", "Doğrusal\nekstrap.", "Ridge", "Sinir ağı\n(simetrik)", "Sinir ağı\n(asimetrik)"]
cols = [GRY, "#b9bec7", ORG, TEAL, NAVY]
fig, ax = plt.subplots(1, 2, figsize=(7.4, 3.0), gridspec_kw={"width_ratios": [1.15, 1]})
w = 0.36; x = np.arange(5)
for j, h in enumerate([20, 30]):
    v = [R["pt"][(n, h)]["rmse"] for n in names]
    b = ax[0].bar(x + (j - 0.5) * w, v, w, color=[c for c in cols], alpha=0.55 if h == 20 else 1.0, edgecolor="white")
    for xi, vi in zip(x, v): ax[0].text(xi + (j - 0.5) * w, vi + 0.4, f"{vi:.1f}".replace(".", ","), ha="center", fontsize=6.5)
ax[0].set_xticks(x); ax[0].set_xticklabels(short, fontsize=6.5); ax[0].set_ylabel("RMSE (mg/dL)")
ax[0].legend(handles=[Patch(color="#555", alpha=0.55, label="20 dk"), Patch(color="#555", label="30 dk")], fontsize=7, frameon=False)
ax[0].set_title("Ufka göre genel hata", fontsize=8.5)
keys = [("rmse_hipo", "<70"), ("rmse_norm", "70–180"), ("rmse_hiper", ">180")]
w = 0.2
for j, (n, c) in enumerate(zip([names[0], names[2], names[3], names[4]], [GRY, ORG, TEAL, NAVY])):
    v = [R["pt"][(n, 30)][k] for k, _ in keys]
    ax[1].bar(np.arange(3) + (j - 1.5) * w, v, w, color=c, label=["Son değer", "Ridge", "Ağ (simetrik)", "Ağ (asimetrik)"][j])
ax[1].set_xticks(range(3)); ax[1].set_xticklabels([k for _, k in keys]); ax[1].set_xlabel("Gerçek glikoz aralığı (mg/dL)")
ax[1].legend(fontsize=6.5, frameon=False); ax[1].set_title("30 dk, glikoz aralığına göre RMSE", fontsize=8.5)
plt.tight_layout(); plt.savefig(out + "f3.png"); plt.close()

# ---- Şekil 4: tahmin-gerçek dağılımı ----
y = np.concatenate([P[p]["y"][:, 1] for p in range(30)]); pr = np.concatenate([P[p]["asy"][:, 3] for p in range(30)])
fig, ax = plt.subplots(figsize=(3.9, 3.7))
hb = ax.hexbin(y, pr, gridsize=55, bins="log", cmap="Blues", extent=(30, 350, 30, 350), mincnt=1)
ax.plot([30, 350], [30, 350], color=NAVY, lw=0.8)
ax.plot([30, 350], [24, 280], color=GRY, lw=0.7, ls="--"); ax.plot([30, 350], [36, 420], color=GRY, lw=0.7, ls="--")
ax.axvline(70, color=RED, lw=0.6, ls=":"); ax.axhline(70, color=RED, lw=0.6, ls=":")
ax.set_xlim(30, 350); ax.set_ylim(30, 350)
ax.set_xlabel("Gerçek sensör değeri, 30 dk sonra (mg/dL)"); ax.set_ylabel("Model öngörüsü (mg/dL)")
plt.colorbar(hb, label="Örnek sayısı (log)", shrink=0.8)
plt.tight_layout(); plt.savefig(out + "f4.png"); plt.close()

# ---- Şekil 5: örnek öngörü ve aralık ----
pt = None
for p in [3, 8, 14, 17, 23, 27, 11, 5]:
    c = A["cgm"][p]
    for d in range(10, 62):
        sl = slice(d * 288, (d + 1) * 288)
        if c[sl].min() < 62 and c[sl].max() > 190:
            pt = (p, d); break
    if pt: break
p, d = pt
ks = KS; m = (ks >= d * 288 + 36) & (ks < d * 288 + 36 + 200)
tt = (ks[m] + 6) * 5 / 60.0 % 24 + 0
tau = (ks[m] + 6)
tx = (tau - tau[0]) * 5 / 60.0
fig, ax = plt.subplots(figsize=(7.2, 3.0))
ax.fill_between(tx, P[p]["lo30"][m], P[p]["hi30"][m], color=TEAL, alpha=0.25, label="%80 aralık (konformal)")
ax.plot(tx, P[p]["asy"][m, 3], color=TEAL, lw=1.1, label="30 dk öngörü")
ax.plot(tx, P[p]["y"][m, 1], color=NAVY, lw=1.0, label="Gerçek sensör değeri")
ax.axhline(70, color=RED, lw=0.8, ls="--"); ax.axhline(180, color=GRY, lw=0.8, ls="--")
ax.set_xlabel("Saat (kayıt başından itibaren)"); ax.set_ylabel("mg/dL"); ax.legend(ncol=3, fontsize=7, frameon=False, loc="upper center", bbox_to_anchor=(0.5, 1.13))
plt.tight_layout(); plt.savefig(out + "f5.png"); plt.close()

# ---- Şekil 6: yaş eğrileri ----
cu = np.array(RS["curve"])
fig, ax = plt.subplots(1, 2, figsize=(7.4, 3.0))
ax[0].plot(cu[:, 0], cu[:, 2], color=GRY, marker="o", ms=3, label="Son okumayı sürdürme")
ax[0].plot(cu[:, 0], cu[:, 1], color=NAVY, marker="o", ms=3, label="Seyrek mod (S)")
ax[0].axhline(RS["F"]["rmse30"], color=TEAL, ls="--", lw=1, label="Sık mod (F), 5 dk")
ax[0].set_xscale("log"); ax[0].set_xticks([5,15,30,60,120,240,480]); ax[0].set_xticklabels(["5","15","30","60","120","240","480"]); ax[0].minorticks_off(); ax[0].set_xlabel("Son okumanın yaşı (dk)"); ax[0].set_ylabel("RMSE, 30 dk (mg/dL)"); ax[0].legend(fontsize=6.5, frameon=False)
ax[1].plot(cu[:, 0], cu[:, 3], color=NAVY, marker="o", ms=3, label="Seyrek mod (S), medyan")
ax[1].axhline(R["interval"][("konformal", 30)]["width"], color=TEAL, ls="--", lw=1, label="Sık mod (F), ortalama")
ax[1].axhline(60, color=RED, ls=":", lw=1, label="Tekrar ölçüm eşiği (60)")
ax[1].set_xscale("log"); ax[1].set_xticks([5,15,30,60,120,240,480]); ax[1].set_xticklabels(["5","15","30","60","120","240","480"]); ax[1].minorticks_off(); ax[1].set_xlabel("Son okumanın yaşı (dk)"); ax[1].set_ylabel("%80 aralık genişliği (mg/dL)"); ax[1].legend(fontsize=6.5, frameon=False)
plt.tight_layout(); plt.savefig(out + "f6.png"); plt.close()

# ---- Şekil 7: alarm dengesi ----
roc = np.array(R["roc"]); rb = np.array(R["roc_base"])
fig, ax = plt.subplots(figsize=(4.6, 3.2))
ax.plot(rb[:, 2], rb[:, 1] * 100, color=GRY, marker="s", ms=4, label="Sensör değeri < eşik")
ax.plot(roc[:, 2], roc[:, 1] * 100, color=NAVY, marker="o", ms=4, label="Model öngörüsü (30 dk) < eşik")
for r_ in roc: ax.annotate(f"{int(r_[0])}", (r_[2], r_[1] * 100), xytext=(3, -9), textcoords="offset points", fontsize=6.5, color=NAVY)
for r_ in rb: ax.annotate(f"{int(r_[0])}", (r_[2], r_[1] * 100), xytext=(3, 3), textcoords="offset points", fontsize=6.5, color=GRY)
ax.set_xlabel("Yanlış alarm (alarm / hasta-gün)"); ax.set_ylabel("Yakalanan hipoglisemi olayı (%)"); ax.legend(fontsize=7, frameon=False, loc="lower right")
plt.tight_layout(); plt.savefig(out + "f7.png"); plt.close()

# ---- Şekil 8: karbonhidrat duyarlılığı ----
st = RS["simtruth"]; tk = sorted(st)
fig, ax = plt.subplots(1, 2, figsize=(7.4, 3.0))
for i, (nm, col) in enumerate([("Çocuk", RED), ("Ergen", ORG), ("Yetişkin", TEAL)]):
    ax[0].plot(tk, [st[t][i + 1] for t in tk], marker="o", ms=3, color=col, label=nm)
ax[0].plot(tk, [st[t][0] for t in tk], marker="o", ms=3, color=NAVY, lw=2, label="Tümü")
ax[0].set_xlabel("Öğünden sonra geçen süre (dk)"); ax[0].set_ylabel("+10 g karbonhidratın glikoza etkisi (mg/dL)"); ax[0].legend(fontsize=7, frameon=False)
sd_mc, sd_lin, rw, ctot = R["mc_arr"]
ax[1].scatter(sd_lin, sd_mc, s=4, alpha=0.3, color=NAVY)
mx = max(sd_lin.max(), sd_mc.max()); ax[1].plot([0, mx], [0, mx], color=GRY, lw=0.8)
ax[1].set_xlabel("Jacobian ile doğrusal yayılım (mg/dL)"); ax[1].set_ylabel("Monte Carlo (mg/dL)")
plt.tight_layout(); plt.savefig(out + "f8.png"); plt.close()
print("şekiller tamam, örnek gün:", pid, d0, "öngörü örneği:", pt)
