"""Gerçek klinik veri seti (ShanghaiT1DM - Figshare) üzerinde GlikoSes doğrulaması.

Kaynak: Zhao et al., ShanghaiT1DM & ShanghaiT2DM Datasets (DOI: 10.6084/m9.figshare.20425518).
12 benzersiz Tip 1 diyabet hastasına ait 16 Excel kaydını (15 dakikalık CGM örneklemesi)
hasta bazlı sızıntısız bölme (8 eğitim / 4 test hastası) ile değerlendirir.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any

import numpy as np
import pandas as pd
from scipy.stats import wilcoxon

_PROJE_KOKU = Path(__file__).resolve().parents[2]
_MAT_YOLU = _PROJE_KOKU / "matematik_modeli"
if str(_MAT_YOLU) not in sys.path:
    sys.path.insert(0, str(_MAT_YOLU))

from glikoses_math.dogrulama import PuruzsuzTanhMLP, clarke_hata_izgarasi
from glikoses_math.model import VARSAYILAN_PARAMETRELER, glikoz_tahmini

SHANGHAI_KLASOR = Path(__file__).resolve().parent / "Shanghai_DM" / "Shanghai_T1DM"
CIKTI_JSON = Path(__file__).resolve().parent / "gercek_veri_shanghai_sonuclari.json"


def _sayi_cikart(deger: Any) -> float:
    """Metin veya sayısal hücreden güvenli biçimde float değer çıkarır."""
    if pd.isna(deger):
        return 0.0
    if isinstance(deger, (int, float)):
        return float(deger)
    eslesme = re.findall(r"\d+(?:\.\d+)?", str(deger))
    return float(eslesme[0]) if eslesme else 0.0


def _yemek_cho_tahmini(deger: Any) -> float:
    """Serbest metin diyet kaydı varsa standart öğün karbonhidratı (45 g) atar."""
    if pd.isna(deger):
        return 0.0
    metin = str(deger).strip().lower()
    if not metin or metin in {"data not available", "nan", "none", "-"}:
        return 0.0
    return 45.0


def shanghai_yukle(klasor: Path = SHANGHAI_KLASOR) -> dict[str, list[pd.DataFrame]]:
    """Tüm Shanghai_T1DM Excel dosyalarını hasta ID'sine göre gruplayarak yükler."""
    dosyalar = sorted(list(klasor.glob("*.xls*")))
    hasta_gruplari: dict[str, list[pd.DataFrame]] = {}

    for dosya in dosyalar:
        hasta_id = dosya.name.split("_")[0]
        df = pd.read_excel(dosya)
        sutunlar = {c.lower().strip(): c for c in df.columns}
        cgm_sutun = next((c for k, c in sutunlar.items() if "cgm" in k), None)
        tarih_sutun = next((c for k, c in sutunlar.items() if "date" in k or "time" in k), None)
        if cgm_sutun is None or tarih_sutun is None:
            continue

        diyet_sutun = next((c for k, c in sutunlar.items() if "dietary" in k), None)
        bolus_sutun = next((c for k, c in sutunlar.items() if "bolus" in k), None)
        sc_sutun = next((c for k, c in sutunlar.items() if "s.c." in k), None)

        temiz = pd.DataFrame()
        temiz["tarih"] = pd.to_datetime(df[tarih_sutun], errors="coerce")
        temiz["cgm"] = pd.to_numeric(df[cgm_sutun], errors="coerce")
        temiz["cho"] = df[diyet_sutun].apply(_yemek_cho_tahmini) if diyet_sutun else 0.0

        ins_bolus = df[bolus_sutun].apply(_sayi_cikart) if bolus_sutun else 0.0
        ins_sc = df[sc_sutun].apply(_sayi_cikart) if sc_sutun else 0.0
        temiz["insulin"] = ins_bolus + ins_sc

        temiz = temiz.dropna(subset=["tarih", "cgm"]).sort_values("tarih").reset_index(drop=True)
        if len(temiz) >= 12:
            hasta_gruplari.setdefault(hasta_id, []).append(temiz)

    return hasta_gruplari


