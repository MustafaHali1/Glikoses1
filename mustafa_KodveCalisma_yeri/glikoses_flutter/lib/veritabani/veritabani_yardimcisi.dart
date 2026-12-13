import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../modeller/glikoz_kaydi.dart';
import '../modeller/yemek_ogesi.dart';

/// GlikoSes uygulamasının yerel SQLite (`sqflite`) veritabanı yöneticisi.
///
/// Tablolar:
/// - `glikoz_kayitlari`: Tüm glikoz, öğün, egzersiz, insülin kayıtları ve tahminler.
/// - `yemek_kitabi`: Hazır Türk mutfağı KH rehberi ve kullanıcının sık yediği öğünler.
class VeritabaniYardimcisi {
  VeritabaniYardimcisi._();

  static final VeritabaniYardimcisi ornek = VeritabaniYardimcisi._();
  static Database? _veritabani;

  /// Açık veritabanı bağlantısını döndürür; gerekirse ilk kurulumu yapar.
  Future<Database> get veritabani async {
    if (_veritabani != null) return _veritabani!;
    final yol = p.join(await getDatabasesPath(), 'glikoses_yerel.db');
    _veritabani = await openDatabase(
      yol,
      version: 1,
      onCreate: (db, version) async => tablolariOlustur(db),
    );
    return _veritabani!;
  }

  /// Birim testlerinde bellek içi (`inMemoryDatabasePath`) veritabanı enjekte etmek için kullanılır.
  static Future<Database> bellekIciTestVeritabaniAc() async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: (db, version) async => tablolariOlustur(db),
    );
    _veritabani = db;
    return db;
  }

  /// Veritabanı tablolarını ve başlangıç verilerini (Türkçe Yemek Kitabı + örnek kayıtlar) oluşturur.
  static Future<void> tablolariOlustur(Database db) async {
    await db.execute('''
      CREATE TABLE glikoz_kayitlari (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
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

    // Türk mutfağı başlangıç Yemek Kitabı verileri
    const baslangicYemekleri = [
      YemekOgesi(
        ad: 'Mercimek Çorbası',
        porsiyon: '1 Orta Kase (200 ml)',
        karbonhidratG: 22,
        glisemikEtki: 'dusuk',
        sikYenenMi: true,
      ),
      YemekOgesi(
        ad: 'Tam Buğday Ekmeği',
        porsiyon: '1 İnce Dilim (25 g)',
        karbonhidratG: 15,
        glisemikEtki: 'dusuk',
        sikYenenMi: true,
      ),
      YemekOgesi(
        ad: 'Bulgur Pilavı',
        porsiyon: '1 Porsiyon (6 yemek kaşığı)',
        karbonhidratG: 38,
        glisemikEtki: 'orta',
        sikYenenMi: true,
      ),
      YemekOgesi(
        ad: 'Orta Boy Elma',
        porsiyon: '1 Adet (150 g)',
        karbonhidratG: 18,
        glisemikEtki: 'dusuk',
        sikYenenMi: false,
      ),
      YemekOgesi(
        ad: 'Izgara Tavuk & Salata',
        porsiyon: '1 Porsiyon',
        karbonhidratG: 8,
        glisemikEtki: 'dusuk',
        sikYenenMi: true,
      ),
      YemekOgesi(
        ad: 'Kuru Fasulye & Pilav',
        porsiyon: '1 Orta Tabak',
        karbonhidratG: 52,
        glisemikEtki: 'yuksek',
        sikYenenMi: false,
      ),
      YemekOgesi(
        ad: 'Yoğurt (Yarım Yağlı)',
        porsiyon: '1 Kase (150 g)',
        karbonhidratG: 7,
        glisemikEtki: 'dusuk',
        sikYenenMi: false,
      ),
    ];
    for (final yemek in baslangicYemekleri) {
      await db.insert('yemek_kitabi', yemek.haritaya());
    }

    // Başlangıç örnek ölçümleri (ekranların ilk açılışta dolu ve anlamlı görünmesi için)
    final simdi = DateTime.now();
    final ornekKayitlar = [
      GlikozKaydi(
        tarihIso: simdi.subtract(const Duration(hours: 6)).toIso8601String(),
        glikozMgDl: 64,
        karbonhidratG: 15,
        egzersizDk: 15,
        egzersizYogunlugu: 'hafif',
        insulinU: 0,
        tahmin30Dk: 82,
        altSinir95: 67,
        ustSinir95: 97,
        durumEtiketi: 'Düşük Riski (<70)',
        girisYontemi: 'ses',
        notMetni: 'Sabah açlık ölçümü',
        bulutSenkronMu: true,
      ),
      GlikozKaydi(
        tarihIso: simdi.subtract(const Duration(hours: 3)).toIso8601String(),
        glikozMgDl: 196,
        karbonhidratG: 45,
        egzersizDk: 0,
        egzersizYogunlugu: 'orta',
        insulinU: 4,
        tahmin30Dk: 184,
        altSinir95: 166,
        ustSinir95: 202,
        durumEtiketi: 'Yüksek (>180)',
        girisYontemi: 'tabak_foto',
        notMetni: 'Kahvaltı sonrası',
        bulutSenkronMu: true,
      ),
      GlikozKaydi(
        tarihIso: simdi.subtract(const Duration(minutes: 25)).toIso8601String(),
        glikozMgDl: 138,
        karbonhidratG: 50,
        egzersizDk: 20,
        egzersizYogunlugu: 'orta',
        insulinU: 3,
        tahmin30Dk: 145,
        altSinir95: 130,
        ustSinir95: 160,
        durumEtiketi: 'Hedef Aralıkta',
        girisYontemi: 'ses',
        notMetni: 'Öğle yemeği ve yürüyüş',
        bulutSenkronMu: true,
      ),
    ];
    for (final k in ornekKayitlar) {
      await db.insert('glikoz_kayitlari', k.haritaya());
    }
  }

  /// Yeni glikoz kaydı ekler ve eklenen satırın kimliğini döndürür.
  Future<int> glikozKaydiEkle(GlikozKaydi kayit) async {
    final db = await veritabani;
    return db.insert('glikoz_kayitlari', kayit.haritaya());
  }

  /// Tüm glikoz kayıtlarını en yeniden en eskiye doğru listeler.
  Future<List<GlikozKaydi>> glikozKayitlariniGetir() async {
    final db = await veritabani;
    final satirlar = await db.query(
      'glikoz_kayitlari',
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

  /// Tüm verileri sıfırlar (Ayarlar -> Veri Yönetimi).
  Future<void> tumKayitlariTemizle() async {
    final db = await veritabani;
    await db.delete('glikoz_kayitlari');
  }
}
