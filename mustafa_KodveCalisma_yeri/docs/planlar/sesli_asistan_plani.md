# GlikoSes Akıllı Sesli Asistan — Kapsamlı Uygulama Planı (v2)

## Goal Description
GlikoSes sesli asistanını; **cihaz içi öğrenen Türkçe diyalog motoru**, **Gemini API** (senin vereceğin anahtar ile), **gerçek mikrofon (STT) + doğal Türkçe konuşma (TTS)**, **konuşan alarm**, **otomatik kritik durum takipçi bildirimi** ve **hastanın kendini takip edenleri görüp sesle/butonla kaldırabildiği tam takipçi yönetim sistemi** ile uçtan uca kurmak.

> [!IMPORTANT]
> **Proje Kodlama Kurallarına %100 Uyum:**
> - **Clean Architecture:** `ekranlar/` altında sıfır iş mantığı; tüm diyalog, ses, AI, veritabanı ve takipçi yönetimi `cekirdek/`, `servisler/`, `veritabani/` ve `durum/` katmanlarında yer alır.
> - **%100 Türkçe İsimlendirme & Bol `///` Yorum Satırı:** Tüm yeni sınıf, dosya, fonksiyon ve değişkenler Türkçe adlandırılır ve belgelenir.
> - **Merkezi Tema:** Tüm yeni bileşenler yalnızca `RenkPaleti` üzerinden renk alır.
> - **Tıbbi Etik Kilit:** Hem cihaz içi motor hem Gemini sistem talimatı hiçbir koşulda insülin dozu veya tıbbi tanı önermez.

---

## User Review Required
> [!CAUTION]
> **API Anahtarı Güvenliği:** Vereceğin Gemini API anahtarını kesinlikle GitHub'a açık olarak koymayacağız. Anahtar `.gitignore` içinde tutulan yerel `lib/cekirdek/gizli_yapilandirma.dart` (veya `--dart-define=GEMINI_API_KEY=...`) üzerinden APK'ya gömülecek; böylece telefonundaki uygulamada doğrudan çalışırken GitHub deposuna sızmayacak.

---

## Architecture: İnternet Varken Çevrimiçi Asistan, Yokken Yerel Asistan
Uygulama mantığı nettir:
1. **İnternet Varken (Birincil Yol — Akıllı Bulut Asistanı):** Cümle doğrudan **Gemini API**'ye gider; doğal Türkçe anlayış, porsiyon hesabı, bilinmeyen yemek tahmini ve samimi diyalog burada üretilir. Çözülen her yeni ifade ve yemek kalıbı eşzamanlı olarak yerel SQLite'a (`ogrenilen_ifadeler` ve `yemek_kitabi`) kaydedilir.
2. **İnternet Yokken (Yedek Yol — Öğrenmiş Yerel Asistan):** Bağlantı yoksa veya API erişilemezse cihaz içi `AkilliSesBeyni` devreye girer; hem yerleşik Türkçe kuralları hem de internetliyken SQLite'a biriktirdiği öğrenilmiş ifadeleri kullanarak kesintisiz çalışır.

```mermaid
flowchart TD
    A["Kullanıcı Konuşur (STT tr-TR)"] --> B{"İnternet + Gemini API Erişilebilir mi?"}
    B -->|"Evet (Birincil: İnternetli Asistan)"| C["Gemini API: Niyet + Değerler + Doğal Yanıt Üretir"]
    C --> D["Öğrenme Köprüsü: Yeni Kalıp & Yemeği SQLite'a Kaydet"]
    D --> E["Aksiyonu Uygula (Kayıt / Komut / Bildirim)"]
    B -->|"Hayır (Yedek: Yerel Asistan)"| F["AkilliSesBeyni: Yerel Kurallar + Öğrenilmiş SQLite Hafızası"]
    F -->|"Eşleşti"| E
    F -->|"Bilinmeyen Yemek / Eksik Bilgi"| G["Nazikçe Sorarak Öğren ('Kaç g KH?' / 'Şekerin kaç?')"]
    G --> H["Kullanıcı Yanıtını SQLite'a Kaydet ve Uygula"]
    E --> I{"Kritik Değer (<70 / >180) veya Ani Eğilim?"}
    I -->|"Otomatik Bildirim Açık"| J["Takipçilere Anında Firestore Uyarısı Gönder"]
    I -->|"Otomatik Bildirim Kapalı"| K["Sesle Sor: 'Yakınına bildireyim mi?'"]
```

