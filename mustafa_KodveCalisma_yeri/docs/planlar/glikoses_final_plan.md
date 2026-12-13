# GlikoSes — Final Teslimine Yönelik A'dan Z'ye Uygulama ve Entegrasyon Planı

## Amaç ve Kapsam Özeti
Bu plan, **BLMS405 Yapay Zekanın Matematiksel Temelleri** dersinin **14 Aralık Pazartesi** günkü final teslimine kadar (12 Aralık Cumartesi gecesi – 13 Aralık Pazar) projedeki tüm parçaların — **Mobil Uygulama (Frontend + APK)**, **Matematiksel Çekirdek (`glikoses_math`)**, **Veri Seti & Simülasyon Doğrulaması (`simglucose` / MAE-RMSE)** ve **Nabih'in GitHub'a atacağı 2 Yapay Zeka Modeli** — tek bir çalışan ve doğrulanmış sistem altında birleştirilmesini kapsar.

> [!IMPORTANT]
> **Değişmez Proje ve Etik Sınırları:**
> - **Sensör Yok:** Tüm glikoz, öğün ve egzersiz verileri kullanıcı beyanıyla (ses/yazı/fotoğraf) veya çevrimdışı simülasyonla alınır; vücuda takılı sensör donanımı yoktur.
> - **Doz Önerisi Kesinlikle Yok:** `u` değişkeni yalnızca kullanıcının halihazırda uyguladığını belirttiği insülin kaydıdır; sistem doz hesaplamaz veya tedavi önermez.
> - **Bilgilendirme Odaklı Çıktı:** Kısa vadeli glikoz tahmini, $\pm 1.96\sigma$ güven aralığı ve `<70` / `>180` mg/dL uyarıları yalnızca bilgilendirme ve ölçüm hatırlatma amaçlıdır.

---

## Kullanıcı Onayı Gereken Kritik Kararlar

> [!WARNING]
> **1. Uygulama Katmanı Seçimi (Saf Frontend vs. Entegre Canlı Sistem):**
> Şu an `Mustafa_Teslim_Paketi\3_Uygulama_ve_APK\GlikoSes_Web_App\index.html` dosyası **saf frontend + sayfa geçişleri** modundadır (ses, kamera, matematik motoru kaldırılmıştı). Finalde Nabih'in 2 modeli ve matematik motoruyla birleşeceğimizde arayüzü **iki modlu** (Varsayılan: sade mobil ekranlar; arka planda `/api/hesapla`, `/api/ayristir`, `/api/tabak_tahmin` uç noktalarına bağlı) hale getirmemiz gerekecek. Onaylıyor musunuz?

> [!NOTE]
> **2. Nabih ve Oday'ın GitHub Teslim Durumu:**
> Nabih'in **2 modelinin** (1. Tabak Fotoğrafı KH aralığı, 2. Ses/Metin JSON ayrıştırma + Türkçe STT/TTS) ve Oday'ın `simglucose` veri setinin GitHub'a gelme zamanına göre, bizim tarafta **hazır adaptör arayüzleri (API sözleşmeleri)** kurularak kendi parçaları gelir gelmez tak-çalıştır (plug-and-play) bağlanması hedeflenmektedir.

---

## Açık Sorular
1. **Veri Seti Tercihi:** `simglucose` Python paketini bu bilgisayara kurup doğrudan 30 sanal hastadan CSV üretmemizi mi istersiniz, yoksa Oday'dan hazır CSV gelmezse yedek olarak kendi sentetik hasta simülatörümüzü mü devreye alalım?
2. **Backend / API Sunucusu:** Final demosunda bilgisayar üzerinden `FastAPI` / `server.py` (Python `glikoses_math` + Nabih modelleri) çalıştırıp telefon/tarayıcıdan ona bağlanmak uygun mu?
3. **Final Sunum ve Video:** Mevcut 16 slaytlık `GlikoSes_Ara_Sunum.pptx` dosyasını final sonuçlarıyla (MAE/RMSE, Nabih modelleri, entegrasyon testi) güncelleyip **Final Sunumuna** dönüştürelim mi?

---

## Sistem Entegrasyon Mimarisi (Büyük Resim)

