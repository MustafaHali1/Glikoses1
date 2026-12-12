"""GlikoSes matematiksel çekirdek doğrulama testleri (Görev 5, 7, 8, 9, 11, 12, 14, 17)."""

import numpy as np
import pytest

from glikoses_math import (
    ModelParametreleri,
    VARSAYILAN_PARAMETRELER,
    duyarlilik_analizi,
    egzersiz_met_saat_hesapla,
    emilim_orani,
    f_ufuk,
    glikoz_tahmini,
    glikoz_zaman_turevleri,
    guven_araligi_egri,
    hessian_hesapla,
    hessian_ozdeger_analizi,
    jacobian_belirsizlik_yayilimi,
    jacobian_matrisi,
    kovatchev_risk_ve_zincir,
    kriz_riski_tespiti,
    monte_carlo_karsilastirma,
    sayisal_gradyan_hesapla,
    sayisal_hessian_hesapla,
    sayisal_jacobian_hesapla,
    sembolik_gradyan_hesapla,
    taylor_birinci_derece,
    taylor_hata_egrisi,
    taylor_ikinci_derece,
    taylor_yaklasim_hatasi,
    toplam_belirsizlik_yayilimi,
    zaman_taylor_yaklasimi,
    zincir_kurali_egzersiz,
    zincir_kurali_gradyan,
    zincir_kurali_insulin,
)


def test_egzersiz_donusturucu_standartlari() -> None:
    """Görev 17: E = (sure / 60) * (MET - 1) formülü ve yoğunluk eşlemeleri."""
    assert egzersiz_met_saat_hesapla(30, "orta") == pytest.approx(2.0, abs=1e-12)
    assert egzersiz_met_saat_hesapla(60, "hafif") == pytest.approx(2.0, abs=1e-12)
    assert egzersiz_met_saat_hesapla(30, "yoğun") == pytest.approx(3.5, abs=1e-12)
    assert egzersiz_met_saat_hesapla(30, "yogun") == pytest.approx(3.5, abs=1e-12)
    assert egzersiz_met_saat_hesapla(0, "orta") == pytest.approx(0.0, abs=1e-12)

    with pytest.raises(ValueError):
        egzersiz_met_saat_hesapla(-10, "orta")
    with pytest.raises(ValueError):
        egzersiz_met_saat_hesapla(30, "bilinmeyen")


def test_model_sinir_kosullari_ve_parametreler() -> None:
    """t=0 anında emilim sıfırdır ve G(0) == G0 olur."""
    assert emilim_orani(0.0, 40.0) == pytest.approx(0.0, abs=1e-12)
    assert glikoz_tahmini(0.0, g0=115.0, cho=60.0, e=2.0, u=4.0) == pytest.approx(115.0, abs=1e-12)
    assert VARSAYILAN_PARAMETRELER.ISF == 50.0
    assert VARSAYILAN_PARAMETRELER.ICR == 10.0
    assert VARSAYILAN_PARAMETRELER.CSF == 5.0


@pytest.mark.parametrize(
    "cho, e, u, t, beta",
    [
        (60.0, 2.0, 4.0, 60.0, 0.0),
        (25.0, 0.5, 1.5, 30.0, 0.0),
        (90.0, 3.5, 6.0, 120.0, 0.0),
        (75.0, 1.8, 3.5, 90.0, 0.002),
    ],
)
def test_sembolik_ve_sayisal_gradyan_uyumu(
    cho: float, e: float, u: float, t: float, beta: float
) -> None:
    """Sembolik SymPy gradyanı ile merkezi sonlu fark gradyanı 1e-5 toleransla uyuşur."""
    params = ModelParametreleri(beta=beta)
    sembolik = sembolik_gradyan_hesapla(cho, e, u, g0=120.0, t=t, params=params)
    sayisal = sayisal_gradyan_hesapla(cho, e, u, g0=120.0, t=t, params=params, h=1e-5)

    np.testing.assert_allclose(sembolik, sayisal, atol=1e-5, rtol=1e-6)
    # Fizyolojik işaret beklentisi: CHO artırır (>0), E ve u düşürür (<0)
    assert sembolik[0] > 0.0
    assert sembolik[1] < 0.0
    assert sembolik[2] < 0.0


