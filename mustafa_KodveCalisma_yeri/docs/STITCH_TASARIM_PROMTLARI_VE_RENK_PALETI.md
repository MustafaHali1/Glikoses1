# GlikoSes — Bilimsel Tasarım Sistemi, Renk Setleri ve Google Stitch Promptları

> **Kural:** Bu doküman, Google Stitch üzerinde tüm ekranları üretirken ve sonrasında Flutter'da `lib/cekirdek/tema/renk_paleti.dart` dosyasını yazarken kullanılacak tek resmi tasarım referansıdır.
> - **Sıfır emoji, sıfır neon/AI klişesi** (yalnızca temiz Material/Lucide vektör ikonlar ve klinik netlik).
> - **Tıbbi Etik Kural:** Hiçbir ekranda insülin dozu önerisi veya tanı ifadesi yer almaz; yalnızca bilgilendirme amaçlı kısa vadeli eğilim, güven bandı ve `<70` / `>180 mg/dL` risk uyarısı bulunur.

---

## 1. Merkezi Renk Setleri (Flutter `renk_paleti.dart` İçin)

### A) Standart & Yaşlı & Motor Kısıtlılık Ortak Temel Paleti (Klinik Medikal Mavi-Slate, `WCAG AA`)
| Rol | HEX | Kullanım Yeri |
| :--- | :--- | :--- |
| Arka Plan | `#F8FAFC` | Ana sayfa ve alt sayfalar |
| Kart Yüzeyi | `#FFFFFF` | Bilgi kartları (`1px #E2E8F0` kenarlık) |
| Birincil Marka / Eylem | `#0F4C81` | Ana butonlar, aktif sekme, başlık vurgusu |
| Birincil Metin | `#0F172A` | Ana glikoz değeri ve başlıklar |
| İkincil Metin | `#475569` | Alt açıklamalar, zaman bilgisi |
| Hedef Aralık (Normal) | `#0D9488` | 70–180 mg/dL güvenli bant |
| Uyarı / Hiperglisemi | `#D97706` | >180 mg/dL veya dikkat |
| Kritik / Hipoglisemi | `#DC2626` | <70 mg/dL acil bilgilendirme |

### B) Az Gören Modu Yüksek Kontrast Paleti (`WCAG 2.2 AAA`, Kontrast >= 7:1)
| Rol | HEX | Kullanım Yeri |
| :--- | :--- | :--- |
| Arka Plan | `#0B0F19` | Koyu mat zemin (parlama önleyici) |
| Kart Yüzeyi | `#111827` | `2px #FACC15` veya `#38BDF8` kenarlıklı kart |
| Birincil Vurgu | `#FACC15` | Ana butonlar ve aktif aksiyonlar (`13.8:1` kontrast) |
| İkincil Vurgu | `#38BDF8` | Tahmin eğrisi ve ikincil butonlar |
| Birincil Metin | `#FFFFFF` | Tüm başlıklar ve büyük sayılar (`22–28sp`) |
| Güvenli Durum | `#4ADE80` | Hedef aralıkta |
| Kritik Uyarı | `#FB7185` | Hipo/hiper kritik sınırlar |

### C) Renk Körlüğü Modu Paleti (*Okabe-Ito (2008)* Bilimsel Palet — Kırmızı/Yeşil Yasak)
| Rol | HEX | Kullanım Yeri |
| :--- | :--- | :--- |
| Arka Plan | `#FFFFFF` | Yüksek netlikli temiz zemin |
| Kart Yüzeyi | `#F1F5F9` | İkincil yüzey (`2px` siyah/koyu çerçeve) |
| Birincil (Güvenli / Normal) | `#0072B2` | Okabe-Ito Mavi + Onay ikonu |
| İkincil (Yüksek / Hiper) | `#E69F00` | Okabe-Ito Turuncu + Yukarı ok + noktalı desen |
| Üçüncül (Düşük / Hipo) | `#D55E00` | Okabe-Ito Vermilion + Çift üçgen + `///` tarama |
| Vurgu / Eylem | `#009E73` veya `#CC79A7` | Grafik karşılaştırma ve butonlar |
| Metin | `#000000` | Tam siyah yüksek okunurluk |