```mermaid
flowchart TB
    subgraph FE["1. Mobil Arayüz (Mustafa - Stitch 41 Ekran + Android APK)"]
        UI1["6 Erişilebilirlik Modu<br/>(Standart, Görme Engelli, Az Gören, Yaşlı, Motor, Renk Körlüğü)"]
        UI2["6 Senaryo & Doktor/Kontrolcü Paneli"]
        UI3["Giriş Formu / Kamera / Ses Tetikleyici"]
    end

    subgraph NABIH["2. Nabih'in 2 Modeli (GitHub'dan Gelecek)"]
        M1["Model 1: Tabak Fotoğrafı<br/>(KH Aralığı: [CHO_min, CHO_max])"]
        M2["Model 2: Türkçe Ses/Metin -> JSON<br/>(glikoz, cho_g, egzersiz, insulin_u) + Sayı Güvenliği"]
    end

    subgraph DATA["3. Veri Seti & YZ Tahmini (Oday / simglucose)"]
        D1["simglucose (30 Sanal Hasta, 5 dk Adım)"]
        D2["Kıyas Modelleri + Pürüzsüz MLP (Tanh/Softplus)"]
        D3["MAE, RMSE, Clarke Izgarası, Zaman Kazancı"]
    end

    subgraph MATH["4. Matematik Çekirdeği (Mustafa - glikoses_math/)"]
        K1["model.py: G(t) + MET-saat E"]
        K2["turevler.py: ∇f, Zincir Kuralı, 4x3 Jacobian"]
        K3["taylor.py: 1. & 2. Derece Taylor Hata Analizi"]
        K4["kriz.py: Hessian ∇²f, G''(t), Kovatchev Riski"]
        K5["belirsizlik.py: σ_CHO Yayılımı & ±1.96σ Bandı"]
    end

    UI3 -->|"Fotoğraf"| M1
    UI3 -->|"Ses / Metin"| M2
    M1 -->|"[CHO_min, CHO_max] -> σ_CHO"| K5
    M2 -->|"JSON (G0, CHO, E, u)"| K1
    D1 --> D2 --> D3
    D3 -->|"Model RMSE Hatası"| K5
    K1 --> K2 --> K3 --> K4 --> K5
    K5 -->|"Tahmin Eğrisi + Kriz Uyarısı + Güven Bandı"| UI1
```

---

## Önerilen Değişiklikler ve Adım Adım İş Planı

### Bileşen 1: Veri Seti ve Simülasyon Doğrulaması (Doğrudan Biz Üreteceğiz — `scripts/` + `data/`)
> **Hedef:** Ekip arkadaşını beklemeden kendi simüle veri setimizi üretmek; şu an yalnızca teorik varsayım katsayılarıyla (`ISF=50, ICR=10`) çalışan matematiksel modelimizi 30 sanal hasta verisi üzerinde test edip MAE ve RMSE metriklerini raporlamak.

#### [NEW] `mustafa_KodveCalisma_yeri/scripts/veri_uret_simglucose.py`
- `simglucose` (veya kurulum sorunu çıkarsa alternatif olarak aynı fizyolojik ODE tabanlı sentetik hasta üreteci) kullanarak 30 sanal hastadan (10 çocuk, 10 ergen, 10 yetişkin) **5 dakikalık sabit adımlı** zaman serisi üretir.
- Senaryolar: normal öğün, atlanan öğün, yüksek karbonhidratlı öğün, egzersiz + insülin kaynaklı hipoglisemi riski.
- Çıktı CSV formatı (`data/simglucose_30hasta.csv`):
  `zaman_dk, hasta_id, grup, glikoz_mg_dl, cho_g, insulin_u, egzersiz_met_s`
- **Kritik Not:** `simglucose` egzersiz modellemediği için `egzersiz_met_s = 0` temel kümesiyle birlikte, dışsal $(1+\alpha E)u$ etkisinin eklendiği genişletilmiş test kümesi ayrı kaydedilir.

#### [NEW] `mustafa_KodveCalisma_yeri/glikoses_math/dogrulama.py`
- **Hasta Bazlı Bölme (Data Leakage Önleme):** 20 eğitim / 5 doğrulama / 5 test hastası.
- **3 Model Kıyaslaması (20 dk ve 30 dk ufuk):**
  1. Referans: Son değerin sabit sürdürülmesi (*Persistence*) ve doğrusal ekstrapolasyon.
  2. Fizyolojik Çekirdek (`glikoses_math.glikoz_tahmini`).
  3. **Pürüzsüz Aktivasyonlu Küçük Ağ / Regresyon (`Tanh` / `Softplus`)** — ReLU kullanılmaz çünkü $\nabla^2 \text{ReLU} = 0$ olduğundan Hessian analiziyle uyumsuzdur.
- **Çıktı Metrikleri:** Genel ve hipo (`<70`) / hiper (`>180`) alt bölgeleri için **MAE**, **RMSE**, **Clarke Hata Izgarası (A–E bölge yüzdeleri)** ve **Zaman Kazancı (Time Gain)**.