@pytest.mark.parametrize(
    "cho, e, u, t, beta",
    [
        (60.0, 2.0, 4.0, 60.0, 0.0),
        (80.0, 3.0, 5.0, 90.0, 0.002),
    ],
)
def test_zincir_kurali_gradyan_uyumu(
    cho: float, e: float, u: float, t: float, beta: float
) -> None:
    """Görev 8: Zincir kuralı adımları doğrudan sembolik gradyan ile birebir uyuşur."""
    params = ModelParametreleri(beta=beta)
    zincir_vec = zincir_kurali_gradyan(cho, e, u, t=t, params=params)
    sembolik_vec = sembolik_gradyan_hesapla(cho, e, u, t=t, params=params)
    np.testing.assert_allclose(zincir_vec, sembolik_vec, atol=1e-10, rtol=1e-10)

    ins = zincir_kurali_insulin(e, u, t=t, params=params)
    egz = zincir_kurali_egzersiz(e, u, t=t, params=params)
    assert ins["df_du"] == pytest.approx(sembolik_vec[2], abs=1e-10)
    assert egz["df_dE"] == pytest.approx(sembolik_vec[1], abs=1e-10)
    assert egz["dG_dE_dogrudan"] < 0.0
    assert egz["dG_dE_duyarlilik"] < 0.0


def test_jacobian_ve_duyarlilik_siralamasi() -> None:
    """Görev 9: 4x3 Jacobian doğrulaması ve girdi belirsizliği etki sıralaması."""
    jac_sembolik = jacobian_matrisi(60.0, 2.0, 4.0)
    jac_sayisal = sayisal_jacobian_hesapla(60.0, 2.0, 4.0)
    assert jac_sembolik.shape == (4, 3)
    np.testing.assert_allclose(jac_sembolik, jac_sayisal, atol=1e-5, rtol=1e-6)

    duyarlilik = duyarlilik_analizi(60.0, 2.0, 4.0)
    sirali = duyarlilik["en_etkili_girdi"]
    assert sirali[0][0] == "CHO"  # 20 g CHO belirsizliği en baskın faktör olmalı


