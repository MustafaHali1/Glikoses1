"""GlikoSes tahmin modellerinin 30 sanal hasta veri seti üzerinde doğrulanması.

Özellikler:
- Hasta bazlı bölme (20 eğitim / 5 doğrulama / 5 test hastası — data leakage yok).
- 20 dk ve 30 dk ufuklarında 4 model:
  1) Persistence (son ölçüm sabit)
  2) Doğrusal Ekstrapolasyon
  3) Fizyolojik Çekirdek (`glikoses_math.glikoz_tahmini`)
  4) Pürüzsüz `tanh` Aktivasyonlu Küçük MLP (saf NumPy + analitik geri yayılım; ReLU yok)
- Metrikler: Genel, Hipo (<70 mg/dL) ve Hiper (>180 mg/dL) için MAE, RMSE,
  Clarke Hata Izgarası (A, B, C, D, E %), Zaman Kazancı (Time Gain) ve Wilcoxon testi.
"""

from __future__ import annotations

import csv
import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np
from scipy.stats import wilcoxon

from .model import VARSAYILAN_PARAMETRELER, ModelParametreleri, glikoz_tahmini

EGITIM_HASTALARI = (
    [f"cocuk_{i:02d}" for i in range(1, 8)]
    + [f"ergen_{i:02d}" for i in range(1, 8)]
    + [f"yetiskin_{i:02d}" for i in range(1, 7)]
)
DOGRULAMA_HASTALARI = [
    "cocuk_08",
    "ergen_08",
    "ergen_09",
    "yetiskin_07",
    "yetiskin_08",
]
TEST_HASTALARI = [
    "cocuk_09",
    "cocuk_10",
    "ergen_10",
    "yetiskin_09",
    "yetiskin_10",
]


@dataclass
class HastaSerisi:
    hasta_id: str
    grup: str
    zaman_dk: np.ndarray
    glikoz: np.ndarray
    cho: np.ndarray
    insulin: np.ndarray
    egzersiz: np.ndarray


_PROJE_KOKU = Path(__file__).resolve().parents[2]
_VARSAYILAN_SIMULE_CSV = _PROJE_KOKU / "veri_setleri" / "simule_30hasta" / "simglucose_30hasta.csv"
_VARSAYILAN_CIKTI_JSON = _PROJE_KOKU / "veri_setleri" / "simule_30hasta" / "dogrulama_sonuclari.json"


def veri_seti_yukle(csv_yolu: Path | str = _VARSAYILAN_SIMULE_CSV) -> dict[str, HastaSerisi]:
    """CSV dosyasını hasta bazlı zaman serisi sözlüğüne yükler."""
    yol = Path(csv_yolu)
    gruplar: dict[str, list[dict[str, float | str]]] = {}
    with yol.open("r", encoding="utf-8") as f:
        okuyucu = csv.DictReader(f)
        for satir in okuyucu:
            hid = satir["hasta_id"]
            gruplar.setdefault(hid, []).append(satir)

    sonuc: dict[str, HastaSerisi] = {}
    for hid, satirlar in gruplar.items():
        satirlar.sort(key=lambda r: float(r["zaman_dk"]))
        sonuc[hid] = HastaSerisi(
            hasta_id=hid,
            grup=str(satirlar[0]["grup"]),
            zaman_dk=np.array([float(r["zaman_dk"]) for r in satirlar], dtype=float),
            glikoz=np.array([float(r["glikoz_mg_dl"]) for r in satirlar], dtype=float),
            cho=np.array([float(r["cho_g"]) for r in satirlar], dtype=float),
            insulin=np.array([float(r["insulin_u"]) for r in satirlar], dtype=float),
            egzersiz=np.array([float(r["egzersiz_met_s"]) for r in satirlar], dtype=float),
        )
    return sonuc


