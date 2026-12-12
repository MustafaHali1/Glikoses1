"""30 sanal hasta (10 çocuk, 10 ergen, 10 yetişkin) için 5 dakikalık fizyolojik glikoz veri üreteci.

Not: Python 3.12 ortamında `simglucose` paketinin bağımlılığı `gym==0.9.4`, `distutils`
modülünün kaldırılmış olması nedeniyle çalışma hatası (`ModuleNotFoundError: No module named 'distutils'`)
vermektedir. Bu nedenle bu betik, UVa/Padova 30 sanal hasta grup dağılımlarına (çocuk, ergen,
yetişkin) dayalı 1 dakikalık sürekli-zaman fizyolojik ODE integrasyonu (2-kompartmanlı CHO ve
insülin emilimi, insülin etki dinamiği, dışsal egzersiz E duyarlılık artışı ve doğrudan glikoz
tüketimi, sirkadiyen bazal salınım ve AR(1) ölçüm gürültüsü) çalıştırıp 5 dakikalık sabit adıma
indirgeyerek `data/simglucose_30hasta.csv` dosyasını üretir.
"""

from __future__ import annotations

import csv
from dataclasses import dataclass
from pathlib import Path

import numpy as np


@dataclass(frozen=True)
class SanalHastaProfili:
    hasta_id: str
    grup: str  # "cocuk", "ergen", "yetiskin"
    g_bazal: float
    isf: float
    icr: float
    tau_c: float
    tau_i: float
    tau_e: float
    alpha: float
    k_e: float


def hasta_profilleri_olustur(rng: np.random.Generator) -> list[SanalHastaProfili]:
    """10 çocuk, 10 ergen, 10 yetişkin olmak üzere 30 sanal hasta profili üretir."""
    profiller: list[SanalHastaProfili] = []

    grup_dagilimlari = {
        "cocuk": {
            "g_bazal": (105.0, 130.0),
            "isf": (62.0, 92.0),
            "icr": (12.0, 18.0),
            "tau_c": (30.0, 42.0),
            "tau_i": (55.0, 75.0),
            "tau_e": (24.0, 34.0),
            "alpha": (0.08, 0.14),
            "k_e": (4.0, 6.5),
        },
        "ergen": {
            "g_bazal": (108.0, 138.0),
            "isf": (44.0, 68.0),
            "icr": (8.5, 13.5),
            "tau_c": (34.0, 48.0),
            "tau_i": (65.0, 85.0),
            "tau_e": (26.0, 36.0),
            "alpha": (0.08, 0.13),
            "k_e": (4.2, 6.2),
        },
        "yetiskin": {
            "g_bazal": (100.0, 132.0),
            "isf": (36.0, 58.0),
            "icr": (8.0, 13.0),
            "tau_c": (38.0, 52.0),
            "tau_i": (70.0, 95.0),
            "tau_e": (28.0, 38.0),
            "alpha": (0.07, 0.12),
            "k_e": (4.0, 6.0),
        },
    }

    for grup, aralik in grup_dagilimlari.items():
        for i in range(1, 11):
            profiller.append(
                SanalHastaProfili(
                    hasta_id=f"{grup}_{i:02d}",
                    grup=grup,
                    g_bazal=float(rng.uniform(*aralik["g_bazal"])),
                    isf=float(rng.uniform(*aralik["isf"])),
                    icr=float(rng.uniform(*aralik["icr"])),
                    tau_c=float(rng.uniform(*aralik["tau_c"])),
                    tau_i=float(rng.uniform(*aralik["tau_i"])),
                    tau_e=float(rng.uniform(*aralik["tau_e"])),
                    alpha=float(rng.uniform(*aralik["alpha"])),
                    k_e=float(rng.uniform(*aralik["k_e"])),
                )
            )
    return profiller


