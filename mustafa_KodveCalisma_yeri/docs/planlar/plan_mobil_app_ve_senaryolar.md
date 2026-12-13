# Plan 2: GlikoSes — Mobil Uygulama Çalışma Mimarisi ve Kişi Bazlı Senaryolar Planı

> **Odak:** Yalnızca Mobil Uygulama (`GlikoSes_Web_App` + `Android_Projesi` / APK), ekranların gerçek çalışma mantığı, kalıcı durum yönetimi (`AppState`) ve **7 Kişi Bazlı Kullanım Senaryosu**.  
> *(Matematik ve veri seti planı ayrı olarak `plan_matematik_ve_veriseti.md` dosyasındadır.)*

---

## 1. Mobil Uygulama Çalışma Mimarisi (`assets/app_state.js`)

Şu an 41 Stitch ekranı sayfa geçişleriyle çalışıyor ancak ekranlar arası veri taşımıyor. Uygulamayı gerçek bir mobil uygulama gibi çalıştırmak için `localStorage` tabanlı merkezi durum yöneticisi (`GlikoSesAppState`) kurulacak:

```javascript
GlikoSesAppState = {
  aktif_rol: "hasta", // "hasta" | "kontrolcu"
  aktif_mod: "standart", // "standart" | "gorme_engelli" | "az_goren" | "yasli" | "motor" | "renk_korlugu"
  kullanici: {
    ad: "Mustafa Hali",
    yas: 24,
    insulin_kullaniyor: true,
    hedef_min: 70,
    hedef_max: 180,
    olcum_sikligi: "sik", // "sik" | "seyrek"
    ilac_saatleri: ["08:00", "13:00", "20:00"]
  },
  erisebilirlik_ayarlari: {
    yazi_olcegi: 1.0,        // Az gören modunda 1.0 -> 2.2 (%220)
    yuksek_kontrast: false,  // Siyah-Sarı (#000000 / #FFD600)
    renk_profili: "deuteranopi",
    capraz_desen: true,      // /// tarama desenleri
    titreme_filtresi_ms: 400 // Motor kısıtlılık çift dokunma koruması
  },
  kayitlar: [
    // Eklenen her glikoz, öğün, egzersiz kaydı burada saklanır ve Geçmiş ekranında listelenir
  ],
  kontrolcu: {
    davet_kodu: "GLK-4829",
    bagli_doktor: "Dr. Ahmet Yılmaz",
    acik_riza: true,
    son_bildirim: null
  }
}
```

### Uygulamanın Gerçek Çalışma Kuralları
1. **Tek Yerden Kayıt, Her Yerde Güncelleme:** Kullanıcı hangi modda olursa olsun bir glikoz/öğün/egzersiz girdiğinde kayıt `kayitlar` dizisine eklenir; **Ana Sayfa**, **Geçmiş Kayıtlar**, **Yaşlı Özet** ve **Kontrolcü Hasta Detay** ekranlarındaki son değerler otomatik güncellenir.
2. **Ayarların Canlı Etkisi:** Örneğin Az Gören modunda punto `%200` seçildiğinde veya Motor modunda 3 adımlı titreme kalibrasyonu tamamlandığında bu ayar `GlikoSesAppState`'e yazılır ve tüm ekranların CSS'ine uygulanır.
3. **Sayı Güvenliği Kilidi:** Giriş ekranlarında `glikoz < 40` veya `> 500` (ör. `900 mg/dL`) girilirse kaydetme engellenir ve kullanıcıya düzeltme ekranı açılır.
4. **Açık Rıza Kilidi (Kontrolcü):** Hasta kendi `👤 Kullanıcı Profili` ekranından **"Rızayı Kaldır"** butonuna bastığında, Kontrolcü (Doktor) ekranına geçildiğinde o hastanın verileri gizlenir.

---

## 2. Kişi Bazlı 7 Çalışma Senaryosu (Uçtan Uca Mobil Akışlar)

Her senaryo, uygulamanın alt/hızlı test çubuğundan tek tıkla başlatılabilecek ve ekran içindeki gerçek butonlarla adım adım ilerleyebilecek şekilde kurgulanacaktır:

### Senaryo 1 — Mustafa (Standart Kullanıcı Akışı)
1. **Giriş (`Auth`)** $\to$ KVKK onamı işaretlenir $\to$ **"Giriş Yap"**.
2. **İlk Açılış Kurulumu** $\to$ İnsülin: Evet, Hedef: `70–180`, Sıklık: Günde 5 kez $\to$ **Mod Seçim Merkezi** (`Standart Mod`).
3. **Ana Sayfa** (`138 mg/dL`) $\to$ **Veri Girişi**: Öğle yemeği (`60g CHO`), Yürüyüş (`30 dk`), Glikoz (`145 mg/dL`) $\to$ **Geri Okuma Onayı** $\to$ Kayıt `Geçmiş`'e düşer.
4. *Hata Testi:* Glikoz `900` girilirse **Sayı Güvenliği Engeli** açılır ve `190` önerisiyle düzeltilir.

