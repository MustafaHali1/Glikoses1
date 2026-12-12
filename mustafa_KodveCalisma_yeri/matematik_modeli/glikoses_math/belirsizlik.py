"""Jacobian belirsizlik yayılımı, %95 güven bandı ve Monte Carlo doğrulaması (Görev 14)."""

from __future__ import annotations

from typing import Sequence

import numpy as np

from .model import (
    VARSAYILAN_PARAMETRELER,
    ModelParametreleri,
    glikoz_tahmini,
    zaman_serisi_tahmini,
)
from .turevler import (
    GIRDI_ISIMLERI,
    VARSAYILAN_BELIRSIZLIKLER,
    VARSAYILAN_UFUKLAR,
    jacobian_matrisi,
)


def girdi_kovaryans_matrisi(
    girdi_std: dict[str, float] | None = None,
    korrelasyon: np.ndarray | None = None,
) -> np.ndarray:
    """Girdi belirsizlikleri için 3x3 kovaryans matrisini (Sigma) oluşturur."""
    std_sozluk = dict(VARSAYILAN_BELIRSIZLIKLER)
    if girdi_std is not None:
        std_sozluk.update(girdi_std)

    std_vec = np.array([std_sozluk[isim] for isim in GIRDI_ISIMLERI], dtype=float)
    if np.any(std_vec < 0):
        raise ValueError("Girdi standart sapmaları negatif olamaz.")

    if korrelasyon is None:
        return np.diag(std_vec ** 2)

    r_mat = np.asarray(korrelasyon, dtype=float)
    if r_mat.shape != (3, 3):
        raise ValueError(f"Korelasyon matrisi (3, 3) olmalıdır; alınan: {r_mat.shape}.")
    d_mat = np.diag(std_vec)
    return d_mat @ r_mat @ d_mat