def test_taylor_yaklasimi_hata_sifira_yakinsama() -> None:
    """Görev 11: delta küçüldükçe Taylor yaklaşım hatası hızla sıfıra yaklaşır."""
    # 1) beta > 0 iken tam doğrusal olmayan modelde hem 1. hem 2. derece yakınsaması
    params_nl = ModelParametreleri(beta=0.003)
    x0 = np.array([60.0, 2.0, 4.0])
    yon = np.array([1.0, 0.05, 0.1])
    olcekler = np.array([10.0, 5.0, 1.0, 0.2, 0.05])

    egri = taylor_hata_egrisi(x0, yon, olcekler, g0=120.0, t=60.0, params=params_nl)
    hatalar_1 = egri["hatalar_1"]
    hatalar_2 = egri["hatalar_2"]

    # Ölçek küçüldükçe hatalar monoton olarak azalmalı ve sıfıra gitmeli
    assert np.all(np.diff(hatalar_1) < 0.0)
    assert np.all(np.diff(hatalar_2) < 0.0)
    assert hatalar_2[-1] < hatalar_1[-1] < 1e-2
    assert hatalar_2[-1] < 1e-5

    # Küçük delta limiti (||delta|| -> 0)
    kucuk = taylor_yaklasim_hatasi(x0, 1e-4 * yon, g0=120.0, t=60.0, params=params_nl)
    assert kucuk["hata_1"] < 1e-7
    assert kucuk["hata_2"] < 1e-11

    # 2) Varsayılan beta=0 iken E*u çapraz etkileşiminde 2. derece Taylor tamdır, 1. derece O(||d||^2) azalır
    egri_std = taylor_hata_egrisi(x0, np.array([0.0, 1.0, 1.0]), np.array([1.0, 0.1, 0.01]))
    assert np.all(np.diff(egri_std["hatalar_1"]) < 0.0)
    assert egri_std["hatalar_1"][-1] < 1e-3
    assert np.all(egri_std["hatalar_2"] < 1e-11)

    # 3) Zaman ekseninde Taylor (G(t0 + dt)) delta_t küçüldükçe sıfıra yakınsar
    dt_kucuk = np.array([20.0, 10.0, 5.0, 1.0, 0.1])
    zaman_res = zaman_taylor_yaklasimi(60.0, dt_kucuk, g0=120.0, cho=60.0, e=2.0, u=4.0)
    assert np.all(np.diff(zaman_res["hata_1"]) < 0.0)
    assert np.all(np.diff(zaman_res["hata_2"]) < 0.0)
    assert zaman_res["hata_2"][-1] < zaman_res["hata_1"][-1] < 1e-2
    assert zaman_res["hata_2"][-1] < 1e-5

    # Skaler fonksiyon tutarlılığı
    t1_s = taylor_birinci_derece(x0, [2.0, 0.5, 0.5])
    t2_s = taylor_ikinci_derece(x0, [2.0, 0.5, 0.5])
    rapor_s = taylor_yaklasim_hatasi(x0, [2.0, 0.5, 0.5])
    assert t1_s == pytest.approx(rapor_s["birinci_derece"], abs=1e-12)
    assert t2_s == pytest.approx(rapor_s["ikinci_derece"], abs=1e-12)


@pytest.mark.parametrize(
    "cho, e, u, t, beta",
    [
        (60.0, 2.0, 4.0, 60.0, 0.0),
        (50.0, 3.5, 5.0, 90.0, 0.002),
    ],
)
def test_hessian_simetrisi_ve_capraz_terim(
    cho: float, e: float, u: float, t: float, beta: float
) -> None:
    """Görev 12: Hessian simetrik olmalı, sayısal Hessian ile uyuşmalı ve E-u çapraz terimi < 0 olmalı."""
    params = ModelParametreleri(beta=beta)
    hess = hessian_hesapla(cho, e, u, g0=120.0, t=t, params=params)
    hess_num = sayisal_hessian_hesapla(cho, e, u, g0=120.0, t=t, params=params, h=1e-3)

    assert hess.shape == (3, 3)
    np.testing.assert_allclose(hess, hess.T, atol=1e-12)
    np.testing.assert_allclose(hess, hess_num, atol=1e-5)

    analiz = hessian_ozdeger_analizi(hess)
    assert analiz["simetrik_mi"] is True
    assert analiz["capraz_terim_E_u"] < 0.0
    assert analiz["egri_tipi"] == "belirsiz_eyer"