---

### Bileşen 2: Nabih'in 2 Modelinin Entegrasyonu ve Matematik Bağlantısı (`entegrasyon/`)
> **Hedef:** Nabih GitHub'a kodlarını attığında hiçbir dosyayı baştan yazmadan doğrudan `glikoses_math` ve arayüze bağlamak.

#### [NEW] `mustafa_KodveCalisma_yeri/entegrasyon/nabih_adaptor.py`
Nabih'in 2 modeli için standart giriş/çıkış sözleşmesi (`Adapter Pattern`):
1. **Model 1 Adaptörü — Tabak Fotoğrafından KH Aralığı (`tabak_cho_aralik_al`):**
   - Nabih'in görüntü işleme modelinden gelen `[cho_min, cho_max]` aralığını alır:
     $$\widehat{CHO} = \frac{\text{cho}_{min} + \text{cho}_{max}}{2}, \qquad \sigma_{CHO} = \frac{\text{cho}_{max} - \text{cho}_{min}}{2 \times 1.96}$$
   - Hesaplanan dinamik $\sigma_{CHO}$ değerini doğrudan `belirsizlik.jacobian_belirsizlik_yayilimi(..., girdi_std={"CHO": sigma_cho})` fonksiyonuna besler. Böylece fotoğraf ne kadar belirsizse, glikoz güven bandı matematiksel olarak o kadar genişler.
2. **Model 2 Adaptörü — Türkçe Ses/Metin JSON Ayrıştırma (`metin_json_al`):**
   - Nabih'in NLP modelinden gelen JSON'u (`{"glikoz": 145, "cho_g": 60, "egzersiz_sure_dk": 30, "egzersiz_yogunluk": "orta", "insulin_u": 4}`) doğrular.
   - **Sayı Güvenliği Filtresi:** Fizyolojik sınır dışı değerlerde (ör. `glikoz < 40` veya `> 500`, `insulin_u > 30`) otomatik kaydı durdurup onay/düzeltme ister (`Senaryo 2: 900 mg/dL` engeli).
   - Geçerli JSON'u doğrudan `egzersiz_met_saat_hesapla` ve `kriz_riski_tespiti` fonksiyonlarına gönderir.

---

### Bileşen 3: Matematiksel Çekirdek Genişletmesi (`glikoses_math/`)
#### [MODIFY] `mustafa_KodveCalisma_yeri/glikoses_math/belirsizlik.py`
- Oday'ın/simülasyonun test kümesinden gelen model tahmin hatasını ($\sigma_{\text{model}} = \text{RMSE}$) Jacobian girdi belirsizliğiyle birleştiren toplam varyans fonksiyonu eklenecek:
  $$\sigma_{\text{toplam}}(t) = \sqrt{\sigma_{G,\text{Jacobian}}^2(t) + \text{RMSE}_{\text{model}}^2}$$

#### [MODIFY] `mustafa_KodveCalisma_yeri/glikoses_math/model.py`
- İlk açılış kurulumundaki **"Günde kaç kez glikoz ölçümü giriyorsunuz?"** yanıtına göre adaptif tahmin ufku desteği (`sik` $\to$ 20–30 dk dar ufuk, `seyrek` $\to$ öğün sonrası geniş aralık uyarısı ve ölçüm yaşına göre belirsizlik çarpanı).

---

### Bileşen 4: Mobil Uygulama Çalışma Mimarisi, Kişi Bazlı Senaryolar ve Android APK (`Mustafa_Teslim_Paketi/3_Uygulama_ve_APK/`)
> **Hedef:** Uygulamanın sadece statik ekran geçişleri yapması değil; **kalıcı durum yönetimi (`AppState`)**, **gerçek kayıt ekleme/listeleme**, **ayarların ekranlara anında yansıması** ve **7 farklı kişi bazlı senaryonun** uçtan uca çalışması.

