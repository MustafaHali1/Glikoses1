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
- **GlikoSes Ses-Öncelikli Hiyerarşi:** Uygulamanın **1. (birincil) yöntemi sesle veri girişi ve sesli dinlemedir**. Özellikle **Ana Ekran** ve **Veri Girişi** karmaşadan uzak tutulur: merkezde/en önde temiz bir **"Sesle Söyle / Dinle"** birincil aksiyonu yer alır; sessiz ortamda veya ses kullanmak istemeyen kullanıcılar için **2. (ikincil) yöntem** olarak sade **"Yazıyla Gir"**, **"Tabak Fotoğrafı"** ve **"Yemek Kitabı (KH Rehberi)"** seçenekleri sunulur. Her mod kendi bilimsel erişilebilirlik standardına göre şekillenir.
- **Profil & Yemek Kitabı Kuralı:**
  - **Kullanıcı Profili:** Kullanıcının girdiği son şeker, öğün ve egzersiz özetlerini/alışkanlıklarını ve kişisel hedef aralığını profilinde saklar.
  - **Yemek Kitabı (KH Rehberi):** Türk mutfağı yemeklerinin (örn. mercimek çorbası, bulgur pilavı, elma) ve kullanıcının kendi sık yediği öğünlerin karbonhidrat değerlerini sesle dinleyip tek dokunuşla seçebileceği sade bir rehberdir (SQLite `yemek_kitabi` tablosuyla beslenir).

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

### Prompt 2 — Standart Mod (Temel Referans Tasarım — WCAG AA, Gerçek Ses Odaklı + Ayarlar Dahil)
```text
Design the "Standart Mod" screen set for "GlikoSes" in Turkish. Clean, ultra-uncluttered modern medical UI (#F8FAFC background, #FFFFFF cards, #0F4C81 primary, #0D9488 normal, #D97706 high, #DC2626 low). Zero emojis, only crisp vector icons.
CRITICAL VOICE-FIRST RULE: GlikoSes is a VOICE-FIRST diabetes assistant! Do NOT make it look like a regular form app. Method 1 (90% visual priority) is Voice Input & Voice Listening; Method 2 (Manual Text or Camera) is secondary/collapsed.

Create ALL 6 screens (do not skip "Ayarlar"):
1. "Ana Ekran (Ses Odaklı)":
   - Top bar: "Merhaba, Zeynep", subtle "Standart Mod" pill, top-right Settings gear icon.
   - Compact top summary card: "138 mg/dL" + "Hedef Aralıkta" pill + minimal 30-min trend sparkline ("30 dk tahmin: 145 ± 15 mg/dL") + prominent "Sesli Dinle" speaker button.
   - CENTER HERO FOCUS (Voice-First): A large, inviting circular/pill acoustic microphone hub with subtle animated soundwaves: "Konuşmak İçin Dokunun" ("Örn: Şekerim 145, 60 g karbonhidrat yedim").
   - Bottom subtle fallback row (small clean text/outline buttons): "Yazıyla Gir" | "Tabak Fotoğrafı".
   - Bottom nav (4 tabs): Ana Sayfa, Sesli Giriş, Geçmiş, Profil.
2. "Sesli Giriş (Asistan Ekranı)":
   - Do NOT show a multi-field manual form! Keep 90% of the screen as a clean Voice Assistant canvas: large live audio waveform, transcribed speech bubble ("Şekerim 145, 60 g karbonhidrat yedim"), 3 clean parsed result pills (Glikoz: 145 mg/dL, KH: 60 g, Egzersiz: Yok), and "Onayla ve Kaydet" + "Tekrar Söyle" buttons.
   - At the very bottom, one small subtle link: "Konuşamıyorsanız: Manuel Formu Aç".
3. "Tabak Fotoğrafı (KH Prototipi)": Clean camera viewfinder frame with framing guide and bottom result card showing estimated range "45 - 55 g Karbonhidrat" + "Sesle Onayla / Kaydet".
4. "Yemek Kitabı (KH Rehberi)" (MUST INCLUDE): Clean searchable & voice-readable Turkish Food & Carbohydrate Book screen (e.g. Mercimek Çorbası: 22g, 1 Dilim Ekmek: 15g, Elma: 18g) + "Sık Yediklerim" tab + "Yeni Yemek Ekle" + tap any meal to add directly to today's log.
5. "Geçmiş & Eğilim Özeti": Daily/Weekly summary stats (Ortalama, Hipo/Hiper sayısı) with a prominent "Özeti Sesli Dinle" button, clean chronological log list, and "Raporu Dışa Aktar (PDF/CSV)".
6. "Kullanıcı Profili": Separate profile screen storing user info, personal glucose/meal/exercise summary & habits, target range settings, paired caregiver code, and accessibility mode switcher.
7. "Ayarlar" (MUST INCLUDE): Separate settings screen opened from the top-right gear icon: Bildirim Eşikleri (<70 / >180 mg/dL), Sesli Asistan Hızı & Ses Tonu, Otomatik Sesli Okuma toggle, Tema (Açık/Koyu), Erişilebilirlik Modu Değiştir, and Veri Gizliliği.
```