def test_zaman_turevleri_ve_kriz_senaryolari() -> None:
    """Normal, hipoglisemi ve hiperglisemi senaryolarında kriz tespiti ve zaman türevleri."""
    # Analitik G'(t) sayısal zaman türeviyle uyuşmalı
    t_test = 55.0
    h = 1e-4
    _, dg, d2g = glikoz_zaman_turevleri(t_test, g0=120.0, cho=60.0, e=2.0, u=4.0)
    dg_num = (
        glikoz_tahmini(t_test + h, 120.0, 60.0, 2.0, 4.0)
        - glikoz_tahmini(t_test - h, 120.0, 60.0, 2.0, 4.0)
    ) / (2.0 * h)
    assert dg == pytest.approx(dg_num, abs=1e-6)
    assert np.isfinite(d2g)

    # Senaryo 1: Normal öğün (hedef aralık [70, 180] içinde)
    normal = kriz_riski_tespiti(g0=100.0, cho=40.0, e=1.5, u=4.0)
    assert normal["durum"] == "NORMAL_HEDEF_ARALIK"
    assert normal["hipo_riski"] is False
    assert normal["hiper_riski"] is False

    # Senaryo 2: Yüksek egzersiz + insülin -> Hipoglisemi (<70)
    hipo = kriz_riski_tespiti(g0=90.0, cho=15.0, e=3.5, u=2.0)
    assert hipo["hipo_riski"] is True
    assert hipo["durum"] == "KRITIK_HIPO"
    assert hipo["zaman_egriligi"]["en_dusuk_glikoz"] < 70.0
    assert "dozu veya tedavi önerisi içermez" in str(hipo["etik_not"])

    # İç dip noktası (G'(t*)=0, G''(t*)>0) bulma algoritması testi
    ic_dip = kriz_riski_tespiti(g0=70.5, cho=12.0, e=8.0, u=0.1)
    assert ic_dip["hipo_riski"] is True
    dipler = ic_dip["zaman_egriligi"]["dip_noktalari"]
    assert len(dipler) >= 1
    assert abs(dipler[0]["birinci_turev"]) < 1e-8
    assert dipler[0]["ikinci_turev"] > 0.0

    # Senaryo 3: Yüksek karbonhidrat -> Hiperglisemi (>180) ve tepe (G''<0)
    hiper = kriz_riski_tespiti(g0=125.0, cho=75.0, e=0.0, u=6.5)
    assert hiper["hiper_riski"] is True
    assert hiper["durum"] == "KRITIK_HIPER"
    assert hiper["zaman_egriligi"]["en_yuksek_glikoz"] > 180.0
    tepeler = hiper["zaman_egriligi"]["tepe_noktalari"]
    assert len(tepeler) >= 1
    assert tepeler[0]["ikinci_turev"] < 0.0

    # Kovatchev asimetri kontrolü (düşük glikoz, yüksek glikozdan daha dik risk artışı gösterir)
    kov_dusuk = kovatchev_risk_ve_zincir(55.0)
    kov_normal = kovatchev_risk_ve_zincir(115.0)
    assert kov_dusuk["risk_r"] > kov_normal["risk_r"]
    assert kov_dusuk["lbgi_bileseni"] > 0.0


def test_belirsizlik_yayilimi_ve_monte_carlo() -> None:
    """Görev 14: Jacobian belirsizlik yayılımı ve Monte Carlo standart sapması uyumu."""
    yayilim = jacobian_belirsizlik_yayilimi(cho=60.0, e=2.0, u=4.0, g0=120.0)
    std_g = yayilim["std_G"]
    tahmin = yayilim["tahmin"]
    np.testing.assert_allclose(yayilim["alt_sinir"], tahmin - 1.96 * std_g)
    np.testing.assert_allclose(yayilim["ust_sinir"], tahmin + 1.96 * std_g)

    egri = guven_araligi_egri(np.array([0.0, 30.0, 60.0, 120.0]), 120.0, 60.0, 2.0, 4.0)
    assert egri["std"][0] == pytest.approx(0.0, abs=1e-12)
    assert np.all(egri["ust_sinir"] >= egri["alt_sinir"])

    # Ortalamadan 3*sigma uzaktaki noktada kırpma olmadan MC ile Jacobian çok yakın olmalı
    mc = monte_carlo_karsilastirma(
        cho=90.0,
        e=3.0,
        u=5.0,
        g0=130.0,
        ornek_sayisi=5000,
        seed=123,
        kirp_negatif=False,
    )
    np.testing.assert_allclose(mc["jacobian_std"], mc["mc_std"], rtol=0.08)