#### 4.1 Uygulama İçi Durum ve Çalışma Mantığı (`assets/app_state.js`)
Uygulama `localStorage` üzerinde kalıcı bir durum tutar (`GlikoSesAppState`), böylece bir ekranda yapılan değişiklik tüm diğer ekranlara anında yansır:
- `kullanici`: `{ ad, rol: "hasta" | "kontrolcu", insulin_kullaniyor: true, hedef_min: 70, hedef_max: 180, olcum_sikligi: "sik" | "seyrek", ilac_saatleri: ["08:00", "13:00", "20:00"] }`
- `aktif_mod`: `"standart" | "gorme_engelli" | "az_goren" | "yasli" | "motor" | "renk_korlugu"`
- `ayarlar`: `{ yazi_boyutu: 1.0..2.2, kontrast: "normal" | "siyah_sari", renk_profili: "deuteranopi" | "protanopi" | "tritanopi", capraz_desen: true, titreme_filtresi_ms: 400, ses_hizi: 1.0 }`
- `kayitlar`: Kullanıcının girdiği her ölçüm, yemek, egzersiz ve insülin kaydının zaman damgalı listesi (`Geçmiş Kayıtlar` ekranı bu listeden dinamik beslenir).
- `kontrolcu`: `{ bagli_doktor: "Dr. Ahmet Yılmaz", davet_kodu: "GLK-4829", acik_riza: true, gelen_bildirimler: [] }`

#### 4.2 Kişi Bazlı 7 Senaryo Akışı (Uçtan Uca Demo Senaryoları)
Uygulamanın hem içinde butonlarla hem de üst/alt senaryo seçicisiyle doğrudan çalıştırılabilen **7 Kişi Bazlı Gerçekçi Senaryo**:

| # | Kişi / Profil | Senaryo Hikayesi ve Uygulama Davranışı |
|---|---|---|
| **1** | **Mustafa (Standart Kullanıcı)** | Giriş (`Auth`) $\to$ İlk Kurulum (`70-180`, günde 5 ölçüm) $\to$ Öğle yemeği (`60g CHO`, `30 dk yürüyüş`, `G0=138`) $\to$ Sayı geri okuma onayı $\to$ `G(30)` eğrisi + Geçmişe kayıt. Yanlışlıkla `900 mg/dL` girilirse **Sayı Güvenliği Engeli** kaydı durdurur. |
| **2** | **Ahmet (Görme Engelli Kullanıcı)** | Fiziksel `Ses+` / `Ses-` tuşuna basınca açılır $\to$ Tamamen boş siyah ekranda parlayan **Ses Küresi** $\to$ Sadece sesle kayıt (`"Şekerim 145"`) veya `"Kamerayı aç"` komutu $\to$ Yakını sağ üstteki minik `⚙️` ikonuyla profil ve ses hızı ayarını yapar. |
| **3** | **Fatma (Az Gören Kullanıcı)** | Siyah-Sarı (`#000000` / `#FFD600`) yüksek kontrast tema aktifleşir $\to$ Boyut ayarından punto `%200` büyütülür $\to$ Tüm ekranlardaki yazılar ve butonlar anında büyür ve yüksek kontrastlı kalır. |
| **4** | **Mehmet Amca (Yaşlı Kullanıcı — 68 Yaş)** | Tıbbi terimsiz sade Türkçe dil (*"Şu anki şekeriniz: 138 • İyi durumda"*) $\to$ Tek tıkla ilaç/ölçüm saati hatırlatması (`13:00`) ve sade onay ekranı. |
| **5** | **Zeynep (Motor Kısıtlılık — El Titremesi)** | Önce **3 Adımlı Dokunma & Titreme Kalibrasyon Testi** yapılır $\to$ Sistem otomatik olarak `72dp` dev butonlar, geniş boşluklar ve `400ms` çift dokunma/titreme filtresi açar $\to$ Klavyesiz `[ - 5 ] / [ + 5 ]` bloklarıyla veri girilir. |
| **6** | **Kerem (Renk Körlüğü — Deuteranopi)** | Kırmızı/Yeşil tamamen kaldırılır; **Okabe-Ito paleti** (Kobalt Mavi `#0072B2` & Kehribar `#E69F00`) + zorunlu şekil simgeleri (`✓ Normal`, `▲ Düşüş <70`, `◆ Yükseliş >180`) ve `///` çapraz tarama desenleri tüm grafik ve kartlarda çalışır. |
| **7** | **Dr. Ahmet (Kontrolcü / Doktor Rolü)** | İkinci telefon rolü: `GLK-4829` davet koduyla bağlanır $\to$ Hasta listesinde *"Ayşe Demir 4 saattir ölçüm girmedi (66 mg/dL)"* uyarısını görür $\to$ **Doz önerisi kilitli** ekrandan sadece hatırlatma bildirimi gönderir $\to$ Hasta kendi ekranından isterse **Açık Rızayı** tek tuşla iptal eder. |

#### [MODIFY] `Mustafa_Teslim_Paketi/3_Uygulama_ve_APK/GlikoSes_Web_App/server.py`
- Mevcut `/api/hesapla` uç noktasına ek olarak Nabih'in modelleri için `/api/ayristir` (Model 2) ve `/api/tabak_tahmin` (Model 1) ile doğrulama metrikleri için `/api/dogrulama_ozeti` uç noktalarının eklenmesi.

