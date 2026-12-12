"""GlikoSes canlı simülasyon ve görsel doğrulama betiği.

1) Örnek bir diyabet hastası senaryosu (G0=145, CHO=60g, 30 dk yürüyüş, u=3.0U)
   için 15, 30, 60 ve 120. dakikalardaki glikoz tahminini, %95 güven bandını
   ve Kovatchev risk puanını ekrana yazdırır.
2) Simüle test hastası (yetiskin_09) üzerinde 24 saatlik gerçek vs. model eğrisini
   `rapor/sekiller/grafik5_simule_hasta_simulasyonu.png` olarak çizer.
3) Gerçek hastane hastası (ShanghaiT1DM - hasta 1009) üzerinde 24 saatlik gerçek CGM
   vs. tanh MLP tahminini ve 4 test hastası Clarke Hata Izgarası grafiğini
   `rapor/sekiller/grafik6_gercek_shanghai_clarke.png` olarak çizer.
"""

from __future__ import annotations

import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

_PROJE_KOKU = Path(__file__).resolve().parents[1]
_MAT_YOLU = _PROJE_KOKU / "matematik_modeli"
_SHANGHAI_YOLU = _PROJE_KOKU / "veri_setleri" / "gercek_shanghai_t1dm"
for _p in (str(_MAT_YOLU), str(_SHANGHAI_YOLU)):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from glikoses_math.belirsizlik import toplam_belirsizlik_yayilimi
from glikoses_math.dogrulama import (
    DOGRULAMA_HASTALARI,
    EGITIM_HASTALARI,
    PuruzsuzTanhMLP,
    TEST_HASTALARI,
    orneklem_olustur,
    veri_seti_yukle,
)
from glikoses_math.kriz import kovatchev_risk_ve_zincir, kriz_riski_tespiti
from glikoses_math.model import VARSAYILAN_PARAMETRELER, egzersiz_met_saat_hesapla, glikoz_tahmini
from gercek_veri_shanghai_dogrula import dogrulama_calistir as shanghai_dogrula


def canli_senaryo_yazdir() -> None:
    """Tek hasta canlı senaryosunu adım adım terminalde gösterir."""
    g0 = 145.0
    cho = 60.0
    u = 3.0
    egzersiz_dk = 30.0
    egzersiz_met = 3.5  # Tempolu yürüyüş
    e = egzersiz_met_saat_hesapla(egzersiz_dk, egzersiz_met)

    print("\n" + "=" * 76)
    print("1. CANLI HASTA SENARYOSU SİMÜLASYONU (Bilgilendirme Amaçlı)")
    print(f"Girdi: G0={g0:.0f} mg/dL | CHO={cho:.0f} g (±10g) | Yürüyüş={egzersiz_dk:.0f} dk (E={e:.2f} MET-s) | İnsülin={u:.1f} U")
    print("=" * 76)
    print(f"{'Ufuk (dk)':>9} | {'Tahmin (mg/dL)':>14} | {'%95 Güven Bandı':>19} | {'Kovatchev Risk':>14} | {'Durum'}")
    print("-" * 76)

    ufuk_list = (15.0, 30.0, 60.0, 120.0)
    bel = toplam_belirsizlik_yayilimi(
        cho=cho, e=e, u=u, g0=g0,
        ufuklar=ufuk_list,
        girdi_std={"CHO": 5.1, "E": 0.15, "u": 0.25},
        model_rmse=7.59,
        params=VARSAYILAN_PARAMETRELER,
    )
    uyari = kriz_riski_tespiti(g0, cho, e, u, t_bitis=120.0, params=VARSAYILAN_PARAMETRELER)
    for i, t in enumerate(ufuk_list):
        g_t = float(bel["tahmin"][i])
        alt = float(bel["alt_sinir"][i])
        ust = float(bel["ust_sinir"][i])
        risk = float(kovatchev_risk_ve_zincir(g_t)["risk_r"])
        durum = "Hipo Riski (<70)" if g_t < 70.0 else ("Hiper (>180)" if g_t > 180.0 else "Hedef Aralıkta")
        print(
            f"{int(t):>9} | {g_t:>14.1f} | "
            f"[{alt:>6.1f}, {ust:>6.1f}] | "
            f"{risk:>14.2f} | {durum}"
        )
    print("-" * 76)
    print(f"2 Saatlik Pencere Kriz Özeti: {uyari['durum']} -> {uyari['uyari_mesajlari'][0]}")