---

### Prompt 3 — Az Gören Modu (WCAG 2.2 AAA — Yüksek Kontrast, Büyük Tipografi & Ses Odaklı)
```text
Design the "Az Gören Modu" screen set for "GlikoSes" in Turkish, strictly following WCAG 2.2 AAA (contrast >= 7:1). Keep the EXACT same uncluttered VOICE-FIRST layout as Standart Mod, adapted with high-contrast visuals: matte dark background (#0B0F19), high-contrast cards (#111827) with thick 2px borders (#FACC15 or #38BDF8), bold oversized typography (22sp-36sp), thick chart lines (4px), and zero emojis.

Create ALL 7 screens (do not skip "Yemek Kitabı" or "Ayarlar"):
1. "Ana Ekran (Az Gören — Ses Odaklı)":
   - Top bar: "Merhaba, Zeynep" + "AZ GÖREN MODU" badge + top-right large Settings gear icon (#FACC15).
   - Compact top summary card: Huge bold "138 mg/dL" (#FFFFFF) + high-contrast #FACC15 pill "HEDEF ARALIKTA" + thick #38BDF8 trend line + big "SESLİ DİNLE" button.
   - CENTER HERO FOCUS: Large high-contrast circular acoustic microphone button (#FACC15 with black mic icon and glowing #38BDF8 soundwave rings): "KONUŞMAK İÇİN DOKUNUN".
   - Bottom subtle fallback links: "YAZIYLA GİR" | "YEMEK KİTABI" | "TABAK FOTOĞRAFI" (outlined #38BDF8).
2. "Sesli Giriş (Az Gören Asistan)":
   - Do NOT show a cramped manual form! Dedicate 90% of the screen to a high-contrast Voice Assistant canvas: oversized audio waveform (#FACC15), large 24sp transcribed speech text, 3 high-contrast parsed chips (GLİKOZ: 145 | KH: 60g | EGZERSİZ: YOK), and huge "ONAYLA" (#FACC15) / "TEKRAR SÖYLE" (#38BDF8) buttons. At the very bottom: small link "Konuşamıyorsanız: Büyük Yazılı Formu Aç".
3. "Yemek Kitabı (Az Gören KH Rehberi)" (MUST INCLUDE): High-contrast searchable & voice-readable Turkish food carb guide (large 22sp items: Mercimek Çorbası 22g, Ekmek 15g) + "SIK YEDİKLERİM" + "YENİ YEMEK EKLE" + huge "SESLE DİNLE / SEÇ" buttons.
4. "Tabak Fotoğrafı (Az Gören)": High-contrast camera viewfinder with thick #FACC15 framing corners and large "45 - 55 g KH" result card.
5. "Geçmiş & Özet (Az Gören)": Large-font list cards showing time, glucose, and trend status with prominent "ÖZETİ SESLİ DİNLE" button.
6. "Kullanıcı Profili (Az Gören)": Separate high-contrast profile page storing personal glucose/meal/exercise habits summary, target range, 6-digit caregiver pairing code, and mode switch button.
7. "Ayarlar (Az Gören)" (MUST INCLUDE): Separate high-contrast settings page with text scale slider (Büyük / Çok Büyük / Ekstra Büyük), high-contrast theme selector (Siyah-Sarı / Siyah-Camgöbeği), and voice speed/read-aloud toggle.
```

---

