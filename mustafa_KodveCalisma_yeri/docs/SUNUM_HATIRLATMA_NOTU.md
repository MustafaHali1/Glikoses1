# GlikoSes — Sunum ve Matematik Hatırlatma Notu (Hızlı Kopya Kağıdı)

> **Amaç:** Hocanın karşısında *"Matematikte ne yaptınız, veri setlerini nereden aldınız, deneylerde ne çıktı?"* sorularına takılmadan, net ve bilimsel cevap verebilmek için hazırlanmış özet nottur.

---

## 1. Biz Matematikte Ne Yaptık? (`glikoses_math/`)

Kullanıcı uygulamaya **mevcut şekerini ($G_0$)**, **yediği karbonhidratı ($CHO$)**, **yaptığı egzersizi ($E$)** ve **varsa kendi girdiği insülin kaydını ($u$)** giriyor. *(Vücuda takılan sensör yok; insülin dozu önerisi kesinlikle yok.)*

Bizim yazdığımız 5 matematik modülü bu girdilerle şunları yapıyor:

1. **Gelecek Şeker Eğrisi (`model.py`):**
   - *"30, 60, 120 dakika sonra şeker nereye gider?"* sorusunu fizyolojik denklemle hesaplar:
   - $$G(t) = G_0 + CSF \cdot CHO \cdot A_c(t) - ISF(1 + \alpha E) \cdot u \cdot A_i(t) - k_E \cdot E \cdot A_e(t)$$
   - Yemek ve insülin bir anda kana karışmaz; **Gamma-2 emilim eğrisi** ($A(t;\tau) = 1 - (1 + t/\tau)e^{-t/\tau}$) ile yavaş yavaş etki eder.

2. **Duyarlılık ve Türevler (`turevler.py`):**
   - *"Hangi girdi şekeri ne kadar oynatır?"* sorusunu **kısmi türev (gradyan)** ve **Jakobiyen matrisi** ile ölçer.
   - Hem **SymPy ile sembolik** (tam formül) hem de **merkezi sonlu farklar** ($h = 10^{-5}$) ile sayısal hesaplanıp çapraz doğrulandı (aradaki fark $10^{-9}$ mertebesinde).
   - **Ana bulgu:** 120. dakikada en yüksek etki karbonhidratta (`80.09 mg/dL`).

3. **Taylor Yaklaşımı (`taylor.py`):**
   - Karmaşık denklemi telefonun çok hızlı hesaplayabilmesi için 1. ve 2. derece **Taylor serisi** ile yakınsar ve yakınsama hatasının hangi dakikadan sonra büyüdüğünü grafikler.

4. **Kriz ve Risk Analizi (`kriz.py`):**
   - **Hessian matrisi (3×3):** Egzersiz ile insülin arasındaki çarpraz etkileşimi ($H_{E,u} = -0.9559$, eyer/saddle yapısı) yakalar. Yani egzersiz + insülin birlikte olunca şeker beklenenden daha sert düşer.
   - **Kök bulma (Bisection):** $G'(t) = 0$ noktasını bulup tepe/dip zamanını tespit eder.
   - **Kovatchev Asimetrik Riski:** Şekerin 70'in altına düşmesi (hipoglisemi), 180'in üstüne çıkmasından (hiperglisemi) çok daha acil risklidir. İkinci türev oranı bunu matematiksel olarak kanıtlar: **$r''(70) / r''(180) = 17.4\times$**.

5. **Belirsizlik ve Güven Bandı (`belirsizlik.py`):**
   - Kullanıcı *"50 gram yedim"* dediğinde ya da Nabih'in kamera modeli *"45–65 gram arası"* dediğinde hata payı vardır.
   - Jakobiyen kovaryans yayılımı ile sadece tek bir sayı değil, **%95 güven aralığı ($\pm 1.96\sigma_G$)** üretilir ve Monte Carlo simülasyonu ile doğrulanır.

---

## 2. Veri Seti İşini Neden Yaptık ve İki Deneyde Ne Çıktı?

Sadece kağıt üzerinde denklem yazmak yetmez; hocaya *"Modeliniz gerçek ve simüle hasta verisinde kaç mg/dL hata yapıyor?"* sorusunun kanıtını göstermek için **iki ayrı deney** yaptık.
*(Veri sızıntısını önlemek için her iki deneyde de eğitim ve test hastaları birbirinden tamamen ayrıldı.)*

### Deney 1 — Simüle Veri Seti (30 Sanal Tip 1 Diyabet Hastası)
- **Dosya:** `data/simglucose_30hasta.csv` (30 hasta × 48 saat, 5 dk adımlı, **17.280 satır**; 20 eğitim / 5 doğrulama / 5 görmediği test hastası).
- **30 Dakika Sonrası Test Sonuçları (5 görünmeyen hasta, $n = 2.670$):**

| Model | MAE (mg/dL) | RMSE (mg/dL) | Clarke Bölge A (%) |
| :--- | :---: | :---: | :---: |
| Persistence (Şeker aynı kalır tahmini) | 10.92 | 16.52 | %91.76 |
| Doğrusal Ekstrapolasyon | 10.54 | 14.18 | %92.96 |
| Fizyolojik Çekirdek (Bizim Denklem) | 8.74 | 12.67 | %95.39 |
| **Pürüzsüz `tanh` MLP (Yapay Zeka)** | **5.48** | **7.59** | **%98.88** |