### Senaryo 2 — Ahmet (Görme Engelli Kullanıcı Akışı)
1. Telefonun **Fiziksel `Ses+` / `Ses-` tuşuna** (veya simülasyon tuşuna) basılır $\to$ Uygulama doğrudan **Tamamen Boş Siyah Ekran + Parlayan Ses Küresi** ile açılır.
2. Küreye dokunularak/konuşularak: *Dinliyor* $\to$ *Sesli Yanıt* $\to$ *Kamera (Tabak Algılandı)* akışından geçilir.
3. Yakını sağ üst köşedeki minik **`⚙️`** ikonuna basarak **Kullanıcı Bilgileri & Ses Hızı / Tuş Kısayolu Ayarları** ekranını açıp düzenler.

### Senaryo 3 — Fatma (Az Gören Kullanıcı Akışı)
1. **Az Gören Modu** seçilir $\to$ Tüm ekran **#000000 Siyah zemin + #FFD600 Parlak Sarı** yüksek kontrast temasına geçer.
2. **Boyut Ayarı Ekranı**ndan yazı boyutu `%200` yapılır $\to$ Ana Sayfa ve Veri Girişi yazıları dev puntolu hale gelir.

### Senaryo 4 — Mehmet Amca (Yaşlı Kullanıcı — 68 Yaş)
1. **Yaşlı Kullanıcı Modu** açılır $\to$ Karmaşık grafikler yerine *"Şu anki şekeriniz: 138 — İyi Durumda ✓"* sade dili görünür.
2. **"1. Şeker ve Yemek Kaydet"** $\to$ Tek adımlı **Sade Onay Ekranı** $\to$ **"Sade Özet & Saat 13:00 İlaç Hatırlatması"** ekranı.

### Senaryo 5 — Zeynep (Motor Kısıtlılığı / El Titremesi Akışı)
1. **3 Adımlı Dokunma & Titreme Kalibrasyon Ekranı** açılır $\to$ Kullanıcı hedef daireye dokunur $\to$ Sistem otomatik `72dp` dev butonları ve `400ms` çift dokunma/titreme filtresini açar.
2. Klavye açmadan yalnızca geniş aralıklı **`[ - 5 ]` / `[ + 5 ]`** bloklarıyla veri girip kaydeder.

### Senaryo 6 — Kerem (Renk Körlüğü — Deuteranopi Akışı)
1. **Renk Körlüğü Modu** seçilir $\to$ Kırmızı/Yeşil tamamen kaldırılır; **Okabe-Ito** (Kobalt Mavi `#0072B2` + Kehribar `#E69F00`) renkleri aktifleşir.
2. **Düşüş/Yükseliş Senaryoları** ekranında her uyarı renk dışında zorunlu geometrik şekil (`✓`, `▲`, `◆`) ve `///` çapraz tarama deseniyle gösterilir.

### Senaryo 7 — Dr. Ahmet Yılmaz (Kontrolcü / Doktor İkinci Telefon Akışı)
1. Giriş ekranından **"Kontrolcü Girişi"** seçilir $\to$ Hasta davet kodu **`GLK-4829`** girilir.
2. **Takip Edilen Hastalar Listesi**: Mustafa (`138 mg/dL • Güvenli`) ve Ayşe Demir (`4 saattir ölçüm yok • 66 mg/dL Düşüş Riski`) görünür.
3. **Hasta Detay** $\to$ **Hatırlatma Gönderme Ekranı** (**Doz önerisi kesinlikle kilitli!**) $\to$ *"Lütfen ölçüm yapın"* bildirimi gönderilir $\to$ **Hasta Telefonu Bildirim** ekranında görünür; hasta isterse **"Rızayı Kaldır"** diyerek erişimi kapatır.

---

## 3. Teslim Edilecek Dosyalar (`3_Uygulama_ve_APK/`)
- `GlikoSes_Web_App/assets/app_state.js` (**[NEW]** — Merkezi durum ve 7 kişi senaryosu yöneticisi)
- `GlikoSes_Web_App/assets/glikoses_bridge.js` (**[MODIFY]** — 41 ekranı `AppState`'e bağlayan dinamik köprü)
- `GlikoSes_Web_App/index.html` (**[MODIFY]** — 7 Kişi Bazlı Senaryo hızlı test çubuğu + ince navigasyon barı)
- `Android_Projesi/app/assets/` (**[MODIFY]** — Güncel dosyalarla senkronize edilip `GlikoSes_v1.0_Release.apk` yeniden derlenecek)
