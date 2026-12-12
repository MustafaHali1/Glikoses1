# GlikoSes — Matematiksel Çekirdek ve Analiz Bulguları (Ara Sunum Raporu — Mustafa Bölümü)

> **Ders:** İstanbul Gedik Üniversitesi — BLMS405 Yapay Zekanın Matematiksel Temelleri  
> **Ana İlke ve Kapsam Sınırı:** *Model insülin dozu önermez; kullanıcının girdiği veriden kısa vadeli glikoz eğilimini ve kriz riskini açıklanabilir biçimde gösterir. Dersin her matematiksel aracı modelde somut bir göreve karşılık gelir.*  
> **Etik Beyan:** Sistemde sensör veya optik ölçüm bulunmamaktadır; başlangıç glikozu ($G_0$), karbonhidrat ($CHO$), egzersiz ($E$) ve uygulanan insülin dozu ($u$) tamamen kullanıcı tarafından girilen verilerdir. Üretilen uyarılar yalnızca bilgilendirme ve ölçüm hatırlatma amaçlıdır.

---

## 1. Amaç ve Matematiksel Çerçeve

### 1.1 Amaç
Diyabet yönetiminde bireyin öğün, fiziksel aktivite ve uyguladığı insülin sonrasında kan glikozunun önümüzdeki 30–240 dakika içinde nasıl seyredeceğini önceden görebilmesi kritik önem taşır. **GlikoSes** projesinin matematiksel çekirdeği, kullanıcı tarafından girilen $G_0$ (son kan glikozu), $CHO$ (karbonhidrat miktarı, g), $E$ (egzersiz yükü, MET-saat fazlası) ve $u$ (kullanıcı tarafından girilen hızlı etkili insülin dozu, ünite) girdilerinden yola çıkarak sürekli, türevlenebilir ve yorumlanabilir bir $G(t)$ tahmin eğrisi üretir.

### 1.2 Ders Araçlarının Projedeki Karşılığı

| BLMS405 Matematiksel Aracı | Projedeki Somut Görevi | İlgili Kod Modülü |
|---|---|---|
| **Çok Değişkenli Fonksiyon $f(CHO, E, u)$** | Sabit zaman ufkunda ($t = \Delta$) glikoz tahmini ve egzersiz standardizasyonu | [`glikoses_math/model.py`](../glikoses_math/model.py) |
| **Gradyan ($\nabla f$) ve Zincir Kuralı** | Her girdinin marjinal etkisi ve ara fizyolojik yolların ($u \to I_{abs} \to \Delta G_i$, $E \to S$) ayrıştırılması | [`glikoses_math/turevler.py`](../glikoses_math/turevler.py) |
| **Jacobian Matrisi ($J$)** | Çoklu zaman ufku ($30, 60, 90, 120$ dk) için girdi belirsizliği duyarlılık sıralaması | [`glikoses_math/turevler.py`](../glikoses_math/turevler.py) |
| **1. ve 2. Derece Taylor Yaklaşımı** | Çalışma noktası civarında hızlı yerel kestirim ve uzaklaştıkça hata analizi | [`glikoses_math/taylor.py`](../glikoses_math/taylor.py) |
| **Hessian ($\nabla^2 f$) ve Zaman Eğriliği $G''(t)$** | Egzersiz-insülin çapraz sinerjisi ve hipoglisemi (<70) / hiperglisemi (>180) kriz tespiti | [`glikoses_math/kriz.py`](../glikoses_math/kriz.py) |
| **Kovaryans Yayılımı ($J \Sigma J^T$)** | Tek nokta tahmini yerine $\pm 1.96 \sigma_G$ (%95 güven bandı) sunumu | [`glikoses_math/belirsizlik.py`](../glikoses_math/belirsizlik.py) |

---

## 2. Model Formülasyonu ve Parametreler

### 2.1 Fizyolojik Model Denklemi (Görev 5)
Model, OpenAPS/Loop sistemlerinde kullanılan aktif karbonhidrat (COB) ve aktif insülin (IOB) kinetiğine dayanan aşağıdaki açık formülasyona sahiptir:

$$
G(t) = G_0 \;+\; CSF \cdot CHO \cdot A_c(t) \;-\; ISF \cdot (1 + \alpha E) \cdot u \cdot A_i(t) \;-\; k_E \cdot E \cdot A_e(t)
$$

Burada emilim kümülatif oranı iki bölmeli Gamma-2 birikimli fonksiyonuyla tanımlanır ($t > 0$ için):

$$
A(t; \tau) = 1 - \left(1 + \frac{t}{\tau}\right) e^{-t/\tau}, \qquad A(0; \tau) = 0, \qquad \lim_{t \to \infty} A(t; \tau) = 1
$$

### 2.2 Doğrusal Olmayan $(1 + \alpha E) \cdot u$ Çapraz Terimi
Eğer model tamamen doğrusal kurulsaydı tüm ikinci dereceden kısmi türevler sıfır olacağından Hessian matrisi $\nabla^2 f \equiv \mathbf{0}$ çıkardı. Fizyolojik olarak egzersiz kas dokusunda insülin duyarlılığını artırdığı için etkin duyarlılık $S(E) = ISF (1 + \alpha E)$ biçiminde modellenmiştir. Bu sayede:
1. Egzersiz ve insülin birlikte bulunduğunda glikoz düşüşü doğrusal toplamdan hızlı gerçekleşir.
2. Karma ikinci türev $\dfrac{\partial^2 f}{\partial E \, \partial u} = -ISF \cdot \alpha \cdot A_i(t) \neq 0$ elde edilerek Hessian analizi fizyolojik anlam kazanır.

### 2.3 Egzersiz Standardizasyonu — MET-Saat (Görev 17)
Farklı süre ve yoğunluktaki aktiviteleri tek sayısal girdiye indirmek için dinlenme üstü MET-saat formülü kullanılır:

$$
E = \frac{\text{süre (dk)}}{60} \cdot (\text{MET} - 1), \qquad \text{MET} \in \{\text{hafif}: 3,\ \text{orta}: 5,\ \text{yoğun}: 8\}
$$

Örneğin **30 dk orta tempolu yürüyüş** için $E = \frac{30}{60}(5 - 1) = 2.0\ \text{MET-saat}$ elde edilir. İleride akıllı saat entegrasyonu yapılmak istendiğinde saat verisi aynı birime çevrilerek doğrudan $E$ değişkenine bağlanabilir.

### 2.4 Tipik Model Parametreleri (Ders Prototipi Varsayımları)

| Parametre | Varsayılan Değer | Birim | Açıklama |
|---|---|---|---|
| $ISF$ | `50.0` | $\text{mg/dL / ünite}$ | İnsülin Duyarlılık Faktörü |
| $ICR$ | `10.0` | $\text{g / ünite}$ | İnsülin / Karbonhidrat Oranı |
| $CSF$ | `5.0` | $\text{mg/dL / g}$ | Karbonhidrat Duyarlılık Faktörü ($ISF / ICR$) |
| $\tau_c, \tau_i, \tau_e$ | `40, 75, 30` | $\text{dk}$ | CHO, insülin ve egzersiz emilim zaman sabitleri |
| $\alpha$ | `0.1` | $(\text{MET-saat})^{-1}$ | Egzersizin insülin duyarlılığı artış katsayısı |
| $k_E$ | `5.0` | $\text{mg/dL / (MET-saat)}$ | Doğrudan egzersiz glikoz düşürme katsayısı |
| $\beta$ | `0.0` | $\text{g}^{-1}$ | Opsiyonel büyük öğün yavaşlama katsayısı ($\tau_c(1 + \beta CHO)$) |

*(Sınır notu: Parametre değerleri kişiden kişiye değişir; yukarıdaki değerler gerçek hasta kalibrasyonu değil, literatür temelli tipik prototip varsayımlarıdır.)*

---

## 3. Gradyan, Zincir Kuralı ve Jacobian Bulguları

