"""Fizyolojik kan glikozu tahmin modeli ve egzersiz dönüştürücü (Görev 5 & Görev 17).

ÖNEMLİ KAPSAM VE ETİK NOTU:
- Sistemde sensör veya optik ölçüm yoktur; tüm girdiler kullanıcı tarafından girilir.
- İnsülin dozu `u`, modele kullanıcının girdiği bir veridir; model kesinlikle
  insülin dozu veya tedavi önerisi üretmez.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Union

import numpy as np

SayiVeyaDizi = Union[float, int, np.ndarray]

EGZERSIZ_MET_TABLOSU: dict[str, float] = {
    "hafif": 3.0,
    "orta": 5.0,
    "yogun": 8.0,
}


@dataclass(frozen=True)
class ModelParametreleri:
    """GlikoSes fizyolojik modelinin tipik varsayım parametreleri.

    Not: Parametreler kişiye göre değişir; varsayılan değerler BLMS405 ders
    prototipi için literatürden alınan tipik yetişkin varsayımlarıdır.
    """

    ISF: float = 50.0        # mg/dL / ünite (İnsülin Duyarlılık Faktörü)
    ICR: float = 10.0        # g / ünite (İnsülin-Karbonhidrat Oranı)
    CSF: float | None = None # mg/dL / g (Varsayılan: ISF / ICR = 5.0)
    tau_c: float = 40.0      # dk (Karbonhidrat emilim zaman sabiti)
    tau_i: float = 75.0      # dk (İnsülin emilim zaman sabiti)
    tau_e: float = 30.0      # dk (Egzersiz etki zaman sabiti)
    alpha: float = 0.1       # 1 / (MET-saat) (Egzersizin insülin duyarlılığı artışı)
    k_E: float = 5.0         # mg/dL / (MET-saat) (Doğrudan egzersiz düşüş katsayısı)
    beta: float = 0.0        # 1 / g (Opsiyonel büyük öğün emilim yavaşlama katsayısı)
    hipo_esik: float = 70.0  # mg/dL (Hipoglisemi bilgilendirme eşiği)
    hiper_esik: float = 180.0  # mg/dL (Hiperglisemi bilgilendirme eşiği)

    def __post_init__(self) -> None:
        if self.ISF <= 0 or self.ICR <= 0:
            raise ValueError("ISF ve ICR pozitif olmalıdır.")
        csf_degeri = (self.ISF / self.ICR) if self.CSF is None else float(self.CSF)
        if csf_degeri <= 0:
            raise ValueError("CSF pozitif olmalıdır.")
        object.__setattr__(self, "CSF", csf_degeri)

        if self.tau_c <= 0 or self.tau_i <= 0 or self.tau_e <= 0:
            raise ValueError("Tüm zaman sabitleri (tau_c, tau_i, tau_e) pozitif olmalıdır.")
        if self.alpha < 0 or self.k_E < 0 or self.beta < 0:
            raise ValueError("alpha, k_E ve beta negatif olamaz.")
        if self.hipo_esik >= self.hiper_esik:
            raise ValueError("hipo_esik, hiper_esik değerinden küçük olmalıdır.")


VARSAYILAN_PARAMETRELER = ModelParametreleri()


def girdi_dogrula(g0: float, cho: float, e: float, u: float) -> None:
    """Kullanıcı tarafından girilen fizyolojik girdilerin geçerliliğini denetler."""
    if g0 <= 0:
        raise ValueError(f"Başlangıç glikozu G0 pozitif olmalıdır (alınan: {g0}).")
    if cho < 0:
        raise ValueError(f"Karbonhidrat miktarı CHO negatif olamaz (alınan: {cho}).")
    if e < 0:
        raise ValueError(f"Egzersiz miktarı E negatif olamaz (alınan: {e}).")
    if u < 0:
        raise ValueError(f"İnsülin dozu u negatif olamaz (alınan: {u}).")


def egzersiz_met_saat_hesapla(
    sure_dk: float,
    yogunluk: str | float = "orta",
) -> float:
    """Egzersiz süresi (dk) ve yoğunluğunu standart MET-saat fazlasına çevirir.

    Formül (Görev 17):
        E = (sure_dk / 60) * (MET - 1)

    Parametreler:
        sure_dk: Egzersiz süresi (dakika, >= 0).
        yogunluk: 'hafif' (MET=3), 'orta' (MET=5), 'yogun'/'yoğun' (MET=8)
            veya doğrudan sayısal MET değeri (>= 1.0).
    """
    if sure_dk < 0:
        raise ValueError(f"Egzersiz süresi negatif olamaz (alınan: {sure_dk}).")

    if isinstance(yogunluk, str):
        anahtar = (
            yogunluk.strip()
            .lower()
            .replace("ğ", "g")
            .replace("ı", "i")
            .replace("ü", "u")
            .replace("ş", "s")
            .replace("ö", "o")
            .replace("ç", "c")
        )
        if anahtar not in EGZERSIZ_MET_TABLOSU:
            gecerli = ", ".join(EGZERSIZ_MET_TABLOSU.keys())
            raise ValueError(
                f"Geçersiz yoğunluk '{yogunluk}'. Geçerli değerler: {gecerli} veya sayısal MET."
            )
        met = EGZERSIZ_MET_TABLOSU[anahtar]
    else:
        met = float(yogunluk)
        if met < 1.0:
            raise ValueError(f"Sayısal MET değeri en az 1.0 (dinlenme) olmalıdır (alınan: {met}).")

    return float((sure_dk / 60.0) * (met - 1.0))


def _tekil_emilim_degerlendir(
    t: SayiVeyaDizi,
    tau: SayiVeyaDizi,
    turev_derecesi: int,
) -> SayiVeyaDizi:
    """Gamma-2 emilim eğrisi A(t; tau) ve zaman türevlerini ortak çekirdekten hesaplar."""
    if np.isscalar(t) and np.isscalar(tau):
        tau_val = float(tau)
        if tau_val <= 0:
            raise ValueError(f"Zaman sabiti tau pozitif olmalıdır (alınan: {tau_val}).")
        t_val = float(t)
        if t_val <= 0.0:
            return 0.0
        oran = t_val / tau_val
        exp_val = float(np.exp(-oran))
        if turev_derecesi == 0:
            return float(1.0 - (1.0 + oran) * exp_val)
        if turev_derecesi == 1:
            return float((t_val / (tau_val ** 2)) * exp_val)
        if turev_derecesi == 2:
            return float(((1.0 - oran) / (tau_val ** 2)) * exp_val)
        raise ValueError(f"Desteklenmeyen türev derecesi: {turev_derecesi}")

    t_arr, tau_arr = np.broadcast_arrays(np.asarray(t, dtype=float), np.asarray(tau, dtype=float))
    if np.any(tau_arr <= 0):
        raise ValueError("Tüm zaman sabiti tau değerleri pozitif olmalıdır.")

    sonuc = np.zeros_like(t_arr, dtype=float)
    maske = t_arr > 0.0
    if not np.any(maske):
        return sonuc

    t_pos = t_arr[maske]
    tau_pos = tau_arr[maske]
    oran = t_pos / tau_pos
    exp_val = np.exp(-oran)
    if turev_derecesi == 0:
        sonuc[maske] = 1.0 - (1.0 + oran) * exp_val
    elif turev_derecesi == 1:
        sonuc[maske] = (t_pos / (tau_pos ** 2)) * exp_val
    elif turev_derecesi == 2:
        sonuc[maske] = ((1.0 - oran) / (tau_pos ** 2)) * exp_val
    else:
        raise ValueError(f"Desteklenmeyen türev derecesi: {turev_derecesi}")
    return sonuc


def emilim_orani(t: SayiVeyaDizi, tau: SayiVeyaDizi) -> SayiVeyaDizi:
    """Kümülatif emilim oranını A(t; tau) = 1 - (1 + t/tau) * exp(-t/tau) hesaplar."""
    return _tekil_emilim_degerlendir(t, tau, turev_derecesi=0)


def emilim_hizi(t: SayiVeyaDizi, tau: SayiVeyaDizi) -> SayiVeyaDizi:
    """Emilim oranının birinci zaman türevini A'(t; tau) = (t/tau^2) * exp(-t/tau) hesaplar."""
    return _tekil_emilim_degerlendir(t, tau, turev_derecesi=1)


