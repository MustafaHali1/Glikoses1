import 'erisebilirlik_modu.dart';

/// Kullanıcının kişisel bilgileri, hedef aralıkları, takipçi eşleştirme kodu
/// ve aktif erişilebilirlik tercihlerini tutan profil modeli.
class KullaniciProfili {
  const KullaniciProfili({
    required this.adSoyad,
    required this.diyabetTipi,
    required this.hedefAlt,
    required this.hedefUst,
    required this.eslestirmeKodu,
    required this.aktifMod,
    required this.renkProfili,
    this.sesHizi = 1.0,
    this.yaziOlcegi = 1.0,
    this.otomatikSesliOkuma = true,
    this.taramaDeseniAktif = true,
    this.sesTusuylaBaslat = true,
  });

  final String adSoyad;
  final String diyabetTipi;
  final double hedefAlt;
  final double hedefUst;

  /// Takipçi (doktor/yakın) cihazının canlı takip için gireceği 6 haneli kod.
  final String eslestirmeKodu;
  final ErisebilirlikModu aktifMod;
  final RenkKorluguProfili renkProfili;
  final double sesHizi;
  final double yaziOlcegi;
  final bool otomatikSesliOkuma;
  final bool taramaDeseniAktif;
  final bool sesTusuylaBaslat;

  static const KullaniciProfili varsayilan = KullaniciProfili(
    adSoyad: 'Zeynep Kaya',
    diyabetTipi: 'Tip 1 Diyabet',
    hedefAlt: 70.0,
    hedefUst: 180.0,
    eslestirmeKodu: '482915',
    aktifMod: ErisebilirlikModu.standart,
    renkProfili: RenkKorluguProfili.deuteranopi,
  );

  KullaniciProfili kopyala({
    String? adSoyad,
    String? diyabetTipi,
    double? hedefAlt,
    double? hedefUst,
    String? eslestirmeKodu,
    ErisebilirlikModu? aktifMod,
    RenkKorluguProfili? renkProfili,
    double? sesHizi,
    double? yaziOlcegi,
    bool? otomatikSesliOkuma,
    bool? taramaDeseniAktif,
    bool? sesTusuylaBaslat,
  }) {
    return KullaniciProfili(
      adSoyad: adSoyad ?? this.adSoyad,
      diyabetTipi: diyabetTipi ?? this.diyabetTipi,
      hedefAlt: hedefAlt ?? this.hedefAlt,
      hedefUst: hedefUst ?? this.hedefUst,
      eslestirmeKodu: eslestirmeKodu ?? this.eslestirmeKodu,
      aktifMod: aktifMod ?? this.aktifMod,
      renkProfili: renkProfili ?? this.renkProfili,
      sesHizi: sesHizi ?? this.sesHizi,
      yaziOlcegi: yaziOlcegi ?? this.yaziOlcegi,
      otomatikSesliOkuma: otomatikSesliOkuma ?? this.otomatikSesliOkuma,
      taramaDeseniAktif: taramaDeseniAktif ?? this.taramaDeseniAktif,
      sesTusuylaBaslat: sesTusuylaBaslat ?? this.sesTusuylaBaslat,
    );
  }
}