### 3.1 Sembolik Gradyan ve Sayısal Doğrulama (Görev 7)
Örnek çalışma noktasında ($G_0 = 120\ \text{mg/dL}$, $CHO = 60\ \text{g}$, $E = 2.0\ \text{MET-saat}$, $u = 4.0\ \text{ünite}$, $t = 60\ \text{dk}$) tahmin edilen glikoz **$200.82\ \text{mg/dL}$** olup SymPy ile türetilen analitik gradyan, merkezi sonlu farklar ($h=10^{-5}$) ve zincir kuralı çıktıları $10^{-9}$ mertebesinde birebir uyuşmaktadır:

| Değişken | Sembolik Gradyan | Sayısal Fark (FD) | Zincir Kuralı | Maks. Fark | Fizyolojik Yorum |
|---|---|---|---|---|---|
| $\partial f / \partial CHO$ | `+2.210873` | `+2.210873` | `+2.210873` | `2.24e-10` | +1 g CHO, 60. dk glikozunu ~2.21 mg/dL artırır |
| $\partial f / \partial E$ | `-6.794128` | `-6.794128` | `-6.794128` | `2.22e-10` | +1 MET-saat egzersiz ~6.79 mg/dL düşürür |
| $\partial f / \partial u$ | `-11.472472` | `-11.472472` | `-11.472472` | `1.15e-09` | +1 ünite insülin ~11.47 mg/dL düşürür |

### 3.2 Zincir Kuralı Ayrıştırması (Görev 8)
- **İnsülin etki zinciri ($u \to I_{abs} \to \Delta G_i \to G$):**
  $$I_{abs} = u A_i(60) = 0.7648\ \text{ünite}, \quad S = ISF(1+\alpha E) = 60.0, \quad \frac{\partial G}{\partial u} = (-1)\cdot S \cdot A_i(60) = -11.4725$$
- **Egzersiz çok yollu zincir kuralı:**
  $$\frac{\partial G}{\partial E} = \underbrace{-k_E A_e(60)}_{\text{doğrudan} = -2.9700} + \underbrace{\frac{\partial G}{\partial S}\frac{\partial S}{\partial E}}_{\text{duyarlılık} = -3.8242} = -6.7941$$
  Dikkat çekici bulgu: $t=60$ dk noktasında egzersizin insülin duyarlılığını artırarak yaptığı **dolaylı düşüş (`-3.82`)**, doğrudan glikoz tüketiminden (`-2.97`) bile büyüktür.

### 3.3 Jacobian Duyarlılık Analizi (Görev 9)
$t = [30, 60, 90, 120]$ dk ufukları için $4 \times 3$ Jacobian matrisi $J$ ve kullanıcı tahmin belirsizlikleri ($\sigma_{CHO} = 20\ \text{g}$, $\sigma_E = 0.5\ \text{MET-saat}$, $\sigma_u = 0.5\ \text{ünite}$) ile hesaplanan etki değerleri $|J_{ij}| \cdot \sigma_j$ aşağıdadır:

| Ufuk ($t$) | $J_{CHO}$ | $J_E$ | $J_u$ | CHO Etkisi ($\sigma=20\text{ g}$) | $E$ Etkisi ($\sigma=0.5$) | $u$ Etkisi ($\sigma=0.5$) |
|---|---|---|---|---|---|---|
| **30 dk** | `+0.8668` | `-2.5522` | `-3.6931` | `17.34 mg/dL` | `1.28 mg/dL` | `1.85 mg/dL` |
| **60 dk** | `+2.2109` | `-6.7941` | `-11.4725` | `44.22 mg/dL` | `3.40 mg/dL` | `5.74 mg/dL` |
| **90 dk** | `+3.2873` | `-10.7517` | `-20.2424` | `65.75 mg/dL` | `5.38 mg/dL` | `10.12 mg/dL` |
| **120 dk** | `+4.0043` | `-14.0435` | `-28.5041` | **`80.09 mg/dL`** | `7.02 mg/dL` | `14.25 mg/dL` |

