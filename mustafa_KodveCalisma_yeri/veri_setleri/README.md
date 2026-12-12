# GlikoSes Veri Setleri (`veri_setleri/`)

Bu klasör, **GlikoSes** projesinin matematiksel doğrulama ve yapay zeka deneylerinde kullanılan veri setlerini **mobil uygulama kodundan tamamen ayrı** biçimde barındırır.

---

## 1. `simule_30hasta/` — Simüle Tip 1 Diyabet Veri Seti (30 Sanal Hasta)
- **Dosyalar:**
  - `simglucose_30hasta.csv`: 30 sanal Tip 1 diyabet hastası (10 çocuk, 10 ergen, 10 yetişkin) × 48 saat, 5 dakikalık adımlarla toplam **17.280 ölçüm satırı**.
  - `veri_uret_simglucose.py`: UVa/Padova fizyolojik parametre dağılımına dayalı veri üretim betiği.
  - `dogrulama_sonuclari.json`: Hasta bazlı bölme (20 eğitim / 5 doğrulama / 5 test) sonuçları.
- **30 dk Test Özeti (5 görünmeyen hasta, $n = 2.670$):**
  - Persistence (Baz): `MAE = 10.92`, `RMSE = 16.52`, Clarke A `%91.76`
  - Fizyolojik Çekirdek: `MAE = 8.74`, `RMSE = 12.67`, Clarke A `%95.39`
  - Pürüzsüz `tanh` MLP: `MAE = 5.48`, `RMSE = 7.59`, Clarke A `%98.88` (Wilcoxon $p = 3.47 \times 10^{-121}$)

---

## 2. `gercek_shanghai_t1dm/` — Gerçek Hastane Verisi (`ShanghaiT1DM`)
- **Kaynak:** Figshare Açık Klinik Veri Seti (`DOI: 10.6084/m9.figshare.20425518`) — Zhao et al., *ShanghaiT1DM & ShanghaiT2DM Datasets*.
- **Dosyalar:**
  - `Shanghai_DM/`: 12 gerçek Tip 1 diyabet hastasına ait 16 klinik Excel kaydı (**15.695 ölçüm satırı**, 15 dakikalık CGM örneklemesi).
  - `gercek_veri_shanghai_sonuclari.json`: Hasta bazlı bölme (8 hasta eğitim / 4 hasta test, $n = 3.450$) sonuçları.
- **30 dk Test Özeti (4 görünmeyen gerçek hasta):**
  - Persistence (Baz): `MAE = 16.51`, `RMSE = 22.90`, Clarke A `%86.61` (A+B `%99.57`)
  - Doğrusal Ekstrapolasyon: `MAE = 14.63`, `RMSE = 21.04`, Clarke A `%89.91` (A+B `%99.97`)
  - Kalibresiz Fizyolojik Çekirdek: `MAE = 28.04`, `RMSE = 67.04`, Clarke A `%82.14` (A+B `%96.08`)
  - Pürüzsüz `tanh` MLP: `MAE = 12.64`, `RMSE = 17.76`, Clarke A `%92.41` (A+B `%99.95`, Wilcoxon $p = 1.07 \times 10^{-69}$)

---

> **Not:** Bu veri setleri yalnızca araştırma, doğrulama ve raporlama içindir; mobil uygulama (APK) paketine dahil edilmez.