def test_toplam_belirsizlik_yayilimi_formulu() -> None:
    """Toplam belirsizlik sqrt(sigma_J^2 + model_rmse^2) formülüne birebir uymalıdır."""
    rmse = 6.26
    res = toplam_belirsizlik_yayilimi(cho=60.0, e=2.0, u=4.0, g0=120.0, model_rmse=rmse)
    sigma_j = res["sigma_jacobian"]
    beklenen = np.sqrt(sigma_j ** 2 + rmse ** 2)
    np.testing.assert_allclose(res["sigma_toplam"], beklenen, atol=1e-12)
    np.testing.assert_allclose(res["std_G"], beklenen, atol=1e-12)
    np.testing.assert_allclose(res["alt_sinir"], res["tahmin"] - 1.96 * beklenen)
    np.testing.assert_allclose(res["ust_sinir"], res["tahmin"] + 1.96 * beklenen)

    with pytest.raises(ValueError):
        toplam_belirsizlik_yayilimi(cho=60.0, e=2.0, u=4.0, model_rmse=-1.0)


def test_nabih_adaptor_tabak_ve_metin_json() -> None:
    """Nabih tabak KH aralığı ve metin JSON adaptörü sayı güvenliği + kriz bağlantısı."""
    from entegrasyon.nabih_adaptor import metin_json_al, tabak_cho_aralik_al

    tabak = tabak_cho_aralik_al(cho_min=40.0, cho_max=80.0, e=1.5, u=4.0, g0=120.0, model_rmse=5.0)
    assert tabak["cho_ortalama"] == pytest.approx(60.0, abs=1e-12)
    assert tabak["sigma_cho"] == pytest.approx(40.0 / 3.92, abs=1e-12)
    assert np.all(tabak["ust_sinir"] > tabak["alt_sinir"])

    with pytest.raises(ValueError):
        tabak_cho_aralik_al(cho_min=70.0, cho_max=50.0)

    metin_sonuc = metin_json_al(
        '{"glikoz": 90.0, "cho_g": 15.0, "egzersiz_sure_dk": 45, "egzersiz_yogunluk": "orta", "insulin_u": 2.0}'
    )
    assert metin_sonuc["guvenlik_filtresi_gecti"] is True
    assert metin_sonuc["kriz_riski"]["hipo_riski"] is True
    assert metin_sonuc["kriz_riski"]["durum"] == "KRITIK_HIPO"

    # Sayı güvenliği filtresi (40-500 mg/dL dışı reddedilmeli)
    with pytest.raises(ValueError):
        metin_json_al({"glikoz": 25.0, "cho_g": 30.0, "insulin_u": 1.0})
    with pytest.raises(ValueError):
        metin_json_al({"glikoz": 550.0, "cho_g": 30.0, "insulin_u": 1.0})


def test_dogrulama_bolme_sizintisiz_ve_clarke() -> None:
    """Hasta bazlı bölmede veri sızıntısı olmamalı ve Clarke yüzdeleri %100 toplamalıdır."""
    from glikoses_math.dogrulama import (
        DOGRULAMA_HASTALARI,
        EGITIM_HASTALARI,
        TEST_HASTALARI,
        clarke_hata_izgarasi,
    )

    assert len(EGITIM_HASTALARI) == 20
    assert len(DOGRULAMA_HASTALARI) == 5
    assert len(TEST_HASTALARI) == 5
    assert set(EGITIM_HASTALARI).isdisjoint(DOGRULAMA_HASTALARI)
    assert set(EGITIM_HASTALARI).isdisjoint(TEST_HASTALARI)
    assert set(DOGRULAMA_HASTALARI).isdisjoint(TEST_HASTALARI)

    clarke = clarke_hata_izgarasi(np.array([100.0, 65.0, 220.0]), np.array([105.0, 62.0, 210.0]))
    assert clarke["A"] == pytest.approx(100.0, abs=1e-9)
    assert sum(clarke.values()) == pytest.approx(100.0, abs=1e-6)
