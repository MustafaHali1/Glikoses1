"""GlikoSes simülatör çekirdeği.
Bergman minimal modeli + iki bölmeli öğün emilimi + deri altı insülin farmakokinetiği
+ egzersiz (anlık glikoz tüketimi ve gecikmeli insülin duyarlılığı artışı) + sabah yükselişi
+ karşı-düzenleyici (glukagon benzeri) terim. Birimler: glikoz mg/dL, zaman dk, insülin U.
"""
import numpy as np

GROUPS = ["cocuk"] * 10 + ["ergen"] * 10 + ["yetiskin"] * 10
N = 30


def make_patients(seed=2026):
    r = np.random.default_rng(seed)
    P = {}
    g = np.array(GROUPS)
    bw = np.where(g == "cocuk", r.uniform(22, 38, N),
         np.where(g == "ergen", r.uniform(42, 65, N), r.uniform(62, 95, N)))
    P["group"] = g
    P["bw"] = bw
    P["Gb"] = r.uniform(100, 130, N)
    P["p1"] = r.uniform(0.005, 0.009, N)
    P["p2"] = 0.02 * np.exp(r.normal(0, 0.15, N))
    sens_scale = np.where(g == "cocuk", 1.4, np.where(g == "ergen", 0.8, 1.0))
    P["p3"] = 3.2e-5 * sens_scale * np.exp(r.normal(0, 0.18, N))
    P["Vg"] = 1.7 * bw * np.exp(r.normal(0, 0.06, N))          # dL
    P["Vi"] = 120.0 * bw                                         # mL
    P["tau_g"] = np.where(g == "cocuk", 40, 45) * np.exp(r.normal(0, 0.12, N))
    P["ki"] = 1.0 / (np.where(g == "cocuk", 45, 52) * np.exp(r.normal(0, 0.1, N)))
    P["kex"] = 0.014 * np.exp(r.normal(0, 0.2, N))
    P["ex_gain"] = 1.0 * np.exp(r.normal(0, 0.2, N))
    P["dawn"] = r.uniform(0.0, 0.22, N)
    P["drift_sd"] = r.uniform(0.05, 0.15, N)
    P["tau_i"] = r.uniform(5, 9, N)                              # interstisyel gecikme (dk)
    P["cgm_sd"] = r.uniform(3.5, 6.5, N)
    P["basal_uh"] = bw * 0.2 / 24 * np.where(g == "cocuk", 1.0, 1.1)
    P["carb_typ"] = np.where(g == "cocuk", 40, np.where(g == "ergen", 62, 58)).astype(float)
    return P


class Engine:
    KE = 0.12
    F = 0.85

    def __init__(self, P):
        self.P = P
        n = len(P["bw"])
        z = np.zeros(n)
        self.G = P["Gb"].copy(); self.Gi = P["Gb"].copy()
        self.Q1 = z.copy(); self.Q2 = z.copy()
        self.S1 = z.copy(); self.S2 = z.copy()
        self.I = z.copy(); self.X = z.copy(); self.Y = z.copy()
        self.tau_g = P["tau_g"].copy()

    def step(self, E, dawn_shape, sens, drift):
        P = self.P
        kg = 1.0 / self.tau_g
        ra = self.F * kg * self.Q2                                # mg/dk
        dQ1 = -kg * self.Q1
        dQ2 = kg * (self.Q1 - self.Q2)
        dS1 = -P["ki"] * self.S1
        dS2 = P["ki"] * (self.S1 - self.S2)
        dI = -self.KE * self.I + 1e6 * P["ki"] * self.S2 / P["Vi"]
        dX = -P["p2"] * self.X + P["p3"] * sens * (1 + P["ex_gain"] * self.Y) * self.I
        dY = E / 60.0 - self.Y / 180.0
        G = self.G
        cr = 0.05 * np.maximum(0.0, 80.0 - G)
        dG = (-P["p1"] * (G - P["Gb"]) - self.X * G - P["kex"] * E * G
              + ra / P["Vg"] + P["dawn"] * dawn_shape + drift + cr)
        dGi = (G - self.Gi) / P["tau_i"]
        self.Q1 += dQ1; self.Q2 += dQ2; self.S1 += dS1; self.S2 += dS2
        self.I += dI; self.X += dX; self.Y += dY
        self.G = np.clip(G + dG, 20.0, 600.0)
        self.Gi += dGi

    def meal(self, idx, grams, tau_mult=1.0):
        self.Q1[idx] += grams * 1000.0
        self.tau_g[idx] = self.P["tau_g"][idx] * tau_mult

    def bolus(self, idx, units):
        self.S1[idx] += units


def calibrate(P):
    """Her hasta için karbonhidrat oranı (CR, g/U) ve duyarlılık faktörü (ISF, mg/dL/U)."""
    n = len(P["bw"])
    one = np.ones(n); zero = np.zeros(n)
    dawn0 = 0.0
    # ISF: 1 U'nun glikozu en çok ne kadar düşürdüğü
    eng = Engine(P)
    eng.bolus(np.arange(n), one)
    gmin = eng.G.copy()
    for _ in range(480):
        eng.step(zero, dawn0, one, 0.0)
        gmin = np.minimum(gmin, eng.G)
    isf = (P["Gb"] - gmin)
    # CR: 50 g öğünde 7 saatlik glikoz sapma alanı (AUC) sıfırlanacak doz (ikili arama)
    lo = np.zeros(n); hi = np.full(n, 30.0)
    for _ in range(18):
        mid = (lo + hi) / 2
        eng = Engine(P)
        eng.meal(np.arange(n), 50.0)
        eng.bolus(np.arange(n), mid)
        auc = np.zeros(n)
        for _ in range(420):
            eng.step(zero, dawn0, one, 0.0)
            auc += eng.G - P["Gb"]
        over = auc < 0
        hi = np.where(over, mid, hi)
        lo = np.where(over, lo, mid)
    dose50 = (lo + hi) / 2
    cr = 50.0 / dose50
    return isf, cr


if __name__ == "__main__":
    P = make_patients()
    isf, cr = calibrate(P)
    for k in range(N):
        print(P["group"][k], round(P["bw"][k]), "ISF", round(isf[k], 1), "CR", round(cr[k], 1))
    # insülinsiz 50 g öğün
    eng = Engine(P); eng.meal(np.arange(N), 50.0)
    pk = np.zeros(N)
    for t in range(360):
        eng.step(np.zeros(N), 0.0, np.ones(N), 0.0); pk = np.maximum(pk, eng.G - P["Gb"])
    print("insülinsiz 50 g tepe artışı:", pk.round(0))