def orneklem_olustur(
    seriler: dict[str, HastaSerisi],
    hasta_id_listesi: list[str],
    ufuk_dk: int,
    gecmis_pencere_adim: int = 36,
) -> dict[str, Any]:
    """Verilen hasta listesi için sızıntısız özellik matrisi, gerçek hedef ve fizyolojik tahmin üretir."""
    adim_dk = 5
    ufuk_adim = ufuk_dk // adim_dk
    ozellik_listesi: list[list[float]] = []
    g_mevcut_list: list[float] = []
    y_gercek_list: list[float] = []
    dogrusal_list: list[float] = []
    fizyo_list: list[float] = []
    hasta_etiketleri: list[str] = []

    params: ModelParametreleri = VARSAYILAN_PARAMETRELER

    for hid in hasta_id_listesi:
        s = seriler[hid]
        n = len(s.glikoz)
        for idx in range(gecmis_pencere_adim, n - ufuk_adim):
            g_t = float(s.glikoz[idx])
            g_hedef = float(s.glikoz[idx + ufuk_adim])

            # Doğrusal ekstrapolasyon (son 15 dakikalık eğim)
            egim_15dk = (g_t - float(s.glikoz[idx - 3])) / 15.0
            tahmin_dogrusal = float(np.clip(g_t + egim_15dk * ufuk_dk, 20.0, 600.0))

            # Fizyolojik çekirdek: geçmiş penceredeki aktif olayların artımsal katkısı
            delta_fizyo = 0.0
            bas_idx = idx - gecmis_pencere_adim
            cho_60 = 0.0
            cho_180 = 0.0
            u_60 = 0.0
            u_180 = 0.0
            e_60 = 0.0
            e_180 = 0.0

            for k in range(bas_idx, idx + 1):
                c_k = float(s.cho[k])
                u_k = float(s.insulin[k])
                e_k = float(s.egzersiz[k])
                if c_k == 0.0 and u_k == 0.0 and e_k == 0.0:
                    continue
                gecen_dk = float((idx - k) * adim_dk)
                cho_180 += c_k
                u_180 += u_k
                e_180 += e_k
                if gecen_dk <= 60.0:
                    cho_60 += c_k
                    u_60 += u_k
                    e_60 += e_k

                g_sonra = float(glikoz_tahmini(gecen_dk + ufuk_dk, 0.0, c_k, e_k, u_k, params=params))
                g_simdi = float(glikoz_tahmini(gecen_dk, 0.0, c_k, e_k, u_k, params=params))
                delta_fizyo += g_sonra - g_simdi

            tahmin_fizyo = float(np.clip(g_t + delta_fizyo, 20.0, 600.0))

            ozellik_listesi.append(
                [
                    g_t,
                    g_t - float(s.glikoz[idx - 1]),
                    g_t - float(s.glikoz[idx - 3]),
                    g_t - float(s.glikoz[idx - 6]),
                    cho_60,
                    cho_180,
                    u_60,
                    u_180,
                    e_60,
                    e_180,
                ]
            )
            g_mevcut_list.append(g_t)
            y_gercek_list.append(g_hedef)
            dogrusal_list.append(tahmin_dogrusal)
            fizyo_list.append(tahmin_fizyo)
            hasta_etiketleri.append(hid)

    return {
        "X": np.asarray(ozellik_listesi, dtype=float),
        "g_mevcut": np.asarray(g_mevcut_list, dtype=float),
        "y_gercek": np.asarray(y_gercek_list, dtype=float),
        "tahmin_persistence": np.asarray(g_mevcut_list, dtype=float),
        "tahmin_dogrusal": np.asarray(dogrusal_list, dtype=float),
        "tahmin_fizyolojik": np.asarray(fizyo_list, dtype=float),
        "hasta_etiketleri": hasta_etiketleri,
    }