---

## Proposed Changes

### 1. İzinler ve Paketler (`pubspec.yaml` & `AndroidManifest.xml`)
#### [MODIFY] [AndroidManifest.xml](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/android/app/src/main/AndroidManifest.xml)
- `RECORD_AUDIO`, `INTERNET` izinleri ve Android 11+ `RecognitionService` / `TTS_SERVICE` sorguları eklenecek.
- Paketler: `speech_to_text`, `flutter_tts`, `http` (`gemini` REST çağrısı için).

---

### 2. Ses Donanımı ve Konuşan Alarm (`servisler/`)
#### [MODIFY] [ses_asistani_servisi.dart](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/lib/servisler/ses_asistani_servisi.dart)
- **`speech_to_text` (`tr_TR`):** Sürekli/tekli dinleme, kısmi metin akışı, hata/zaman aşımı yönetimi.
- **`flutter_tts` (`tr-TR`):** Cihazdaki en doğal *network/enhanced* Türkçe sesi otomatik seçme, konuşma tonuna göre perde/hız ayarı, konuşma bitince dinleme döngüsü için `onKonusmaBitti` geri çağrısı.

#### [MODIFY] [hatirlatma_servisi.dart](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/lib/servisler/hatirlatma_servisi.dart)
- `alarmSesiTipi` seçimi **`'asistan'`** (Asistan Konuşsun) olduğunda test/alarm tetiklenince `SesAsistaniServisi` üzerinden kullanıcıya adıyla sesli hatırlatma yapar (ör. *"Merhaba Ahmet, ölçüm zamanın geldi, değerini söylemek ister misin?"*).

---

### 3. Öğrenen Çevrimdışı Beyin + Gemini API (`cekirdek/ses/` & `veritabani/`)
#### [MODIFY] [veritabani_yardimcisi.dart](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/lib/veritabani/veritabani_yardimcisi.dart) (Şema v4 — Mevcut Kullanıcı Verilerini Koruyarak `onUpgrade`)
- **`ogrenilen_ifadeler` tablosu:** `(id, kalip_metni, niyet_kodu, cikarilan_json, kullanim_sayisi, olusturma_tarihi)` — Gemini'nin çözdüğü cümleler ve kullanıcının öğrettiği ifadeler burada saklanır.
- **`bekleyen_bildirimler` tablosu:** `(id, payload_json, olusturma_tarihi, gonderildi_mi)` — İnternet yokken oluşan kritik/ani değişim uyarılarını kuyruklar, bağlantı gelince Firestore'a gönderir.

#### [NEW] [gemini_ses_servisi.dart](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/lib/servisler/gemini_ses_servisi.dart)
- Yerleşik `gemini-2.5-flash` JSON istemcisi:
  - Gelen Türkçe cümleyi + mevcut Yemek Kitabı'nı + kullanıcının profil özetini alır;
  - Niyet (`kayit_ekle`, `yemek_sor`, `ne_olur_simulasyon`, `ekran_ac`, `mod_degistir`, `alarm_kur`, `kontrolcuye_bildir`, `takipci_listele`, `takipci_kaldir`, `sohbet`), sayısal değerler, porsiyon çarpanı ve doğal Türkçe yanıt metnini döndürür.