### D) Görme Engelli Modu Paleti (*OLED Siyah + TalkBack Doğrusal Akış*)
| Rol | HEX | Kullanım Yeri |
| :--- | :--- | :--- |
| Arka Plan | `#000000` | Saf OLED siyah (pil dostu, sıfır görsel karmaşa) |
| Merkez Ses Küresi | `#F59E0B` | Dinleme / konuşma animasyonlu küre |
| Sağ Üst Ayarlar İkonu | `#E2E8F0` | Tek sabit küçük buton |

> **Renk Paleti Doğrulama Siteleri (İstersen Kendin de İnceleyebilirsin):**
> - **WebAIM Contrast Checker:** `https://webaim.org/resources/contrastchecker/` (WCAG AA/AAA kontrast testi)
> - **Coloring for Colorblindness (Okabe-Ito):** `https://davidmathlogic.com/colorblind/` (Protanopi, Deuteranopi, Tritanopi simülatörü)
> - **Material 3 Theme Builder:** `https://m3.material.io/theme-builder`

---

## 2. Google Stitch Promptları (6 Mod — Kopyala-Yapıştır Hazır)

### Ortak Tasarım Kuralı (Her Promptun Başında Geçerli)
Tüm ekranlar **Türkçe**, temiz Medikal UI tipografisi (`Inter` / `Roboto`), sıfır emoji, sade kartlar ve yumuşak mikro-animasyonlarla tasarlanır.
- **GlikoSes Ses-Öncelikli Hiyerarşi:** Uygulamanın **1. (birincil) yöntemi sesle veri girişi ve sesli dinlemedir**. Özellikle **Ana Ekran** ve **Veri Girişi** karmaşadan uzak tutulur: merkezde/en önde temiz bir **"Sesle Söyle / Dinle"** birincil aksiyonu yer alır; sessiz ortamda veya ses kullanmak istemeyen kullanıcılar için **2. (ikincil) yöntem** olarak sade **"Yazıyla Gir"** ve **"Tabak Fotoğrafı"** seçenekleri sunulur. Her mod kendi bilimsel erişilebilirlik standardına göre şekillenir.

---

### Prompt 1 — Ortak Giriş, Kayıt, Mod Seçimi ve Kurulum Testleri
```text
Design a clean, clinical-grade Turkish mobile app onboarding and authentication flow for "GlikoSes" (accessible diabetes glucose tracking & trend assistant, NO insulin dosage recommendations).
Zero emojis, zero neon AI gradients, crisp medical slate (#F8FAFC background, #0F4C81 primary blue, #FFFFFF cards with subtle 1px #E2E8F0 borders).

Create 5 screens:
1. "Giriş Yap": Email/phone, password, large accessible login button, biometric/voice quick sign-in link, "Kayıt Ol" link.
2. "Kayıt Ol & Profil": Full name, diabetes type (Tip 1 / Tip 2), target glucose range (70-180 mg/dL), consent checkbox ("Bilgilendirme amaçlıdır, tıbbi tanı/doz önerisi sunmaz").
3. "Erişilebilirlik Modu Seçimi": 6 clean selectable cards with crisp vector icons only:
   - Standart Mod
   - Görme Engelli Modu (Ses Öncelikli)
   - Az Gören Modu (Yüksek Kontrast & Büyük Yazı)
   - Yaşlı Modu (Sade & Adım Adım)
   - Motor Kısıtlılık Modu (Büyük Dokunma Alanı)
   - Renk Körlüğü Modu (Okabe-Ito Paleti & Desen)
4. "Hızlı Kurulum Testi": Interactive preview showing text size test (16sp-28sp), contrast toggle, and voice feedback test before entering the app.
5. "Kontrolcü / Yakın Girişi": Simple read-only caregiver/doctor pairing screen via 6-digit code to view patient glucose summaries.
```

---