class PuruzsuzTanhMLP:
    """Saf NumPy ile C^infty pürüzsüz tanh aktivasyonlu küçük MLP (ReLU içermez)."""

    def __init__(
        self,
        girdi_boyutu: int = 10,
        gizli1: int = 24,
        gizli2: int = 16,
        seed: int = 42,
    ) -> None:
        rng = np.random.default_rng(seed)
        self.w1 = rng.normal(0.0, np.sqrt(1.0 / girdi_boyutu), size=(girdi_boyutu, gizli1))
        self.b1 = np.zeros(gizli1, dtype=float)
        self.w2 = rng.normal(0.0, np.sqrt(1.0 / gizli1), size=(gizli1, gizli2))
        self.b2 = np.zeros(gizli2, dtype=float)
        self.w3 = rng.normal(0.0, np.sqrt(1.0 / gizli2), size=(gizli2, 1))
        self.b3 = np.zeros(1, dtype=float)
        self.x_ort = np.zeros(girdi_boyutu, dtype=float)
        self.x_std = np.ones(girdi_boyutu, dtype=float)

    def _ileri(self, x_norm: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        h1 = np.tanh(x_norm @ self.w1 + self.b1)
        h2 = np.tanh(h1 @ self.w2 + self.b2)
        cikti = h2 @ self.w3 + self.b3
        return h1, h2, cikti

    def tahmin_et(self, x: np.ndarray, g_mevcut: np.ndarray) -> np.ndarray:
        x_norm = (x - self.x_ort) / self.x_std
        _, _, delta = self._ileri(x_norm)
        return np.clip(g_mevcut + delta[:, 0], 20.0, 600.0)

    def egit(
        self,
        x_egitim: np.ndarray,
        g_egitim: np.ndarray,
        y_egitim: np.ndarray,
        x_dogr: np.ndarray,
        g_dogr: np.ndarray,
        y_dogr: np.ndarray,
        epoch: int = 80,
        batch_boyutu: int = 256,
        lr: float = 3e-3,
        l2_reg: float = 1e-4,
        seed: int = 42,
    ) -> None:
        self.x_ort = np.mean(x_egitim, axis=0)
        self.x_std = np.maximum(np.std(x_egitim, axis=0), 1e-6)
        x_tr = (x_egitim - self.x_ort) / self.x_std
        dy_tr = (y_egitim - g_egitim)[:, np.newaxis]

        rng = np.random.default_rng(seed)
        n = x_tr.shape[0]

        # Adam durumu
        parametreler = [self.w1, self.b1, self.w2, self.b2, self.w3, self.b3]
        m = [np.zeros_like(p) for p in parametreler]
        v = [np.zeros_like(p) for p in parametreler]
        adim = 0

        en_iyi_val_rmse = float("inf")
        en_iyi_agirliklar = [p.copy() for p in parametreler]

        for _ in range(epoch):
            indisler = rng.permutation(n)
            for bas in range(0, n, batch_boyutu):
                b_idx = indisler[bas : bas + batch_boyutu]
                xb = x_tr[b_idx]
                yb = dy_tr[b_idx]
                m_b = float(len(b_idx))

                h1, h2, cikti = self._ileri(xb)
                hata = cikti - yb

                d_cikti = (2.0 / m_b) * hata
                dw3 = h2.T @ d_cikti + l2_reg * self.w3
                db3 = np.sum(d_cikti, axis=0)

                dh2 = (d_cikti @ self.w3.T) * (1.0 - h2 ** 2)
                dw2 = h1.T @ dh2 + l2_reg * self.w2
                db2 = np.sum(dh2, axis=0)

                dh1 = (dh2 @ self.w2.T) * (1.0 - h1 ** 2)
                dw1 = xb.T @ dh1 + l2_reg * self.w1
                db1 = np.sum(dh1, axis=0)

                gradlar = [dw1, db1, dw2, db2, dw3, db3]
                adim += 1
                for i, (p, g) in enumerate(zip(parametreler, gradlar)):
                    m[i] = 0.9 * m[i] + 0.1 * g
                    v[i] = 0.999 * v[i] + 0.001 * (g ** 2)
                    m_hat = m[i] / (1.0 - 0.9 ** adim)
                    v_hat = v[i] / (1.0 - 0.999 ** adim)
                    p -= lr * m_hat / (np.sqrt(v_hat) + 1e-8)

            val_pred = self.tahmin_et(x_dogr, g_dogr)
            val_rmse = float(np.sqrt(np.mean((val_pred - y_dogr) ** 2)))
            if val_rmse < en_iyi_val_rmse:
                en_iyi_val_rmse = val_rmse
                en_iyi_agirliklar = [p.copy() for p in parametreler]

        self.w1, self.b1, self.w2, self.b2, self.w3, self.b3 = en_iyi_agirliklar


def clarke_hata_izgarasi(y_gercek: np.ndarray, y_tahmin: np.ndarray) -> dict[str, float]:
    """Standart Clarke Hata Izgarası (A, B, C, D, E yüzdeleri) hesaplar."""
    ref = np.asarray(y_gercek, dtype=float)
    pred = np.asarray(y_tahmin, dtype=float)
    n = len(ref)
    if n == 0:
        return {"A": 0.0, "B": 0.0, "C": 0.0, "D": 0.0, "E": 0.0}

    sayac = {"A": 0, "B": 0, "C": 0, "D": 0, "E": 0}
    for r, p in zip(ref, pred):
        if (r <= 70 and p <= 70) or (0.8 * r <= p <= 1.2 * r):
            sayac["A"] += 1
        elif (r >= 180 and p <= 70) or (r <= 70 and p >= 180):
            sayac["E"] += 1
        elif ((70 <= r <= 290) and (p >= r + 110)) or ((130 <= r <= 180) and (p <= (7.0 / 5.0) * r - 182.0)):
            sayac["C"] += 1
        elif (r >= 240 and (70 <= p <= 180)) or (r <= 175.0 / 3.0 and (70 <= p <= 180)) or (
            (175.0 / 3.0 <= r <= 70) and (p >= (6.0 / 5.0) * r)
        ):
            sayac["D"] += 1
        else:
            sayac["B"] += 1

    return {k: round(100.0 * v / n, 2) for k, v in sayac.items()}


def zaman_kazanci_hesapla(
    y_gercek: np.ndarray,
    y_tahmin: np.ndarray,
    ufuk_dk: int,
    adim_dk: int = 5,
) -> float:
    """RMSE'yi en aza indiren kayma (lag) üzerinden Zaman Kazancı (Time Gain, dk) hesaplar."""
    max_kayma = ufuk_dk // adim_dk
    en_iyi_lag_adim = 0
    en_iyi_rmse = float("inf")
    for lag in range(0, max_kayma + 1):
        if lag == 0:
            err = y_tahmin - y_gercek
        else:
            err = y_tahmin[:-lag] - y_gercek[lag:]
        rmse = float(np.sqrt(np.mean(err ** 2)))
        if rmse < en_iyi_rmse:
            en_iyi_rmse = rmse
            en_iyi_lag_adim = lag
    return float(ufuk_dk - en_iyi_lag_adim * adim_dk)


def metrikleri_hesapla(
    y_gercek: np.ndarray,
    y_tahmin: np.ndarray,
    ufuk_dk: int,
) -> dict[str, Any]:
    """Genel + Hipo (<70) + Hiper (>180) MAE, RMSE, Clarke ve Zaman Kazancı döndürür."""
    hata = y_tahmin - y_gercek
    abs_hata = np.abs(hata)

    def _bolge(maske: np.ndarray) -> dict[str, float | int]:
        if not np.any(maske):
            return {"n": 0, "mae": 0.0, "rmse": 0.0}
        return {
            "n": int(np.sum(maske)),
            "mae": round(float(np.mean(abs_hata[maske])), 3),
            "rmse": round(float(np.sqrt(np.mean(hata[maske] ** 2))), 3),
        }

    hipo_maske = y_gercek < 70.0
    hiper_maske = y_gercek > 180.0

    return {
        "genel": {
            "n": int(len(y_gercek)),
            "mae": round(float(np.mean(abs_hata)), 3),
            "rmse": round(float(np.sqrt(np.mean(hata ** 2))), 3),
        },
        "hipo": _bolge(hipo_maske),
        "hiper": _bolge(hiper_maske),
        "clarke_yuzde": clarke_hata_izgarasi(y_gercek, y_tahmin),
        "zaman_kazanci_dk": zaman_kazanci_hesapla(y_gercek, y_tahmin, ufuk_dk=ufuk_dk),
    }


def dogrulama_calistir(
    csv_yolu: Path | str = _VARSAYILAN_SIMULE_CSV,
    cikti_json: Path | str = _VARSAYILAN_CIKTI_JSON,
) -> dict[str, Any]:
    """20 eğitim / 5 doğrulama / 5 test bölmesiyle 20 dk ve 30 dk doğrulamasını çalıştırır."""
    seriler = veri_seti_yukle(csv_yolu)
    sonuclar: dict[str, Any] = {
        "veri_seti": str(csv_yolu),
        "bolme": {
            "egitim_sayisi": len(EGITIM_HASTALARI),
            "dogrulama_sayisi": len(DOGRULAMA_HASTALARI),
            "test_sayisi": len(TEST_HASTALARI),
            "egitim_hastalari": EGITIM_HASTALARI,
            "dogrulama_hastalari": DOGRULAMA_HASTALARI,
            "test_hastalari": TEST_HASTALARI,
        },
        "ufuklar": {},
    }

    for ufuk_dk in (20, 30):
        egitim = orneklem_olustur(seriler, EGITIM_HASTALARI, ufuk_dk=ufuk_dk)
        dogr = orneklem_olustur(seriler, DOGRULAMA_HASTALARI, ufuk_dk=ufuk_dk)
        test = orneklem_olustur(seriler, TEST_HASTALARI, ufuk_dk=ufuk_dk)

        mlp = PuruzsuzTanhMLP(girdi_boyutu=egitim["X"].shape[1], gizli1=24, gizli2=16, seed=42 + ufuk_dk)
        mlp.egit(
            egitim["X"],
            egitim["g_mevcut"],
            egitim["y_gercek"],
            dogr["X"],
            dogr["g_mevcut"],
            dogr["y_gercek"],
        )
        tahmin_mlp = mlp.tahmin_et(test["X"], test["g_mevcut"])

        y_test = test["y_gercek"]
        modeller = {
            "persistence": test["tahmin_persistence"],
            "dogrusal_ekstrapolasyon": test["tahmin_dogrusal"],
            "fizyolojik_cekirdek": test["tahmin_fizyolojik"],
            "puruzsuz_tanh_mlp": tahmin_mlp,
        }

        ufuk_rapor: dict[str, Any] = {"modeller": {}, "wilcoxon_testleri": {}}
        for ad, y_pred in modeller.items():
            ufuk_rapor["modeller"][ad] = metrikleri_hesapla(y_test, y_pred, ufuk_dk=ufuk_dk)

        # Wilcoxon eşleştirilmiş işaretli sıra testleri (Persistence referansına karşı)
        err_pers = np.abs(modeller["persistence"] - y_test)
        for ad in ("dogrusal_ekstrapolasyon", "fizyolojik_cekirdek", "puruzsuz_tanh_mlp"):
            err_mod = np.abs(modeller[ad] - y_test)
            stat, p_val = wilcoxon(err_mod, err_pers)
            ufuk_rapor["wilcoxon_testleri"][f"{ad}_vs_persistence"] = {
                "istatistik": float(stat),
                "p_degeri": float(p_val),
                "anlamli_p_0_05": bool(p_val < 0.05),
            }

        stat_mf, p_mf = wilcoxon(
            np.abs(modeller["puruzsuz_tanh_mlp"] - y_test),
            np.abs(modeller["fizyolojik_cekirdek"] - y_test),
        )
        ufuk_rapor["wilcoxon_testleri"]["puruzsuz_tanh_mlp_vs_fizyolojik"] = {
            "istatistik": float(stat_mf),
            "p_degeri": float(p_mf),
            "anlamli_p_0_05": bool(p_mf < 0.05),
        }

        sonuclar["ufuklar"][f"{ufuk_dk}dk"] = ufuk_rapor

    cikti_yol = Path(cikti_json)
    cikti_yol.parent.mkdir(parents=True, exist_ok=True)
    with cikti_yol.open("w", encoding="utf-8") as f:
        json.dump(sonuclar, f, ensure_ascii=False, indent=2)

    return sonuclar


def ozet_yazdir(sonuclar: dict[str, Any]) -> None:
    """Doğrulama sonuçlarını okunaklı tablo halinde ekrana yazdırır."""
    for ufuk_key, ufuk_veri in sonuclar["ufuklar"].items():
        print(f"\n=== {ufuk_key.upper()} TAHMİN DOĞRULAMA SONUÇLARI (Test = 5 Hasta) ===")
        baslik = f"{'Model':<26} {'MAE':>7} {'RMSE':>7} {'HipoMAE':>8} {'HiperMAE':>9} {'Clarke A%':>10} {'A+B%':>7} {'TG(dk)':>7}"
        print(baslik)
        print("-" * len(baslik))
        for ad, m in ufuk_veri["modeller"].items():
            cl = m["clarke_yuzde"]
            ab = round(cl["A"] + cl["B"], 2)
            print(
                f"{ad:<26} {m['genel']['mae']:>7.2f} {m['genel']['rmse']:>7.2f} "
                f"{m['hipo']['mae']:>8.2f} {m['hiper']['mae']:>9.2f} "
                f"{cl['A']:>10.2f} {ab:>7.2f} {m['zaman_kazanci_dk']:>7.1f}"
            )
        print("Wilcoxon Testleri:")
        for w_ad, w_v in ufuk_veri["wilcoxon_testleri"].items():
            print(f"  - {w_ad}: p = {w_v['p_degeri']:.3e} (anlamlı={w_v['anlamli_p_0_05']})")


if __name__ == "__main__":
    sonuc = dogrulama_calistir()
    ozet_yazdir(sonuc)
