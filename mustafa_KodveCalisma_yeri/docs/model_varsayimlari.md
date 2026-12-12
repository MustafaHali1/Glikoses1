# GlikoSes — Fizyolojik Model Varsayımları ve Egzersiz Standardizasyonu (Görev 5 & Görev 17)

> **Ders:** İstanbul Gedik Üniversitesi — BLMS405 Yapay Zekanın Matematiksel Temelleri (Ara Sunum)  
> **Kapsam ve Etik Sınır:** Bu doküman yalnızca ders projesi kapsamındaki matematiksel prototipin fizyolojik varsayımlarını tanımlar. **Kesinlikle sensör veya optik ölçüm yoktur**; tüm girdiler ($G_0$, $CHO$, $E$, $u$) kullanıcı tarafından elle veya sesli/metinsel arayüz üzerinden girilir. **Kesinlikle insülin dozu önerisi veya tıbbi tedavi tavsiyesi yapılmaz.** Kullanıcının girdiği insülin dozu $u$, modelde yalnızca bir girdi değişkenidir; sistem çıktısı bilgilendirme amaçlı kısa vadeli glikoz tahmini ve hipoglisemi/hiperglisemi risk uyarısıdır.

---

## 1. Amaç ve Fizyolojik Çerçeve (Görev 5)

GlikoSes matematiksel çekirdeği, kullanıcının girdiği son kan glikozu ($G_0$), öğün karbonhidrat miktarı ($CHO$), fiziksel aktivite ($E$) ve uygulanan hızlı etkili insülin dozu ($u$) bilgilerini kullanarak $t \in [0, 240]$ dakika ufku boyunca kan glikozu seyrini $G(t)$ sürekli, türevlenebilir ve açıklanabilir bir fonksiyonla kestirmeyi amaçlar.

Model, diyabet teknolojisi literatüründe yaygın kullanılan **aktif insülin (IOB — Insulin on Board)** ve **aktif karbonhidrat (COB — Carbs on Board)** yaklaşımlarından (OpenAPS / Loop fizyolojik eğrileri) esinlenen ayrıştırılabilir bir etki-emilim mimarisine dayanır:

$$
G(t) = G_0 \;+\; \underbrace{CSF \cdot CHO \cdot A_c(t)}_{\text{Karbonhidrat yükselişi}} \;-\; \underbrace{ISF \cdot (1 + \alpha E) \cdot u \cdot A_i(t)}_{\text{İnsülin düşüşü (egzersiz duyarlılıklı)}} \;-\; \underbrace{k_E \cdot E \cdot A_e(t)}_{\text{Doğrudan egzersiz düşüşü}}
$$

### 1.1 Emilim Kümülatif Oran Fonksiyonu $A(t; \tau)$

Karbonhidrat emilimi, subkutan insülin emilimi ve egzersiz kaynaklı glikoz alımı, iki bölmeli doğrusal kinetik (Gamma-2 birikimli dağılım) fonksiyonu ile modellenir:

$$
A(t; \tau) =
\begin{cases}
0, & t \le 0 \\
1 - \left(1 + \dfrac{t}{\tau}\right) e^{-t/\tau}, & t > 0
\end{cases}
$$

Bu fonksiyonun seçilmesinin matematiksel ve fizyolojik gerekçeleri şunlardır:

1. **Sınır değerleri:** $A(0; \tau) = 0$ (başlangıçta henüz emilim gerçekleşmemiştir) ve $\lim_{t \to \infty} A(t; \tau) = 1$ (toplam etkinin tamamı zamanla kana yansır).
2. **Anlık emilim hızı ($A'(t)$):**
   $$
   A'(t; \tau) = \frac{t}{\tau^2} e^{-t/\tau}, \qquad t > 0
   $$
   $A'(0) = 0$ olup tepe emilim hızına tam $t = \tau$ dakikada ulaşır; ardından üstel olarak sönümlenir. Bu davranış hem mide boşalmasını hem de subkutan insülin emilim eğrisini tek parametre ($\tau$) ile gerçekçi biçimde yakalar.
3. **İkinci zaman türevi ($A''(t)$):**
   $$
   A''(t; \tau) = \frac{1}{\tau^2}\left(1 - \frac{t}{\tau}\right) e^{-t/\tau}, \qquad t > 0
   $$
   Sürekli ve pürüzsüz ($C^\infty$ for $t > 0$) yapısı sayesinde **Gradyan, Zincir Kuralı, Jacobian, Taylor Yaklaşımı ve Hessian** analizlerinin tamamı analitik olarak uygulanabilir.

---

## 2. Doğrusal Olmayan Çapraz Terim: $(1 + \alpha E) \cdot u$ Gerekçesi

Saf doğrusal bir modelde ($G = G_0 + c_1 CHO - c_2 u - c_3 E$), girdilere göre ikinci mertebeden kısmi türevlerin tamamı sıfır çıkacağından Hessian matrisi $H = \nabla^2 f \equiv \mathbf{0}$ olurdu. Bu durum hem fizyolojik olarak gerçekçi değildir hem de çok değişkenli ikinci derece analizleri anlamsızlaştırır.

Fizyolojik olarak orta/yoğun egzersiz, iskelet kaslarında GLUT4 taşıyıcılarının hücre zarına göçünü artırarak **insülin bağımsız glikoz alımını ($k_E E$)** sağlamanın yanı sıra **periferik insülin duyarlılığını da yükseltir**. Bu sinerji modelde etkin insülin duyarlılığı ara değişkeni $S(E)$ ile temsil edilir:

$$
S(E) = ISF \cdot (1 + \alpha E)
$$

Bu terim sayesinde:

- Egzersiz ($E$) ile insülin ($u$) aynı anda mevcut olduğunda glikoz düşüşü tekil etkilerin toplamından daha güçlü gerçekleşir (çapraz etkileşim $\alpha E u$).
- Karma kısmi türev sıfırdan farklıdır:
  $$
  \frac{\partial^2 f}{\partial E \, \partial u} = \frac{\partial^2 f}{\partial u \, \partial E} = -ISF \cdot \alpha \cdot A_i(t) < 0 \quad (t > 0)
  $$
- **Klinik/bilgilendirici yorum:** Egzersiz ve insülinin eş zamanlı bulunması durumunda glikozun beklenen düşüş hızı doğrusal toplamdan sapar; bu eğrilik doğrudan Hessian matrisi aracılığıyla yakalanır ve hipoglisemi risk uyarısının temelini oluşturur.

### 2.1 İsteğe Bağlı Büyük Öğün Emilim Gecikmesi ($\beta$)

Büyük ve yağ/protein içeriği yüksek öğünlerde mide boşalmasının yavaşlamasını incelemek için opsiyonel olarak etkin karbonhidrat zaman sabiti:

$$
\tau_{c,\text{etkin}}(CHO) = \tau_c \cdot (1 + \beta \cdot CHO)
$$

şeklinde tanımlanabilir. Varsayılan çekirdek modelde $\beta = 0$ alınarak temel parametre setiyle uyumlu kalınır; $\beta > 0$ seçildiğinde $CHO$ yönünde de ikinci dereceden eğrilik ($\partial^2 f / \partial CHO^2 \neq 0$) oluşur.

---

## 3. Model Parametreleri ve Tipik Varsayım Tablosu

> [!NOTE]
> Aşağıdaki parametre değerleri **kişiye göre büyük ölçüde değişir**. Bu değerler gerçek hasta kalibrasyonu değil, BLMS405 ders prototipinde gösterim ve doğrulama amacıyla kullanılan **tipik literatür varsayımlarıdır**.

| Sembol | Parametre Adı | Varsayılan Değer | Birim | Fizyolojik Anlam / Varsayım Kaynağı |
|---|---|---|---|---|
| $ISF$ | İnsülin Duyarlılık Faktörü | `50.0` | $\text{mg/dL / ünite}$ | 1 ünite hızlı etkili insülinin kan glikozunu düşürme miktarı (1800 kuralı: ~36 ünite günlük toplam doz için tipik yetişkin varsayımı). |
| $ICR$ | İnsülin / Karbonhidrat Oranı | `10.0` | $\text{g / ünite}$ | 1 ünite insülinin dengelediği karbonhidrat gramajı (500 kuralı tipik yetişkin değeri). |
| $CSF$ | Karbonhidrat Duyarlılık Faktörü | `5.0` | $\text{mg/dL / g}$ | $CSF = ISF / ICR = 50 / 10 = 5$; 1 g karbonhidratın glikozu yükseltme potansiyeli. |
| $\tau_c$ | Karbonhidrat Emilim Zaman Sabiti | `40.0` | $\text{dakika}$ | Karışık/orta glisemik indeksli öğünde tepe emilim süresi (~40 dk). |
| $\tau_i$ | İnsülin Etki Zaman Sabiti | `75.0` | $\text{dakika}$ | Hızlı etkili analog insülin (lispro/aspart) için tipik tepe aktivite (~75 dk; toplam etki ~4-5 saat). |
| $\tau_e$ | Egzersiz Etki Zaman Sabiti | `30.0` | $\text{dakika}$ | Akut egzersiz kaynaklı hızlı glikoz alımının tepe zaman sabiti (~30 dk). |
| $\alpha$ | Egzersiz-İnsülin Duyarlılık Katsayısı | `0.1` | $(\text{MET-saat})^{-1}$ | Her 1 MET-saat egzersizin etkin insülin duyarlılığını %10 artırdığı varsayımı. |
| $k_E$ | Doğrudan Egzersiz Glikoz Katsayısı | `5.0` | $\text{mg/dL / (MET-saat)}$ | İnsülinden bağımsız kas glikoz alımı düşüş katsayısı. |
| $\beta$ | Öğün Yavaşlama Katsayısı (Opsiyonel) | `0.0` | $\text{g}^{-1}$ | Varsayılan `0.0`; $\beta > 0$ seçilirse büyük öğünlerde $\tau_c$ uzar. |

### 3.1 Klinik Uyarı Eşikleri (Bilgilendirme Amaçlı)

| Durum | Eşik | Mesaj Politikası |
|---|---|---|
| **Hipoglisemi Riski** | $G(t) < 70\ \text{mg/dL}$ | Bilgilendirme uyarısı ve ölçüm hatırlatması (tedavi/doz önerisi içermez). |
| **Hedef Aralık** | $70 \le G(t) \le 180\ \text{mg/dL}$ | Normal kısa vadeli seyir bilgisi. |
| **Hiperglisemi Riski** | $G(t) > 180\ \text{mg/dL}$ | Bilgilendirme uyarısı ve takip hatırlatması (ek doz önerisi içermez). |

---

## 4. Egzersiz Değişkeni $E$ Standart Biçimi (Görev 17)

Kullanıcı tarafından sesli veya yazılı olarak girilen farklı süre ve yoğunluktaki egzersiz verilerini tek, boyutsal olarak tutarlı bir sayıya indirgemek için **dinlenme üstü MET-saat (excess MET-hours)** standardı kullanılır.

### 4.1 Dönüşüm Formülü

$$
E = \frac{\text{süre (dk)}}{60} \cdot (\text{MET} - 1) \qquad [\text{MET-saat fazlası}]
$$

Burada $\text{MET} = 1$ bazal dinlenme metabolik hızına karşılık gelir; $\text{MET} - 1$ yalnızca egzersizin getirdiği **ek metabolik yükü** ölçer (böylece dinlenme hali $E = 0$ olur).

### 4.2 Yoğunluk Dönüşüm Tablosu

| Kullanıcı Seçimi (Ses/Metin) | Atanan MET Değeri | Örnek Aktivite | 30 dk İçin $E$ | 60 dk İçin $E$ |
|---|---|---|---|---|
| `hafif` | `3.0` | Yavaş yürüyüş, hafif ev işi | $0.5 \times (3 - 1) = 1.0$ | $1.0 \times (3 - 1) = 2.0$ |
| `orta` | `5.0` | Tempolu yürüyüş, hafif bisiklet | $0.5 \times (5 - 1) = 2.0$ | $1.0 \times (5 - 1) = 4.0$ |
| `yogun` (`yoğun`) | `8.0` | Koşu, yoğun kardiyo, yüzme | $0.5 \times (8 - 1) = 3.5$ | $1.0 \times (8 - 1) = 7.0$ |

**Örnek Hesaplama:** 30 dakika orta tempolu yürüyüş için:
$$E = \frac{30}{60} \cdot (5 - 1) = 0.5 \times 4 = 2.0\ \text{MET-saat}$$

### 4.3 Gelecek Entegrasyon Notu (Giyilebilir Teknoloji / Akıllı Saat)

Mevcut BLMS405 ders prototipinde **hiçbir sensör bağlantısı yoktur** ve egzersiz verisi kullanıcı beyanıyla girilir. İleride sistem akıllı saat veya fitness takipçisi ile genişletilmek istenirse, cihazdan gelen adım hızı / kalp atım hızı / MET akışı aynı dönüşüm formülü üzerinden $\text{MET-saat}$ skalerine dönüştürülerek matematiksel çekirdekte hiçbir denklem değiştirilmeden doğrudan `E` girdisine bağlanabilir.

---

## 5. Girdi Belirsizlik Varsayımları (Jacobian ve Güven Bandı İçin)

Kullanıcı beyanına dayalı tahminlerde tipik ölçüm/tahmin sapmaları literatür (ör. porsiyon/fotoğraf tahmini GoCARB ~20 g CHO hatası) doğrultusunda aşağıdaki standart sapmalar kabul edilmiştir:

| Girdi | Standart Sapma ($\sigma$) | Gerekçe |
|---|---|---|
| $CHO$ | $\sigma_{CHO} = 20.0\ \text{g}$ | Porsiyon tahmini ve sesli/metinsel öğün bildirimindeki tipik karbonhidrat belirsizliği. |
| $E$ | $\sigma_E = 0.5\ \text{MET-saat}$ | Kullanıcı yoğunluk/süre beyanındaki öznel değişkenlik. |
| $u$ | $\sigma_u = 0.5\ \text{ünite}$ | İnsülin kalemi yuvarlama / bildirilen doz kesri toleransı. |