- **Wilcoxon Testi (`tanh` MLP vs Persistence):** $p = 3.47 \times 10^{-121}$ (istatistiksel olarak ezici biçimde anlamlı).

### Deney 2 — Gerçek Hastane Verisi (`ShanghaiT1DM` — Figshare, Açık Klinik Veri)
- **Kaynak:** Figshare (`DOI: 10.6084/m9.figshare.20425518`) — 12 gerçek Tip 1 diyabet hastası, 16 dosya, **15.695 ölçüm satırı** (15 dk adımlı; 8 hasta eğitim / 4 hasta test, $n = 3.450$).
- **30 Dakika Sonrası Test Sonuçları:**

| Model | MAE (mg/dL) | RMSE (mg/dL) | Clarke Bölge A (%) | Clarke A+B (%) |
| :--- | :---: | :---: | :---: | :---: |
| Persistence (Baz) | 16.51 | 22.90 | %86.61 | %99.57 |
| Doğrusal Ekstrapolasyon | 14.63 | 21.04 | %89.91 | %99.97 |
| Kalibresiz Fizyolojik Çekirdek | 28.04 | 67.04 | %82.14 | %96.08 |
| **Pürüzsüz `tanh` MLP** | **12.64** | **17.76** | **%92.41** | **%99.95** |

- **Wilcoxon Testi (`tanh` MLP vs Persistence):** $p = 1.07 \times 10^{-69}$ (çok yüksek anlamlılık).
- **Literatür Karşılaştırması:** 30 dakikalık gerçek CGM tahminlerinde uluslararası literatürde standart hata bandı `14–24 mg/dL RMSE`'dir. Bizim **`17.76 mg/dL`** sonucumuz doğrudan bu kaliteli klinik bandın içindedir ve Clarke A+B oranı **%99.95**'tir.

---

## 3. Hocanın Sorabileceği 4 Altın Soru ve Kısa Cevapları

1. **"Neden yapay sinir ağında standart ReLU yerine `tanh` kullandınız?"**
   - Çünkü `ReLU` parçalı doğrusaldır; ikinci türevi her yerde neredeyse **sıfırdır** ($\nabla^2 \text{ReLU} = 0$). Bizim projemizde Hessian eğrilik analizi ve Kovatchev riski için **sürekli ikinci türev** gerektiğinden pürüzsüz `tanh` aktivasyonu seçildi.

2. **"Gerçek hastane verisinde (ShanghaiT1DM) fizyolojik denklem neden yüksek hata (`67.04 RMSE`) verdi?"**
   - Bu çok değerli bir bilimsel bulgu: Fizyolojik denklem herkese aynı sabit ortalama parametreleri (`ISF=50, ICR=10`) uyguluyor ve gerçek hastane kayıtlarında yemekler gram cinsinden değil serbest metin olarak yazılmış. Kişiye özel kalibrasyon yapılmadığında sabit denklem gerçek hastalarda sapıyor; buna karşılık veriden öğrenen pürüzsüz **`tanh` MLP** hastanın dinamiğini yakalayıp hatayı **`17.76 mg/dL`**'ye düşürüyor.

3. **"Uygulama insülin dozu hesaplıyor mu veya sensöre mi bağlanıyor?"**
   - **Hayır.** Ders projesi kapsamında vücuda takılan fiziksel sensör yoktur; tüm veriler kullanıcı tarafından ses/metin/fotoğraf ile girilir. Uygulama tanı koymaz ve insülin dozu önermez; yalnızca bilgilendirme amaçlı eğilim tahmini, güven bandı ve `<70` / `>180 mg/dL` risk uyarısı üretir.

4. **"Arkadaşınızın yemek fotoğrafı (karbonhidrat) modeli matematiğe nasıl bağlanıyor?"**
   - `entegrasyon/nabih_adaptor.py` üzerinden. Fotoğraf modeli tek sayı değil `[cho_min, cho_max]` aralığı döndürür; biz bunu $\sigma_{CHO} = (\text{cho}_{\max} - \text{cho}_{\min}) / 3.92$ formülüyle belirsizliğe çevirip Jakobiyen yayılımına veriyoruz.

---

## 4. Dosya ve Veri Seti Yapısı (Ayrı Tutma Kuralı)

- **Veri setleri mobil uygulamanın (APK) içine KONULMAZ.** Uygulamaya gereksiz yük bindirir.
- Veri setleri yalnızca **araştırma / doğrulama reposunda** ayrı bir `veri_setleri/` (veya `data/`) klasöründe, iki ayrı alt başlık halinde (1: Simüle 30 Hasta, 2: Gerçek `ShanghaiT1DM`) saklanır ve GitHub'a o şekilde yüklenir.
- Mobil uygulama (`glikoses_flutter/`) ise yalnızca temiz kullanıcı arayüzü, yerel SQLite veritabanı ve hafif matematik çekirdeğini taşır.