### Prompt 4 — Yaşlı Modu (Arnhold vd. 2014 & NN/g — Düşük Bilişsel Yük & Ses Öncelikli)
```text
Design the "Yaşlı Modu" screen set for "GlikoSes" in Turkish, based on Arnhold et al. (2014) and Nielsen Norman Group senior usability guidelines. Keep the same clean medical palette (#F8FAFC background, #0F4C81 primary), zero emojis, maximum 2-3 calm elements per screen, plain everyday Turkish, >= 56dp buttons. Voice is Method 1 (90% focus); manual entry & food book are simple secondary options.

Create ALL 7 screens (do not skip "Yemek Kitabı", "Tabak Fotoğrafı", or "Ayarlar"):
1. "Ana Ekran (Yaşlı Modu — Ses Odaklı)":
   - Top bar: "Merhaba, Ahmet Bey" + top-right clearly labeled "Ayarlar" button.
   - Calm summary card: "Son Ölçümünüz: 138 mg/dL — Durumunuz Normal (14:20)" + 1-sentence forecast + large "Sonuçlarımı Sesli Dinle" button.
   - CENTER HERO FOCUS: One large, friendly circular/pill microphone button (>= 72dp): "Konuşarak Kaydet" ("Örn: Şekerim 140, yemek yedim").
   - Bottom subtle links: "Yazıyla Girin" | "Yemek Kitabı" | "Tabak Fotoğrafı".
2. "Sesli Giriş (Yaşlı Modu Asistan)":
   - Do NOT show a complex multi-box form! Keep 90% of the screen as a calm Voice Assistant: clear soundwave, large readable text showing what was heard, 2 simple confirmation buttons ("Evet, Doğru (Kaydet)" and "Yanlış, Tekrar Söyle"), and one bottom fallback link "Adım Adım Yazıyla Gir".
3. "Yemek Kitabı (Yaşlı Modu)" (MUST INCLUDE): Simple large-card Turkish food list (e.g. "1 Kase Mercimek Çorbası — 22 g KH") with big "Sesli Dinle" and "Öğünüme Ekle" buttons + "Sık Yediklerim".
4. "Tabak Fotoğrafı (Yaşlı Modu)" (MUST INCLUDE): Clean, calm camera frame with clear instruction ("Tabağı çerçevenin ortasına getirin"), simple "Tahmini: 45 - 55 g Karbonhidrat" card and large >= 56dp "Sesli Dinle & Onayla" / "Tekrar Çek" buttons.
5. "Geçmiş (Yaşlı Modu)": Simple daily cards ("Bugün 3 Ölçüm Yapıldı — Ortalama 136 mg/dL") with large "Sesli Dinle" button on each card.
6. "Kullanıcı Profili (Yaşlı Modu)": Separate simple screen storing personal last glucose/meal/exercise summary, target range, 6-digit caregiver code, and "Yakınıma Durum Gönder" button.
7. "Ayarlar (Yaşlı Modu)" (MUST INCLUDE): Separate simple settings screen with only 4 big toggle rows: Sesli Okuma, Büyük Yazı, Hatırlatma Sesi, Mod Değiştir.
```

---

