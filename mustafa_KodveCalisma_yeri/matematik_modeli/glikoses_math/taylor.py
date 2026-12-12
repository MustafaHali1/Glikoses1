"""1. ve 2. derece çok değişkenli Taylor yaklaşımı ve zaman ekseni Taylor analizi (Görev 11)."""

from __future__ import annotations

from typing import Sequence, Union

import numpy as np

from .model import (
    VARSAYILAN_PARAMETRELER,
    ModelParametreleri,
    f_ufuk,
    glikoz_tahmini,
    glikoz_zaman_turevleri,
)
from .turevler import sembolik_gradyan_hesapla, sembolik_hessian_hesapla

SayiVeyaDizi = Union[float, int, np.ndarray]


def _vektorleri_hazirla(
    x0: Sequence[float] | np.ndarray,
    delta: Sequence[float] | np.ndarray,
) -> tuple[np.ndarray, np.ndarray]:
    """Çalışma noktası x0 ve pertürbasyon delta vektörlerini (3,) boyutunda doğrular."""
    x0_arr = np.asarray(x0, dtype=float)
    d_arr = np.asarray(delta, dtype=float)
    if x0_arr.shape != (3,) or d_arr.shape != (3,):
        raise ValueError(
            f"x0 ve delta (3,) boyutlu olmalıdır; alınan: x0={x0_arr.shape}, delta={d_arr.shape}."
        )
    return x0_arr, d_arr


def _taylor_bilesenleri(
    x0: Sequence[float] | np.ndarray,
    delta: Sequence[float] | np.ndarray,
    g0: float,
    t: float,
    params: ModelParametreleri,
) -> tuple[float, float, float]:
    """Ortak çekirdek: (f(x0), T1(x0 + delta), T2(x0 + delta)) döndürür."""
    x0_arr, d_arr = _vektorleri_hazirla(x0, delta)
    cho0, e0, u0 = float(x0_arr[0]), float(x0_arr[1]), float(x0_arr[2])

    f0 = f_ufuk(cho0, e0, u0, g0=g0, t=t, params=params)
    grad = sembolik_gradyan_hesapla(cho0, e0, u0, g0=g0, t=t, params=params)
    hess = sembolik_hessian_hesapla(cho0, e0, u0, g0=g0, t=t, params=params)

    t1 = float(f0 + np.dot(grad, d_arr))
    t2 = float(t1 + 0.5 * (d_arr @ hess @ d_arr))
    return float(f0), t1, t2