def olay_takvimi_olustur(
    hasta: SanalHastaProfili,
    rng: np.random.Generator,
    egzersiz_aktif: bool = True,
) -> list[tuple[int, float, float, float]]:
    """48 saatlik (2880 dk) gerçekçi öğün, insülin, atlanan öğün, yüksek KH ve egzersiz takvimi.

    Döndürür: [(dakika_5dk_adim, cho_g, insulin_u, egzersiz_met_s), ...]
    """
    olaylar: list[tuple[int, float, float, float]] = []

    def _yuvarla_5(dk: int) -> int:
        return int(round(dk / 5.0) * 5)

    # Gün 1 (0 - 1440 dk)
    # 1) Normal kahvaltı (~07:30)
    t_kah1 = _yuvarla_5(450 + int(rng.integers(-20, 25)))
    cho_kah1 = float(rng.uniform(35.0, 55.0))
    bolus_kah1 = max(0.0, (cho_kah1 / hasta.icr) * float(rng.uniform(0.90, 1.10)))
    olaylar.append((t_kah1, round(cho_kah1, 2), round(bolus_kah1, 2), 0.0))

    # 2) Gün 1 öğle: Atlanan öğün veya hafif atıştırma (hipoglisemi/düşüş eğilimi testi)
    if rng.random() < 0.6:
        # Atlanan öğün (sadece hafif egzersiz olabilir)
        if egzersiz_aktif:
            t_egz1 = _yuvarla_5(810 + int(rng.integers(-15, 20)))
            e_1 = float(rng.uniform(1.8, 3.5))
            olaylar.append((t_egz1, 0.0, 0.0, round(e_1, 2)))
    else:
        t_ogl1 = _yuvarla_5(750 + int(rng.integers(-20, 25)))
        cho_ogl1 = float(rng.uniform(45.0, 65.0))
        bolus_ogl1 = max(0.0, (cho_ogl1 / hasta.icr) * float(rng.uniform(0.92, 1.08)))
        olaylar.append((t_ogl1, round(cho_ogl1, 2), round(bolus_ogl1, 2), 0.0))

    # 3) Gün 1 akşam: Yüksek karbonhidratlı öğün (> 80g CHO -> hiperglisemi senaryosu)
    t_aks1 = _yuvarla_5(1140 + int(rng.integers(-25, 25)))
    cho_aks1 = float(rng.uniform(82.0, 112.0))
    # Bazen eksik bolus ile gerçekçi hiperglisemi
    bolus_aks1 = max(0.0, (cho_aks1 / hasta.icr) * float(rng.uniform(0.70, 0.92)))
    olaylar.append((t_aks1, round(cho_aks1, 2), round(bolus_aks1, 2), 0.0))

    # Gün 2 (1440 - 2880 dk)
    # 4) Gün 2 kahvaltı + öğleden sonra egzersiz (hipoglisemi senaryosu)
    t_kah2 = _yuvarla_5(1440 + 460 + int(rng.integers(-20, 25)))
    cho_kah2 = float(rng.uniform(40.0, 60.0))
    bolus_kah2 = max(0.0, (cho_kah2 / hasta.icr) * float(rng.uniform(0.95, 1.15)))
    olaylar.append((t_kah2, round(cho_kah2, 2), round(bolus_kah2, 2), 0.0))

    # 5) Gün 2 öğle + yoğun egzersiz (sinerjik E*u hipoglisemi riski)
    t_ogl2 = _yuvarla_5(1440 + 760 + int(rng.integers(-20, 20)))
    cho_ogl2 = float(rng.uniform(25.0, 45.0))
    bolus_ogl2 = max(0.0, (cho_ogl2 / hasta.icr) * float(rng.uniform(1.05, 1.30)))
    e_2 = float(rng.uniform(2.2, 4.2)) if egzersiz_aktif else 0.0
    olaylar.append((t_ogl2, round(cho_ogl2, 2), round(bolus_ogl2, 2), round(e_2, 2)))

    # 6) Gün 2 akşam: Normal öğün
    t_aks2 = _yuvarla_5(1440 + 1130 + int(rng.integers(-20, 25)))
    cho_aks2 = float(rng.uniform(50.0, 75.0))
    bolus_aks2 = max(0.0, (cho_aks2 / hasta.icr) * float(rng.uniform(0.90, 1.10)))
    olaylar.append((t_aks2, round(cho_aks2, 2), round(bolus_aks2, 2), 0.0))

    olaylar.sort(key=lambda x: x[0])
    return olaylar


