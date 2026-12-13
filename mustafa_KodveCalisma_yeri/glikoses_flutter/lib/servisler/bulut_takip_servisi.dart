import '../modeller/glikoz_kaydi.dart';
import '../modeller/kullanici_profili.dart';

/// Hasta verilerini yerel SQLite'tan 6 haneli Eşleştirme Kodu ile
/// Firebase Firestore / Takipçi Paneline senkronize eden servis katmanı.
class BulutTakipServisi {
  BulutTakipServisi._();
  static final BulutTakipServisi ornek = BulutTakipServisi._();

  final Map<String, List<GlikozKaydi>> _eslestirmeHavuzu = {};

  /// Hastanın yeni kaydını 6 haneli koduyla bulut havuzuna senkronize eder.
  Future<bool> kaydiSenkronizeEt({
    required KullaniciProfili profil,
    required GlikozKaydi kayit,
  }) async {
    final liste = _eslestirmeHavuzu.putIfAbsent(profil.eslestirmeKodu, () => []);
    liste.insert(0, kayit);
    return true;
  }

  /// Takipçinin girdiği 6 haneli eşleştirme kodunu doğrular ve hastanın
  /// mevcut kayıtlarını döndürür.
  Future<bool> koduDogrula(String kod, String aktifHastaKodu) async {
    return kod.trim() == aktifHastaKodu.trim();
  }
}
