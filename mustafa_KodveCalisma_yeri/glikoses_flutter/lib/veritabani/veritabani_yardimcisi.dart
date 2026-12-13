import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../modeller/glikoz_kaydi.dart';
import '../modeller/yemek_ogesi.dart';
import 'nabih_yemek_verisi.dart';

/// SQLite'tan dönen doğrulanmış kullanıcı hesabı kaydı.
class KayitliKullanici {
  const KayitliKullanici({
    required this.id,
    required this.adSoyad,
    required this.eposta,
    required this.diyabetTipi,
    required this.eslestirmeKodu,
  });

  final int id;
  final String adSoyad;
  final String eposta;
  final String diyabetTipi;
  final String eslestirmeKodu;
}

/// GlikoSes uygulamasının yerel SQLite (`sqflite`) veritabanı yöneticisi.
///
/// Tablolar:
/// - `kullanicilar`: Gerçek kullanıcı hesapları (SHA-256 şifre hash'i + benzersiz 6 haneli kod).
/// - `glikoz_kayitlari`: `kullanici_id` ile izole edilmiş glikoz/öğün/egzersiz kayıtları.
/// - `yemek_kitabi`: Hazır Türk mutfağı KH rehberi ve kullanıcının sık yediği öğünler.
class VeritabaniYardimcisi {
  VeritabaniYardimcisi._();

  static final VeritabaniYardimcisi ornek = VeritabaniYardimcisi._();
  static Database? _veritabani;