### Prompt 5 — Motor Kısıtlılık Modu (Fitts Yasası & WCAG 2.5.5 — >= 72dp & Ses Öncelikli)
```text
Design the "Motor Kısıtlılık Modu" screen set for "GlikoSes" in Turkish, strictly following Fitts's Law and WCAG 2.5.5 touch target ergonomics. Keep the same medical palette (#F8FAFC, #0F4C81), zero emojis, NO small sliders, NO swipe gestures. Every button must be >= 72dp tall with >= 20dp spacing. Voice input is the #1 effortless hands-free method so the user barely needs to touch the screen.

Create ALL 7 screens (do not skip "Yemek Kitabı", "Tabak Fotoğrafı", or "Ayarlar"):
1. "Ana Ekran (Motor Mod — Ses Odaklı)":
   - Uncluttered vertical stack with >= 20dp gaps:
   - Compact top card: "138 mg/dL - Normal" + >=72dp "SESLİ DİNLE" button.
   - CENTER HERO FOCUS: Extra-large >= 96dp circular/wide Voice Hub button: "DOKUN VE KONUŞ (Eller Serbest Kayıt)".
   - Secondary >= 72dp fallback row below: "Yedek Giriş / Yemek Kitabı / Tabak Fotoğrafı".
   - Bottom bar: 3 extra-wide >= 72dp tabs (Ana Sayfa, Sesli Giriş, Profil/Ayarlar).
2. "Sesli Giriş (Motor Mod Asistan)":
   - Do NOT crowd with keypad boxes! 90% of screen is hands-free Voice Assistant (waveform + transcribed speech + parsed chips) with just two giant >= 72dp well-spaced buttons ("ONAYLA" and "TEKRAR SÖYLE") and a bottom >= 72dp fallback button "Büyük Tuşlarla Gir".
3. "Yemek Kitabı (Motor Mod)" (MUST INCLUDE): Giant >= 72dp favorite Turkish meal cards with 20dp gaps ("Mercimek Çorbası — 22g KH", "1 Dilim Ekmek — 15g KH") for single-tap logging without typing.
4. "Tabak Fotoğrafı (Motor Mod)" (MUST INCLUDE): Auto-capture / voice-triggered camera frame (no tiny shutter button!) with giant >= 72dp "ONAYLA (45-55 g)" and "YENİDEN ÇEK" buttons separated by 20dp gap.
5. "Geçmiş (Motor Mod)": Card list with large >= 72dp "Sesli Dinle" buttons separated by wide 20dp margins.
6. "Kullanıcı Profili (Motor Mod)": Separate screen storing personal glucose/meal/exercise summary, 6-digit caregiver code, and single-tap >= 72dp mode switcher.
7. "Ayarlar (Motor Mod)" (MUST INCLUDE): Separate screen using giant full-width ON/OFF toggle cards (>= 72dp each, 20dp gap).
```

---

### Prompt 6 — Renk Körlüğü Modu (Okabe-Ito Paleti, Desen Kodlama & Ses Odaklı)
```text
Design the "Renk Körlüğü Modu" screen set for "GlikoSes" in Turkish, strictly using the Okabe-Ito (2008) colorblind-safe palette and WCAG 1.4.1 (NO red/green reliance!). Use pure #FFFFFF background, #0072B2 (Blue + Checkmark icon) for Normal/Safe, #E69F00 (Orange + Upward Triangle + dotted pattern) for High (>180), and #D55E00 (Vermilion + Warning Diamond + diagonal /// hatch pattern) for Low (<70). Zero emojis. Keep the EXACT same VOICE-FIRST hierarchy as Standart Mod.

Create ALL 8 screens (do not skip "Yemek Kitabı", "Tabak Fotoğrafı", or "Ayarlar"):
1. "Ana Ekran (Renk Körlüğü — Ses Odaklı)":
   - Compact top card: "138 mg/dL" with blue #0072B2 border + solid Checkmark icon + "HEDEF ARALIKTA" + "Sesli Dinle" button + minimal solid/dashed trend chart.
   - CENTER HERO FOCUS: Large circular acoustic microphone hub (#0072B2 with crisp white mic icon and soundwaves): "Konuşmak İçin Dokunun".
   - Bottom subtle fallback links: "Yazıyla Gir" | "Yemek Kitabı" | "Tabak Fotoğrafı".
2. "Sesli Giriş (Renk Körlüğü Asistan)":
   - Do NOT show a manual form! 90% Voice Assistant canvas (live waveform, speech bubble, 3 Okabe-Ito icon+color parsed pills, "Onayla ve Kaydet" + "Tekrar Söyle"), and one small bottom link: "Konuşamıyorsanız: Manuel Formu Aç".
3. "Yemek Kitabı (Renk Körlüğü)" (MUST INCLUDE): Clean Turkish food carb guide where carb impact levels use Okabe-Ito colors + geometric badges (Low/Medium/High GI icons) + "Sık Yediklerim" + "Yeni Yemek Ekle".
4. "Tabak Fotoğrafı (Renk Körlüğü)" (MUST INCLUDE): Clean camera viewfinder with Okabe-Ito #0072B2 framing guides and result card showing "45 - 55 g Karbonhidrat" with geometric Checkmark icon + "Sesle Onayla / Kaydet".
5. "Mini Renk Görme Testi": Clean Okabe-Ito contrast verification screen allowing user to select/test Deuteranopi, Protanopi, or Tritanopi profile.
6. "Geçmiş & Özet (Renk Körlüğü)": Log rows marked with geometric shape badges (Check = Normal, Up-Triangle = Yüksek, Diamond = Düşük) + "Özeti Sesli Dinle".
7. "Kullanıcı Profili (Renk Körlüğü)": Separate screen storing personal glucose/meal/exercise summary, active color vision profile (e.g., "Deuteranopi Profili Aktif"), and 6-digit caregiver pairing code.
8. "Ayarlar (Renk Körlüğü)" (MUST INCLUDE): Separate screen to switch Deuteranopi / Protanopi / Tritanopi palettes, toggle chart hatch patterns ("Grafiklerde Tarama Deseni"), voice speed, and switch modes.
```