**Ürün Tasarımı Çıkarımı:** Karbonhidrat tahmin hatası (`80.09 mg/dL` azami katkı), insülin (`14.25 mg/dL`) ve egzersiz (`7.02 mg/dL`) belirsizliklerinden açık ara baskındır. Bu bulgu, GlikoSes arayüzünde sesli/metinsel ayrıştırma sonrası **karbonhidrat gramajının kullanıcıya mutlaka onaylatılması** kararını doğrudan matematiksel olarak gerekçelendirir.

![Jacobian Duyarlılık Analizi Isı Haritası](sekiller/grafik2_jacobian_duyarlilik.png)

---

## 4. Taylor Yaklaşımı ve Hata İncelemesi (Görev 11)

Çalışma noktası $\mathbf{x}_0 = (60, 2, 4)^T$ etrafında çok değişkenli 1. ve 2. derece Taylor açılımı:

$$
f(\mathbf{x}_0 + \boldsymbol{\delta}) \approx f(\mathbf{x}_0) + \nabla f(\mathbf{x}_0)^\top \boldsymbol{\delta} + \frac{1}{2} \boldsymbol{\delta}^\top H(\mathbf{x}_0)\,\boldsymbol{\delta}
$$

- **Girdi uzayında** (öğün yavaşlaması $\beta = 0.003\ \text{g}^{-1}$ ve $(E, u)$ çapraz etkileşimi altında) $\boldsymbol{\delta} = 6 \cdot [2.5, 0.25, 0.25]^T$ ($\|\boldsymbol{\delta}\| = 15.15$) sapmasında gerçek değer `168.45 mg/dL` iken:
  - 1. derece Taylor tahmini `171.69 mg/dL` (**mutlak hata `3.24 mg/dL`**),
  - 2. derece Taylor tahmini `168.41 mg/dL` (**mutlak hata yalnızca `0.04 mg/dL`**) vermiştir.
- **Zaman ekseninde** $t_0 = 60\ \text{dk}$ etrafında $G_2(t_0 + \Delta t) = G(t_0) + G'(t_0)\Delta t + \frac{1}{2} G''(t_0)\Delta t^2$ parabolü, tepe noktası eğriliğini (~93 dk) yakalarken 1. derece teğet doğrusu hızla sapmaktadır.
- **Sınır Notu:** Taylor açılımı **yereldir**; çalışma noktasından uzaklaşıldıkça ($\|\boldsymbol{\delta}\|$ veya $|\Delta t|$ büyüdükçe) hem 1. hem 2. derece hatası artar.

![Taylor Yaklaşımı ve Hata Eğrileri](sekiller/grafik3_taylor_hata.png)

---

## 5. Hessian Analizi ve Kriz Tespiti Mantığı (Görev 12)

> **Sunumda Kısa Savunma Cümlesi:** *"Hessian ve zaman eğriliği $G''(t)$, glikoz eğrisindeki çukur/tepe yönelimini ve egzersiz ile insülinin bir arada yarattığı hızlandırılmış düşüş sinerjisini ölçerek, kan şekeri 70 mg/dL'nin altına düşmeden veya 180 mg/dL'nin üzerine çıkmadan önce bilgilendirme amaçlı risk uyarısı üretmek için kullanılır."*

Kriz modülü iki katmanlı çalışır:
1. **Zaman Eğriliği ($G'(t)=0$, $G''(t)$):** Kritik noktalar ikiye bölme (bisection) ile bulunur; $G''(t^*) > 0$ çukur (dip), $G''(t^*) < 0$ zirve (tepe) olarak sınıflandırılır. Örneğin yoğun egzersizli dip senaryosunda ($G_0=70.5, CHO=12, E=8.0, u=0.1$) sistem $t^* = 27.68\ \text{dk}$ noktasında $G(t^*)=69.77\ \text{mg/dL}$ ve $G''(t^*) = +0.00372 > 0$ dip noktasını yüksek hassasiyetle ($|G'(t^*)| = 4.41\times 10^{-13}$) saptamıştır.
2. **Girdi Uzayı Hessian ($H = \nabla^2 f$):** Simetrik $3 \times 3$ Hessian matrisinde çapraz terim $\partial^2 f / \partial E \partial u = -ISF \cdot \alpha \cdot A_i(t) < 0$ olup özdeğerler $\{-|c|, 0, +|c|\}$ yapısında **belirsiz (eyer)** eğrilik sergiler.