def _ornek_uret(
    hasta_gruplari: dict[str, list[pd.DataFrame]],
    hasta_ids: list[str],
    gecmis_adim: int = 8,
    ufuk_adim: int = 2,
) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray, list[str]]:
    """15 dk adımlı CGM serisinden 30 dk (2 adım) sonrası için özellik ve hedef üretir."""
    ozellikler, g_mevcut_l, y_gercek_l, dogrusal_l, fizyo_l, etiket_l = [], [], [], [], [], []
    params = VARSAYILAN_PARAMETRELER

    for hid in hasta_ids:
        for df in hasta_gruplari[hid]:
            cgm = df["cgm"].to_numpy(dtype=float)
            cho = df["cho"].to_numpy(dtype=float)
            ins = df["insulin"].to_numpy(dtype=float)
            n = len(cgm)
            for idx in range(gecmis_adim, n - ufuk_adim):
                g_t = float(cgm[idx])
                g_hedef = float(cgm[idx + ufuk_adim])

                egim = (g_t - float(cgm[idx - 1])) / 15.0
                t_dogrusal = float(np.clip(g_t + egim * 30.0, 20.0, 600.0))

                delta_fizyo = 0.0
                cho_60 = 0.0
                u_60 = 0.0
                for j in range(idx - gecmis_adim, idx + 1):
                    gecen_dk = (idx - j) * 15.0
                    if gecen_dk <= 60.0:
                        cho_60 += float(cho[j])
                        u_60 += float(ins[j])
                    if cho[j] > 0.0 or ins[j] > 0.0:
                        g_sonra = glikoz_tahmini(0.0, float(cho[j]), 0.0, float(ins[j]), gecen_dk + 30.0, params)
                        g_simdi = glikoz_tahmini(0.0, float(cho[j]), 0.0, float(ins[j]), gecen_dk, params)
                        delta_fizyo += g_sonra - g_simdi
                t_fizyo = float(np.clip(g_t + delta_fizyo, 20.0, 600.0))

                ivme = (cgm[idx] - 2.0 * cgm[idx - 1] + cgm[idx - 2]) / (15.0 ** 2)
                ozellikler.append([
                    g_t,
                    g_t - cgm[idx - 1],
                    g_t - cgm[idx - 2],
                    g_t - cgm[idx - 4],
                    egim,
                    ivme,
                    cho_60,
                    u_60,
                    delta_fizyo,
                ])
                g_mevcut_l.append(g_t)
                y_gercek_l.append(g_hedef)
                dogrusal_l.append(t_dogrusal)
                fizyo_l.append(t_fizyo)
                etiket_l.append(hid)

    return (
        np.array(ozellikler, dtype=float),
        np.array(g_mevcut_l, dtype=float),
        np.array(y_gercek_l, dtype=float),
        np.array(dogrusal_l, dtype=float),
        np.array(fizyo_l, dtype=float),
        etiket_l,
    )


def _metrik_ozeti(y_gercek: np.ndarray, y_tahmin: np.ndarray) -> dict[str, float]:
    """MAE, RMSE, hipo/hiper MAE ve Clarke A / A+B yüzdelerini döndürür."""
    hata = y_tahmin - y_gercek
    abs_hata = np.abs(hata)
    hipo = y_gercek < 70.0
    hiper = y_gercek > 180.0
    cl = clarke_hata_izgarasi(y_gercek, y_tahmin)
    return {
        "mae": round(float(np.mean(abs_hata)), 2),
        "rmse": round(float(np.sqrt(np.mean(hata ** 2))), 2),
        "hipo_mae": round(float(np.mean(abs_hata[hipo])) if np.any(hipo) else 0.0, 2),
        "hiper_mae": round(float(np.mean(abs_hata[hiper])) if np.any(hiper) else 0.0, 2),
        "clarke_A_yuzde": round(cl["A"], 2),
        "clarke_AB_yuzde": round(cl["A"] + cl["B"], 2),
    }


