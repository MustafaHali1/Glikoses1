# GlikoSes — Fazlara Ayrılmış Mühendislik ve Uygulama Planı

> **Durum:** **Faz 0 tamamen tamamlandı ✅** (30 sanal hasta + gerçek `ShanghaiT1DM` hastane verisi + 17/17 birim testi + canlı simülasyon). Şu an **Faz 1 (Ses-Odaklı Bilimsel Stitch Tasarım Seti)** aşamasındayız.

---

## Faz 0: Veri Seti ve Matematiksel Doğrulama (Tamamlandı ✅)
- **Simüle 30 Hasta (`veri_setleri/simule_30hasta/`):** 17.280 satır (`30 dk`: Fizyolojik `RMSE=12.67`, Pürüzsüz Tanh MLP `RMSE=7.59`, `Clarke A=%98.88`, Wilcoxon $p=3.47\times 10^{-121}$).
- **Gerçek Hastane Verisi (`veri_setleri/gercek_shanghai_t1dm/`):** Figshare `ShanghaiT1DM` (12 hasta, 15.695 ölçüm; 6 eğitim / 2 doğrulama / 4 test: Pürüzsüz Tanh MLP `MAE=11.98`, `RMSE=16.98`, `Clarke A=%92.95`, `A+B=%99.65`, Wilcoxon $p=1.575\times 10^{-109}$).
- **Canlı Simülasyon & Raporlama:** `matematik_modeli/simulasyon_calistir.py`, `17/17 pytest PASSED`, ara rapor korunarak yeni deneyler `rapor/GlikoSes_Ara_Rapor_Sonrasi_Calismalar.docx` içine alındı.

---

## Faz 1: Bilimsel Temelli & Ses-Odaklı Stitch Tasarım Sistemi (Şu An Buradayız)
- **Resmi Tasarım & Renk Referansı:** `docs/STITCH_TASARIM_PROMTLARI_VE_RENK_PALETI.md`
- **Tasarım Kuralları:**
  - **%80 Ses Odaklı Hiyerarşi:** 1. Yöntem SES (merkezde sesli asistan mikrofonu + sesli dinleme); 2. Yöntem Yedek (Manuel form / Tabak fotoğrafı / Yemek Kitabı).
  - Sıfır emoji, sıfır yapay zeka klişesi; temiz medikal vektör ikonlar.
  - Tüm modlar aynı temel iskeleti paylaşır; yalnızca bilimsel erişilebilirlik parametreleri değişir (`Standart WCAG AA`, `Az Gören WCAG 2.2 AAA`, `Yaşlı Arnhold 2014`, `Motor Fitts >= 72dp`, `Renk Körlüğü Okabe-Ito 2008`, `Görme Engelli OLED Siyah Heinemann 2016`).
- **Her Mod İçin Tam Sayfa Seti:** Giriş/Kurulum, Ses-Odaklı Ana Sayfa, Sesli Giriş Asistanı, Yemek Kitabı (KH Rehberi), Tabak Fotoğrafı, Geçmiş & Özet, Ayrı `Kullanıcı Profili` (kişisel şeker/öğün/egzersiz özeti tutar), Ayrı `Ayarlar` ve `Kontrolcü (Doktor/Yakın)`.

---

## Faz 2: Flutter Çekirdek, Hibrit Veritabanı (SQLite + Firebase Firestore) ve Ekranların Kodlanması
- **Mimari:** `%100 Türkçe Clean Architecture` (`ekranlar/` içinde iş mantığı kesinlikle yok; `denetleyiciler/`, `durum/`, `veritabani/`, `cekirdek/matematik/`, `cekirdek/tema/renk_paleti.dart`).
- **Renk Körlüğü Testi Backend + Tema Yansıtma (`cekirdek/renk_korlugu_testi.dart` & `denetleyiciler/renk_testi_denetleyicisi.dart`):**
  - Kullanıcıya Deuteranopi / Protanopi / Tritanopi ayrımını ölçen bilimsel mini renk testi plakalarını/çiftlerini sunar.
  - Cevaplara göre kullanıcının renk görme profilini **otomatik hesaplar**, SQLite (`erisebilirlik_ayarlari`) içine kaydeder ve seçilen Okabe-Ito alt paletini + tarama desenlerini (`///`, noktalı) **uygulamanın tüm ekran ve grafiklerine anında yansıtır**.
- **Hibrit Veritabanı Mimarisi (Offline-First + Gerçek Zamanlı Takip):**
  1. **Yerel SQLite (`sqflite`) + `shared_preferences`:**
     - `kullanicilar` (profil, hedef aralık, diyabet tipi, 6 haneli `eslestirme_kodu`, son ölçüm/alışkanlık özeti)
     - `glikoz_olcumleri` (tarih, `G0`, `CHO`, `E`, `u`, tahmin, güven bandı, risk skoru, `bulut_senkron_durumu`)
     - `yemek_kitabi` (hazır Türk mutfağı KH rehberi + kullanıcının sık yediği / kendi eklediği yemekler)
     - `egzersiz_kayitlari` & `erisebilirlik_ayarlari`
  2. **Firebase Firestore Gerçek Zamanlı Bulut Senkronizasyonu:**
     - Hasta veriyi önce SQLite'a yazar (internet yokken bile %100 çalışır); internet olduğunda arka planda **6 haneli Eşleştirme Kodu** ile Firestore'a senkronize eder.
     - **Takipçi / Doktor Ekranı:** Farklı bir telefondan 6 haneli kodu giren takipçi, hastanın anlık glikoz özetini, `<70 / >180 mg/dL` risk uyarılarını gerçek zamanlı görür ve tablolardan PDF/CSV rapor alabilir.
     - *(Not: `firestore.rules` yazılırken `firestore-rules-author` uzman alt ajanına devredilecektir.)*
- **Sürekli GitHub Kuralı:** Her modül `flutter analyze` + `flutter test` geçtikten hemen sonra GitHub'a commit + push edilir.

---

## Faz 3: Sesli Asistan Araştırması & Entegrasyonu + Nabih KH Modeli
- Geçen seferki standart Flutter sesli asistanı beğenilmediği için Türkçe ses kalitesi yüksek güncel alternatifler (Android Neural TTS / Whisper / Gemini Live / Edge-TTS veya hibrit mimari) araştırılıp kararlaştırılacak ve `servisler/ses_asistani_servisi.dart` içine entegre edilecek.
- Nabih'in GitHub'a atacağı Fotoğraftan Karbonhidrat Tahmini (Model 1) `servisler/tabak_karbonhidrat_servisi.dart` ile bağlanacak.

---

## Faz 4: Telefonda Canlı Test, APK Derleme ve Final Teslimi
- `flutter build apk --release` ile kablolu telefona (`24116RACCG`) kurulum ve 6 mod + kalibrasyon testleri + SQLite kalıcılık doğrulaması.
- Final Matematik Raporu ve Final Sunumunun güncellenmesi.