### Prompt 2 — Standart Mod (Temel Referans Tasarım — WCAG AA, Ses Odaklı Sade Ana Ekran)
```text
Design the "Standart Mod" screen set for "GlikoSes" in Turkish. Clean, ultra-uncluttered modern medical UI (#F8FAFC background, #FFFFFF cards, #0F4C81 primary, #0D9488 normal, #D97706 high, #DC2626 low). Zero emojis, only crisp vector icons.
CORE RULE: GlikoSes is voice-first! Method 1 (primary focus) is Voice Input & Voice Read-aloud; Method 2 (fallback if voice is not possible) is Manual Text or Plate Photo. Keep the home screen calm and uncluttered (max 2-3 clean blocks).

Create 6 screens:
1. "Ana Ekran": Top greeting + subtle mode badge ("Standart Mod") + small "Sesli Dinle" speaker icon on the hero card. Hero card shows latest glucose "138 mg/dL" with "Hedef Aralıkta" pill and simple 30-min trend ("30 dk tahmin: 145 ± 15 mg/dL") + clean minimal line chart. Primary focal action: One prominent, calm "Sesle Kaydet" microphone button ("Örn: Şekerim 145, 60 g yedim"). Below it, two smaller subtle fallback links/buttons: "Yazıyla Gir" and "Tabak Fotoğrafı". Bottom nav: Ana Sayfa, Ses/Giriş, Geçmiş, Profil.
2. "Veri Girişi (Ses Öncelikli + Manuel Seçenek)": Top voice capture bar ("Mikrofona dokun ve söyle" with live waveform + parsed chips: Şeker / Karbonhidrat / Egzersiz / İnsülin). Below a clean divider: fallback manual numeric inputs + optional User-Logged Insulin (U) with disclaimer "Yalnızca kayıt amaçlıdır".
3. "Tabak Fotoğrafı (KH Prototipi)": Clean camera viewfinder frame with framing guide and bottom result card showing estimated range "45 - 55 g Karbonhidrat" + "Sesle Onayla / Kaydet".
4. "Geçmiş & Eğilim Özeti": Daily/Weekly summary stats (Ortalama, Hipo/Hiper sayısı) with a "Özeti Sesli Dinle" button, clean chronological log list, and "Raporu Dışa Aktar (PDF/CSV)".
5. "Kullanıcı Profili": Separate profile screen with user info, target range settings, paired caregiver code, and accessibility mode switcher.
6. "Ayarlar": Separate settings screen with notification thresholds (<70 / >180 mg/dL), voice assistant speed/tone, dark/light theme, and data privacy controls.
```

---

### Prompt 3 — Az Gören Modu (WCAG 2.2 AAA — Yüksek Kontrast, Büyük Tipografi & Ses Odaklı)
```text
Design the "Az Gören Modu" screen set for "GlikoSes" in Turkish, strictly following WCAG 2.2 AAA (contrast >= 7:1). Keep the exact same uncluttered voice-first hierarchy as Standart Mod: matte dark background (#0B0F19), high-contrast cards (#111827) with thick 2px borders (#FACC15 or #38BDF8), bold oversized typography (22sp-36sp), thick chart lines (4px), and zero emojis.

Create 5 screens:
1. "Ana Ekran (Az Gören)": Huge bold "138 mg/dL" in pure #FFFFFF, high-contrast #FACC15 pill "HEDEF ARALIKTA" + big "SESLİ DİNLE" button. Primary full-width action: "SESLE VERİ GİR" in #FACC15 with black text. Secondary smaller fallback buttons below: "YAZIYLA GİR" and "TABAK FOTOĞRAFI" outlined #38BDF8.
2. "Veri Girişi (Az Gören)": Voice-first top capture card ("DOKUN VE SÖYLE" with high-contrast waveform) plus oversized fallback numeric +/- stepper fields and clear voice read-back confirmation.
3. "Geçmiş & Özet (Az Gören)": Large-font list cards showing time, glucose, and trend status with "SESLİ DİNLE" action.
4. "Kullanıcı Profili (Az Gören)": Separate high-contrast profile page with large readable labels and mode switch button.
5. "Ayarlar (Az Gören)": Separate high-contrast settings page with text scale slider (Büyük / Çok Büyük / Ekstra Büyük), high-contrast theme selector (Siyah-Sarı / Siyah-Camgöbeği), and voice speed/read-aloud toggle.
```

