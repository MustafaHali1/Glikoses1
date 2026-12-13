/// GlikoSes uygulamasında desteklenen erişilebilirlik modları ve renk görme profilleri.
///
/// Her mod, ilgili bilimsel erişilebilirlik standardına göre arayüz
/// hiyerarşisini, kontrast oranını, hedef boyutlarını ve renk paletini uyarlar.
enum ErisebilirlikModu {
  /// Temel referans klinik arayüz (WCAG 2.2 AA).
  standart(
    kod: 'standart',
    baslik: 'Standart Mod',
    altBaslik: 'Sade klinik arayüz ve ses öncelikli akış',
  ),

  /// Görme keskinliği düşük kullanıcılar için yüksek kontrast (WCAG 2.2 AAA, >= 7:1).
  azGoren(
    kod: 'az_goren',
    baslik: 'Az Gören Modu',
    altBaslik: 'Yüksek kontrast koyu tema ve büyük kalın tipografi',
  ),

  /// El titremesi ve hareket kısıtlılığı için Fitts Yasası ergonomisi (>= 88dp).
  motorKisitlilik(
    kod: 'motor_kisitlilik',
    baslik: 'Motor Kısıtlılık Modu',
    altBaslik: 'Dev dokunma blokları, eller serbest ses ve geniş boşluklar',
  ),

  /// Kırmızı/yeşil bağımlılığı olmayan Okabe-Ito (2008) paleti ve geometrik desenler.
  renkKorlugu(
    kod: 'renk_korlugu',
    baslik: 'Renk Körlüğü Modu',
    altBaslik: 'Okabe-Ito renk paleti, şekil ve tarama deseni kodlaması',
  ),

  /// Görme engelli kullanıcılar için TalkBack uyumlu OLED siyah ses asistanı.
  gormeEngelli(
    kod: 'gorme_engelli',
    baslik: 'Görme Engelli Modu',
    altBaslik: 'Tam ekran sesli asistan ve dokunmatik ses onayı',
  );

  const ErisebilirlikModu({
    required this.kod,
    required this.baslik,
    required this.altBaslik,
  });

  /// Veritabanında ve tercihlerde saklanan benzersiz mod anahtarı.
  final String kod;

  /// Kullanıcıya gösterilen Türkçe mod adı.
  final String baslik;

  /// Mod seçimi ekranında gösterilen kısa açıklama.
  final String altBaslik;

  /// Veritabanından okunan metin kodundan [ErisebilirlikModu] döndürür.
  static ErisebilirlikModu koddanBul(String? kod) {
    for (final mod in values) {
      if (mod.kod == kod) return mod;
    }
    return ErisebilirlikModu.standart;
  }
}

/// Renk Körlüğü Modu içinde backend testiyle belirlenen koni zayıflığı profili.
enum RenkKorluguProfili {
  normal(kod: 'normal', baslik: 'Normal Renk Görüşü'),
  deuteranopi(kod: 'deuteranopi', baslik: 'Deuteranopi (Yeşil Zayıflığı)'),
  protanopi(kod: 'protanopi', baslik: 'Protanopi (Kırmızı Zayıflığı)'),
  tritanopi(kod: 'tritanopi', baslik: 'Tritanopi (Mavi-Sarı Zayıflığı)');

  const RenkKorluguProfili({
    required this.kod,
    required this.baslik,
  });

  final String kod;
  final String baslik;

  /// Veritabanından okunan metin kodundan [RenkKorluguProfili] döndürür.
  static RenkKorluguProfili koddanBul(String? kod) {
    for (final profil in values) {
      if (profil.kod == kod) return profil;
    }
    return RenkKorluguProfili.deuteranopi;
  }
}
