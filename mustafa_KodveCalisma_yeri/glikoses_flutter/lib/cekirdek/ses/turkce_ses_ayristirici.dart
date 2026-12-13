/// Türkçe doğal sesli ifadelerden glikoz, karbonhidrat, egzersiz, insülin
/// bilgilerini veya Yemek Kitabı sorgularını çıkaran ayrıştırıcı.
class SesAyristirmaSonucu {
  const SesAyristirmaSonucu({
    this.glikozMgDl,
    this.karbonhidratG = 0.0,
    this.egzersizDk = 0.0,
    this.egzersizYogunlugu = 'orta',
    this.insulinU = 0.0,
    this.yemekSorgusuMu = false,
    this.arananYemek = '',
    this.ozetIstegiMi = false,
  });

  final double? glikozMgDl;
  final double karbonhidratG;
  final double egzersizDk;
  final String egzersizYogunlugu;
  final double insulinU;
  final bool yemekSorgusuMu;
  final String arananYemek;
  final bool ozetIstegiMi;
}

class TurkceSesAyristirici {
  TurkceSesAyristirici._();

  /// Örnek girdiler:
  /// - "Şekerim 145, 60 gram karbonhidrat yedim, 20 dakika yürüdüm"
  /// - "Glikoz 138, 3 ünite insülin"
  /// - "Mercimek çorbası kaç karbonhidrat?"
  /// - "Bugünkü özetimi oku"
  static SesAyristirmaSonucu ayristir(String hamMetin) {
    final metin = hamMetin.toLowerCase().trim();
    if (metin.isEmpty) return const SesAyristirmaSonucu();

    if (metin.contains('özet') || metin.contains('ozet') || metin.contains('durumum')) {
      return const SesAyristirmaSonucu(ozetIstegiMi: true);
    }

    if (metin.contains('kaç karbonhidrat') || metin.contains('kac karbonhidrat')) {
      final temiz = metin
          .replaceAll('kaç karbonhidrat', '')
          .replaceAll('kac karbonhidrat', '')
          .replaceAll('?', '')
          .trim();
      return SesAyristirmaSonucu(yemekSorgusuMu: true, arananYemek: temiz);
    }

    double? glikoz;
    double cho = 0.0;
    double egzersiz = 0.0;
    double insulin = 0.0;
    var yogunluk = 'orta';

    final glikozEslesme = RegExp(
      r'(?:şekerim|sekerim|glikozum|glikoz|kan şekerim|ölçüm)\s*[:=]?\s*(\d+(?:[.,]\d+)?)',
    ).firstMatch(metin);
    if (glikozEslesme != null) {
      glikoz = double.tryParse(glikozEslesme.group(1)!.replaceAll(',', '.'));
    }

    final choEslesme = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:g|gr|gram)\s*(?:karbonhidrat|kh)?',
    ).firstMatch(metin);
    if (choEslesme != null) {
      cho = double.tryParse(choEslesme.group(1)!.replaceAll(',', '.')) ?? 0.0;
    }

    final egzersizEslesme = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:dk|dakika)\s*(?:yürüyüş|yuruyus|yürüdüm|yurudum|koşu|egzersiz|spor)?',
    ).firstMatch(metin);
    if (egzersizEslesme != null) {
      egzersiz = double.tryParse(egzersizEslesme.group(1)!.replaceAll(',', '.')) ?? 0.0;
    }

    if (metin.contains('koş') || metin.contains('yoğun') || metin.contains('yogun')) {
      yogunluk = 'yogun';
    } else if (metin.contains('hafif') || metin.contains('yavaş')) {
      yogunluk = 'hafif';
    }

    final insEslesme = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:u|ünite|unite)\s*(?:insülin|insulin)?',
    ).firstMatch(metin);
    if (insEslesme != null) {
      insulin = double.tryParse(insEslesme.group(1)!.replaceAll(',', '.')) ?? 0.0;
    }

    // Sadece tek sayı söylendiyse glikoz kabul et
    if (glikoz == null) {
      final ilkSayi = RegExp(r'\b(\d{2,3})\b').firstMatch(metin);
      if (ilkSayi != null) {
        final deger = double.tryParse(ilkSayi.group(1)!);
        if (deger != null && deger >= 35 && deger <= 500) {
          glikoz = deger;
        }
      }
    }

    return SesAyristirmaSonucu(
      glikozMgDl: glikoz,
      karbonhidratG: cho,
      egzersizDk: egzersiz,
      egzersizYogunlugu: yogunluk,
      insulinU: insulin,
    );
  }
}
