"""Sanal hasta veri seti üretimi (tekrarlanabilir, tohumlu)."""
import sys
import numpy as np, pandas as pd
from collections import defaultdict
from simcore import make_patients, Engine, calibrate, N

SENARYOLAR = ["normal", "atlanan_ogun", "yuksek_karb", "gece_hipo", "egzersiz"]
SENARYO_P = [0.45, 0.12, 0.15, 0.15, 0.13]


def uret(days=63, seed=7, patient_seed=2026, verbose=False):
    P = make_patients(patient_seed)
    isf, cr = calibrate(P)
    r = np.random.default_rng(seed)
    STEPS = days * 1440
    NB = STEPS // 5
    E = np.zeros((STEPS, N), np.float32)
    ev = defaultdict(list)           # dakika -> olaylar
    gun_senaryo = np.empty((days, N), dtype=object)

    def lognorm(sd):
        return float(np.exp(r.normal(0, sd)))

    for n in range(N):
        for d in range(days):
            sc = r.choice(SENARYOLAR, p=SENARYO_P)
            gun_senaryo[d, n] = sc
            base = d * 1440
            typ = P["carb_typ"][n]
            meals = [("kahvalti", 7.5 * 60 + r.normal(0, 25), 0.8),
                     ("ogle", 12.5 * 60 + r.normal(0, 35), 1.1),
                     ("aksam", 19.0 * 60 + r.normal(0, 35), 1.2)]
            skip_i = r.integers(0, 3) if sc == "atlanan_ogun" else -1
            big_i = r.integers(0, 3) if sc == "yuksek_karb" else -1
            for i, (nm, t, share) in enumerate(meals):
                c = float(np.clip(typ * share * lognorm(0.25), 12, 140))
                bolus_dec_factor = 1.0
                if i == big_i:
                    c = float(np.clip(c * r.uniform(1.6, 2.1), 30, 170))
                    est = c * r.uniform(0.7, 0.9)
                else:
                    est = c * lognorm(0.18)
                est = max(5.0, round(est / 5) * 5)
                if sc == "gece_hipo" and i == 2:
                    bolus_dec_factor = r.uniform(1.3, 1.7)
                if sc == "egzersiz" and i == 2 and r.random() < 0.5:
                    bolus_dec_factor = 0.8
                if sc == "normal" and r.random() < 0.06:
                    bolus_dec_factor = r.uniform(1.4, 1.9)      # doz fazla
                tm = int(base + t)
                lead = int(r.integers(0, 16))
                if i == skip_i:
                    if r.random() < 0.6:          # öğün atlandı ama doz yine de yapıldı
                        ev[tm - lead].append(("bolus", n, est, bolus_dec_factor))
                    continue
                ev[tm - lead].append(("bolus", n, est, bolus_dec_factor))
                ev[tm].append(("meal", n, c, est, float(r.uniform(0.75, 1.4))))
            # ara öğün (çoğunlukla dozsuz)
            if r.random() < 0.4:
                c = float(r.uniform(12, 30)); tm = int(base + 16 * 60 + r.normal(0, 30))
                ev[tm].append(("meal", n, c, max(5.0, round(c / 5) * 5), float(r.uniform(0.75, 1.3))))
                if r.random() < 0.35:
                    ev[tm - 5].append(("bolus", n, max(5.0, round(c / 5) * 5), 1.0))
            # egzersiz
            if sc == "gece_hipo":
                ts = int(base + 17.0 * 60 + r.integers(0, 150)); dur = int(r.integers(45, 91)); inten = r.uniform(0.7, 1.0)
            elif sc == "egzersiz":
                ts = int(base + 15 * 60 + r.integers(0, 150)); dur = int(r.integers(30, 61)); inten = r.uniform(0.4, 0.9)
            elif r.random() < 0.12:
                ts = int(base + r.integers(8 * 60, 20 * 60)); dur = int(r.integers(20, 46)); inten = r.uniform(0.3, 0.7)
            else:
                ts = None
            if ts is not None and ts + dur < STEPS:
                E[ts:ts + dur, n] = inten
            # yatmadan önce düzeltme / ölçüm
            ev[int(base + 22.5 * 60)].append(("yatis", n, 0.0, 0.0))

    # günlük duyarlılık / kayma
    sens_day = np.exp(r.normal(0, 0.18, (days, N)))
    sick = r.random((days, N)) < 0.05
    sens_day[sick] *= 0.7
    drift_day = r.normal(0, 1, (days, N)) * P["drift_sd"] * 0.5
    dawn_mult = np.where(sick, 1.5, 1.0)

    agg = r.uniform(0.85, 1.3, N)          # hastanın doz eğilimi
    eng = Engine(P)
    idx_all = np.arange(N)
    cgm = P["Gb"].copy()
    noise = np.zeros(N)
    last_bolus = np.full(N, -10_000)
    last_rescue = np.full(N, -10_000)
    rec = {k: np.zeros((NB, N), np.float32) for k in
           ["cgm", "g", "cho_g", "cho_b", "bolus", "E"]}
    resc = defaultdict(list)

    for t in range(STEPS):
        b = t // 5
        for e in resc.pop(t, []):
            ev[t].append(e)
        for e in ev.pop(t, []):
            k = e[0]
            if k == "meal":
                _, n, c, est, mult = e
                eng.meal(n, c, mult)
                rec["cho_g"][b, n] += c; rec["cho_b"][b, n] += est
            elif k in ("bolus", "yatis"):
                n = e[1]
                g = cgm[n]
                if k == "bolus":
                    est, f = e[2], e[3]
                    retry = e[4] if len(e) > 4 else 0
                    if g < 65 and retry == 0:       # düşükken doz ertelenir
                        ev[t + 25].append(("bolus", n, est, f, 1))
                        continue
                    f = f * agg[n]
                    dose = est / cr[n]
                    if g > 140 and t - last_bolus[n] > 150:
                        dose += (g - 110) / isf[n]
                    dose *= f
                    if g < 90:
                        dose *= 0.5
                    if g < 65:
                        dose = 0.0
                else:                       # yatmadan düzeltme
                    dose = 0.0
                    if g > 180:
                        dose = 0.8 * (g - 120) / isf[n]
                dose = round(dose, 1)
                if dose > 0:
                    eng.bolus(n, dose)
                    rec["bolus"][b, n] += dose
                    last_bolus[n] = t
            elif k == "rescue":
                n = e[1]
                eng.meal(n, 15.0, 0.5)
                rec["cho_g"][b, n] += 15.0; rec["cho_b"][b, n] += 15.0
        dm = (t % 1440) / 60.0
        d = t // 1440
        dawn = np.exp(-0.5 * ((dm - 6.0) / 1.5) ** 2) * dawn_mult[d]
        eng.step(E[t].astype(float), dawn, sens_day[d], drift_day[d])
        if t % 5 == 4:
            noise = 0.8 * noise + 0.6 * P["cgm_sd"] * r.standard_normal(N)
            cgm = np.clip(eng.Gi + noise, 40, 400)
            rec["cgm"][b] = cgm
            rec["g"][b] = eng.G
            rec["E"][b] = E[t]
            # hipoglisemi tedavisi: 65 altı ve son 30 dk'da tedavi yoksa
            low = (cgm < 65) & (t - last_rescue > 30)
            for n in np.where(low)[0]:
                night = (dm >= 23.0) or (dm < 6.5)
                p = 0.2 if night else 0.7
                if r.random() < p:
                    resc[t + int(r.integers(5, 11))].append(("rescue", n))
                    last_rescue[n] = t

    rows = []
    tt = np.arange(NB) * 5
    for n in range(N):
        df = pd.DataFrame({
            "hasta_id": n + 1,
            "grup": P["group"][n],
            "gun": tt // 1440 + 1,
            "dakika": tt,
            "saat": (tt % 1440) / 60.0,
            "senaryo": [gun_senaryo[x, n] for x in tt // 1440],
            "cgm": rec["cgm"][:, n].round(1),
            "gercek_glikoz": rec["g"][:, n].round(1),
            "cho_gercek_g": rec["cho_g"][:, n].round(1),
            "cho_beyan_g": rec["cho_b"][:, n].round(1),
            "bolus_u": rec["bolus"][:, n].round(1),
            "bazal_uh": round(float(P["basal_uh"][n]), 3),
            "egzersiz_e": rec["E"][:, n].round(2),
        })
        rows.append(df)
    out = pd.concat(rows, ignore_index=True)
    meta = dict(P=P, isf=isf, cr=cr)
    return out, meta


if __name__ == "__main__":
    import time
    t0 = time.time()
    df, meta = uret()
    df.to_csv("veri.csv.gz", index=False, compression="gzip")
    import pickle
    pickle.dump(meta, open("meta.pkl", "wb"))
    print(df.shape, round(time.time() - t0), "sn")
