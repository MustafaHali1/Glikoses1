import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../modeller/glikoz_kaydi.dart';
import '../modeller/kullanici_profili.dart';
import '../veritabani/veritabani_yardimcisi.dart';

/// Hastayı 6 haneli kod ile takip eden yakın/doktor kaydı.
class TakipciBilgisi {
  const TakipciBilgisi({
    required this.takipciId,
    required this.adSoyad,
    required this.rol,
    required this.aktif,
    required this.sonErisim,
    required this.olusturmaTarihi,
  });

  final String takipciId;
  final String adSoyad;
  final String rol;
  final bool aktif;
  final String sonErisim;
  final String olusturmaTarihi;

  factory TakipciBilgisi.haritadan(String id, Map<String, dynamic> d) {
    return TakipciBilgisi(
      takipciId: id,
      adSoyad: (d['adSoyad'] as String?) ?? 'Takipçi',
      rol: (d['rol'] as String?) ?? 'Yakın',
      aktif: (d['aktif'] as bool?) ?? true,
      sonErisim: (d['sonErisim'] as String?) ?? '',
      olusturmaTarihi: (d['olusturmaTarihi'] as String?) ?? '',
    );
  }
}

/// Hastadan takipçiye giden canlı kritik/ani değişim veya durum bildirimi.
class BulutBildirimKaydi {
  const BulutBildirimKaydi({
    required this.id,
    required this.tip,
    required this.baslik,
    required this.mesaj,
    required this.seker,
    required this.tahmin30Dk,
    required this.degisimHizi,
    required this.otomatikMi,
    required this.okunduMu,
    required this.olusturmaTarihi,
  });

  final String id;
  final String tip;
  final String baslik;
  final String mesaj;
  final double seker;
  final double tahmin30Dk;
  final double degisimHizi;
  final bool otomatikMi;
  final bool okunduMu;
  final String olusturmaTarihi;

