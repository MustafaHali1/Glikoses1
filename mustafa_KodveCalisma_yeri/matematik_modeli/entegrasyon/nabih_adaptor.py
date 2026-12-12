"""Nabih'in görüntü (tabak KH aralığı) ve ses/metin (JSON) modelleri için adaptör."""

from __future__ import annotations

import json
import math
from typing import Any, Sequence

from glikoses_math.belirsizlik import toplam_belirsizlik_yayilimi
from glikoses_math.kriz import kriz_riski_tespiti
from glikoses_math.model import (
    VARSAYILAN_PARAMETRELER,
    ModelParametreleri,
    egzersiz_met_saat_hesapla,
    girdi_dogrula,
)
from glikoses_math.turevler import VARSAYILAN_UFUKLAR

GLIKOZ_MIN_MG_DL = 40.0
GLIKOZ_MAX_MG_DL = 500.0


def _sayiya_cevir(deger: Any, alan_adi: str) -> float:
    """Gelen değeri sonlu float'a dönüştürür; geçersizse ValueError fırlatır."""
    if deger is None or isinstance(deger, bool):
        raise ValueError(f"'{alan_adi}' alanı geçerli bir sayı olmalıdır (alınan: {deger!r}).")
    try:
        sayi = float(deger)
    except (TypeError, ValueError) as exc:
        raise ValueError(f"'{alan_adi}' alanı sayıya dönüştürülemedi: {deger!r}.") from exc
    if not math.isfinite(sayi):
        raise ValueError(f"'{alan_adi}' alanı sonlu bir sayı olmalıdır (alınan: {sayi}).")
    return sayi


def glikoz_guvenlik_filtresi(glikoz_mg_dl: Any) -> float:
    """Ölçülen/bildirilen kan glikozunu 40-500 mg/dL güvenlik aralığında doğrular."""
    g0 = _sayiya_cevir(glikoz_mg_dl, "glikoz")
    if g0 < GLIKOZ_MIN_MG_DL or g0 > GLIKOZ_MAX_MG_DL:
        raise ValueError(
            f"Sayı güvenliği filtresi: glikoz {GLIKOZ_MIN_MG_DL:.0f}-{GLIKOZ_MAX_MG_DL:.0f} mg/dL "
            f"aralığında olmalıdır (alınan: {g0:.2f} mg/dL)."
        )
    return g0


def tabak_cho_aralik_al(
    cho_min: float,
    cho_max: float,
    e: float = 0.0,
    u: float = 0.0,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    model_rmse: float = 0.0,
    girdi_std: dict[str, float] | None = None,
    guven_z: float = 1.96,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Nabih'in tabak fotoğrafı modelinden gelen [cho_min, cho_max] aralığını belirsizliğe çevirir.

    Formül:
        CHO_ort = (cho_min + cho_max) / 2
        sigma_CHO = (cho_max - cho_min) / 3.92
    """
    c_min = _sayiya_cevir(cho_min, "cho_min")
    c_max = _sayiya_cevir(cho_max, "cho_max")
    if c_min < 0.0:
        raise ValueError(f"cho_min negatif olamaz (alınan: {c_min}).")
    if c_max < c_min:
        raise ValueError(f"cho_max ({c_max}) >= cho_min ({c_min}) olmalıdır.")

    g0_val = glikoz_guvenlik_filtresi(g0)
    e_val = _sayiya_cevir(e, "e")
    u_val = _sayiya_cevir(u, "u")

    cho_ortalama = 0.5 * (c_min + c_max)
    sigma_cho = (c_max - c_min) / 3.92
    girdi_dogrula(g0_val, cho_ortalama, e_val, u_val)

    guncel_std = dict(girdi_std) if girdi_std is not None else {}
    guncel_std["CHO"] = sigma_cho

    belirsizlik = toplam_belirsizlik_yayilimi(
        cho=cho_ortalama,
        e=e_val,
        u=u_val,
        g0=g0_val,
        ufuklar=ufuklar,
        girdi_std=guncel_std,
        model_rmse=model_rmse,
        guven_z=guven_z,
        params=params,
    )

    return {
        "cho_min": float(c_min),
        "cho_max": float(c_max),
        "cho_ortalama": float(cho_ortalama),
        "sigma_cho": float(sigma_cho),
        "ufuklar": belirsizlik["ufuklar"],
        "tahmin": belirsizlik["tahmin"],
        "sigma_jacobian": belirsizlik["sigma_jacobian"],
        "sigma_toplam": belirsizlik["sigma_toplam"],
        "std_G": belirsizlik["std_G"],
        "alt_sinir": belirsizlik["alt_sinir"],
        "ust_sinir": belirsizlik["ust_sinir"],
        "belirsizlik_raporu": belirsizlik,
    }


def metin_json_al(
    payload: dict[str, Any] | str,
    t_bitis: float = 240.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    model_rmse: float = 0.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Nabih'in ses/metin JSON çıktısını sayı güvenliği filtresinden geçirip motora bağlar."""
    if isinstance(payload, str):
        try:
            veri = json.loads(payload)
        except json.JSONDecodeError as exc:
            raise ValueError(f"Geçersiz JSON metni: {exc}") from exc
    elif isinstance(payload, dict):
        veri = payload
    else:
        raise TypeError("payload bir dict veya JSON str olmalıdır.")

    if not isinstance(veri, dict):
        raise ValueError("JSON kök nesnesi bir sözlük (object) olmalıdır.")

    ham_glikoz = veri.get("glikoz", veri.get("g0", veri.get("glikoz_mg_dl")))
    g0 = glikoz_guvenlik_filtresi(ham_glikoz)

    cho = _sayiya_cevir(veri.get("cho_g", veri.get("cho", 0.0)), "cho_g")
    u = _sayiya_cevir(veri.get("insulin_u", veri.get("u", 0.0)), "insulin_u")

    if "egzersiz_met_s" in veri and veri["egzersiz_met_s"] is not None:
        e = _sayiya_cevir(veri["egzersiz_met_s"], "egzersiz_met_s")
        sure_dk = _sayiya_cevir(veri.get("egzersiz_sure_dk", 0.0), "egzersiz_sure_dk")
        yogunluk = veri.get("egzersiz_yogunluk", "orta")
    else:
        sure_dk = _sayiya_cevir(veri.get("egzersiz_sure_dk", 0.0), "egzersiz_sure_dk")
        yogunluk = veri.get("egzersiz_yogunluk", "orta")
        e = egzersiz_met_saat_hesapla(sure_dk, yogunluk)

    girdi_dogrula(g0, cho, e, u)

    kriz = kriz_riski_tespiti(g0=g0, cho=cho, e=e, u=u, t_bitis=t_bitis, params=params)
    belirsizlik = toplam_belirsizlik_yayilimi(
        cho=cho,
        e=e,
        u=u,
        g0=g0,
        ufuklar=ufuklar,
        model_rmse=model_rmse,
        params=params,
    )

    return {
        "guvenlik_filtresi_gecti": True,
        "girdiler": {
            "g0": float(g0),
            "cho_g": float(cho),
            "insulin_u": float(u),
            "egzersiz_sure_dk": float(sure_dk),
            "egzersiz_yogunluk": yogunluk,
            "egzersiz_met_s": float(e),
        },
        "kriz_riski": kriz,
        "tahmin_ve_belirsizlik": belirsizlik,
    }
