/// Kullanıcının girdiği bir glikoz, öğün, egzersiz ve isteğe bağlı insülin kaydı.
///
/// Tüm kayıtlar önce yerel SQLite veritabanına yazılır; internet olduğunda
/// 6 haneli eşleştirme kodu üzerinden buluta (takipçi paneline) senkronize edilir.
class GlikozKaydi {
  const GlikozKaydi({
    this.id,
    required this.tarihIso,
    required this.glikozMgDl,
    required this.karbonhidratG,
    required this.egzersizDk,
    required this.egzersizYogunlugu,
    required this.insulinU,
    required this.tahmin30Dk,
    required this.altSinir95,
    required this.ustSinir95,
    required this.durumEtiketi,
    required this.girisYontemi,
    this.notMetni = '',
    this.bulutSenkronMu = false,
  });

  final int? id;
  final String tarihIso;
  final double glikozMgDl;
  final double karbonhidratG;
  final double egzersizDk;
  final String egzersizYogunlugu;
  final double insulinU;
  final double tahmin30Dk;
  final double altSinir95;
  final double ustSinir95;
  final String durumEtiketi;

  /// 'ses', 'manuel', 'tabak_foto', 'yemek_kitabi'
  final String girisYontemi;
  final String notMetni;
  final bool bulutSenkronMu;

  /// SQLite satırından [GlikozKaydi] nesnesi oluşturur.
  factory GlikozKaydi.haritadan(Map<String, Object?> map) {
    return GlikozKaydi(
      id: map['id'] as int?,
      tarihIso: map['tarih_iso'] as String,
      glikozMgDl: (map['glikoz_mg_dl'] as num).toDouble(),
      karbonhidratG: (map['karbonhidrat_g'] as num).toDouble(),
      egzersizDk: (map['egzersiz_dk'] as num).toDouble(),
      egzersizYogunlugu: (map['egzersiz_yogunlugu'] as String?) ?? 'orta',
      insulinU: (map['insulin_u'] as num).toDouble(),
      tahmin30Dk: (map['tahmin_30dk'] as num).toDouble(),
      altSinir95: (map['alt_sinir_95'] as num).toDouble(),
      ustSinir95: (map['ust_sinir_95'] as num).toDouble(),
      durumEtiketi: map['durum_etiketi'] as String,
      girisYontemi: (map['giris_yontemi'] as String?) ?? 'ses',
      notMetni: (map['not_metni'] as String?) ?? '',
      bulutSenkronMu: (map['bulut_senkron'] as int? ?? 0) == 1,
    );
  }

  /// SQLite'a yazılacak sütun haritasını döndürür.
  Map<String, Object?> haritaya() {
    return {
      if (id != null) 'id': id,
      'tarih_iso': tarihIso,
      'glikoz_mg_dl': glikozMgDl,
      'karbonhidrat_g': karbonhidratG,
      'egzersiz_dk': egzersizDk,
      'egzersiz_yogunlugu': egzersizYogunlugu,
      'insulin_u': insulinU,
      'tahmin_30dk': tahmin30Dk,
      'alt_sinir_95': altSinir95,
      'ust_sinir_95': ustSinir95,
      'durum_etiketi': durumEtiketi,
      'giris_yontemi': girisYontemi,
      'not_metni': notMetni,
      'bulut_senkron': bulutSenkronMu ? 1 : 0,
    };
  }
}
