"""Sembolik ve sayısal türevler, zincir kuralı ve Jacobian duyarlılık analizi (Görev 7, 8, 9)."""

from __future__ import annotations

from functools import lru_cache
from typing import Callable, Sequence

import numpy as np
import sympy as sp

from .model import (
    VARSAYILAN_PARAMETRELER,
    ModelParametreleri,
    emilim_orani,
    etkin_karbonhidrat_tau,
    f_ufuk,
)

GIRDI_ISIMLERI: tuple[str, str, str] = ("CHO", "E", "u")
VARSAYILAN_UFUKLAR: tuple[float, ...] = (30.0, 60.0, 90.0, 120.0)
VARSAYILAN_BELIRSIZLIKLER: dict[str, float] = {
    "CHO": 20.0,  # g (GoCARB / öğün tahmini belirsizliği)
    "E": 0.5,     # MET-saat
    "u": 0.5,     # ünite
}


@lru_cache(maxsize=1)
def sembolik_model_ifadesi() -> tuple[sp.Expr, dict[str, sp.Symbol]]:
    """Fizyolojik G(t) modelini SymPy sembolik ifadesi olarak oluşturur."""
    g0_s, cho_s, e_s, u_s, t_s = sp.symbols("G0 CHO E u t", real=True)
    isf_s, csf_s = sp.symbols("ISF CSF", positive=True)
    tau_c_s, tau_i_s, tau_e_s = sp.symbols("tau_c tau_i tau_e", positive=True)
    alpha_s, k_e_s, beta_s = sp.symbols("alpha k_E beta", nonnegative=True)

    tau_c_eff = tau_c_s * (1 + beta_s * cho_s)
    a_c = 1 - (1 + t_s / tau_c_eff) * sp.exp(-t_s / tau_c_eff)
    a_i = 1 - (1 + t_s / tau_i_s) * sp.exp(-t_s / tau_i_s)
    a_e = 1 - (1 + t_s / tau_e_s) * sp.exp(-t_s / tau_e_s)

    ifade = g0_s + csf_s * cho_s * a_c - isf_s * (1 + alpha_s * e_s) * u_s * a_i - k_e_s * e_s * a_e
    semboller = {
        "G0": g0_s,
        "CHO": cho_s,
        "E": e_s,
        "u": u_s,
        "t": t_s,
        "ISF": isf_s,
        "CSF": csf_s,
        "tau_c": tau_c_s,
        "tau_i": tau_i_s,
        "tau_e": tau_e_s,
        "alpha": alpha_s,
        "k_E": k_e_s,
        "beta": beta_s,
    }
    return ifade, semboller


@lru_cache(maxsize=1)
def sembolik_gradyan_ifadesi() -> sp.Matrix:
    """f(CHO, E, u) için analitik sembolik gradyan vektörünü döndürür."""
    ifade, s = sembolik_model_ifadesi()
    degiskenler = (s["CHO"], s["E"], s["u"])
    return sp.Matrix([sp.simplify(sp.diff(ifade, v)) for v in degiskenler])


@lru_cache(maxsize=1)
def sembolik_hessian_ifadesi() -> sp.Matrix:
    """f(CHO, E, u) için 3x3 analitik sembolik Hessian matrisini döndürür."""
    ifade, s = sembolik_model_ifadesi()
    degiskenler = (s["CHO"], s["E"], s["u"])
    return sp.hessian(ifade, degiskenler)


def sembolik_jacobian_ifadesi(
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
) -> sp.Matrix:
    """Verilen zaman ufukları için sembolik (len(ufuklar) x 3) Jacobian matrisini üretir."""
    _, s = sembolik_model_ifadesi()
    grad = sembolik_gradyan_ifadesi()
    satirlar = [list(grad.subs(s["t"], sp.nsimplify(float(t_val)))) for t_val in ufuklar]
    return sp.Matrix(satirlar)


@lru_cache(maxsize=1)
def _derlenmis_sembolik_fonksiyonlar() -> tuple[Callable[..., np.ndarray], Callable[..., np.ndarray]]:
    """Gradyan ve Hessian sembolik ifadelerini hızlı sayısal hesaplama için derler."""
    _, s = sembolik_model_ifadesi()
    sirali_semboller = (
        s["CHO"],
        s["E"],
        s["u"],
        s["G0"],
        s["t"],
        s["ISF"],
        s["CSF"],
        s["tau_c"],
        s["tau_i"],
        s["tau_e"],
        s["alpha"],
        s["k_E"],
        s["beta"],
    )
    grad_fn = sp.lambdify(sirali_semboller, sembolik_gradyan_ifadesi(), modules="numpy")
    hess_fn = sp.lambdify(sirali_semboller, sembolik_hessian_ifadesi(), modules="numpy")
    return grad_fn, hess_fn


