# Plan 1: GlikoSes — Matematik Çekirdeği ve Veri Seti Planı

> **Odak:** Yalnızca BLMS405 Matematik Çekirdeği, Kendi Üreteceğimiz Veri Seti (`simglucose` / 30 Sanal Hasta), MAE/RMSE Doğrulaması, Nabih'in 2 Modelinin Matematiğe Bağlanması ve Final Matematik Raporu.  
> **Sınırlar:** Sensör yok • Doz önerisi kesinlikle yok (`u` kullanıcı girdisidir) • Çıktılar bilgilendirme amaçlıdır.

---

## 1. Mevcut Durum vs. Eksik Kalan Matematik İşleri

| Bileşen | Durum | Ne Yapılacak? |
|---|---|---|
| `glikoses_math/model.py` (`G(t)`, MET-saat) | ✅ Hazır | İlk açılış ölçüm sıklığına (`sik` / `seyrek`) göre adaptif ufuk + ölçüm yaşı belirsizlik çarpanı eklenecek. |
| `glikoses_math/turevler.py` (Gradyan, Zincir, 4×3 Jacobian) | ✅ Hazır | Korunacak; doğrulama verisi üzerinde toplu duyarlılık testi koşulacak. |
| `glikoses_math/taylor.py` (1. ve 2. Derece Taylor) | ✅ Hazır | 20 dk ve 30 dk ufuklarında simüle veri üzerinde Taylor hata kıyaslaması eklenecek. |
| `glikoses_math/kriz.py` (Hessian, $G''(t)$, Kovatchev) | ✅ Hazır | ATTD 2019 eşikleri (Seviye 1/2 Hipo & Hiper) ve olay bazlı erken uyarı süresi raporlanacak. |
| `glikoses_math/belirsizlik.py` ($\pm 1.96\sigma$, Monte Carlo) | ✅ Hazır | Model tahmin hatası ($\text{RMSE}_{\text{model}}$) ile Jacobian varyansı birleştirilecek: $\sqrt{\sigma_{J}^2 + \text{RMSE}^2}$. |
| **Veri Seti Üretimi (`simglucose`)** | ❌ Yapılacak | **Biz üreteceğiz:** 30 sanal hastadan 5 dk adımlı CSV (`data/simglucose_30hasta.csv`). |
| **YZ Tahmin & Doğrulama (`dogrulama.py`)** | ❌ Yapılacak | Persistence, Doğrusal ARX ve Pürüzsüz (**Tanh/Softplus**) MLP kıyaslaması + MAE/RMSE/Clarke/Time-Gain. |
| **Nabih Model Adaptörü (`nabih_adaptor.py`)** | ❌ Yapılacak | Fotoğraf `[CHO_min, CHO_max]` $\to$ $\sigma_{CHO}$ ve Metin JSON $\to$ Sayı Güvenliği + `kriz_riski_tespiti` bağlantısı. |

---

## 2. Adım Adım Teknik Plan

### Adım 1: Veri Setini Biz Üreteceğiz (`scripts/veri_uret_simglucose.py`)
- `simglucose` (UVa/Padova 2008 Python paketi) kurulup 10 çocuk, 10 ergen, 10 yetişkin = **30 sanal hasta** için simülasyon çalıştırılacak (kurulum engeli çıkarsa aynı fizyolojik ODE tabanlı kendi 30 sanal hasta üretecimiz devreye girecek).
- **Örnekleme:** 3 dakikalık ham veri **5 dakikalık sabit adıma** indirgenecek.
- **Senaryolar:** Normal öğünler, atlanan öğün, yüksek karbonhidrat (`CHO > 80g`) ve hipoglisemi (`<70 mg/dL`) senaryoları.
- **Egzersiz ($E$) Kısıtı Çözümü:** `simglucose` egzersiz modellemediği için:
  1. `E = 0` temel veri kümesi (`CHO` + `u`),
  2. Dışsal $(1 + \alpha E)u$ ve $-k_E E A_e(t)$ terimlerinin uygulandığı genişletilmiş küme ayrı ayrı kaydedilecek.
- **Çıktı Dosyası:** `mustafa_KodveCalisma_yeri/data/simglucose_30hasta.csv`

### Adım 2: Kıyas Modelleri, Pürüzsüz Ağ ve MAE/RMSE Doğrulaması (`glikoses_math/dogrulama.py`)
- **Hasta Bazlı Bölme (Data Leakage Yok):** 20 eğitim / 5 doğrulama / 5 test hastası.
- **Karşılaştırılan Modeller (20 dk ve 30 dk ufuk):**
  1. *Persistence* (son ölçümü sabit tutma) ve doğrusal ekstrapolasyon.
  2. Fizyolojik Çekirdek (`glikoses_math.glikoz_tahmini`).
  3. **Pürüzsüz Aktivasyonlu MLP (`Tanh` / `Softplus`)** — ReLU kullanılmaz çünkü $\nabla^2 \text{ReLU} = 0$ olduğu için Hessian analiziyle uyumsuzdur.
- **Hesaplanacak Metrikler:** Genel + Hipo/Hiper alt bölge **MAE**, **RMSE**, **Clarke Hata Izgarası (A–E %)**, **Zaman Kazancı (Time Gain)** ve 30 hasta üzerinde **Wilcoxon testi ($p<0.05$)**.

### Adım 3: Nabih'in 2 Modeli İçin Matematiksel Adaptör (`entegrasyon/nabih_adaptor.py`)
- **Model 1 (Tabak Fotoğrafı KH Aralığı):** Nabih'ten gelen `[cho_min, cho_max]` aralığını alır:
  $$\widehat{CHO} = \frac{\text{cho}_{min} + \text{cho}_{max}}{2}, \qquad \sigma_{CHO} = \frac{\text{cho}_{max} - \text{cho}_{min}}{3.92}$$
  Bunu doğrudan `belirsizlik.py` içine vererek fotoğraf belirsizliğini $\pm 1.96\sigma_G$ bandına yansıtır.
- **Model 2 (Ses/Metin JSON):** Gelen JSON'u (`glikoz, cho_g, egzersiz_sure_dk, egzersiz_yogunluk, insulin_u`) sayı güvenliği filtresinden (`40–500 mg/dL`) geçirip doğrudan `glikoses_math` motoruna besler.

### Adım 4: Final Matematik Raporu Güncellemesi
- Elde edilen gerçek MAE, RMSE, Clarke ve `simglucose` grafiklerini `GlikoSes_Matematik_Modeli_Raporu_Teslim.docx` içine işlemek.

---

## 3. Doğrulama Komutları
```powershell
.\.venv\Scripts\python.exe scripts/veri_uret_simglucose.py
.\.venv\Scripts\python.exe -m glikoses_math.dogrulama
.\.venv\Scripts\pytest.exe -v
```