#### [MODIFY] `Mustafa_Teslim_Paketi/3_Uygulama_ve_APK/GlikoSes_Web_App/assets/glikoses_bridge.js` & `index.html`
- Mevcut **saf navigasyon** yapısı tamamen korunurken, `AppState` ve **7 Kişi Bazlı Senaryo** hızlı geçiş çubuğu eklenmesi; `server.py` açıkken canlı matematik + Nabih API'sine bağlanması (sunucu kapalıyken çevrimdışı/APK olarak sorunsuz çalışmaya devam etmesi).
- `Android_Projesi` içindeki `app/assets/` güncellenip Android Studio'dan final APK alınmaya hazır tutulması.

---

### Bileşen 5: Final Raporu, Sunum ve Tanıtım Videosu (`Mustafa_Teslim_Paketi/`)
#### [MODIFY] `Mustafa_Teslim_Paketi/1_Matematik_Modeli_Raporu/GlikoSes_Matematik_Modeli_Raporu_Teslim.docx`
- Bölüm 9 ve 10'daki "Planlanan" kısımların, yarın elde edilecek gerçek MAE/RMSE/Clarke sonuçları ve Nabih modellerinin entegrasyon tablolarıyla güncellenmesi.

#### [NEW] `Mustafa_Teslim_Paketi/2_Genel_Rapor_ve_PowerPoint/GlikoSes_Final_Sunum.pptx`
- Final sunumuna uygun güncellenmiş slaytlar: Tüm çalışan modüller (Mustafa Matematik + Arayüz/APK + Oday Veri/MAE-RMSE + Nabih 2 Model) ve canlı demo akışı.

---

## Uygulama Takvimi (12 Aralık Cumartesi Gece – 14 Aralık Pazartesi)

| Zaman Dilimi | İş Paketi | Bağımlılık |
|---|---|---|
| **12 Ara Cumartesi Gece** | Bileşen 1 (`simglucose` / sentetik veri üretimi + MAE/RMSE doğrulama modülü) + Bileşen 2 (`nabih_adaptor.py`) + Bileşen 3 (`belirsizlik.py` RMSE birleşimi) | Kimseye bağlı değil, hemen başlanabilir |
| **13 Ara Pazar Gündüz** | Nabih'in GitHub push'unu çekip (`git pull`) `nabih_adaptor.py` üzerinden canlı bağlamak + Oday'ın CSV/model çıktılarını birleştirmek | Nabih & Oday GitHub push'u |
| **13 Ara Pazar Akşam** | Entegrasyon testi (`pytest`), `GlikoSes_Web_App` + `Android_Projesi` final derlemesi, `GlikoSes_Final_Sunum.pptx`, Final Raporu ve Tanıtım Videosu çekimi | Tüm kodların birleşmesi |
| **14 Ara Pazartesi** | **BLMS405 Final Teslimi ve Sunum** | — |

---

## Doğrulama Planı

### Otomatik Testler
1. **Matematiksel Çekirdek ve Yeni Entegrasyon Testleri:**
   ```powershell
   .\.venv\Scripts\pytest.exe -v
   ```
   - Mevcut 14 testin (`14/14 PASSED`) üzerine: veri üretim tekrarlanabilirliği (`seed`), `sigma_CHO` aralık yayılımı, `900 mg/dL` sayı güvenliği engeli ve adaptör JSON doğrulama testleri eklenip çalıştırılacaktır.
2. **Doğrulama Metrikleri Çalıştırması:**
   ```powershell
   .\.venv\Scripts\python.exe scripts/veri_uret_simglucose.py
   .\.venv\Scripts\python.exe -m glikoses_math.dogrulama
   ```
   - MAE, RMSE, Clarke A–E yüzdeleri ve Zaman Kazancı çıktılarının hatasız üretildiği doğrulanacaktır.

### Manuel Doğrulama
1. `GlikoSes_Web_App/index.html` üzerinden tüm 6 modda buton geçişlerinin ve senaryoların sorunsuz çalıştığının kontrolü.
2. `Android_Projesi`'nin Android Studio'da hatasız açılıp **Build APK(s)** ile telefona kurulabilir APK üretmesi.
3. Nabih'in modelleri GitHub'a geldiğinde örnek bir Türkçe cümle ve örnek bir tabak fotoğrafıyla uçtan uca `Giriş -> Matematik -> Kriz/Eğilim Çıktısı` akışının denenmesi.