def taylor_birinci_derece(
    x0: Sequence[float] | np.ndarray,
    delta: Sequence[float] | np.ndarray,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> float:
    """Çok değişkenli 1. derece Taylor yaklaşımı: f(x0) + grad(f)^T * delta."""
    _, t1, _ = _taylor_bilesenleri(x0, delta, g0=g0, t=t, params=params)
    return t1


def taylor_ikinci_derece(
    x0: Sequence[float] | np.ndarray,
    delta: Sequence[float] | np.ndarray,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> float:
    """Çok değişkenli 2. derece Taylor yaklaşımı: T1 + 0.5 * delta^T * H * delta."""
    _, _, t2 = _taylor_bilesenleri(x0, delta, g0=g0, t=t, params=params)
    return t2


def taylor_yaklasim_hatasi(
    x0: Sequence[float] | np.ndarray,
    delta: Sequence[float] | np.ndarray,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, float]:
    """1. ve 2. derece Taylor yaklaşımlarını gerçek modelle karşılaştırıp hataları döndürür."""
    x0_arr, d_arr = _vektorleri_hazirla(x0, delta)
    x_yeni = x0_arr + d_arr
    gercek = f_ufuk(float(x_yeni[0]), float(x_yeni[1]), float(x_yeni[2]), g0=g0, t=t, params=params)
    f0, t1, t2 = _taylor_bilesenleri(x0_arr, d_arr, g0=g0, t=t, params=params)

    hata_1 = float(abs(gercek - t1))
    hata_2 = float(abs(gercek - t2))
    payda = max(abs(gercek), 1e-12)
    return {
        "baslangic_degeri": f0,
        "gercek_deger": float(gercek),
        "birinci_derece": t1,
        "ikinci_derece": t2,
        "hata_1": hata_1,
        "hata_2": hata_2,
        "bagil_hata_1": float(hata_1 / payda),
        "bagil_hata_2": float(hata_2 / payda),
        "delta_normu": float(np.linalg.norm(d_arr)),
    }


def taylor_hata_egrisi(
    x0: Sequence[float] | np.ndarray,
    yon: Sequence[float] | np.ndarray,
    olcekler: Sequence[float] | np.ndarray,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, np.ndarray]:
    """Seçilen yön boyunca pertürbasyon ölçeği büyüdükçe Taylor hata eğrisini hesaplar."""
    yon_arr = np.asarray(yon, dtype=float)
    if yon_arr.shape != (3,):
        raise ValueError(f"yon (3,) boyutlu olmalıdır; alınan: {yon_arr.shape}.")
    olcek_arr = np.asarray(olcekler, dtype=float)

    normlar = np.zeros_like(olcek_arr, dtype=float)
    gercekler = np.zeros_like(olcek_arr, dtype=float)
    t1_ler = np.zeros_like(olcek_arr, dtype=float)
    t2_ler = np.zeros_like(olcek_arr, dtype=float)
    hatalar_1 = np.zeros_like(olcek_arr, dtype=float)
    hatalar_2 = np.zeros_like(olcek_arr, dtype=float)

    for idx, s in enumerate(olcek_arr):
        rapor = taylor_yaklasim_hatasi(x0, s * yon_arr, g0=g0, t=t, params=params)
        normlar[idx] = rapor["delta_normu"]
        gercekler[idx] = rapor["gercek_deger"]
        t1_ler[idx] = rapor["birinci_derece"]
        t2_ler[idx] = rapor["ikinci_derece"]
        hatalar_1[idx] = rapor["hata_1"]
        hatalar_2[idx] = rapor["hata_2"]

    return {
        "olcekler": olcek_arr,
        "normlar": normlar,
        "gercek_degerler": gercekler,
        "t1_degerler": t1_ler,
        "t2_degerler": t2_ler,
        "hatalar_1": hatalar_1,
        "hatalar_2": hatalar_2,
    }


def zaman_taylor_yaklasimi(
    t0: float,
    delta_t: SayiVeyaDizi,
    g0: float,
    cho: float,
    e: float,
    u: float,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, SayiVeyaDizi]:
    """Zaman ekseninde t0 noktası etrafında 1. ve 2. derece G(t0 + delta_t) Taylor yaklaşımı.

    Formül:
        G_2(t0 + dt) = G(t0) + G'(t0) * dt + 0.5 * G''(t0) * dt^2
    """
    g_t0, dg_t0, d2g_t0 = glikoz_zaman_turevleri(t0, g0, cho, e, u, params=params)

    if np.isscalar(delta_t):
        dt_val = float(delta_t)
        gercek = float(glikoz_tahmini(t0 + dt_val, g0, cho, e, u, params=params))
        t1 = float(g_t0 + dg_t0 * dt_val)
        t2 = float(t1 + 0.5 * d2g_t0 * (dt_val ** 2))
        return {
            "t_hedef": t0 + dt_val,
            "gercek": gercek,
            "birinci_derece": t1,
            "ikinci_derece": t2,
            "hata_1": float(abs(gercek - t1)),
            "hata_2": float(abs(gercek - t2)),
        }

    dt_arr = np.asarray(delta_t, dtype=float)
    gercek_arr = np.asarray(glikoz_tahmini(t0 + dt_arr, g0, cho, e, u, params=params), dtype=float)
    t1_arr = float(g_t0) + float(dg_t0) * dt_arr
    t2_arr = t1_arr + 0.5 * float(d2g_t0) * (dt_arr ** 2)
    return {
        "t_hedef": t0 + dt_arr,
        "gercek": gercek_arr,
        "birinci_derece": t1_arr,
        "ikinci_derece": t2_arr,
        "hata_1": np.abs(gercek_arr - t1_arr),
        "hata_2": np.abs(gercek_arr - t2_arr),
    }