#### [NEW] [akilli_ses_beyni.dart](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/lib/cekirdek/ses/akilli_ses_beyni.dart)
- **Porsiyon Çarpanı:** `yarım (0.5)`, `çeyrek (0.25)`, `bir (1)`, `iki (2)`, `üç (3)`, `dört (4)`, `bir buçuk (1.5)` + `tabak / kase / dilim / adet / porsiyon`.
- **Çok Turlu Bağlamsal Hafıza (`DiyalogDurumu`):** Yarım kalan soruları (`"Şekerini de ekleyeyim mi?"`, `"Kaç g KH?"`, `"Yakınına bildireyim mi?"`) takip eder.
- **Öğrenme Köprüsü:** Gemini'den dönen her yeni yemek ve niyet eşleşmesini SQLite `ogrenilen_ifadeler` / `yemek_kitabi` içine yazar; çevrimdışı kalınca önce buradan çözer.

---

### 4. Ani Yükseliş / Düşüşte Otomatik Yakın Bildirimi & Takipçi Erişim Kontrolü (`cekirdek/`, `servisler/`, `firestore.rules`)

#### A. Otomatik Kritik & Ani Değişim Bildirim Motoru (`cekirdek/kritik_bildirim_motoru.dart`) [NEW]
Kullanıcı ölçüm yaptığında (sesle, yazıyla veya fotoğraf üzerinden) arka planda 3 koşulu otomatik denetler:
1. **Kritik Eşik İhlali:** Anlık glikoz `< 70 mg/dL` (Hipoglisemi) veya `> 180 mg/dL` (Hiperglisemi).
2. **30 Dakika Öngörü Riski:** Matematiksel modelin 30 dk tahmini (`tahmini30Dk`) `< 70` veya `> 180` sınırına giriyorsa (kullanıcı henüz hissetmeden **erken uyarı**).
3. **Ani Değişim Hızı (Rate-of-Change):** Önceki ölçüme göre ani sıçrama/düşüş varsa (`|ΔG| ≥ 45 mg/dL` veya değişim hızı `|ΔG/Δt| ≥ 2.0 mg/dL/dk` — örn. şeker 150 görünse bile son 15 dk'da 210'dan hızla iniyorsa *"Ani Düşüş Eğilimi"* olarak yakalanır).

**Akıllı Koruma ve İletim Kuralları:**
- **Spam Koruması (Bekleme Süresi / Cooldown):** Aynı tip uyarı için takipçiyi gereksiz boğmamak adına seçilebilir `15 dk` / `30 dk` soğuma süresi uygulanır. *(İstisna: Değer ciddi seviyeye `< 54` veya `> 250 mg/dL` kötüleşirse bekleme süresi ezilip anında bildirim gider.)*
- **5 Saniyelik Sesli İptal Penceresi:** Kritik değer kaydedilince asistan sesli uyarır: *"Dikkat, şekerin 62 ve düşüş eğiliminde. Yakınına otomatik uyarı gönderiyorum, iptal etmek istersen 'iptal et' de."* (İptal edilmezse otomatik gönderilir.)
- **Çevrimdışı Kuyruk:** İnternet yoksa bildirim SQLite `bekleyen_bildirimler` tablosunda saklanır, bağlantı geldiğinde otomatik Firestore'a aktarılır.
- **Tıbbi Etik Kilit:** Gönderilen uyarı mesajında yalnızca değer, değişim yönü ve 30 dk tahmini yer alır; kesinlikle insülin/ilaç dozu önerilmez.

#### B. Bulut Takip & Takipçi Yönetimi (`servisler/bulut_takip_servisi.dart`) [MODIFY]
- **Takipçi Kaydı (`hastalar/{kod}/takipciler/{takipciId}`):** Takipçi 6 haneli kodla bağlandığında adını/rolünü (`"Ahmet (Doktor)"`) ve `aktif: true` durumunu kaydeder.
- **Takipçi Görme & Kaldırma:** Hasta kendi profilinden (ve sesle: *"Beni kimler takip ediyor?"*, *"Ahmet'in takibini kaldır"*) aktif takipçileri listeler, seçtiği takipçinin `aktif` durumunu `false` yapıp erişimini kesebilir (veya 6 haneli kodunu sıfırlayabilir).
- **Kritik Bildirim Akışı (`hastalar/{kod}/bildirimler/{bildirimId}`):**
  - Yapı: `{ tip: "kritik_hipo" | "kritik_hiper" | "ani_dusus" | "ani_yukselis", seker, tahmin30Dk, degisimHizi, mesaj, otomatikMi: true, okunduMu: false, olusturmaTarihi }`.
  - Takipçi cihazı açıkken yeni okunmamış uyarı düştüğünde `TakipciPaneliEkrani`'nda en üstte acil banner + yerel uyarı sesi/bildirimi tetiklenir; takipçi **"Görüldü"** dediğinde `okunduMu: true` güncellenir.