---

### Prompt 7 — Görme Engelli Modu (Heinemann 2016 & TalkBack — OLED Siyah Ses Asistanı)
```text
Design the "Görme Engelli Modu" screen set for "GlikoSes" in Turkish, following Heinemann (2016) and TalkBack linear navigation principles. CRITICAL RULE: Do NOT crowd the screen with text cards or tables! Blind users interact by voice (volume-button hardware launch or single tap anywhere) and TalkBack. Zero emojis.

Create 4 minimalist OLED-black (#000000) screens:
1. "Ana Sesli Asistan Ekranı": 90% clean #000000 void. Only 3 elements:
   - Tiny subtle settings gear icon (#E2E8F0) in the top-right corner.
   - Center: A large, calm animated glowing amber-gold (#F59E0B) acoustic voice orb/waveform ("Sizi dinliyorum...").
   - Bottom: Single calm high-contrast caption line ("Örnek: Şekerim 145, 60 g yedim veya Mercimek çorbası kaç karbonhidrat?").
2. "Sesli Kamera Kadrajı (Tabak)": Full-screen camera preview with subtle amber framing reticle and a single clear bottom status bar ("Tabak ortalandı — Sesli onay bekleniyor").
3. "Sesli Onay / Özet / Yemek Kitabı Sorgusu (Butonsuz)": Minimalist OLED black screen with centered amber audio waveform animation and calm spoken prompt text ONLY ("145 mg/dL ve 60 g karbonhidrat kaydedilsin mi? — 'Evet' deyin veya ekrana çift dokunun"). NO visual Onayla/Tekrar Söyle buttons!
4. "Ayarlar & Kullanıcı Profili (Görme Engelli Modu)": Opened ONLY from the top-right gear icon (for caregiver/initial setup or TalkBack). Clean linear vertical list: Kullanıcı Profili & Son Ölçüm Özeti, 6 Haneli Yakın Eşleştirme Kodu, Sesli Asistan Hızı (Yavaş / Normal / Hızlı), Fiziksel Ses Tuşuyla Başlatma (Açık/Kapalı), Mod Değiştir (Acil Durum Çıkışı).
```

---

### Prompt 8 — Kontrolcü / Takipçi Paneli (Doktor & Hasta Yakını — Gerçek Zamanlı Firestore Takip)
```text
Design the "Kontrolcü / Takipçi Paneli" (Caregiver & Doctor Read-Only Dashboard) screen set for "GlikoSes" in Turkish. Clean, professional clinical UI (#F8FAFC background, #FFFFFF cards, #0F4C81 primary blue, #0D9488 normal, #D97706 high, #DC2626 low). Zero emojis, only crisp vector icons.

Create ALL 4 screens:
1. "Takipçi Eşleştirme (6 Haneli Kod Girişi)": Clean card asking for the patient's 6-digit Pairing Code ("482 915"), caregiver role selector (Hasta Yakını / Doktor), and "Canlı Takibi Başlat" button.
2. "Takipçi Ana Ekranı (Canlı Hasta Özeti)": Top banner showing paired patient ("Zeynep Kaya — Tip 1 Diyabet • Canlı Senkronize"). Hero card with latest glucose "138 mg/dL", "Hedef Aralıkta", 30-min AI prediction + %95 confidence band ("30 dk tahmin: 145 ± 15 mg/dL"), smooth 24h glucose chart, and latest logged meal/exercise summary. Clear read-only badge ("Salt Okunur Takip").
3. "Kritik Uyarılar & Zaman Çizelgesi": Chronological log of patient's glucose entries, meal carbs, exercise, and highlighted <70 mg/dL / >180 mg/dL risk alerts with timestamps.
4. "Klinik Raporlama & Dışa Aktarım": Summary statistics (Ortalama, Hedef Aralıkta Kalma % TIR, Hipo/Hiper sayısı) with clean "PDF Raporu İndir", "CSV Tablosu İndir", and "Bağlantıyı Kaldır" buttons.
```

