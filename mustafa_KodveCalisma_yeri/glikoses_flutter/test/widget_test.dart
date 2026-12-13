import 'package:flutter_test/flutter_test.dart';
import 'package:glikoses_app/cekirdek/matematik/glikoz_matematik.dart';
import 'package:glikoses_app/cekirdek/renk_korlugu_testi.dart';
import 'package:glikoses_app/cekirdek/ses/turkce_ses_ayristirici.dart';
import 'package:glikoses_app/durum/uygulama_durumu.dart';
import 'package:glikoses_app/main.dart';
import 'package:glikoses_app/modeller/erisebilirlik_modu.dart';
import 'package:glikoses_app/modeller/glikoz_kaydi.dart';
import 'package:glikoses_app/veritabani/veritabani_yardimcisi.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('Glikoz matematik motoru ve Jakobiyen güven bandı doğru çalışır', () {
    final e = GlikozMatematikMotoru.egzersizMetSaatHesapla(30, yogunluk: 'orta');
    expect(e, closeTo(2.0, 1e-6));

    final sonuc = GlikozMatematikMotoru.tahminVeGuvenBandiniHesapla(
      g0: 145,
      cho: 60,
      egzersizMetSaat: 1.25,
      insulinU: 3.0,
      ufukDk: 30,
    );
    expect(sonuc.tahminMgDl, greaterThan(150));
    expect(sonuc.altSinir95, lessThan(sonuc.tahminMgDl));
    expect(sonuc.ustSinir95, greaterThan(sonuc.tahminMgDl));
  });

  test('Renk körlüğü backend testi eksen hatalarına göre profil belirler', () {
    final deutanYanitlar = {
      1: '21',
      2: '12',
      3: '70',
      4: '45',
      5: '56',
      6: '93',
    };
    final sonuc = RenkKorluguTestMotoru.degerlendir(deutanYanitlar);
    expect(sonuc.belirlenenProfil, RenkKorluguProfili.deuteranopi);
    expect(sonuc.deutanHata, 2);

    final normalYanitlar = {
      1: '74',
      2: '12',
      3: '29',
      4: '45',
      5: '56',
      6: '93',
    };
    expect(
      RenkKorluguTestMotoru.degerlendir(normalYanitlar).belirlenenProfil,
      RenkKorluguProfili.normal,
    );
  });

  test('Türkçe ses ayrıştırıcı glikoz, KH ve egzersizi ayırır', () {
    final r = TurkceSesAyristirici.ayristir(
      'Şekerim 145, 60 gram karbonhidrat yedim, 20 dakika yürüdüm',
    );
    expect(r.glikozMgDl, 145);
    expect(r.karbonhidratG, 60);
    expect(r.egzersizDk, 20);
  });

  test('SQLite kullanıcı kimlik doğrulaması ve veri izolasyonu çalışır', () async {
    final db = await VeritabaniYardimcisi.bellekIciTestVeritabaniAc();
    final yemekler = await VeritabaniYardimcisi.ornek.yemekKitabiniGetir();
    expect(yemekler.length, greaterThanOrEqualTo(5));

    final sarp = await VeritabaniYardimcisi.ornek.kullaniciKaydet(
      adSoyad: 'Sarp Demir',
      eposta: 'sarp@ornek.com',
      sifre: 'sifre123',
      diyabetTipi: 'Tip 1 Diyabet',
    );
    final ayse = await VeritabaniYardimcisi.ornek.kullaniciKaydet(
      adSoyad: 'Ayşe Yılmaz',
      eposta: 'ayse@ornek.com',
      sifre: 'ayse456',
      diyabetTipi: 'Tip 2 Diyabet',
    );
    expect(sarp, isNotNull);
    expect(ayse, isNotNull);
    expect(sarp!.eslestirmeKodu, isNot(ayse!.eslestirmeKodu));

    // Yanlış şifreyle giriş reddedilmeli
    final yanlis = await VeritabaniYardimcisi.ornek.kullaniciDogrula(
      eposta: 'sarp@ornek.com',
      sifre: 'yanlis_sifre',
    );
    expect(yanlis, isNull);

    await VeritabaniYardimcisi.ornek.glikozKaydiEkle(
      GlikozKaydi(
        kullaniciId: sarp.id,
        tarihIso: DateTime.now().toIso8601String(),
        glikozMgDl: 142,
        karbonhidratG: 45,
        egzersizDk: 20,
        egzersizYogunlugu: 'orta',
        insulinU: 2,
        tahmin30Dk: 152,
        altSinir95: 137,
        ustSinir95: 167,
        durumEtiketi: 'Hedef Aralıkta',
        girisYontemi: 'ses',
      ),
    );
    final sarpKayitlari = await VeritabaniYardimcisi.ornek.glikozKayitlariniGetir(sarp.id);
    final ayseKayitlari = await VeritabaniYardimcisi.ornek.glikozKayitlariniGetir(ayse.id);
    expect(sarpKayitlari.length, 1);
    expect(sarpKayitlari.first.glikozMgDl, 142);
    expect(ayseKayitlari, isEmpty);
    await db.close();
  });

  testWidgets('GlikoSes uygulaması açılır ve giriş ekranını gösterir', (tester) async {
    final durum = UygulamaDurumu()..testIcinHazirla();

    await tester.pumpWidget(GlikoSesUygulamasi(testDurumu: durum));
    await tester.pumpAndSettle();

    expect(find.text('GlikoSes'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
  });
}