def simule_hasta_grafigi_ciz(cikti_png: Path) -> None:
    """Simüle test hastası (yetiskin_09) 24 saatlik gerçek vs tahmin grafiğini çizer."""
    seriler = veri_seti_yukle()
    tr = orneklem_olustur(seriler, EGITIM_HASTALARI, ufuk_dk=30)
    va = orneklem_olustur(seriler, DOGRULAMA_HASTALARI, ufuk_dk=30)
    te = orneklem_olustur(seriler, TEST_HASTALARI, ufuk_dk=30)

    mlp = PuruzsuzTanhMLP(girdi_boyutu=tr["X"].shape[1], seed=42)
    mlp.egit(tr["X"], tr["g_mevcut"], tr["y_gercek"], va["X"], va["g_mevcut"], va["y_gercek"], epoch=70, seed=42)
    tahmin_mlp = mlp.tahmin_et(te["X"], te["g_mevcut"])

    maske = np.array([h == "yetiskin_09" for h in te["hasta_etiketleri"]])
    adim = min(288, int(np.sum(maske)))
    saat = np.arange(adim) * (5.0 / 60.0)
    y_g = te["y_gercek"][maske][:adim]
    y_f = te["tahmin_fizyolojik"][maske][:adim]
    y_m = tahmin_mlp[maske][:adim]

    fig, ax = plt.subplots(figsize=(11, 5.2), dpi=160)
    ax.axhspan(70, 180, color="#d4edda", alpha=0.35, label="Hedef Aralık (70-180 mg/dL)")
    ax.plot(saat, y_g, color="#111827", linewidth=2.0, label="Gerçek Simüle Glikoz (yetiskin_09)")
    ax.plot(saat, y_f, color="#2563eb", linestyle="--", linewidth=1.4, alpha=0.85, label="Fizyolojik Çekirdek (30 dk)")
    ax.plot(saat, y_m, color="#dc2626", linewidth=1.7, label="Pürüzsüz tanh MLP (30 dk, RMSE=7.59)")
    ax.fill_between(saat, y_m - 1.96 * 7.59, y_m + 1.96 * 7.59, color="#dc2626", alpha=0.14, label="%95 Güven Bandı")

    ax.axhline(70, color="#b91c1c", linestyle=":", linewidth=1.0)
    ax.axhline(180, color="#d97706", linestyle=":", linewidth=1.0)
    ax.set_title("Simüle Test Hastası (yetiskin_09) — 24 Saatlik 30 dk İleri Tahmin Simülasyonu", fontsize=12, fontweight="bold")
    ax.set_xlabel("Zaman (Saat)")
    ax.set_ylabel("Kan Glikozu (mg/dL)")
    ax.set_ylim(40, max(260, float(np.max(y_g)) + 25))
    ax.grid(alpha=0.25)
    ax.legend(loc="upper right", fontsize=8.5)
    fig.tight_layout()
    cikti_png.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(cikti_png)
    plt.close(fig)


def shanghai_grafigi_ciz(cikti_png: Path) -> None:
    """Gerçek ShanghaiT1DM hastası (1009) 24h takip + tüm test hastaları Clarke izgarasını çizer."""
    sonuc = shanghai_dogrula(kaydet=True)
    y_te = sonuc["y_test"]
    y_mlp = sonuc["modeller"]["puruzsuz_tanh_mlp"]
    etiketler = np.array(sonuc["etiketler"])
    r = sonuc["rapor"]["modeller_30dk"]["puruzsuz_tanh_mlp"]

    maske_1009 = etiketler == "1009"
    adim = min(96, int(np.sum(maske_1009)))  # 96 * 15 dk = 24 saat
    saat = np.arange(adim) * 0.25

    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12.5, 5.2), dpi=160, gridspec_kw={"width_ratios": [1.35, 1.0]})

    # Sol panel: Gerçek hasta 1009
    ax1.axhspan(70, 180, color="#d4edda", alpha=0.35, label="Hedef Aralık")
    ax1.plot(saat, y_te[maske_1009][:adim], color="#111827", linewidth=2.0, label="Gerçek CGM (Hasta 1009)")
    ax1.plot(saat, y_mlp[maske_1009][:adim], color="#0284c7", linewidth=1.7, label=f"tanh MLP 30 dk (RMSE={r['rmse']})")
    ax1.axhline(70, color="#b91c1c", linestyle=":", linewidth=1.0)
    ax1.axhline(180, color="#d97706", linestyle=":", linewidth=1.0)
    ax1.set_title("Gerçek Hastane Hastası (ShanghaiT1DM #1009) — 24 Saat", fontsize=11, fontweight="bold")
    ax1.set_xlabel("Zaman (Saat)")
    ax1.set_ylabel("CGM Glikozu (mg/dL)")
    ax1.grid(alpha=0.25)
    ax1.legend(loc="upper right", fontsize=8.5)

    # Sağ panel: Clarke Error Grid dağılımı
    rng = np.random.default_rng(7)
    idx = rng.choice(len(y_te), size=min(1200, len(y_te)), replace=False)
    ax2.scatter(y_te[idx], y_mlp[idx], s=10, alpha=0.45, color="#0284c7", edgecolors="none")
    ax2.plot([0, 420], [0, 420], color="#111827", linewidth=1.2, label="Tam Uyum (y=x)")
    ax2.plot([0, 420], [0, 504], color="#16a34a", linestyle="--", linewidth=0.9, label="±%20 Sınırı (Bölge A)")
    ax2.plot([0, 420], [0, 336], color="#16a34a", linestyle="--", linewidth=0.9)
    ax2.set_xlim(30, 400)
    ax2.set_ylim(30, 400)
    ax2.set_title(
        f"Clarke Hata Izgarası (4 Gerçek Test Hastası, n={len(y_te)})\n"
        f"Bölge A: %{r['clarke_A_yuzde']:.2f} | Bölge A+B: %{r['clarke_AB_yuzde']:.2f}",
        fontsize=10.5,
        fontweight="bold",
    )
    ax2.set_xlabel("Gerçek CGM (mg/dL)")
    ax2.set_ylabel("Model Tahmini (mg/dL)")
    ax2.grid(alpha=0.25)
    ax2.legend(loc="upper left", fontsize=8.5)

    fig.tight_layout()
    cikti_png.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(cikti_png)
    plt.close(fig)


if __name__ == "__main__":
    canli_senaryo_yazdir()
    sekiller = _PROJE_KOKU / "rapor" / "sekiller"
    g5 = sekiller / "grafik5_simule_hasta_simulasyonu.png"
    g6 = sekiller / "grafik6_gercek_shanghai_clarke.png"
    simule_hasta_grafigi_ciz(g5)
    shanghai_grafigi_ciz(g6)
    print(f"\nGrafikler üretildi:\n - {g5}\n - {g6}")