def emilim_ivmesi(t: SayiVeyaDizi, tau: SayiVeyaDizi) -> SayiVeyaDizi:
    """Emilim oranının ikinci zaman türevini A''(t; tau) hesaplar."""
    return _tekil_emilim_degerlendir(t, tau, turev_derecesi=2)


def etkin_karbonhidrat_tau(
    cho: SayiVeyaDizi,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> SayiVeyaDizi:
    """Opsiyonel büyük öğün yavaşlaması dahil etkin CHO zaman sabitini döndürür."""
    if np.isscalar(cho):
        return float(params.tau_c * (1.0 + params.beta * float(cho)))
    return params.tau_c * (1.0 + params.beta * np.asarray(cho, dtype=float))


def glikoz_tahmini(
    t: SayiVeyaDizi,
    g0: float,
    cho: SayiVeyaDizi,
    e: SayiVeyaDizi,
    u: SayiVeyaDizi,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> SayiVeyaDizi:
    """Verilen t zamanında (dakika) tahmini kan glikozunu G(t) [mg/dL] hesaplar.

    Denklem:
        G(t) = G0 + CSF * CHO * A_c(t) - ISF * (1 + alpha * E) * u * A_i(t) - k_E * E * A_e(t)
    """
    tau_c_eff = etkin_karbonhidrat_tau(cho, params)
    a_c = emilim_orani(t, tau_c_eff)
    a_i = emilim_orani(t, params.tau_i)
    a_e = emilim_orani(t, params.tau_e)

    csf = float(params.CSF)  # type: ignore[arg-type]
    etkin_isf = params.ISF * (1.0 + params.alpha * e)
    sonuc = g0 + csf * cho * a_c - etkin_isf * u * a_i - params.k_E * e * a_e
    skaler_mi = all(np.isscalar(v) for v in (t, g0, cho, e, u))
    return float(sonuc) if skaler_mi else np.asarray(sonuc, dtype=float)


def glikoz_zaman_turevleri(
    t: SayiVeyaDizi,
    g0: float,
    cho: float,
    e: float,
    u: float,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> tuple[SayiVeyaDizi, SayiVeyaDizi, SayiVeyaDizi]:
    """Aynı anda (G(t), G'(t), G''(t)) değerlerini analitik olarak hesaplar."""
    tau_c_eff = etkin_karbonhidrat_tau(cho, params)
    csf = float(params.CSF)  # type: ignore[arg-type]
    etkin_isf = params.ISF * (1.0 + params.alpha * e)

    g = glikoz_tahmini(t, g0, cho, e, u, params)
    dg_dt = (
        csf * cho * emilim_hizi(t, tau_c_eff)
        - etkin_isf * u * emilim_hizi(t, params.tau_i)
        - params.k_E * e * emilim_hizi(t, params.tau_e)
    )
    d2g_dt2 = (
        csf * cho * emilim_ivmesi(t, tau_c_eff)
        - etkin_isf * u * emilim_ivmesi(t, params.tau_i)
        - params.k_E * e * emilim_ivmesi(t, params.tau_e)
    )
    if np.isscalar(t):
        return float(g), float(dg_dt), float(d2g_dt2)
    return (
        np.asarray(g, dtype=float),
        np.asarray(dg_dt, dtype=float),
        np.asarray(d2g_dt2, dtype=float),
    )


def f_ufuk(
    cho: float,
    e: float,
    u: float,
    g0: float = 120.0,
    t: float = 60.0,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> float:
    """Sabit zaman ufkunda üç değişkenli f(CHO, E, u) = G(t) değerini döndürür."""
    return float(glikoz_tahmini(t=t, g0=g0, cho=cho, e=e, u=u, params=params))


def zaman_serisi_tahmini(
    t_vektor: np.ndarray | list[float] | tuple[float, ...],
    g0: float,
    cho: float,
    e: float,
    u: float,
    params: ModelParametreleri = VARSAYILAN_PARAMETRELER,
) -> np.ndarray:
    """Verilen zaman noktaları vektörü boyunca G(t) serisini hesaplar."""
    t_arr = np.asarray(t_vektor, dtype=float)
    return np.asarray(glikoz_tahmini(t_arr, g0, cho, e, u, params), dtype=float)