def jacobian_belirsizlik_yayilimi(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    girdi_std: dict[str, float] | None = None,
    korrelasyon: np.ndarray | None = None,
    sigma_model_rmse: float = 0.0,
    guven_z: float = 1.96,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Sigma_G = J * Sigma * J^T ile belirsizlik yayılımı ve güven aralığı hesaplar."""
    if sigma_model_rmse < 0 or guven_z <= 0:
        raise ValueError("sigma_model_rmse >= 0 ve guven_z > 0 olmalıdır.")

    ufuk_arr = np.asarray(ufuklar, dtype=float)
    jac = jacobian_matrisi(cho, e, u, g0=g0, ufuklar=ufuk_arr, params=params)
    sigma_girdi = girdi_kovaryans_matrisi(girdi_std=girdi_std, korrelasyon=korrelasyon)

    sigma_g_mat = jac @ sigma_girdi @ jac.T
    if sigma_model_rmse > 0.0:
        sigma_g_mat = sigma_g_mat + (sigma_model_rmse ** 2) * np.eye(len(ufuk_arr))

    std_g = np.sqrt(np.maximum(np.diag(sigma_g_mat), 0.0))
    tahmin = zaman_serisi_tahmini(ufuk_arr, g0, cho, e, u, params=params)
    alt_sinir = tahmin - guven_z * std_g
    ust_sinir = tahmin + guven_z * std_g

    return {
        "ufuklar": ufuk_arr,
        "tahmin": tahmin,
        "jacobian": jac,
        "girdi_kovaryans": sigma_girdi,
        "cikti_kovaryans": sigma_g_mat,
        "std_G": std_g,
        "guven_z": float(guven_z),
        "alt_sinir": alt_sinir,
        "ust_sinir": ust_sinir,
    }


def toplam_belirsizlik_yayilimi(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    girdi_std: dict[str, float] | None = None,
    korrelasyon: np.ndarray | None = None,
    model_rmse: float = 0.0,
    guven_z: float = 1.96,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Jacobian girdi belirsizliği (sigma_J) ile model hatasını (RMSE) birleştirir.

    Formül:
        sigma_toplam = sqrt(sigma_J^2 + model_rmse^2)
    """
    if model_rmse < 0:
        raise ValueError(f"model_rmse negatif olamaz (alınan: {model_rmse}).")

    jac_yalniz = jacobian_belirsizlik_yayilimi(
        cho=cho,
        e=e,
        u=u,
        g0=g0,
        ufuklar=ufuklar,
        girdi_std=girdi_std,
        korrelasyon=korrelasyon,
        sigma_model_rmse=0.0,
        guven_z=guven_z,
        params=params,
    )
    sigma_j = np.asarray(jac_yalniz["std_G"], dtype=float)
    sigma_toplam = np.sqrt(sigma_j ** 2 + float(model_rmse) ** 2)
    tahmin = np.asarray(jac_yalniz["tahmin"], dtype=float)

    return {
        "ufuklar": np.asarray(jac_yalniz["ufuklar"], dtype=float),
        "tahmin": tahmin,
        "sigma_jacobian": sigma_j,
        "model_rmse": float(model_rmse),
        "sigma_toplam": sigma_toplam,
        "std_G": sigma_toplam,
        "guven_z": float(guven_z),
        "alt_sinir": tahmin - guven_z * sigma_toplam,
        "ust_sinir": tahmin + guven_z * sigma_toplam,
    }


def guven_araligi_egri(
    t_vektor: np.ndarray | list[float] | tuple[float, ...],
    g0: float,
    cho: float,
    e: float,
    u: float,
    girdi_std: dict[str, float] | None = None,
    korrelasyon: np.ndarray | None = None,
    sigma_model_rmse: float = 0.0,
    guven_z: float = 1.96,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, np.ndarray]:
    """Verilen zaman ekseni boyunca tahmin eğrisi ve %95 güven bandını üretir."""
    sonuc = jacobian_belirsizlik_yayilimi(
        cho=cho,
        e=e,
        u=u,
        g0=g0,
        ufuklar=t_vektor,
        girdi_std=girdi_std,
        korrelasyon=korrelasyon,
        sigma_model_rmse=sigma_model_rmse,
        guven_z=guven_z,
        params=params,
    )
    return {
        "t_vektor": np.asarray(sonuc["ufuklar"], dtype=float),
        "tahmin": np.asarray(sonuc["tahmin"], dtype=float),
        "std": np.asarray(sonuc["std_G"], dtype=float),
        "alt_sinir": np.asarray(sonuc["alt_sinir"], dtype=float),
        "ust_sinir": np.asarray(sonuc["ust_sinir"], dtype=float),
    }


def monte_carlo_karsilastirma(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    girdi_std: dict[str, float] | None = None,
    ornek_sayisi: int = 2000,
    seed: int = 42,
    kirp_negatif: bool = True,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Jacobian belirsizlik yayılımını Monte Carlo simülasyonuyla karşılaştırır (Görev 14)."""
    if ornek_sayisi <= 10:
        raise ValueError("Monte Carlo örnek sayısı en az 11 olmalıdır.")

    jac_sonuc = jacobian_belirsizlik_yayilimi(
        cho=cho,
        e=e,
        u=u,
        g0=g0,
        ufuklar=ufuklar,
        girdi_std=girdi_std,
        params=params,
    )

    std_sozluk = dict(VARSAYILAN_BELIRSIZLIKLER)
    if girdi_std is not None:
        std_sozluk.update(girdi_std)

    rng = np.random.default_rng(seed)
    ortalama = np.array([cho, e, u], dtype=float)
    std_vec = np.array([std_sozluk[isim] for isim in GIRDI_ISIMLERI], dtype=float)

    ornekler = rng.normal(loc=ortalama, scale=std_vec, size=(ornek_sayisi, 3))
    if kirp_negatif:
        ornekler = np.maximum(ornekler, 0.0)

    ufuk_arr = np.asarray(ufuklar, dtype=float)
    # Vektörel hesaplama: (ornek_sayisi, len(ufuklar))
    mc_cikti = glikoz_tahmini(
        ufuk_arr[np.newaxis, :],
        g0,
        ornekler[:, 0:1],
        ornekler[:, 1:2],
        ornekler[:, 2:3],
        params=params,
    )
    mc_mat = np.asarray(mc_cikti, dtype=float)
    mc_std = np.std(mc_mat, axis=0, ddof=1)
    mc_ort = np.mean(mc_mat, axis=0)
    mc_alt = np.percentile(mc_mat, 2.5, axis=0)
    mc_ust = np.percentile(mc_mat, 97.5, axis=0)

    jac_std = np.asarray(jac_sonuc["std_G"], dtype=float)
    return {
        "ufuklar": ufuk_arr,
        "ornek_sayisi": ornek_sayisi,
        "jacobian_tahmin": np.asarray(jac_sonuc["tahmin"], dtype=float),
        "jacobian_std": jac_std,
        "jacobian_alt_95": np.asarray(jac_sonuc["alt_sinir"], dtype=float),
        "jacobian_ust_95": np.asarray(jac_sonuc["ust_sinir"], dtype=float),
        "mc_ortalama": mc_ort,
        "mc_std": mc_std,
        "mc_alt_95": mc_alt,
        "mc_ust_95": mc_ust,
        "std_mutlak_fark": np.abs(jac_std - mc_std),
    }
