import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../modeller/glikoz_kaydi.dart';
import '../modeller/kullanici_profili.dart';

/// Hasta verilerini yerel SQLite'tan 6 haneli Eşleştirme Kodu ile
/// Firebase Cloud Firestore (`hastalar/{eslestirmeKodu}/olcumler`) üzerine
/// gerçek zamanlı senkronize eden servis katmanı.
class BulutTakipServisi {
  BulutTakipServisi._();
  static final BulutTakipServisi ornek = BulutTakipServisi._();

  final Map<String, List<GlikozKaydi>> _yedekHavuz = {};

  bool get _firebaseHazirMi => Firebase.apps.isNotEmpty;

  /// Hastanın profil özetini ve yeni glikoz kaydını 6 haneli koduyla Firestore'a yazar.
  Future<bool> kaydiSenkronizeEt({
    required KullaniciProfili profil,
    required GlikozKaydi kayit,
  }) async {
    final kod = profil.eslestirmeKodu.trim();
    _yedekHavuz.putIfAbsent(kod, () => []).insert(0, kayit);

    if (!_firebaseHazirMi) return true;

    try {
      final db = FirebaseFirestore.instance;
      final hastaRef = db.collection('hastalar').doc(kod);
      await hastaRef.set({
        'adSoyad': profil.adSoyad,
        'diyabetTipi': profil.diyabetTipi,
        'hedefAlt': profil.hedefAlt,
        'hedefUst': profil.hedefUst,
        'sonGuncelleme': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      await hastaRef.collection('olcumler').add(kayit.haritaya());
      return true;
    } catch (_) {
      // İnternet yoksa uygulama yerel SQLite ile çalışmaya kesintisiz devam eder.
      return false;
    }
  }

  /// Takipçinin girdiği 6 haneli eşleştirme kodunu Firestore veya yerel profilden doğrular.
  Future<bool> koduDogrula(String kod, String aktifHastaKodu) async {
    final temizKod = kod.trim();
    if (temizKod == aktifHastaKodu.trim()) return true;
    if (!_firebaseHazirMi || !RegExp(r'^\d{6}$').hasMatch(temizKod)) {
      return false;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('hastalar')
          .doc(temizKod)
          .get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  /// Takipçi ekranı için belirli bir 6 haneli koda ait canlı ölçüm akışını döndürür.
  Stream<List<GlikozKaydi>> canliOlcumAkisi(String eslestirmeKodu) {
    final temizKod = eslestirmeKodu.trim();
    if (!_firebaseHazirMi) {
      return Stream.value(_yedekHavuz[temizKod] ?? const []);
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