### Üç Klinik Senaryo Sonuçları (240 dk Pencere)

| Senaryo | Girdiler ($G_0, CHO, E, u$) | Durum / Kriz | Kritik Zaman & Değer | Çapraz Terim $H_{E,u}$ |
|---|---|---|---|---|
| **1. Normal Öğün** | `100, 40, 1.5, 4.0` | `NORMAL_HEDEF_ARALIK` | Tepe: `148.0 mg/dL` (`93 dk`), Min: `98.4` | `-1.7615` (`t=93.1 dk`) |
| **2. Egzersiz + İnsülin** | `90, 15, 3.5, 2.0` | `KRITIK_HIPO` (<70) | `<70` geçişi: `~120 dk` (`240 dk: 34.4 mg/dL`) | `-4.1440` (`t=240 dk`) |
| **3. Yüksek CHO** | `125, 75, 0.0, 6.5` | `KRITIK_HIPER` (>180) | `>180` geçişi: `~35 dk`, Tepe: `270.9 mg/dL` (`120 dk`) | `-2.3759` (`t=120 dk`) |

*Örnek Bilgilendirme Uyarısı (Senaryo 2):* *"Hipoglisemi Riski: Yaklaşık 240 dk civarında glikozun 70 mg/dL altına inme riski öngörüldü (tahmini en düşük değer: 34.4 mg/dL, eşik geçişi ~120 dk). Bilgilendirme amaçlıdır; kan şekeri ölçümü yapmanız önerilir."* (Hiçbir senaryoda insülin dozu önerisi yapılmaz.)

---

## 6. Belirsizlik Analizi ve Sonuç (Görev 14)

### 6.1 Jacobian Belirsizlik Yayılımı ve Monte Carlo Doğrulaması
Girdi kovaryans matrisi $\Sigma = \text{diag}(\sigma_{CHO}^2, \sigma_E^2, \sigma_u^2)$ kullanılarak tahmin varyansı $\Sigma_G \approx J \Sigma J^\top$ ile hesaplanır ve %95 güven bandı $\hat{G}(t) \pm 1.96\,\sigma_G(t)$ çizilir. $(G_0=130, CHO=90, E=3.0, u=5.0)$ test noktasında analitik Jacobian yayılımı ile $N = 3000$ örneklemli Monte Carlo simülasyonu neredeyse özdeş standart sapmalar üretmiştir:

| Ufuk (dk) | Jacobian $\sigma_G$ (mg/dL) | Monte Carlo $\sigma_G$ ($N=3000$) | %95 Güven Aralığı (mg/dL) |
|---|---|---|---|
| **30** | `17.51` | `17.29` | `[149.7, 218.4]` |
| **60** | `44.82` | `44.26` | `[170.1, 345.8]` |
| **90** | `66.94` | `66.13` | `[173.0, 435.4]` |
| **120** | `81.97` | `81.00` | `[161.7, 483.0]` |

![Üç Klinik Senaryo ve %95 Güven Aralığı Bandı](sekiller/grafik1_glikoz_guven_bandi.png)

### 6.2 Genel Sonuç ve Doğrulama Özeti
- **Matematiksel Tutarlılık:** `tests/test_math.py` içerisindeki tüm `pytest` doğrulama testleri (sembolik=sayısal gradyan $10^{-5}$ toleranslı, zincir kuralı, Taylor hata yakınsaması, Hessian simetrisi, kriz senaryoları ve Monte Carlo kontrolü) başarıyla geçmiştir (**14/14 PASSED**).
- **Sonuç:** GlikoSes matematiksel çekirdeği, ders kapsamında öğrenilen tüm çok değişkenli kalkülüs araçlarını gerçekçi bir sağlık bilişimi problemi üzerinde şeffaf, test edilmiş ve etik sınırlara tam uyumlu biçimde bir araya getirmektedir.
