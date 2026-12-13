import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../modeller/glikoz_kaydi.dart';
import '../modeller/kullanici_profili.dart';

/// Takipçi ekranında gösterilecek, yalnızca Firestore'dan okunan hasta başlık bilgisi.
class TakipEdilenHastaOzeti {
  const TakipEdilenHastaOzeti({
    required this.eslestirmeKodu,
    required this.adSoyad,
    required this.diyabetTipi,
    required this.hedefAlt,
    required this.hedefUst,
  });

  final String eslestirmeKodu;
  final String adSoyad;
  final String diyabetTipi;
  final double hedefAlt;
  final double hedefUst;
}

/// Hasta verilerini yerel SQLite'tan hastaya özel benzersiz 6 haneli Eşleştirme
/// Kodu ile Firebase Cloud Firestore (`hastalar/{eslestirmeKodu}/olcumler`)
/// üzerine gerçek zamanlı senkronize eden servis katmanı.
class BulutTakipServisi {
  BulutTakipServisi._();
  static final BulutTakipServisi ornek = BulutTakipServisi._();

  final Map<String, TakipEdilenHastaOzeti> _yerelHastaHavuzu = {};
  final Map<String, List<GlikozKaydi>> _yerelOlcumHavuzu = {};

  bool get _firebaseHazirMi => Firebase.apps.isNotEmpty;

  /// Hasta profilini kendi benzersiz 6 haneli koduyla Firestore'a kaydeder.
  Future<bool> profiliSenkronizeEt(KullaniciProfili profil) async {
    final kod = profil.eslestirmeKodu.trim();
    _yerelHastaHavuzu[kod] = TakipEdilenHastaOzeti(
      eslestirmeKodu: kod,
      adSoyad: profil.adSoyad,
      diyabetTipi: profil.diyabetTipi,
      hedefAlt: profil.hedefAlt,
      hedefUst: profil.hedefUst,
    );

    if (!_firebaseHazirMi) return true;
    try {
      await FirebaseFirestore.instance.collection('hastalar').doc(kod).set({
        'adSoyad': profil.adSoyad,
        'diyabetTipi': profil.diyabetTipi,
        'hedefAlt': profil.hedefAlt,
        'hedefUst': profil.hedefUst,
        'sonGuncelleme': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Hastanın profil özetini ve yeni glikoz kaydını kendi benzersiz koduyla Firestore'a yazar.
  Future<bool> kaydiSenkronizeEt({
    required KullaniciProfili profil,
    required GlikozKaydi kayit,
  }) async {
    final kod = profil.eslestirmeKodu.trim();
    _yerelOlcumHavuzu.putIfAbsent(kod, () => []).insert(0, kayit);
    await profiliSenkronizeEt(profil);

    if (!_firebaseHazirMi) return true;
    try {
      await FirebaseFirestore.instance
          .collection('hastalar')
          .doc(kod)
          .collection('olcumler')
          .add(kayit.bulutHaritasina());
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Takipçinin girdiği 6 haneli kodu Firestore'dan doğrular ve varsa hastanın
  /// özet bilgisini döndürür (kod yoksa null döner; başka hastanın verisi sızmaz).
  Future<TakipEdilenHastaOzeti?> hastaProfiliniGetir(String kod) async {
    final temizKod = kod.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(temizKod)) return null;

    if (_firebaseHazirMi) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('hastalar')
            .doc(temizKod)
            .get();
        if (doc.exists && doc.data() != null) {
          final d = doc.data()!;
          return TakipEdilenHastaOzeti(
            eslestirmeKodu: temizKod,
            adSoyad: (d['adSoyad'] as String?) ?? 'Hasta #$temizKod',
            diyabetTipi: (d['diyabetTipi'] as String?) ?? 'Diyabet',
            hedefAlt: (d['hedefAlt'] as num?)?.toDouble() ?? 70.0,
            hedefUst: (d['hedefUst'] as num?)?.toDouble() ?? 180.0,
          );
        }
      } catch (_) {
        // Ağ hatasında yerel havuzu kontrol et
      }
    }
    return _yerelHastaHavuzu[temizKod];
  }

  /// Takipçi ekranı için yalnızca verilen 6 haneli koda ait canlı ölçüm akışını döndürür.
  Stream<List<GlikozKaydi>> canliOlcumAkisi(String eslestirmeKodu) {
    final temizKod = eslestirmeKodu.trim();
    if (!_firebaseHazirMi) {
      return Stream.value(_yerelOlcumHavuzu[temizKod] ?? const []);
    }
    return FirebaseFirestore.instance
        .collection('hastalar')
        .doc(temizKod)
        .collection('olcumler')
        .orderBy('tarih_iso', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map((d) => GlikozKaydi.haritadan(d.data())).toList());
  }
}