def hasta_ode_simule_et(
    hasta: SanalHastaProfili,
    olaylar: list[tuple[int, float, float, float]],
    rng: np.random.Generator,
    toplam_dk: int = 2880,
) -> list[dict[str, object]]:
    """1 dakikalık ODE integrasyonu çalıştırıp 5 dakikalık sabit adıma örnekler."""
    # 2-kompartmanlı emilim durumları
    q_c1 = 0.0
    q_c2 = 0.0
    q_i1 = 0.0
    q_i2 = 0.0
    q_e1 = 0.0
    q_e2 = 0.0

    # Aktif olayların egzersiz çarpanı için son egzersiz yoğunluğu izi
    e_etkin = 0.0
    g_mevcut = hasta.g_bazal + float(rng.normal(0.0, 6.0))
    ar1_gurultu = 0.0
    csf = hasta.isf / hasta.icr

    olay_haritasi: dict[int, tuple[float, float, float]] = {}
    for dk, c, u, e in olaylar:
        if dk in olay_haritasi:
            oc, ou, oe = olay_haritasi[dk]
            olay_haritasi[dk] = (oc + c, ou + u, oe + e)
        else:
            olay_haritasi[dk] = (c, u, e)

    satirlar: list[dict[str, object]] = []
    dt = 1.0  # 1 dakika entegrasyon adımı

    for dk in range(toplam_dk):
        c_girdi, u_girdi, e_girdi = olay_haritasi.get(dk, (0.0, 0.0, 0.0))
        if c_girdi > 0.0:
            q_c1 += c_girdi
        if u_girdi > 0.0:
            q_i1 += u_girdi
        if e_girdi > 0.0:
            q_e1 += e_girdi
            e_etkin = 0.7 * e_etkin + e_girdi

        # 5 dakikalık adım başına kayıt (olaylar 5'in katı dakikalarda gerçekleşir)
        if dk % 5 == 0:
            ar1_gurultu = 0.75 * ar1_gurultu + float(rng.normal(0.0, 2.2))
            g_olcum = float(np.clip(g_mevcut + ar1_gurultu, 38.0, 480.0))
            satirlar.append(
                {
                    "zaman_dk": dk,
                    "hasta_id": hasta.hasta_id,
                    "grup": hasta.grup,
                    "glikoz_mg_dl": round(g_olcum, 2),
                    "cho_g": round(c_girdi, 2),
                    "insulin_u": round(u_girdi, 2),
                    "egzersiz_met_s": round(e_girdi, 2),
                }
            )

        # ODE türevleri (1 dakikalık adım)
        rate_c = q_c2 / hasta.tau_c
        dq_c1 = -q_c1 / hasta.tau_c
        dq_c2 = (q_c1 - q_c2) / hasta.tau_c

        rate_i = q_i2 / hasta.tau_i
        dq_i1 = -q_i1 / hasta.tau_i
        dq_i2 = (q_i1 - q_i2) / hasta.tau_i

        rate_e = q_e2 / hasta.tau_e
        dq_e1 = -q_e1 / hasta.tau_e
        dq_e2 = (q_e1 - q_e2) / hasta.tau_e

        # Sirkadiyen şafak fenomeni ve bazal dengeye dönüş
        sirkadiyen = 0.04 * np.sin(2.0 * np.pi * (dk % 1440) / 1440.0 - 1.2)
        bazal_geri_cekme = -0.004 * (g_mevcut - hasta.g_bazal)

        etkin_isf = hasta.isf * (1.0 + hasta.alpha * e_etkin)
        dg_dt = (
            csf * rate_c
            - etkin_isf * rate_i
            - hasta.k_e * rate_e
            + bazal_geri_cekme
            + sirkadiyen
        )

        q_c1 = max(0.0, q_c1 + dq_c1 * dt)
        q_c2 = max(0.0, q_c2 + dq_c2 * dt)
        q_i1 = max(0.0, q_i1 + dq_i1 * dt)
        q_i2 = max(0.0, q_i2 + dq_i2 * dt)
        q_e1 = max(0.0, q_e1 + dq_e1 * dt)
        q_e2 = max(0.0, q_e2 + dq_e2 * dt)
        e_etkin *= np.exp(-dt / (2.5 * hasta.tau_e))
        g_mevcut = float(np.clip(g_mevcut + dg_dt * dt, 35.0, 500.0))

    return satirlar


def veri_seti_uret(
    cikti_yolu: Path | str = Path(__file__).resolve().parent / "simglucose_30hasta.csv",
    seed: int = 42,
) -> Path:
    """30 sanal hasta için 5 dakikalık CSV veri setini üretir ve diske yazar."""
    rng = np.random.default_rng(seed)
    profiller = hasta_profilleri_olustur(rng)

    tum_satirlar: list[dict[str, object]] = []
    for hasta in profiller:
        olaylar = olay_takvimi_olustur(hasta, rng, egzersiz_aktif=True)
        tum_satirlar.extend(hasta_ode_simule_et(hasta, olaylar, rng))

    hedef = Path(cikti_yolu)
    hedef.parent.mkdir(parents=True, exist_ok=True)
    alanlar = [
        "zaman_dk",
        "hasta_id",
        "grup",
        "glikoz_mg_dl",
        "cho_g",
        "insulin_u",
        "egzersiz_met_s",
    ]
    with hedef.open("w", newline="", encoding="utf-8") as f:
        yazici = csv.DictWriter(f, fieldnames=alanlar)
        yazici.writeheader()
        yazici.writerows(tum_satirlar)

    return hedef


if __name__ == "__main__":
    yol = veri_seti_uret()
    print(f"Veri seti oluşturuldu: {yol.resolve()}")