---

### Prompt 4 — Yaşlı Modu (Arnhold vd. 2014 & NN/g — Düşük Bilişsel Yük & Ses Öncelikli)
```text
Design the "Yaşlı Modu" screen set for "GlikoSes" in Turkish, based on Arnhold et al. (2014) and Nielsen Norman Group senior usability guidelines. Keep the same clean medical palette (#F8FAFC background, #0F4C81 primary), zero emojis, maximum 2-3 calm actions per screen, plain everyday Turkish, >= 56dp buttons. Voice is Method 1; step-by-step text entry is Method 2 fallback.

Create 5 screens:
1. "Ana Ekran (Yaşlı Modu)": Calm card: "Son Ölçümünüz: 138 mg/dL — Durumunuz Normal (Saat 14:20)" and 1-sentence forecast. Two clear primary voice buttons: "Sesle Yeni Kayıt Yap (Önerilen)" and "Sonuçlarımı Sesli Dinle". One subtle fallback link at bottom: "Konuşamıyorsanız Yazıyla Girin".
2. "Adım Adım Veri Girişi (Yaşlı Modu)": Voice button at top ("Söyleyerek Doldur"), or fallback 3-step wizard (Adım 1/3: Şeker -> Adım 2/3: Öğün/Hareket -> Adım 3/3: Onay) with giant keypad and "Geri" / "Devam Et".
3. "Geçmiş (Yaşlı Modu)": Simple daily cards ("Bugün 3 Ölçüm Yapıldı — Ortalama 136 mg/dL") with large "Sesli Dinle" button on each card.
4. "Kullanıcı Profili (Yaşlı Modu)": Separate simple screen with name, target range, and "Yakınıma Durum Gönder" button.
5. "Ayarlar (Yaşlı Modu)": Separate simple settings screen with only 4 big toggle rows: Sesli Okuma, Büyük Yazı, Hatırlatma Sesi, Mod Değiştir.
```

---

### Prompt 5 — Motor Kısıtlılık Modu (Fitts Yasası & WCAG 2.5.5 — >= 72dp & Ses Öncelikli)
```text
Design the "Motor Kısıtlılık Modu" screen set for "GlikoSes" in Turkish, strictly following Fitts's Law and WCAG 2.5.5 touch target ergonomics. Keep the same medical palette (#F8FAFC, #0F4C81), zero emojis, NO small sliders, NO swipe gestures. Every button must be >= 72dp tall with >= 20dp spacing. Voice input is the #1 effortless method (minimal hand movement); large preset buttons are #2 fallback.

Create 5 screens:
1. "Ana Ekran (Motor Mod)": Uncluttered vertical stack with 20dp gaps: Top summary card ("138 mg/dL - Normal" + >=72dp "SESLİ DİNLE" button), Giant Primary Button "SESLE VERİ GİR (Dokun & Konuş)", Secondary >=72dp Button "BUTONLA GİR (Yedek Yöntem)", and 3 extra-wide bottom tabs.
2. "Tremor-Güvenli Veri Girişi": Giant >= 72dp "KONUŞARAK GİR" button at top, plus fallback preset chips ("90", "120", "145", "180") and huge "- 5" / "+ 5" stepper buttons (NO sliders). Giant "KAYDET VE ONAYLA" button at bottom.
3. "Geçmiş (Motor Mod)": Card list with large >= 72dp "Sesli Dinle" buttons separated by wide margins.
4. "Kullanıcı Profili (Motor Mod)": Separate screen with large well-spaced cards and single-tap mode switcher.
5. "Ayarlar (Motor Mod)": Separate screen using giant full-width ON/OFF toggle cards (>= 72dp each, 20dp gap).
```

---