def dogrulama_calistir(kaydet: bool = True) -> dict[str, Any]:
    """ShanghaiT1DM 6 eğitim / 2 doğrulama / 4 test hasta bölmesiyle 30 dk doğrulamasını çalıştırır."""
    hasta_gruplari = shanghai_yukle()
    sirali_ids = sorted(hasta_gruplari.keys())
    egitim_ids = sirali_ids[:6]
    dogrulama_ids = sirali_ids[6:8]
    test_ids = sirali_ids[8:]

    x_tr, g_tr, y_tr, _, _, _ = _ornek_uret(hasta_gruplari, egitim_ids)
    x_va, g_va, y_va, _, _, _ = _ornek_uret(hasta_gruplari, dogrulama_ids)
    x_te, g_te, y_te, d_te, f_te, etiket_te = _ornek_uret(hasta_gruplari, test_ids)

    model_mlp = PuruzsuzTanhMLP(girdi_boyutu=x_tr.shape[1], gizli1=24, gizli2=16, seed=42)
    model_mlp.egit(x_tr, g_tr, y_tr, x_va, g_va, y_va, epoch=80, batch_boyutu=128, lr=3e-3, l2_reg=1e-4, seed=42)
    t_mlp = model_mlp.tahmin_et(x_te, g_te)

    modeller = {
        "persistence": g_te,
        "dogrusal_ekstrapolasyon": d_te,
        "fizyolojik_cekirdek": f_te,
        "puruzsuz_tanh_mlp": t_mlp,
    }
    _, p_val = wilcoxon(np.abs(t_mlp - y_te), np.abs(g_te - y_te))

    toplam_satir = sum(len(df) for dfs in hasta_gruplari.values() for df in dfs)
    dosya_sayisi = sum(len(dfs) for dfs in hasta_gruplari.values())

    rapor = {
        "veri_seti": "ShanghaiT1DM (Gercek Tip 1 Diyabet Hastalari - Figshare)",
        "benzersiz_hasta": len(sirali_ids),
        "dosya_sayisi": dosya_sayisi,
        "toplam_olcum_satiri": toplam_satir,
        "egitim_hastalari": egitim_ids,
        "test_hastalari": test_ids,
        "egitim_ornek": int(len(y_tr)),
        "test_ornek": int(len(y_te)),
        "modeller_30dk": {ad: _metrik_ozeti(y_te, pred) for ad, pred in modeller.items()},
        "wilcoxon_mlp_vs_persistence_p": float(p_val),
    }

    if kaydet:
        CIKTI_JSON.write_text(json.dumps(rapor, ensure_ascii=False, indent=2), encoding="utf-8")

    return {
        "rapor": rapor,
        "y_test": y_te,
        "modeller": modeller,
        "etiketler": etiket_te,
    }


if __name__ == "__main__":
    sonuc = dogrulama_calistir(kaydet=True)
    r = sonuc["rapor"]
    print(f"ShanghaiT1DM ({r['benzersiz_hasta']} hasta, {r['toplam_olcum_satiri']} satır)")
    print(f"Eğitim: {r['egitim_ornek']} örnek | Test: {r['test_ornek']} örnek (4 görünmeyen hasta)")
    print("-" * 72)
    for ad, m in r["modeller_30dk"].items():
        print(
            f"{ad:<26} MAE={m['mae']:>5.2f}  RMSE={m['rmse']:>5.2f}  "
            f"Clarke A=%{m['clarke_A_yuzde']:>5.2f}  A+B=%{m['clarke_AB_yuzde']:>5.2f}"
        )
    print(f"Wilcoxon (tanh MLP vs Persistence) p = {r['wilcoxon_mlp_vs_persistence_p']:.3e}")