def _parametre_argumanlari(
    cho: float,
    e: float,
    u: float,
    g0: float,
    t: float,
    params: ModelParametreleri,
) -> tuple[float, ...]:
    """Derlenmiş SymPy fonksiyonları için ortak argüman demeti oluşturur."""
    csf = float(params.CSF)  # type: ignore[arg-type]
    return (
        float(cho),
        float(e),
        float(u),
        float(g0),
        float(t),
        float(params.ISF),
        csf,
        float(params.tau_c),
        float(params.tau_i),
        float(params.tau_e),
        float(params.alpha),
        float(params.k_E),
        float(params.beta),
    )


def sembolik_gradyan_hesapla(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> np.ndarray:
    """SymPy ile türetilen analitik gradyanı [df/dCHO, df/dE, df/du] olarak hesaplar."""
    if t <= 0.0:
        return np.zeros(3, dtype=float)
    grad_fn, _ = _derlenmis_sembolik_fonksiyonlar()
    args = _parametre_argumanlari(cho, e, u, g0, t, params)
    return np.asarray(grad_fn(*args), dtype=float).reshape(3)


def sembolik_hessian_hesapla(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> np.ndarray:
    """SymPy ile türetilen 3x3 analitik Hessian matrisini hesaplar."""
    if t <= 0.0:
        return np.zeros((3, 3), dtype=float)
    _, hess_fn = _derlenmis_sembolik_fonksiyonlar()
    args = _parametre_argumanlari(cho, e, u, g0, t, params)
    return np.asarray(hess_fn(*args), dtype=float).reshape(3, 3)


def sayisal_turev_merkezi(
    fonksiyon: Callable[[np.ndarray], float],
    x: Sequence[float] | np.ndarray,
    h: float = 1e-5,
) -> np.ndarray:
    """Herhangi bir skaler f(x) fonksiyonu için merkezi sonlu farklar gradyanı hesaplar."""
    if h <= 0:
        raise ValueError(f"Adım boyutu h pozitif olmalıdır (alınan: {h}).")
    x_vec = np.asarray(x, dtype=float)
    grad = np.zeros_like(x_vec, dtype=float)
    for idx in range(len(x_vec)):
        birim = np.zeros_like(x_vec)
        birim[idx] = h
        f_ileri = float(fonksiyon(x_vec + birim))
        f_geri = float(fonksiyon(x_vec - birim))
        grad[idx] = (f_ileri - f_geri) / (2.0 * h)
    return grad


def sayisal_gradyan_hesapla(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
    h: float = 1e-5,
) -> np.ndarray:
    """Merkezi sonlu farklar yöntemiyle sayısal gradyan vektörünü hesaplar."""
    return sayisal_turev_merkezi(
        lambda v: f_ufuk(v[0], v[1], v[2], g0=g0, t=t, params=params),
        [cho, e, u],
        h=h,
    )


def zincir_kurali_insulin(
    e: float,
    u: float,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, float]:
    """İnsülin etki zincirini (u -> I_abs -> delta_G_i -> G) adım adım hesaplar (Görev 8)."""
    a_i = float(emilim_orani(t, params.tau_i))
    i_abs = float(u * a_i)
    s_etkin = float(params.ISF * (1.0 + params.alpha * e))
    delta_g_i = float(s_etkin * i_abs)

    di_abs_du = a_i
    ddelta_g_i_di_abs = s_etkin
    dg_ddelta_g_i = -1.0
    df_du = float(dg_ddelta_g_i * ddelta_g_i_di_abs * di_abs_du)

    return {
        "A_i": a_i,
        "I_abs": i_abs,
        "S_etkin": s_etkin,
        "delta_G_i": delta_g_i,
        "dI_abs_du": di_abs_du,
        "ddelta_G_i_dI_abs": ddelta_g_i_di_abs,
        "dG_ddelta_G_i": dg_ddelta_g_i,
        "df_du": df_du,
    }


def zincir_kurali_egzersiz(
    e: float,
    u: float,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, float]:
    """Egzersizin çok yollu zincir kuralını (doğrudan + duyarlılık yolu) hesaplar (Görev 8)."""
    a_i = float(emilim_orani(t, params.tau_i))
    a_e = float(emilim_orani(t, params.tau_e))
    s_etkin = float(params.ISF * (1.0 + params.alpha * e))

    dg_de_dogrudan = float(-params.k_E * a_e)
    ds_de = float(params.ISF * params.alpha)
    dg_ds = float(-u * a_i)
    dg_de_duyarlilik = float(dg_ds * ds_de)
    df_de = float(dg_de_dogrudan + dg_de_duyarlilik)

    return {
        "A_i": a_i,
        "A_e": a_e,
        "S_etkin": s_etkin,
        "dG_dE_dogrudan": dg_de_dogrudan,
        "dS_dE": ds_de,
        "dG_dS": dg_ds,
        "dG_dE_duyarlilik": dg_de_duyarlilik,
        "df_dE": df_de,
    }


def zincir_kurali_karbonhidrat(
    cho: float,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, float]:
    """Karbonhidrat etkisinin (varsa beta yavaşlama yolu dahil) zincir türevini hesaplar."""
    csf = float(params.CSF)  # type: ignore[arg-type]
    tau_eff = etkin_karbonhidrat_tau(cho, params)
    a_c = float(emilim_orani(t, tau_eff))
    if t > 0.0:
        da_c_dtau = float(-((t ** 2) / (tau_eff ** 3)) * np.exp(-t / tau_eff))
    else:
        da_c_dtau = 0.0
    dtau_dcho = float(params.tau_c * params.beta)

    dg_dcho_dogrudan = float(csf * a_c)
    dg_dcho_emilim_yolu = float(csf * cho * da_c_dtau * dtau_dcho)
    df_dcho = float(dg_dcho_dogrudan + dg_dcho_emilim_yolu)

    return {
        "tau_c_etkin": tau_eff,
        "A_c": a_c,
        "dA_c_dtau": da_c_dtau,
        "dtau_dCHO": dtau_dcho,
        "dG_dCHO_dogrudan": dg_dcho_dogrudan,
        "dG_dCHO_emilim_yolu": dg_dcho_emilim_yolu,
        "df_dCHO": df_dcho,
    }


def zincir_kurali_gradyan(
    cho: float,
    e: float,
    u: float,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> np.ndarray:
    """Zincir kuralı adımlarını birleştirerek [df/dCHO, df/dE, df/du] vektörünü üretir."""
    cho_adim = zincir_kurali_karbonhidrat(cho, t=t, params=params)
    e_adim = zincir_kurali_egzersiz(e, u, t=t, params=params)
    u_adim = zincir_kurali_insulin(e, u, t=t, params=params)
    return np.array([cho_adim["df_dCHO"], e_adim["df_dE"], u_adim["df_du"]], dtype=float)


def jacobian_matrisi(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> np.ndarray:
    """Seçilen zaman ufukları için (len(ufuklar) x 3) Jacobian matrisini hesaplar (Görev 9)."""
    satirlar = [
        sembolik_gradyan_hesapla(cho, e, u, g0=g0, t=float(t_val), params=params)
        for t_val in ufuklar
    ]
    return np.vstack(satirlar)


def sayisal_jacobian_hesapla(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
    h: float = 1e-5,
) -> np.ndarray:
    """Merkezi sonlu farklar ile Jacobian matrisi kontrolü hesaplar."""
    satirlar = [
        sayisal_gradyan_hesapla(cho, e, u, g0=g0, t=float(t_val), params=params, h=h)
        for t_val in ufuklar
    ]
    return np.vstack(satirlar)


def duyarlilik_analizi(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    ufuklar: Sequence[float] = VARSAYILAN_UFUKLAR,
    girdi_std: dict[str, float] | None = None,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> dict[str, object]:
    """Jacobian elemanlarını girdi belirsizlikleriyle çarparak etki sıralaması üretir (Görev 9)."""
    std_sozluk = dict(VARSAYILAN_BELIRSIZLIKLER)
    if girdi_std is not None:
        std_sozluk.update(girdi_std)

    std_vektor = np.array([std_sozluk[isim] for isim in GIRDI_ISIMLERI], dtype=float)
    jac = jacobian_matrisi(cho, e, u, g0=g0, ufuklar=ufuklar, params=params)
    etki_matrisi = np.abs(jac) * std_vektor[np.newaxis, :]

    maks_etkiler = {
        isim: float(np.max(etki_matrisi[:, idx]))
        for idx, isim in enumerate(GIRDI_ISIMLERI)
    }
    ortalama_etkiler = {
        isim: float(np.mean(etki_matrisi[:, idx]))
        for idx, isim in enumerate(GIRDI_ISIMLERI)
    }
    sirali_girdiler = sorted(maks_etkiler.items(), key=lambda kv: kv[1], reverse=True)

    return {
        "ufuklar": tuple(float(t_val) for t_val in ufuklar),
        "girdi_isimleri": GIRDI_ISIMLERI,
        "girdi_std": std_sozluk,
        "jacobian": jac,
        "etki_matrisi": etki_matrisi,
        "maks_etkiler": maks_etkiler,
        "ortalama_etkiler": ortalama_etkiler,
        "en_etkili_girdi": sirali_girdiler,
    }