### Prompt 6 — Renk Körlüğü Modu (Okabe-Ito Paleti, Desen Kodlama & Ses Odaklı)
```text
Design the "Renk Körlüğü Modu" screen set for "GlikoSes" in Turkish, strictly using the Okabe-Ito (2008) colorblind-safe palette and WCAG 1.4.1 (NO red/green reliance!). Use pure #FFFFFF background, #0072B2 (Blue + Checkmark icon) for Normal/Safe, #E69F00 (Orange + Upward Triangle + dotted pattern) for High (>180), and #D55E00 (Vermilion + Warning Diamond + diagonal /// hatch pattern) for Low (<70). Zero emojis. Keep the same calm voice-first hierarchy (Method 1: Voice, Method 2: Manual/Photo).

Create 6 screens:
1. "Ana Ekran (Renk Körlüğü)": Clean card showing "138 mg/dL" with blue #0072B2 border + solid Checkmark icon + "HEDEF ARALIKTA" + "Sesli Dinle". Chart uses solid/dashed lines and hatched/dotted bands. Primary prominent button: "Sesle Kaydet" (#0072B2), with smaller fallback buttons below: "Yazıyla Gir" and "Tabak Fotoğrafı".
2. "Mini Renk Görme Testi (Ayarlar/Kurulum)": Clean Okabe-Ito contrast verification screen allowing user to select/test Deuteranopi, Protanopi, or Tritanopi profile.
3. "Veri Girişi & Sonuç (Renk Körlüğü)": Voice-first top capture card + clean fallback manual form where every validation status pairs Okabe-Ito color + geometric icon + clear text label.
4. "Geçmiş & Özet (Renk Körlüğü)": Log rows clearly marked with geometric shape badges (Circle/Check = Normal, Up-Triangle = Yüksek, Diamond = Düşük) + "Özeti Dinle".
5. "Kullanıcı Profili (Renk Körlüğü)": Separate screen showing active color vision profile (e.g., "Deuteranopi Profili Aktif") and user details.
6. "Ayarlar (Renk Körlüğü)": Separate screen to switch Deuteranopi / Protanopi / Tritanopi palettes, toggle chart hatch patterns ("Grafiklerde Tarama Deseni"), voice speed, and switch modes.
```

---

### Prompt 7 — Görme Engelli Modu (Heinemann 2016 & TalkBack — OLED Siyah Ses Asistanı)
```text
Design the "Görme Engelli Modu" screen set for "GlikoSes" in Turkish, following Heinemann (2016) and TalkBack linear navigation principles. CRITICAL RULE: Do NOT crowd the screen with text cards or tables! Blind users interact by voice (volume-button hardware launch or single tap anywhere) and TalkBack. Zero emojis.

Create 4 minimalist OLED-black (#000000) screens:
1. "Ana Sesli Asistan Ekranı": 90% clean #000000 void. Only 3 elements:
   - Tiny subtle settings gear icon (#E2E8F0) in the top-right corner.
   - Center: A large, calm animated glowing amber-gold (#F59E0B) acoustic voice orb/waveform ("Sizi dinliyorum...").
   - Bottom: Single calm high-contrast caption line ("Örnek: Şekerim 145, 60 gram karbonhidrat yedim").
2. "Sesli Kamera Kadrajı (Tabak)": Full-screen camera preview with subtle amber framing reticle and a single clear bottom status bar ("Tabak ortalandı — Sesli onay bekleniyor").
3. "Sesli Onay / Özet Durumu": Minimalist OLED black screen with centered audio waveform animation and huge single-tap "ONAYLA" / "TEKRAR SÖYLE" split bottom half for effortless blind touch.
4. "Ayarlar & Kullanıcı Bilgileri (Görme Engelli Modu)": Opened ONLY from the top-right gear icon. Clean linear vertical list (TalkBack-friendly, 1 item per row): Kullanıcı Adı & Diyabet Tipi, Sesli Asistan Hızı (Yavaş / Normal / Hızlı), Ses Tonu, Fiziksel Ses Tuşuyla Başlatma (Açık/Kapalı), Mod Değiştir (Acil Durum Çıkışı).
```