  factory BulutBildirimKaydi.haritadan(String id, Map<String, dynamic> d) {
    return BulutBildirimKaydi(
      id: id,
      tip: (d['tip'] as String?) ?? 'manuel_bilgi',
      baslik: (d['baslik'] as String?) ?? 'GlikoSes Bildirimi',
      mesaj: (d['mesaj'] as String?) ?? '',
      seker: (d['seker'] as num?)?.toDouble() ?? 100.0,
      tahmin30Dk: (d['tahmin30Dk'] as num?)?.toDouble() ?? 100.0,
      degisimHizi: (d['degisimHizi'] as num?)?.toDouble() ?? 0.0,
      otomatikMi: (d['otomatikMi'] as bool?) ?? false,
      okunduMu: (d['okunduMu'] as bool?) ?? false,
      olusturmaTarihi: (d['olusturmaTarihi'] as String?) ?? '',
    );
  }
}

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
  final Map<String, List<TakipciBilgisi>> _yerelTakipciHavuzu = {};
  final Map<String, List<BulutBildirimKaydi>> _yerelBildirimHavuzu = {};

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

  /// Takipçi 6 haneli kod ile bağlandığında kendi kaydını oluşturur/günceller.
  Future<void> takipciKaydet({
    required String eslestirmeKodu,
    required String takipciId,
    required String adSoyad,
    required String rol,
  }) async {
    final temizKod = eslestirmeKodu.trim();
    final simdi = DateTime.now().toIso8601String();
    final bilgi = TakipciBilgisi(
      takipciId: takipciId,
      adSoyad: adSoyad.trim().isEmpty ? 'Yakın' : adSoyad.trim(),
      rol: rol.trim().isEmpty ? 'Yakın' : rol.trim(),
      aktif: true,
      sonErisim: simdi,
      olusturmaTarihi: simdi,
    );
    final liste = _yerelTakipciHavuzu.putIfAbsent(temizKod, () => []);
    liste.removeWhere((t) => t.takipciId == takipciId);
    liste.insert(0, bilgi);

    if (!_firebaseHazirMi) return;
    try {
      await FirebaseFirestore.instance
          .collection('hastalar')
          .doc(temizKod)
          .collection('takipciler')
          .doc(takipciId)
          .set({
        'adSoyad': bilgi.adSoyad,
        'rol': bilgi.rol,
        'aktif': true,
        'sonErisim': simdi,
        'olusturmaTarihi': simdi,
      }, SetOptions(merge: true));
    } catch (_) {
      // Çevrimdışıyken yerel havuzda tutulur.
    }
  }

  /// Hastayı takip eden aktif takipçilerin listesini döndürür.
  Future<List<TakipciBilgisi>> aktifTakipcileriGetir(
    String eslestirmeKodu,
  ) async {
    final temizKod = eslestirmeKodu.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(temizKod)) return const [];

    if (_firebaseHazirMi) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('hastalar')
            .doc(temizKod)
            .collection('takipciler')
            .where('aktif', isEqualTo: true)
            .get();
        return snap.docs
            .map((d) => TakipciBilgisi.haritadan(d.id, d.data()))
            .toList();
      } catch (_) {}
    }
    return (_yerelTakipciHavuzu[temizKod] ?? const [])
        .where((t) => t.aktif)
        .toList();
  }

  /// Hastanın profil ekranında takipçileri canlı izlemesi için akış sağlar.
  Stream<List<TakipciBilgisi>> aktifTakipcilerAkisi(String eslestirmeKodu) {
    final temizKod = eslestirmeKodu.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(temizKod) || !_firebaseHazirMi) {
      return Stream.value(
        (_yerelTakipciHavuzu[temizKod] ?? const [])
            .where((t) => t.aktif)
            .toList(),
      );
    }
    return FirebaseFirestore.instance
        .collection('hastalar')
        .doc(temizKod)
        .collection('takipciler')
        .where('aktif', isEqualTo: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TakipciBilgisi.haritadan(d.id, d.data()))
              .toList(),
        );
  }

  /// Hasta seçtiği takipçinin erişimini iptal eder (`aktif: false`).
  Future<bool> takipciErisiminiKaldir({
    required String eslestirmeKodu,
    required String takipciId,
  }) async {
    final temizKod = eslestirmeKodu.trim();
    final liste = _yerelTakipciHavuzu[temizKod];
    if (liste != null) {
      final idx = liste.indexWhere((t) => t.takipciId == takipciId);
      if (idx != -1) {
        final eski = liste[idx];
        liste[idx] = TakipciBilgisi(
          takipciId: eski.takipciId,
          adSoyad: eski.adSoyad,
          rol: eski.rol,
          aktif: false,
          sonErisim: DateTime.now().toIso8601String(),
          olusturmaTarihi: eski.olusturmaTarihi,
        );
      }
    }
    if (!_firebaseHazirMi) return true;
    try {
      await FirebaseFirestore.instance
          .collection('hastalar')
          .doc(temizKod)
          .collection('takipciler')
          .doc(takipciId)
          .update({'aktif': false, 'sonErisim': DateTime.now().toIso8601String()});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Takipçi panelinin erişiminin hâlâ aktif olup olmadığını canlı dinler.
  Stream<bool> takipciAktifMiAkisi(String eslestirmeKodu, String takipciId) {
    final temizKod = eslestirmeKodu.trim();
    if (!_firebaseHazirMi) {
      final liste = _yerelTakipciHavuzu[temizKod] ?? const [];
      final kayit = liste.where((t) => t.takipciId == takipciId);
      return Stream.value(kayit.isEmpty ? true : kayit.first.aktif);
    }
    return FirebaseFirestore.instance
        .collection('hastalar')
        .doc(temizKod)
        .collection('takipciler')
        .doc(takipciId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return true;
      return (doc.data()?['aktif'] as bool?) ?? true;
    });
  }

  /// Takipçiye kritik/ani değişim veya manuel durum bildirimi gönderir.
  ///
  /// İnternet yoksa SQLite `bekleyen_bildirimler` kuyruğuna eklenir.
  Future<bool> bildirimGonder({
    required String eslestirmeKodu,
    required String tip,
    required String baslik,
    required String mesaj,
    required double seker,
    required double tahmin30Dk,
    double degisimHizi = 0.0,
    bool otomatikMi = true,
  }) async {
    final temizKod = eslestirmeKodu.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(temizKod)) return false;

    final simdi = DateTime.now().toIso8601String();
    final payload = <String, dynamic>{
      'tip': tip,
      'baslik': baslik,
      'mesaj': mesaj,
      'seker': seker.clamp(30.0, 600.0),
      'tahmin30Dk': tahmin30Dk.clamp(30.0, 600.0),
      'degisimHizi': degisimHizi.clamp(-30.0, 30.0),
      'otomatikMi': otomatikMi,
      'okunduMu': false,
      'olusturmaTarihi': simdi,
    };

    _yerelBildirimHavuzu.putIfAbsent(temizKod, () => []).insert(
          0,
          BulutBildirimKaydi.haritadan(
            'yerel_${DateTime.now().millisecondsSinceEpoch}',
            payload,
          ),
        );

    if (!_firebaseHazirMi) {
      await VeritabaniYardimcisi.ornek.bekleyenBildirimEkle(
        eslestirmeKodu: temizKod,
        payload: payload,
      );
      return false;
    }

    try {
      await FirebaseFirestore.instance
          .collection('hastalar')
          .doc(temizKod)
          .collection('bildirimler')
          .add(payload);
      return true;
    } catch (_) {
      await VeritabaniYardimcisi.ornek.bekleyenBildirimEkle(
        eslestirmeKodu: temizKod,
        payload: payload,
      );
      return false;
    }
  }

  /// Çevrimdışıyken kuyrukta biriken bildirimleri Firestore'a aktarır.
  Future<void> bekleyenBildirimleriSenkronizeEt() async {
    if (!_firebaseHazirMi) return;
    final bekleyenler =
        await VeritabaniYardimcisi.ornek.bekleyenBildirimleriGetir();
    for (final b in bekleyenler) {
      try {
        final kod = (b['eslestirme_kodu'] as String?) ?? '';
        final payload =
            jsonDecode(b['payload_json'] as String) as Map<String, dynamic>;
        await FirebaseFirestore.instance
            .collection('hastalar')
            .doc(kod)
            .collection('bildirimler')
            .add(payload);
        await VeritabaniYardimcisi.ornek
            .bekleyenBildirimIsaretle(b['id'] as int);
      } catch (_) {
        // Ağ hâlâ yoksa sonraki senkronizasyona bırak.
        break;
      }
    }
  }

  /// Takipçi panelinde canlı kritik/durum bildirimlerini dinler.
  Stream<List<BulutBildirimKaydi>> canliBildirimlerAkisi(
    String eslestirmeKodu,
  ) {
    final temizKod = eslestirmeKodu.trim();
    if (!_firebaseHazirMi) {
      return Stream.value(_yerelBildirimHavuzu[temizKod] ?? const []);
    }
    return FirebaseFirestore.instance
        .collection('hastalar')
        .doc(temizKod)
        .collection('bildirimler')
        .orderBy('olusturmaTarihi', descending: true)
        .limit(10)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => BulutBildirimKaydi.haritadan(d.id, d.data()))
              .toList(),
        );
  }

  /// Takipçi acil bildirimi gördüğünde `okunduMu: true` olarak işaretler.
  Future<void> bildirimiOkunduIsaretle({
    required String eslestirmeKodu,
    required String bildirimId,
  }) async {
    final temizKod = eslestirmeKodu.trim();
    if (!_firebaseHazirMi) return;
    try {
      await FirebaseFirestore.instance
          .collection('hastalar')
          .doc(temizKod)
          .collection('bildirimler')
          .doc(bildirimId)
          .update({'okunduMu': true});
    } catch (_) {}
  }
}
