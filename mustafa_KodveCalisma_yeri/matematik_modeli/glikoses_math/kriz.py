"""Hessian analizi, zaman eğriliği G''(t) ve bilgilendirme amaçlı hipo/hiper kriz tespiti (Görev 12).

ÖNEMLİ KAPSAM VE ETİK NOTU:
- Kriz tespit çıktıları yalnızca bilgilendirme ve ölçüm hatırlatma amaçlıdır.
- Kesinlikle insülin dozu önerisi veya tıbbi tedavi değişikliği tavsiyesi içermez.
"""

from __future__ import annotations

import numpy as np

from .model import (
    VARSAYILAN_PARAMETRELER,
    ModelParametreleri,
    f_ufuk,
    glikoz_zaman_turevleri,
)
from .turevler import sembolik_hessian_hesapla


def hessian_hesapla(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> np.ndarray:
    """f(CHO, E, u) için 3x3 analitik Hessian matrisini hesaplar."""
    return sembolik_hessian_hesapla(cho, e, u, g0=g0, t=t, params=params)


def sayisal_hessian_hesapla(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
    h: float = 1e-3,
) -> np.ndarray:
    """Merkezi sonlu farklar ile 3x3 sayısal Hessian matrisi doğrulaması yapar."""
    if h <= 0:
        raise ValueError(f"Adım boyutu h pozitif olmalıdır (alınan: {h}).")

    x0 = np.array([cho, e, u], dtype=float)
    f0 = f_ufuk(cho, e, u, g0=g0, t=t, params=params)
    hess = np.zeros((3, 3), dtype=float)

    def _f(vec: np.ndarray) -> float:
        return f_ufuk(float(vec[0]), float(vec[1]), float(vec[2]), g0=g0, t=t, params=params)

    for i in range(3):
        ei = np.zeros(3)
        ei[i] = h
        hess[i, i] = (_f(x0 + ei) - 2.0 * f0 + _f(x0 - ei)) / (h ** 2)
        for j in range(i + 1, 3):
            ej = np.zeros(3)
            ej[j] = h
            val = (
                _f(x0 + ei + ej)
                - _f(x0 + ei - ej)
                - _f(x0 - ei + ej)
                + _f(x0 - ei - ej)
            ) / (4.0 * h ** 2)
            hess[i, j] = val
            hess[j, i] = val
    return hess


def hessian_ozdeger_analizi(hessian: np.ndarray) -> dict[str, object]:
    """Hessian matrisinin simetrisini, özdeğerlerini ve eğrilik yorumunu döndürür."""
    h_mat = np.asarray(hessian, dtype=float)
    if h_mat.shape != (3, 3):
        raise ValueError(f"Hessian matrisi (3, 3) olmalıdır; alınan: {h_mat.shape}.")

    simetrik_mi = bool(np.allclose(h_mat, h_mat.T, atol=1e-9))
    h_sim = 0.5 * (h_mat + h_mat.T)
    ozdegerler, ozvektorler = np.linalg.eigh(h_sim)

    tol = 1e-9
    pos_var = bool(np.any(ozdegerler > tol))
    neg_var = bool(np.any(ozdegerler < -tol))

    if pos_var and neg_var:
        egri_tipi = "belirsiz_eyer"
    elif pos_var and not neg_var and bool(np.all(ozdegerler > tol)):
        egri_tipi = "pozitif_tanimli"
    elif neg_var and not pos_var and bool(np.all(ozdegerler < -tol)):
        egri_tipi = "negatif_tanimli"
    else:
        egri_tipi = "yari_tanimli_veya_duz"

    capraz_e_u = float(h_sim[1, 2])
    if capraz_e_u < -tol:
        yorum = (
            f"Karma türev d2f/(dE du) = {capraz_e_u:.4f} < 0: "
            "Egzersiz ve insülin birlikte bulunduğunda glikoz düşüşü tekil etkilerin "
            "toplamından daha hızlı gerçekleşir (sinerjik hipoglisemi duyarlılığı)."
        )
    else:
        yorum = "Egzersiz-insülin çapraz eğriliği bu noktada sıfır veya ihmal edilebilir düzeydedir."

    return {
        "hessian": h_sim,
        "simetrik_mi": simetrik_mi,
        "ozdegerler": ozdegerler,
        "ozvektorler": ozvektorler,
        "capraz_terim_E_u": capraz_e_u,
        "egri_tipi": egri_tipi,
        "yorum": yorum,
    }


def _bisection_kok(
    g0: float,
    cho: float,
    e: float,
    u: float,
    t_sol: float,
    t_sag: float,
    params: ModelParametreleri,
    iterasyon: int = 45,
) -> float:
    """[t_sol, t_sag] aralığında G'(t) = 0 kökünü ikiye bölme ile hassaslaştırır."""
    _, dg_sol, _ = glikoz_zaman_turevleri(t_sol, g0, cho, e, u, params=params)
    a, b = float(t_sol), float(t_sag)
    fa = float(dg_sol)
    for _ in range(iterasyon):
        orta = 0.5 * (a + b)
        _, fm, _ = glikoz_zaman_turevleri(orta, g0, cho, e, u, params=params)
        fm_val = float(fm)
        if abs(fm_val) < 1e-12:
            return orta
        if fa * fm_val <= 0.0:
            b = orta
        else:
            a = orta
            fa = fm_val
    return 0.5 * (a + b)


def _ilk_esik_gecisi(
    t_vektor: np.ndarray,
    g_vektor: np.ndarray,
    esik: float,
    altina_mi: bool,
) -> float | None:
    """Glikoz eğrisinin eşik değeri ilk kez geçtiği anı doğrusal enterpolasyonla bulur."""
    kosul = (g_vektor < esik) if altina_mi else (g_vektor > esik)
    indeksler = np.where(kosul)[0]
    if len(indeksler) == 0:
        return None
    idx = int(indeksler[0])
    if idx == 0:
        return float(t_vektor[0])
    g1, g2 = float(g_vektor[idx - 1]), float(g_vektor[idx])
    t1, t2 = float(t_vektor[idx - 1]), float(t_vektor[idx])
    if abs(g2 - g1) < 1e-12:
        return t2
    oran = (esik - g1) / (g2 - g1)
    oran = min(max(oran, 0.0), 1.0)
    return float(t1 + oran * (t2 - t1))


def zaman_egriligi_analizi(
    g0: float,
    cho: float,
    e: float,
    u: float,
    t_baslangic: float = 0.0,
    t_bitis: float = 240.0,
    dt: float = 0.5,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """G'(t)=0 kritik noktalarını, G''(t) eğriliğini ve dip/tepe noktalarını bulur."""
    if t_bitis <= t_baslangic or dt <= 0:
        raise ValueError("Zaman aralığı ve dt geçerli olmalıdır.")

    t_grid = np.arange(t_baslangic, t_bitis + 0.5 * dt, dt, dtype=float)
    g_grid, dg_grid, d2g_grid = glikoz_zaman_turevleri(t_grid, g0, cho, e, u, params=params)

    kritik_noktalar: list[dict[str, float | str]] = []
    # t=0 noktasında A'(0)=0 olduğu için t>0 iç bölgesinden başlanır.
    bas_idx = 1 if t_grid[0] <= 0.0 else 0
    for idx in range(bas_idx, len(t_grid) - 1):
        dg1 = float(dg_grid[idx])
        dg2 = float(dg_grid[idx + 1])
        t1, t2 = float(t_grid[idx]), float(t_grid[idx + 1])

        if abs(dg1) < 1e-12:
            t_kok = t1
        elif dg1 * dg2 < 0.0:
            t_kok = _bisection_kok(g0, cho, e, u, t1, t2, params=params)
        else:
            continue

        if kritik_noktalar and abs(t_kok - float(kritik_noktalar[-1]["zaman_dk"])) < 1e-3:
            continue

        g_kok, dg_kok, d2g_kok = glikoz_zaman_turevleri(t_kok, g0, cho, e, u, params=params)
        if float(d2g_kok) > 1e-9:
            tur = "dip"
        elif float(d2g_kok) < -1e-9:
            tur = "tepe"
        else:
            tur = "bukum"

        kritik_noktalar.append(
            {
                "zaman_dk": float(t_kok),
                "glikoz": float(g_kok),
                "birinci_turev": float(dg_kok),
                "ikinci_turev": float(d2g_kok),
                "tur": tur,
            }
        )

    tum_t = list(t_grid) + [float(k["zaman_dk"]) for k in kritik_noktalar]
    tum_g = list(g_grid) + [float(k["glikoz"]) for k in kritik_noktalar]
    min_idx = int(np.argmin(tum_g))
    max_idx = int(np.argmax(tum_g))

    dip_noktalari = [k for k in kritik_noktalar if k["tur"] == "dip"]
    tepe_noktalari = [k for k in kritik_noktalar if k["tur"] == "tepe"]

    return {
        "t_grid": t_grid,
        "g_grid": g_grid,
        "dg_grid": dg_grid,
        "d2g_grid": d2g_grid,
        "kritik_noktalar": kritik_noktalar,
        "dip_noktalari": dip_noktalari,
        "tepe_noktalari": tepe_noktalari,
        "en_dusuk_glikoz": float(tum_g[min_idx]),
        "en_dusuk_zaman": float(tum_t[min_idx]),
        "en_yuksek_glikoz": float(tum_g[max_idx]),
        "en_yuksek_zaman": float(tum_t[max_idx]),
    }


def kriz_riski_tespiti(
    g0: float,
    cho: float,
    e: float,
    u: float,
    t_bitis: float = 240.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Zaman eğriliği ve Hessian analizi ile bilgilendirme amaçlı hipo/hiper kriz tespiti."""
    egrilik = zaman_egriligi_analizi(g0, cho, e, u, t_bitis=t_bitis, params=params)
    t_grid = egrilik["t_grid"]
    g_grid = egrilik["g_grid"]
    min_g = float(egrilik["en_dusuk_glikoz"])  # type: ignore[arg-type]
    min_t = float(egrilik["en_dusuk_zaman"])   # type: ignore[arg-type]
    max_g = float(egrilik["en_yuksek_glikoz"]) # type: ignore[arg-type]
    max_t = float(egrilik["en_yuksek_zaman"])  # type: ignore[arg-type]

    hipo_riski = min_g < params.hipo_esik
    hiper_riski = max_g > params.hiper_esik

    hipo_gecis_t = (
        _ilk_esik_gecisi(t_grid, g_grid, params.hipo_esik, altina_mi=True)  # type: ignore[arg-type]
        if hipo_riski
        else None
    )
    hiper_gecis_t = (
        _ilk_esik_gecisi(t_grid, g_grid, params.hiper_esik, altina_mi=False)  # type: ignore[arg-type]
        if hiper_riski
        else None
    )

    if hipo_riski and hiper_riski:
        durum = "IKILI_RISK"
    elif hipo_riski:
        durum = "KRITIK_HIPO"
    elif hiper_riski:
        durum = "KRITIK_HIPER"
    else:
        durum = "NORMAL_HEDEF_ARALIK"

    uyari_mesajlari: list[str] = []
    if hipo_riski:
        gecis_metni = f" (eşik geçişi ~{hipo_gecis_t:.0f} dk)" if hipo_gecis_t is not None else ""
        uyari_mesajlari.append(
            f"Hipoglisemi Riski: Yaklaşık {min_t:.0f} dk civarında glikozun "
            f"{params.hipo_esik:.0f} mg/dL altına inme riski öngörüldü "
            f"(tahmini en düşük değer: {min_g:.1f} mg/dL{gecis_metni}). "
            "Bilgilendirme amaçlıdır; kan şekeri ölçümü yapmanız önerilir."
        )
    if hiper_riski:
        gecis_metni = f" (eşik geçişi ~{hiper_gecis_t:.0f} dk)" if hiper_gecis_t is not None else ""
        uyari_mesajlari.append(
            f"Hiperglisemi Riski: Yaklaşık {max_t:.0f} dk civarında glikozun "
            f"{params.hiper_esik:.0f} mg/dL üzerine çıkma riski öngörüldü "
            f"(tahmini en yüksek değer: {max_g:.1f} mg/dL{gecis_metni}). "
            "Bilgilendirme amaçlıdır; kan şekerinizi izlemeniz önerilir."
        )
    if not uyari_mesajlari:
        uyari_mesajlari.append(
            f"Hedef Aralıkta Seyir: {t_bitis:.0f} dakikalık pencerede tahmin edilen glikoz "
            f"[{min_g:.1f}, {max_g:.1f}] mg/dL aralığında kalmaktadır."
        )

    analiz_zamani = min_t if (hipo_riski and min_t > 0) else (max_t if max_t > 0 else 60.0)
    hess = hessian_hesapla(cho, e, u, g0=g0, t=analiz_zamani, params=params)
    hess_analiz = hessian_ozdeger_analizi(hess)

    return {
        "durum": durum,
        "hipo_riski": hipo_riski,
        "hiper_riski": hiper_riski,
        "hipo_gecis_zamani_dk": hipo_gecis_t,
        "hiper_gecis_zamani_dk": hiper_gecis_t,
        "uyari_mesajlari": uyari_mesajlari,
        "zaman_egriligi": egrilik,
        "hessian_analiz_zamani_dk": float(analiz_zamani),
        "hessian_analizi": hess_analiz,
        "etik_not": "Bu çıktı bilgilendirme amaçlıdır; kesinlikle insülin dozu veya tedavi önerisi içermez.",
    }


def kovatchev_risk_ve_zincir(
    g: float,
    grad_f: np.ndarray | None = None,
) -> dict[str, object]:
    """Asimetrik Kovatchev glikoz risk fonksiyonunu r(G) ve zincir gradyanını hesaplar."""
    if g <= 1.0:
        raise ValueError(f"Kovatchev risk hesabı için glikoz > 1.0 olmalıdır (alınan: {g}).")

    ln_g = float(np.log(g))
    f_bg = 1.509 * (ln_g ** 1.084 - 5.381)
    risk = 10.0 * (f_bg ** 2)

    df_bg_dg = 1.509 * 1.084 * (ln_g ** 0.084) / g
    d2f_bg_dg2 = (
        1.509 * 1.084 * (0.084 * (ln_g ** -0.916) - (ln_g ** 0.084)) / (g ** 2)
    )
    dr_dg = 20.0 * f_bg * df_bg_dg
    d2r_dg2 = 20.0 * ((df_bg_dg ** 2) + f_bg * d2f_bg_dg2)

    sonuc: dict[str, object] = {
        "f_BG": float(f_bg),
        "risk_r": float(risk),
        "lbgi_bileseni": float(risk) if f_bg < 0.0 else 0.0,
        "hbgi_bileseni": float(risk) if f_bg > 0.0 else 0.0,
        "dr_dG": float(dr_dg),
        "d2r_dG2": float(d2r_dg2),
    }
    if grad_f is not None:
        grad_arr = np.asarray(grad_f, dtype=float)
        sonuc["zincir_gradyan_r"] = dr_dg * grad_arr
    return sonuc
