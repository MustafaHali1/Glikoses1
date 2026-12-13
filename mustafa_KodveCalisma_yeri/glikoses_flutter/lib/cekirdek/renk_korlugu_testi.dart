import 'package:flutter/material.dart';

import '../../modeller/erisebilirlik_modu.dart';

/// Tek bir koni-kontrast / karışım ekseni (confusion line) test plakası.
class RenkTestPlakasi {
  const RenkTestPlakasi({
    required this.id,
    required this.hedefEksen,
    required this.soruMetni,
    required this.zeminRengi,
    required this.sekilRengi,
    required this.dogruSecenek,
    required this.secenekler,
  });

  final int id;

  /// 'protan', 'deutan' veya 'tritan' koni test ekseni.
  final String hedefEksen;
  final String soruMetni;

  /// Iso-luminant (eşit parlaklıklı) zemin ve figür renkleri.
  final Color zeminRengi;
  final Color sekilRengi;
  final String dogruSecenek;
  final List<String> secenekler;
}

/// Kullanıcının renk testinden çıkan puanlanmış profil sonucu.
class RenkTestSonucu {
  const RenkTestSonucu({
    required this.belirlenenProfil,
    required this.protanHata,
    required this.deutanHata,
    required this.tritanHata,
    required this.aciklama,
  });

  final RenkKorluguProfili belirlenenProfil;
  final int protanHata;
  final int deutanHata;
  final int tritanHata;
  final String aciklama;
}

/// Koni-Kontrast ve CIE Karışım Ekseni (Confusion Line) ilkelerine göre
/// 6 plakalık backend renk körlüğü profil tespit motoru.
///
/// NOT: Tıbbi tanı koymaz; yalnızca kullanıcının arayüz renk ve tarama deseni
/// uyumunu otomatik belirlemek için kullanılır.
class RenkKorluguTestMotoru {
  RenkKorluguTestMotoru._();

  /// 2 Protan (L-koni), 2 Deutan (M-koni) ve 2 Tritan (S-koni) ekseni plakası.
  static const List<RenkTestPlakasi> plakalar = [
    RenkTestPlakasi(
      id: 1,
      hedefEksen: 'deutan',
      soruMetni: 'Dairenin içindeki sayıyı net görebiliyor musunuz?',
      zeminRengi: Color(0xFF7B8E68),
      sekilRengi: Color(0xFFB5725C),
      dogruSecenek: '74',
      secenekler: ['74', '21', 'Ayırt Edemiyorum'],
    ),
    RenkTestPlakasi(
      id: 2,
      hedefEksen: 'protan',
      soruMetni: 'Kırmızı-koyu yeşil eksenindeki sayıyı seçiniz.',
      zeminRengi: Color(0xFF5D7A6E),
      sekilRengi: Color(0xFFA25A5A),
      dogruSecenek: '12',
      secenekler: ['12', '8', 'Ayırt Edemiyorum'],
    ),
    RenkTestPlakasi(
      id: 3,
      hedefEksen: 'deutan',
      soruMetni: 'İkinci yeşil-zayıflığı kontrol plakasındaki sayı nedir?',
      zeminRengi: Color(0xFF8C825E),
      sekilRengi: Color(0xFF6B9170),
      dogruSecenek: '29',
      secenekler: ['29', '70', 'Ayırt Edemiyorum'],
    ),
    RenkTestPlakasi(
      id: 4,
      hedefEksen: 'protan',
      soruMetni: 'İkinci kırmızı-zayıflığı kontrol plakasındaki sayı nedir?',
      zeminRengi: Color(0xFF4F5D57),
      sekilRengi: Color(0xFF8C4646),
      dogruSecenek: '45',
      secenekler: ['45', '5', 'Ayırt Edemiyorum'],
    ),
    RenkTestPlakasi(
      id: 5,
      hedefEksen: 'tritan',
      soruMetni: 'Mavi-sarı eksenindeki sayıyı seçiniz.',
      zeminRengi: Color(0xFF6D839E),
      sekilRengi: Color(0xFF898B63),
      dogruSecenek: '56',
      secenekler: ['56', '38', 'Ayırt Edemiyorum'],
    ),
    RenkTestPlakasi(
      id: 6,
      hedefEksen: 'tritan',
      soruMetni: 'Son mavi-mor kontrol plakasındaki sayı nedir?',
      zeminRengi: Color(0xFF687A9E),
      sekilRengi: Color(0xFF857099),
      dogruSecenek: '93',
      secenekler: ['93', '15', 'Ayırt Edemiyorum'],
    ),
  ];

  /// Verilen yanıt haritasına (`plakaId -> secilenMetin`) göre koni hata
  /// skorlarını hesaplar ve en uygun arayüz renk profilini döndürür.
  static RenkTestSonucu degerlendir(Map<int, String> yanitlar) {
    var protanHata = 0;
    var deutanHata = 0;
    var tritanHata = 0;

    for (final plaka in plakalar) {
      final yanit = yanitlar[plaka.id];
      final dogruMu = yanit == plaka.dogruSecenek;
      if (!dogruMu) {
        switch (plaka.hedefEksen) {
          case 'protan':
            protanHata++;
          case 'deutan':
            deutanHata++;
          case 'tritan':
            tritanHata++;
        }
      }
    }

    if (protanHata == 0 && deutanHata == 0 && tritanHata == 0) {
      return const RenkTestSonucu(
        belirlenenProfil: RenkKorluguProfili.normal,
        protanHata: 0,
        deutanHata: 0,
        tritanHata: 0,
        aciklama:
            'Tüm renk eksenleri net ayırt edildi. Güvenlik için Okabe-Ito destekli standart profil uygulanabilir.',
      );
    }

    if (tritanHata >= protanHata && tritanHata >= deutanHata && tritanHata > 0) {
      return RenkTestSonucu(
        belirlenenProfil: RenkKorluguProfili.tritanopi,
        protanHata: protanHata,
        deutanHata: deutanHata,
        tritanHata: tritanHata,
        aciklama:
            'Mavi-sarı ekseninde zorluk saptandı. Sizin için Tritanopi uyumlu Vermilion/Mavimsi-Yeşil paleti ve tarama desenleri aktif edildi.',
      );
    }

    if (protanHata > deutanHata) {
      return RenkTestSonucu(
        belirlenenProfil: RenkKorluguProfili.protanopi,
        protanHata: protanHata,
        deutanHata: deutanHata,
        tritanHata: tritanHata,
        aciklama:
            'Kırmızı ekseninde zorluk saptandı. Sizin için Protanopi uyumlu yüksek kontrastlı Okabe-Ito Mavi/Turuncu paleti ve şekil kodlaması aktif edildi.',
      );
    }

    return RenkTestSonucu(
      belirlenenProfil: RenkKorluguProfili.deuteranopi,
      protanHata: protanHata,
      deutanHata: deutanHata,
      tritanHata: tritanHata,
      aciklama:
          'Yeşil ekseninde zorluk saptandı. Sizin için Deuteranopi uyumlu Okabe-Ito Mavi/Turuncu/Vermilion paleti ve tarama desenleri aktif edildi.',
    );
  }
}
