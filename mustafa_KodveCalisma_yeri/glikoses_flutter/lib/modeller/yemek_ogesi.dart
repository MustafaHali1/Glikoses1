/// Yemek Kitabı (Karbonhidrat Rehberi) tablosundaki tek bir öğün veya besin kaydı.
class YemekOgesi {
  const YemekOgesi({
    this.id,
    required this.ad,
    required this.porsiyon,
    required this.karbonhidratG,
    required this.glisemikEtki,
    this.sikYenenMi = false,
  });

  final int? id;
  final String ad;
  final String porsiyon;
  final double karbonhidratG;

  /// 'dusuk', 'orta', 'yuksek'
  final String glisemikEtki;
  final bool sikYenenMi;

  factory YemekOgesi.haritadan(Map<String, Object?> map) {
    return YemekOgesi(
      id: map['id'] as int?,
      ad: map['ad'] as String,
      porsiyon: map['porsiyon'] as String,
      karbonhidratG: (map['karbonhidrat_g'] as num).toDouble(),
      glisemikEtki: (map['glisemik_etki'] as String?) ?? 'orta',
      sikYenenMi: (map['sik_yenen'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> haritaya() {
    return {
      if (id != null) 'id': id,
      'ad': ad,
      'porsiyon': porsiyon,
      'karbonhidrat_g': karbonhidratG,
      'glisemik_etki': glisemikEtki,
      'sik_yenen': sikYenenMi ? 1 : 0,
    };
  }
}