- **Sesli Kontrol:** Kullanıcı sesle de *"Otomatik yakın bildirimini aç/kapat"*, *"Yakınıma iyi olduğumu bildir"* veya *"Son bildirimi iptal et"* komutlarını verebilir.

#### [MODIFY] [firestore.rules](file:///C:/GlikosesAraştırması_veEkibiAyrımı_veHersey/GlikosesKodlama1/mustafa_KodveCalisma_yeri/glikoses_flutter/firestore.rules)
- `firestore-rules-author` alt ajanıyla `takipciler/{takipciId}` ve `bildirimler/{bildirimId}` alt koleksiyonları için sıkı şema, alan ve yetki kuralları güncellenecektir.

---

### 5. Arayüz Ekranları (`ekranlar/`)
- **`kullanici_profili_ekrani.dart`:** **"Beni Takip Edenler"** kartı (aktif takipçi listesi + **"Erişimi Kaldır"** butonu + *"6 Haneli Kodu Yenile"*).
- **`ayarlar_ekrani.dart`:**
  - **"Kritik / Ani Değişimde Takipçiye Otomatik Bildir"** ana switch'i + alt seçenekler:
    - *Bildirim Kapsamı:* `Yalnızca Kritik (<70 / >180)` veya `Kritik + Ani Eğilim & 30 dk Tahmini`
    - *Tekrar Bekleme Süresi:* `15 dk` / `30 dk`
  - **Asistan Konuşma Tonu** (`Samimi` / `Kısa & Resmi`).
  - **Alarm Sesi Seçimi** içine **`Asistan Konuşsun`** seçeneği.
- **`sesli_giris_ekrani.dart` & `gorme_engelli_ana_ekrani.dart`:** Gerçek mikrofon + çok turlu sohbet balonları + tüm uygulama/takipçi komutları + 5 sn otomatik bildirim iptal desteği.
- **`takipci_paneli_ekrani.dart`:** Hastadan gelen canlı kritik/ani değişim bildirimleri banner'ı + yerel uyarı sesi + **"Görüldü"** butonu + hasta erişimi kaldırdıysa *"Hasta tarafından erişiminiz kaldırıldı"* uyarısıyla çıkış.

---

## Verification Plan

### Automated Tests
```powershell
Set-Location "C:\GlikosesAraştırması_veEkibiAyrımı_veHersey\GlikosesKodlama1\mustafa_KodveCalisma_yeri\glikoses_flutter"
dart analyze --no-fatal-warnings
flutter test
```
- Birim testleri:
  1. Porsiyon çarpanı (`"iki tabak mercimek çorbası"` → `44 g KH`) ve çok turlu diyalog durumu.
  2. Öğrenilen ifadelerin SQLite `ogrenilen_ifadeler` tablosuna yazılıp çevrimdışı modda tekrar tanınması.
  3. `KritikBildirimMotoru`: Kritik değer (`<70` / `>180`), 30 dk öngörü riski, ani değişim hızı (`|ΔG| ≥ 45` veya `≥ 2.0 mg/dL/dk`), bekleme süresi (cooldown) ve ciddi seviyede (`<54` / `>250`) bekleme süresini ezme testleri + takipçi erişim kaldırma kontrolü.

### Manual Verification
1. Telefonda (`zpww7t5lgqz9sg6x`) gerçek mikrofonla kayıt, porsiyon çarpanı, kitapta olmayan yemek öğrenme ve konuşan alarm testi.
2. İki cihaz/oturum arasında takipçi bağlanma → hastanın profilde takipçiyi görüp sesle/butonla kaldırması → takipçinin erişiminin kesilmesi.