  /// Açık veritabanı bağlantısını döndürür; gerekirse ilk kurulumu veya şema yükseltmesini yapar.
  Future<Database> get veritabani async {
    if (_veritabani != null) return _veritabani!;
    final yol = p.join(await getDatabasesPath(), 'glikoses_yerel_v2.db');
    _veritabani = await openDatabase(
      yol,
      version: 5,
      onCreate: (db, version) async => tablolariOlustur(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS glikoz_kayitlari');
          await db.execute('DROP TABLE IF EXISTS yemek_kitabi');
          await db.execute('DROP TABLE IF EXISTS kullanicilar');
          await tablolariOlustur(db);
        } else {
          if (oldVersion < 3) {
            await db.delete('yemek_kitabi');
            await _varsayilanYemekleriEkle(db);
          }
          if (oldVersion < 4) {
            await _v4EkTablolariOlustur(db);
          }
          if (oldVersion < 5) {
            await _nabihYemekleriniBirlestir(db);
          }
        }
      },
    );
    return _veritabani!;
  }

  /// Birim testlerinde bellek içi (`inMemoryDatabasePath`) veritabanı enjekte etmek için kullanılır.
  static Future<Database> bellekIciTestVeritabaniAc() async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      version: 2,
      onCreate: (db, version) async => tablolariOlustur(db),
    );
    _veritabani = db;
    return db;
  }

  /// Şifreyi SHA-256 ile tek yönlü özetler (hiçbir yerde açık metin şifre tutulmaz).
  static String sifreOzetle(String sifre) {
    final bytes = utf8.encode('glikoses_tuz_$sifre');
    return sha256.convert(bytes).toString();
  }

  static String _benzersiz6HaneUret() {
    final rng = Random.secure();
    return (100000 + rng.nextInt(900000)).toString();
  }

  /// Veritabanı tablolarını oluşturur (sahte kullanıcı veya sahte ölçüm EKLEMEZ).
  static Future<void> tablolariOlustur(Database db) async {
    await db.execute('''
      CREATE TABLE kullanicilar (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ad_soyad TEXT NOT NULL,
        eposta TEXT NOT NULL UNIQUE,
        sifre_hash TEXT NOT NULL,
        diyabet_tipi TEXT NOT NULL,
        eslestirme_kodu TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE glikoz_kayitlari (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kullanici_id INTEGER NOT NULL,
        tarih_iso TEXT NOT NULL,
        glikoz_mg_dl REAL NOT NULL,
        karbonhidrat_g REAL NOT NULL,
        egzersiz_dk REAL NOT NULL,
        egzersiz_yogunlugu TEXT NOT NULL,
        insulin_u REAL NOT NULL,
        tahmin_30dk REAL NOT NULL,
        alt_sinir_95 REAL NOT NULL,
        ust_sinir_95 REAL NOT NULL,
        durum_etiketi TEXT NOT NULL,
        giris_yontemi TEXT NOT NULL,
        not_metni TEXT,
        bulut_senkron INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE yemek_kitabi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ad TEXT NOT NULL,
        porsiyon TEXT NOT NULL,
        karbonhidrat_g REAL NOT NULL,
        glisemik_etki TEXT NOT NULL,
        sik_yenen INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await _v4EkTablolariOlustur(db);
    await _varsayilanYemekleriEkle(db);
    await _nabihYemekleriniBirlestir(db);
  }

  /// Nabih'in 143 yemeklik TürKomp/USDA tablosundan mevcut olmayan öğünleri ekler.
  static Future<void> _nabihYemekleriniBirlestir(Database db) async {
    final mevcut = await db.query('yemek_kitabi', columns: ['ad']);
    final mevcutAdlar = mevcut
        .map((e) => (e['ad'] as String).trim().toLowerCase())
        .toSet();
    final batch = db.batch();
    for (final y in nabihDogrulanmisYemekler) {
      if (!mevcutAdlar.contains(y.ad.trim().toLowerCase())) {
        batch.insert('yemek_kitabi', y.haritaya());
        mevcutAdlar.add(y.ad.trim().toLowerCase());
      }
    }
    await batch.commit(noResult: true);
  }

  /// v4 şema tablolarını (`ogrenilen_ifadeler`, `bekleyen_bildirimler`) oluşturur.
  static Future<void> _v4EkTablolariOlustur(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ogrenilen_ifadeler (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kalip_metni TEXT NOT NULL UNIQUE,
        niyet_kodu TEXT NOT NULL,
        cikarilan_json TEXT NOT NULL,
        kullanim_sayisi INTEGER NOT NULL DEFAULT 1,
        olusturma_tarihi TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bekleyen_bildirimler (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        eslestirme_kodu TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        olusturma_tarihi TEXT NOT NULL,
        gonderildi_mi INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// TürKomp ve standart karbonhidrat değişim listelerine dayalı ortalama
  /// Türk mutfağı yemek kitabı kayıtlarını ekler.
  static Future<void> _varsayilanYemekleriEkle(Database db) async {
    const baslangicYemekleri = [
      YemekOgesi(ad: 'Mercimek Çorbası', porsiyon: '1 Orta Kase (200 ml)', karbonhidratG: 22, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Tarhana Çorbası', porsiyon: '1 Orta Kase (200 ml)', karbonhidratG: 24, glisemikEtki: 'orta', sikYenenMi: false),
      YemekOgesi(ad: 'Ezogelin Çorbası', porsiyon: '1 Orta Kase (200 ml)', karbonhidratG: 23, glisemikEtki: 'dusuk', sikYenenMi: false),
      YemekOgesi(ad: 'Tam Buğday Ekmeği', porsiyon: '1 İnce Dilim (25 g)', karbonhidratG: 15, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Beyaz Ekmek', porsiyon: '1 İnce Dilim (25 g)', karbonhidratG: 15, glisemikEtki: 'yuksek', sikYenenMi: false),
      YemekOgesi(ad: 'Simit', porsiyon: '1 Yarım Simit (50 g)', karbonhidratG: 28, glisemikEtki: 'yuksek', sikYenenMi: false),
      YemekOgesi(ad: 'Yulaf Ezmesi (Sütlü)', porsiyon: '1 Kase (40 g yulaf)', karbonhidratG: 32, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Peynirli Omlet & Domates', porsiyon: '2 Yumurta + Salata', karbonhidratG: 4, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Bulgur Pilavı', porsiyon: '1 Porsiyon (6 yemek kaşığı)', karbonhidratG: 38, glisemikEtki: 'orta', sikYenenMi: true),
      YemekOgesi(ad: 'Pirinç Pilavı', porsiyon: '1 Porsiyon (6 yemek kaşığı)', karbonhidratG: 42, glisemikEtki: 'yuksek', sikYenenMi: false),
      YemekOgesi(ad: 'Makarna (Sade/Domatesli)', porsiyon: '1 Orta Tabak (150 g)', karbonhidratG: 40, glisemikEtki: 'orta', sikYenenMi: false),
      YemekOgesi(ad: 'Kuru Fasulye & Pilav', porsiyon: '1 Orta Tabak', karbonhidratG: 52, glisemikEtki: 'yuksek', sikYenenMi: false),
      YemekOgesi(ad: 'Nohut Yemeği', porsiyon: '1 Porsiyon (6 yemek kaşığı)', karbonhidratG: 30, glisemikEtki: 'dusuk', sikYenenMi: false),
      YemekOgesi(ad: 'Izgara Tavuk & Salata', porsiyon: '1 Porsiyon', karbonhidratG: 8, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Izgara Köfte & Piyaz', porsiyon: '4 Adet Köfte + Salata', karbonhidratG: 18, glisemikEtki: 'dusuk', sikYenenMi: false),
      YemekOgesi(ad: 'Zeytinyağlı Taze Fasulye', porsiyon: '1 Porsiyon', karbonhidratG: 12, glisemikEtki: 'dusuk', sikYenenMi: false),
      YemekOgesi(ad: 'Yoğurt (Yarım Yağlı)', porsiyon: '1 Kase (150 g)', karbonhidratG: 7, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Ayran', porsiyon: '1 Su Bardağı (200 ml)', karbonhidratG: 6, glisemikEtki: 'dusuk', sikYenenMi: false),
      YemekOgesi(ad: 'Orta Boy Elma', porsiyon: '1 Adet (150 g)', karbonhidratG: 18, glisemikEtki: 'dusuk', sikYenenMi: true),
      YemekOgesi(ad: 'Muz', porsiyon: '1 Küçük Boy (100 g)', karbonhidratG: 22, glisemikEtki: 'orta', sikYenenMi: false),
      YemekOgesi(ad: 'Portakal', porsiyon: '1 Orta Boy (150 g)', karbonhidratG: 15, glisemikEtki: 'dusuk', sikYenenMi: false),
      YemekOgesi(ad: 'Sütlaç', porsiyon: '1 Küçük Kase (150 g)', karbonhidratG: 36, glisemikEtki: 'yuksek', sikYenenMi: false),
    ];
    for (final yemek in baslangicYemekleri) {
      await db.insert('yemek_kitabi', yemek.haritaya());
    }
  }

  /// Yeni kullanıcı hesabı oluşturur; aynı e-posta varsa null döndürür.
  Future<KayitliKullanici?> kullaniciKaydet({
    required String adSoyad,
    required String eposta,
    required String sifre,
    required String diyabetTipi,
  }) async {
    final db = await veritabani;
    final temizEposta = eposta.trim().toLowerCase();
    final mevcut = await db.query(
      'kullanicilar',
      where: 'eposta = ?',
      whereArgs: [temizEposta],
    );
    if (mevcut.isNotEmpty) return null;

    final kod = _benzersiz6HaneUret();
    final id = await db.insert('kullanicilar', {
      'ad_soyad': adSoyad.trim(),
      'eposta': temizEposta,
      'sifre_hash': sifreOzetle(sifre),
      'diyabet_tipi': diyabetTipi,
      'eslestirme_kodu': kod,
    });

    return KayitliKullanici(
      id: id,
      adSoyad: adSoyad.trim(),
      eposta: temizEposta,
      diyabetTipi: diyabetTipi,
      eslestirmeKodu: kod,
    );
  }

  /// E-posta veya Ad Soyad ve SHA-256 şifre özetiyle kullanıcıyı doğrular.
  Future<KayitliKullanici?> kullaniciDogrula({
    required String eposta,
    required String sifre,
  }) async {
    final db = await veritabani;
    final temiz = eposta.trim().toLowerCase();
    final satirlar = await db.query(
      'kullanicilar',
      where: '(LOWER(eposta) = ? OR LOWER(ad_soyad) = ?) AND sifre_hash = ?',
      whereArgs: [temiz, temiz, sifreOzetle(sifre)],
    );
    if (satirlar.isEmpty) return null;
    final s = satirlar.first;
    return KayitliKullanici(
      id: s['id'] as int,
      adSoyad: s['ad_soyad'] as String,
      eposta: s['eposta'] as String,
      diyabetTipi: s['diyabet_tipi'] as String,
      eslestirmeKodu: s['eslestirme_kodu'] as String,
    );
  }

  /// E-posta + (Ad Soyad veya 6 Haneli Kod) doğrulamasıyla unutulan şifreyi sıfırlar.
  Future<bool> sifreSifirla({
    required String eposta,
    required String dogrulamaBilgisi,
    required String yeniSifre,
  }) async {
    if (yeniSifre.length < 6) return false;
    final db = await veritabani;
    final temizEposta = eposta.trim().toLowerCase();
    final temizDogrulama = dogrulamaBilgisi.trim().toLowerCase();
    final satirlar = await db.query(
      'kullanicilar',
      where:
          'LOWER(eposta) = ? AND (LOWER(ad_soyad) = ? OR eslestirme_kodu = ?)',
      whereArgs: [temizEposta, temizDogrulama, dogrulamaBilgisi.trim()],
      limit: 1,
    );
    if (satirlar.isEmpty) return false;
    await db.update(
      'kullanicilar',
      {'sifre_hash': sifreOzetle(yeniSifre)},
      where: 'id = ?',
      whereArgs: [satirlar.first['id']],
    );
    return true;
  }

  /// Oturumu açık kullanıcının mevcut şifresini doğrulayıp yeni şifre belirler.
  Future<bool> sifreDegistir({
    required int kullaniciId,
    required String mevcutSifre,
    required String yeniSifre,
  }) async {
    if (yeniSifre.length < 6) return false;
    final db = await veritabani;
    final satirlar = await db.query(
      'kullanicilar',
      where: 'id = ? AND sifre_hash = ?',
      whereArgs: [kullaniciId, sifreOzetle(mevcutSifre)],
      limit: 1,
    );
    if (satirlar.isEmpty) return false;
    await db.update(
      'kullanicilar',
      {'sifre_hash': sifreOzetle(yeniSifre)},
      where: 'id = ?',
      whereArgs: [kullaniciId],
    );
    return true;
  }

  /// Kimlik numarasına göre kullanıcı hesabını döndürür.
  Future<KayitliKullanici?> kullaniciGetirById(int id) async {
    final db = await veritabani;
    final satirlar = await db.query(
      'kullanicilar',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (satirlar.isEmpty) return null;
    final s = satirlar.first;
    return KayitliKullanici(
      id: s['id'] as int,
      adSoyad: s['ad_soyad'] as String,
      eposta: s['eposta'] as String,
      diyabetTipi: s['diyabet_tipi'] as String,
      eslestirmeKodu: s['eslestirme_kodu'] as String,
    );
  }

  /// Yeni glikoz kaydı ekler ve eklenen satırın kimliğini döndürür.
  Future<int> glikozKaydiEkle(GlikozKaydi kayit) async {
    final db = await veritabani;
    return db.insert('glikoz_kayitlari', kayit.haritaya());
  }

  /// Yalnızca belirtilen `kullaniciId`'ye ait glikoz kayıtlarını listeler.
  Future<List<GlikozKaydi>> glikozKayitlariniGetir(int kullaniciId) async {
    final db = await veritabani;
    final satirlar = await db.query(
      'glikoz_kayitlari',
      where: 'kullanici_id = ?',
      whereArgs: [kullaniciId],
      orderBy: 'tarih_iso DESC, id DESC',
    );
    return satirlar.map(GlikozKaydi.haritadan).toList();
  }

  /// Yemek kitabındaki tüm öğünleri listeler (isteğe bağlı arama ve sık yenen filtresiyle).
  Future<List<YemekOgesi>> yemekKitabiniGetir({
    String arama = '',
    bool sadeceSikYenen = false,
  }) async {
    final db = await veritabani;
    final satirlar = await db.query('yemek_kitabi', orderBy: 'sik_yenen DESC, ad ASC');
    final liste = satirlar.map(YemekOgesi.haritadan).toList();
    final q = arama.trim().toLowerCase();
    return liste.where((y) {
      if (sadeceSikYenen && !y.sikYenenMi) return false;
      if (q.isNotEmpty && !y.ad.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  /// Yemek kitabına kullanıcının kendi öğününü ekler.
  Future<int> yemekEkle(YemekOgesi yemek) async {
    final db = await veritabani;
    return db.insert('yemek_kitabi', yemek.haritaya());
  }

  /// Yalnızca belirtilen kullanıcının tek bir ölçüm/öğün kaydını siler.
  Future<void> glikozKaydiSil(int kayitId, int kullaniciId) async {
    final db = await veritabani;
    await db.delete(
      'glikoz_kayitlari',
      where: 'id = ? AND kullanici_id = ?',
      whereArgs: [kayitId, kullaniciId],
    );
  }

  /// Yalnızca belirtilen kullanıcının ölçüm verilerini sıfırlar.
  Future<void> tumKayitlariTemizle(int kullaniciId) async {
    final db = await veritabani;
    await db.delete(
      'glikoz_kayitlari',
      where: 'kullanici_id = ?',
      whereArgs: [kullaniciId],
    );
  }

  /// Çevrimiçi Gemini motorundan öğrenilen Türkçe ifadeyi yerel belleğe kaydeder.
  Future<void> ogrenilenIfadeKaydet({
    required String kalipMetni,
    required String niyetKodu,
    required Map<String, dynamic> cikarilanJson,
  }) async {
    final norm = kalipMetni.trim().toLowerCase();
    if (norm.isEmpty) return;
    final db = await veritabani;
    final mevcut = await db.query(
      'ogrenilen_ifadeler',
      where: 'kalip_metni = ?',
      whereArgs: [norm],
      limit: 1,
    );
    if (mevcut.isNotEmpty) {
      final mevcutSayi = (mevcut.first['kullanim_sayisi'] as int?) ?? 1;
      await db.update(
        'ogrenilen_ifadeler',
        {
          'niyet_kodu': niyetKodu,
          'cikarilan_json': jsonEncode(cikarilanJson),
          'kullanim_sayisi': mevcutSayi + 1,
        },
        where: 'id = ?',
        whereArgs: [mevcut.first['id']],
      );
      return;
    }
    await db.insert('ogrenilen_ifadeler', {
      'kalip_metni': norm,
      'niyet_kodu': niyetKodu,
      'cikarilan_json': jsonEncode(cikarilanJson),
      'kullanim_sayisi': 1,
      'olusturma_tarihi': DateTime.now().toIso8601String(),
    });
  }

  /// Çevrimdışı modda yerel öğrenilmiş hafızada eşleşen ifadeyi arar.
  Future<Map<String, dynamic>?> ogrenilenIfadeBul(String cumle) async {
    final norm = cumle.trim().toLowerCase();
    if (norm.isEmpty) return null;
    final db = await veritabani;
    final tam = await db.query(
      'ogrenilen_ifadeler',
      where: 'kalip_metni = ?',
      whereArgs: [norm],
      limit: 1,
    );
    if (tam.isNotEmpty) {
      return jsonDecode(tam.first['cikarilan_json'] as String)
          as Map<String, dynamic>;
    }
    return null;
  }

  /// İnternet yokken oluşan kritik bildirimi yerel kuyruğa ekler.
  Future<int> bekleyenBildirimEkle({
    required String eslestirmeKodu,
    required Map<String, dynamic> payload,
  }) async {
    final db = await veritabani;
    return db.insert('bekleyen_bildirimler', {
      'eslestirme_kodu': eslestirmeKodu,
      'payload_json': jsonEncode(payload),
      'olusturma_tarihi': DateTime.now().toIso8601String(),
      'gonderildi_mi': 0,
    });
  }

  /// Henüz Firestore'a aktarılmamış bekleyen bildirimleri getirir.
  Future<List<Map<String, dynamic>>> bekleyenBildirimleriGetir() async {
    final db = await veritabani;
    return db.query(
      'bekleyen_bildirimler',
      where: 'gonderildi_mi = 0',
      orderBy: 'id ASC',
    );
  }

  /// Gönderimi tamamlanan yerel kuyruk kaydını işaretler.
  Future<void> bekleyenBildirimIsaretle(int id) async {
    final db = await veritabani;
    await db.update(
      'bekleyen_bildirimler',
      {'gonderildi_mi': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
