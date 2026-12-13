import 'package:flutter_test/flutter_test.dart';
import 'package:glikoses_app/cekirdek/kritik_bildirim_motoru.dart';
import 'package:glikoses_app/cekirdek/ses/akilli_ses_beyni.dart';
import 'package:glikoses_app/modeller/erisebilirlik_modu.dart';
import 'package:glikoses_app/modeller/glikoz_kaydi.dart';
import 'package:glikoses_app/modeller/kullanici_profili.dart';
import 'package:glikoses_app/modeller/yemek_ogesi.dart';
import 'package:glikoses_app/servisler/bulut_takip_servisi.dart';
import 'package:glikoses_app/veritabani/veritabani_yardimcisi.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Akıllı Ses Beyni & Öğrenme Testleri', () {
    test('Porsiyon çarpanlarını doğru hesaplar (iki tabak, yarım, bir buçuk)', () {
      expect(AkilliSesBeyni.porsiyonCarpaniniCikar('iki tabak mercimek çorbası'), 2.0);
      expect(AkilliSesBeyni.porsiyonCarpaniniCikar('yarım simit yedim'), 0.5);
      expect(AkilliSesBeyni.porsiyonCarpaniniCikar('bir buçuk porsiyon pilav'), 1.5);
    });

    test('Çevrimdışı modda porsiyon çarpanıyla yemek KH hesaplar', () async {
      await VeritabaniYardimcisi.bellekIciTestVeritabaniAc();
      final beyin = AkilliSesBeyni();
      const kitap = [
        YemekOgesi(
          ad: 'Mercimek Çorbası',
          porsiyon: '1 Kase',
          karbonhidratG: 22.0,
          glisemikEtki: 'Düşük',
        ),
      ];

      final sonuc = await beyin.cumleyiIsle(
        cumle: 'Şekerim 140, iki tabak mercimek çorbası yedim',
        kullaniciAdi: 'Ahmet',
        yemekKitabi: kitap,
        aktifTakipciAdlari: const ['Zeynep'],
        konusmaTonu: 'samimi',
        cevrimeIciDene: false,
      );

      expect(sonuc.niyet, 'kayit_ekle');
      expect(sonuc.sekerMgDl, 140.0);
      expect(sonuc.karbonhidratG, 44.0);
    });

    test('Öğrenilen ifadeyi SQLite belleğinden çevrimdışı çözer', () async {
      await VeritabaniYardimcisi.bellekIciTestVeritabaniAc();
      await VeritabaniYardimcisi.ornek.ogrenilenIfadeKaydet(
        kalipMetni: 'sabahki değerim normal miydi',
        niyetKodu: 'ozet_sor',
        cikarilanJson: {
          'niyet': 'ozet_sor',
          'yanitMetni': 'Sabahki ölçümlerinizi özetliyorum.',
        },
      );

      final beyin = AkilliSesBeyni();
      final sonuc = await beyin.cumleyiIsle(
        cumle: 'Sabahki değerim normal miydi',
        kullaniciAdi: 'Ahmet',
        yemekKitabi: const [],
        aktifTakipciAdlari: const [],
        konusmaTonu: 'samimi',
        cevrimeIciDene: false,
      );

      expect(sonuc.niyet, 'ozet_sor');
      expect(sonuc.yanitMetni, 'Sabahki ölçümlerinizi özetliyorum.');
    });
  });

  group('Kritik Bildirim & Takipçi Erişim Testleri', () {
    final profil = KullaniciProfili.bos.kopyala(
      adSoyad: 'Ahmet',
      eslestirmeKodu: '482915',
      kritikOtomatikBildirim: true,
      kritikBildirimKapsami: 'kritik_ve_egilim',
      kritikBeklemeDakika: 15,
      aktifMod: ErisebilirlikModu.standart,
    );

    GlikozKaydi kayitUret(double glikoz, double tahmin, DateTime tarih) {
      return GlikozKaydi(
        kullaniciId: 1,
        tarihIso: tarih.toIso8601String(),
        glikozMgDl: glikoz,
        karbonhidratG: 0,
        egzersizDk: 0,
        egzersizYogunlugu: 'orta',
        insulinU: 0,
        tahmin30Dk: tahmin,
        altSinir95: tahmin - 15,
        ustSinir95: tahmin + 15,
        durumEtiketi: 'Test',
        girisYontemi: 'sesli',
      );
    }

    test('Kritik düşüş (<70), bekleme süresi ve ciddi acil (<54) ezme kuralı', () {
      final simdi = DateTime.now();
      final k1 = kayitUret(64, 58, simdi);
      final karar1 = KritikBildirimMotoru.degerlendir(
        yeniKayit: k1,
        profil: profil,
      );
      expect(karar1.gonderilmeliMi, isTrue);
      expect(karar1.tip, 'kritik_hipo');

      // 5 dk sonra 66 gelirse spam koruması engeller
      final karar2 = KritikBildirimMotoru.degerlendir(
        yeniKayit: kayitUret(66, 61, simdi),
        profil: profil,
        sonBildirimZamani: simdi.subtract(const Duration(minutes: 5)),
        sonBildirimTipi: 'kritik_hipo',
      );
      expect(karar2.gonderilmeliMi, isFalse);

      // 5 dk sonra 50 (<54 ciddi) gelirse bekleme süresini ezer
      final karar3 = KritikBildirimMotoru.degerlendir(
        yeniKayit: kayitUret(50, 44, simdi),
        profil: profil,
        sonBildirimZamani: simdi.subtract(const Duration(minutes: 5)),
        sonBildirimTipi: 'kritik_hipo',
      );
      expect(karar3.gonderilmeliMi, isTrue);
      expect(karar3.ciddiAcilMi, isTrue);
    });

    test('Ani düşüş eğilimini (150 ama 210->150 hızlı iniş) yakalar', () {
      final simdi = DateTime.now();
      final onceki = kayitUret(210, 200, simdi.subtract(const Duration(minutes: 15)));
      final yeni = kayitUret(150, 115, simdi);
      final karar = KritikBildirimMotoru.degerlendir(
        yeniKayit: yeni,
        oncekiKayit: onceki,
        profil: profil,
      );
      expect(karar.gonderilmeliMi, isTrue);
      expect(karar.tip, 'ani_dusus');
    });

    test('Takipçi kaydı ve erişim kaldırma yerel havuzda çalışır', () async {
      await BulutTakipServisi.ornek.takipciKaydet(
        eslestirmeKodu: '482915',
        takipciId: 'tkp_test_1',
        adSoyad: 'Dr. Mehmet',
        rol: 'Doktor',
      );
      var aktifler = await BulutTakipServisi.ornek.aktifTakipcileriGetir('482915');
      expect(aktifler.length, 1);

      await BulutTakipServisi.ornek.takipciErisiminiKaldir(
        eslestirmeKodu: '482915',
        takipciId: 'tkp_test_1',
      );
      aktifler = await BulutTakipServisi.ornek.aktifTakipcileriGetir('482915');
      expect(aktifler, isEmpty);
    });
  });
}
