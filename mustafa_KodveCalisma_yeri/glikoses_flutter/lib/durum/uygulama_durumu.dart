import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../cekirdek/kritik_bildirim_motoru.dart';
import '../cekirdek/matematik/glikoz_matematik.dart';
import '../cekirdek/renk_korlugu_testi.dart';
import '../cekirdek/ses/akilli_ses_beyni.dart';
import '../cekirdek/ses/turkce_ses_ayristirici.dart';
import '../cekirdek/tema/renk_paleti.dart';
import '../modeller/erisebilirlik_modu.dart';
import '../modeller/glikoz_kaydi.dart';
import '../modeller/kullanici_profili.dart';
import '../modeller/yemek_ogesi.dart';
import '../servisler/bulut_takip_servisi.dart';
import '../servisler/hatirlatma_servisi.dart';
import '../servisler/ses_asistani_servisi.dart';
import '../veritabani/veritabani_yardimcisi.dart';

/// Tüm uygulama durumunu (veritabanı, aktif erişilebilirlik modu, profil,
/// yemek kitabı, renk körlüğü testi ve takipçi oturumu) yöneten merkezi sınıf.
///
/// Ekranlar yalnızca bu sınıfın metotlarını çağırır; ekran dosyalarında iş mantığı yoktur.
class UygulamaDurumu extends ChangeNotifier {
  UygulamaDurumu({
    VeritabaniYardimcisi? veritabani,
  }) : _db = veritabani ?? VeritabaniYardimcisi.ornek;

  final VeritabaniYardimcisi _db;

  KullaniciProfili _profil = KullaniciProfili.bos;
  List<GlikozKaydi> _kayitlar = [];
  List<YemekOgesi> _yemekKitabi = [];
  bool _yukleniyor = true;
  bool _girisYapildiMi = false;
  bool _takipciModuMu = false;
  bool _alarmCaliniyorMu = false;
  TakipEdilenHastaOzeti? _takipEdilenHasta;
  String _sonSesAltYazisi = '';
  RenkTestSonucu? _sonRenkTesti;

  final AkilliSesBeyni _sesBeyni = AkilliSesBeyni();
  String _aktifTakipciId = '';
  bool _bekleyenKritikBildirimVarMi = false;
  Timer? _kritikBildirimZamanlayici;
  DateTime? _sonKritikBildirimZamani;
  String? _sonKritikBildirimTipi;

  String get aktifTakipciId => _aktifTakipciId;
  bool get bekleyenKritikBildirimVarMi => _bekleyenKritikBildirimVarMi;
  bool get dinliyorMu => SesAsistaniServisi.ornek.dinliyor;
  bool get konusuyorMu => SesAsistaniServisi.ornek.konusuyor;

  bool _canliSohbetAktif = false;
  String _canliKismiMetin = '';
  String _canliAsistanYaniti = '';
  String _canliSesHatasi = '';
  String? _bekleyenAcilacakEkran;
  StreamSubscription<List<BulutBildirimKaydi>>? _takipciBildirimAboneligi;
  final Set<String> _gosterilenBildirimIdleri = <String>{};

  bool get canliSohbetAktif => _canliSohbetAktif;
  String get canliKismiMetin => _canliKismiMetin;
  String get canliAsistanYaniti => _canliAsistanYaniti;
  String get canliSesHatasi => _canliSesHatasi;

  String? bekleyenEkraniAlVeTemizle() {
    final e = _bekleyenAcilacakEkran;
    _bekleyenAcilacakEkran = null;
    return e;
  }

  KullaniciProfili get profil => _profil;
  List<GlikozKaydi> get kayitlar => List.unmodifiable(_kayitlar);
  List<YemekOgesi> get yemekKitabi => List.unmodifiable(_yemekKitabi);
  bool get yukleniyor => _yukleniyor;
  bool get girisYapildiMi => _girisYapildiMi;
  bool get takipciModuMu => _takipciModuMu;
  bool get alarmCaliniyorMu => _alarmCaliniyorMu;
  TakipEdilenHastaOzeti? get takipEdilenHasta => _takipEdilenHasta;
  String get sonSesAltYazisi => _sonSesAltYazisi;
  RenkTestSonucu? get sonRenkTesti => _sonRenkTesti;

  /// Aktif mod ve renk profiline göre merkezi tema renk setini döndürür.
  TemaRenkSeti get renkler => RenkPaleti.setGetir(
        _profil.aktifMod,
        renkProfili: _profil.renkProfili,
        standartKoyuTema: _profil.standartKoyuTema,
      );

  /// En güncel glikoz kaydını döndürür (yoksa null).
  GlikozKaydi? get sonKayit => _kayitlar.isNotEmpty ? _kayitlar.first : null;

  /// Testlerde platform kanalı veya asenkron bekleme olmadan hazır durum yükler.
  void testIcinHazirla() {
    _yukleniyor = false;
    _girisYapildiMi = false;
    notifyListeners();
  }

  /// Uygulama açılışında tercihleri ve SQLite verilerini yükler.
  Future<void> baslat() async {
    _yukleniyor = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final modKodu = prefs.getString('aktif_mod');
    final renkKodu = prefs.getString('renk_profili');
    final yaziOlcek = prefs.getDouble('yazi_olcegi') ?? 1.0;
    final sesHizi = prefs.getDouble('ses_hizi') ?? 1.0;
    final standartKoyuTema = prefs.getBool('standart_koyu_tema') ?? false;
    final tarama = prefs.getBool('tarama_deseni') ?? true;
    final otoSes = prefs.getBool('otomatik_ses') ?? true;
    final yasGrubu = prefs.getString('yas_grubu') ?? 'Yetişkin';
    final kiloKg = prefs.getDouble('kilo_kg') ?? 70.0;
    final gunlukHedef = prefs.getInt('gunluk_olcum_hedefi') ?? 4;
    final hatirlatmaAktif = prefs.getBool('hatirlatma_aktif') ?? true;
    final hatirlatmaSaat = prefs.getInt('hatirlatma_araligi_saat') ?? 4;
    final alarmSesiTipi = prefs.getString('alarm_sesi_tipi') ?? 'alarm';
    final insulinKullaniyor = prefs.getBool('insulin_kullaniyor') ?? true;
    final kritikOto = prefs.getBool('kritik_oto_bildirim') ?? false;
    final kritikKapsam =
        prefs.getString('kritik_bildirim_kapsami') ?? 'kritik_ve_egilim';
    final kritikBekleme = prefs.getInt('kritik_bekleme_dk') ?? 15;
    final asistanTon = prefs.getString('asistan_konusma_tonu') ?? 'samimi';
    final asistanCinsiyet = prefs.getString('asistan_ses_cinsiyeti') ?? 'kadin';
    final ozelSaatler = prefs.getStringList('ozel_alarm_saatleri') ?? const [];
    await SesAsistaniServisi.ornek.sesCinsiyetiniAyarla(asistanCinsiyet);
    _aktifTakipciId = prefs.getString('aktif_takipci_id') ??
        'tkp_${DateTime.now().millisecondsSinceEpoch}';
    await prefs.setString('aktif_takipci_id', _aktifTakipciId);

    final aktifId = prefs.getInt('aktif_kullanici_id');
    final kayitli = aktifId != null ? await _db.kullaniciGetirById(aktifId) : null;

    if (kayitli != null) {
      _girisYapildiMi = true;
      _profil = _profil.kopyala(
        kullaniciId: kayitli.id,
        adSoyad: kayitli.adSoyad,
        eposta: kayitli.eposta,
        diyabetTipi: kayitli.diyabetTipi,
        eslestirmeKodu: kayitli.eslestirmeKodu,
        aktifMod: ErisebilirlikModu.koddanBul(modKodu),
        renkProfili: RenkKorluguProfili.koddanBul(renkKodu),
        yasGrubu: yasGrubu,
        kiloKg: kiloKg,
        gunlukOlcumHedefi: gunlukHedef,
        hatirlatmaAktif: hatirlatmaAktif,
        hatirlatmaAraligiSaat: hatirlatmaSaat,
        alarmSesiTipi: alarmSesiTipi,
        insulinKullaniyorMu: insulinKullaniyor,
        yaziOlcegi: yaziOlcek,
        sesHizi: sesHizi,
        standartKoyuTema: standartKoyuTema,
        taramaDeseniAktif: tarama,
        otomatikSesliOkuma: otoSes,
        kritikOtomatikBildirim: kritikOto,
        kritikBildirimKapsami: kritikKapsam,
        kritikBeklemeDakika: kritikBekleme,
        asistanKonusmaTonu: asistanTon,
        asistanSesiCinsiyet: asistanCinsiyet,
        ozelAlarmSaatleri: ozelSaatler,
      );
      _kayitlar = await _db.glikozKayitlariniGetir(kayitli.id);
    } else {
      _girisYapildiMi = false;
      _profil = KullaniciProfili.bos.kopyala(
        aktifMod: ErisebilirlikModu.koddanBul(modKodu),
        renkProfili: RenkKorluguProfili.koddanBul(renkKodu),
      );
      _kayitlar = [];
    }

    _yemekKitabi = await _db.yemekKitabiniGetir();
    _yukleniyor = false;
    notifyListeners();
  }

  Future<void> _oturumuYukle(KayitliKullanici k) async {
    _profil = _profil.kopyala(
      kullaniciId: k.id,
      adSoyad: k.adSoyad,
      eposta: k.eposta,
      diyabetTipi: k.diyabetTipi,
      eslestirmeKodu: k.eslestirmeKodu,
    );
    _girisYapildiMi = true;
    _takipciModuMu = false;
    _takipEdilenHasta = null;
    _kayitlar = await _db.glikozKayitlariniGetir(k.id);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('aktif_kullanici_id', k.id);
    await BulutTakipServisi.ornek.profiliSenkronizeEt(_profil);
    await _alarmSayaciniGuncelle();
    notifyListeners();
  }

  /// Yeni gerçek kullanıcı hesabı oluşturur (aynı e-posta varsa false döner).
  Future<bool> yeniHesapOlustur({
    required String adSoyad,
    required String eposta,
    required String sifre,
    required String diyabetTipi,
  }) async {
    final kayitli = await _db.kullaniciKaydet(
      adSoyad: adSoyad,
      eposta: eposta,
      sifre: sifre,
      diyabetTipi: diyabetTipi,
    );
    if (kayitli == null) return false;
    await _oturumuYukle(kayitli);
    return true;
  }

  /// E-posta ve SHA-256 şifre doğrulaması ile kullanıcı girişi yapar.
  Future<bool> epostaVeSifreIleGiris({
    required String eposta,
    required String sifre,
  }) async {
    final dogrulanan = await _db.kullaniciDogrula(eposta: eposta, sifre: sifre);
    if (dogrulanan == null) return false;
    await _oturumuYukle(dogrulanan);
    return true;
  }

  /// Kullanıcı oturumunu kapatır ve giriş ekranına dönüşü sağlar.
  Future<void> cikisYap() async {
    _girisYapildiMi = false;
    _takipciModuMu = false;
    _takipEdilenHasta = null;
    _profil = KullaniciProfili.bos;
    _kayitlar = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('aktif_kullanici_id');
    notifyListeners();
  }

  /// Unutulan şifreyi e-posta + (Ad Soyad veya 6 Haneli Kod) ile sıfırlar.
  Future<bool> sifreSifirla({
    required String eposta,
    required String dogrulamaBilgisi,
    required String yeniSifre,
  }) {
    return _db.sifreSifirla(
      eposta: eposta,
      dogrulamaBilgisi: dogrulamaBilgisi,
      yeniSifre: yeniSifre,
    );
  }

  /// Oturumu açık kullanıcının şifresini değiştirir.
  Future<bool> sifreDegistir({
    required String mevcutSifre,
    required String yeniSifre,
  }) {
    return _db.sifreDegistir(
      kullaniciId: _profil.kullaniciId,
      mevcutSifre: mevcutSifre,
      yeniSifre: yeniSifre,
    );
  }

  /// Aktif erişilebilirlik modunu değiştirir ve kalıcı kaydeder.
  Future<void> modDegistir(ErisebilirlikModu yeniMod) async {
    _profil = _profil.kopyala(aktifMod: yeniMod);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('aktif_mod', yeniMod.kod);
    notifyListeners();
  }

  /// Kişiselleştirilmiş kurulum sihirbazından gelen rutin & hedef bilgilerini kaydeder.
  Future<void> kisiselKurulumKaydet({
    required String yasGrubu,
    required double kiloKg,
    required int gunlukOlcumHedefi,
    required bool hatirlatmaAktif,
    required int hatirlatmaAraligiSaat,
    required bool insulinKullaniyorMu,
    required double hedefAlt,
    required double hedefUst,
  }) async {
    _profil = _profil.kopyala(
      yasGrubu: yasGrubu,
      kiloKg: kiloKg,
      gunlukOlcumHedefi: gunlukOlcumHedefi,
      hatirlatmaAktif: hatirlatmaAktif,
      hatirlatmaAraligiSaat: hatirlatmaAraligiSaat,
      insulinKullaniyorMu: insulinKullaniyorMu,
      hedefAlt: hedefAlt,
      hedefUst: hedefUst,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('yas_grubu', yasGrubu);
    await prefs.setDouble('kilo_kg', kiloKg);
    await prefs.setInt('gunluk_olcum_hedefi', gunlukOlcumHedefi);
    await prefs.setBool('hatirlatma_aktif', hatirlatmaAktif);
    await prefs.setInt('hatirlatma_araligi_saat', hatirlatmaAraligiSaat);
    await prefs.setBool('insulin_kullaniyor', insulinKullaniyorMu);
    await BulutTakipServisi.ornek.profiliSenkronizeEt(_profil);
    await _alarmSayaciniGuncelle();
    notifyListeners();
  }

  /// Ayarlardan gelen alarm sıklığı, günlük limit, ses tipi ve aktiflik tercihlerini günceller.
  Future<void> alarmAyarlariniGuncelle({
    bool? hatirlatmaAktif,
    int? hatirlatmaAraligiSaat,
    int? gunlukOlcumHedefi,
    String? alarmSesiTipi,
  }) async {
    _profil = _profil.kopyala(
      hatirlatmaAktif: hatirlatmaAktif,
      hatirlatmaAraligiSaat: hatirlatmaAraligiSaat,
      gunlukOlcumHedefi: gunlukOlcumHedefi,
      alarmSesiTipi: alarmSesiTipi,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hatirlatma_aktif', _profil.hatirlatmaAktif);
    await prefs.setInt('hatirlatma_araligi_saat', _profil.hatirlatmaAraligiSaat);
    await prefs.setInt('gunluk_olcum_hedefi', _profil.gunlukOlcumHedefi);
    await prefs.setString('alarm_sesi_tipi', _profil.alarmSesiTipi);
    await _alarmSayaciniGuncelle();
    notifyListeners();
  }

  Future<void> _alarmSayaciniGuncelle() async {
    await HatirlatmaServisi.ornek.sayaciSifirlaVeAlarmKur(
      hatirlatmaAktif: _profil.hatirlatmaAktif,
      aralikSaat: _profil.hatirlatmaAraligiSaat,
      bugunkuOlcumSayisi: bugunkuOlcumSayisi(),
      gunlukMaxBildirim: _profil.gunlukOlcumHedefi,
      alarmSesiTipi: _profil.alarmSesiTipi,
      ozelAlarmSaatleri: _profil.ozelAlarmSaatleri,
    );
  }

  /// Kullanıcının elle seçtiği özel alarm saatlerini günceller ve alarmları yeniden kurar.
  Future<void> ozelAlarmSaatleriniGuncelle(List<String> saatler) async {
    final temiz = saatler.toSet().toList()..sort();
    _profil = _profil.kopyala(ozelAlarmSaatleri: temiz);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('ozel_alarm_saatleri', temiz);
    await _alarmSayaciniGuncelle();
    notifyListeners();
  }

  void testAlarmiCal() {
    HatirlatmaServisi.ornek.testAlarmiPlanla(
      alarmSesiTipi: _profil.alarmSesiTipi,
      kullaniciAdi: _profil.adSoyad,
      alarmBasladiginda: () {
        _alarmCaliniyorMu = true;
        notifyListeners();
      },
    );
  }

  /// Kullanıcıya Ayarlar'da gösterilecek sıradaki planlı alarm saatleri.
  List<DateTime> get planliAlarmSaatleri =>
      HatirlatmaServisi.ornek.planliAlarmSaatleriniHesapla(
        hatirlatmaAktif: _profil.hatirlatmaAktif,
        aralikSaat: _profil.hatirlatmaAraligiSaat,
        bugunkuOlcumSayisi: bugunkuOlcumSayisi(),
        gunlukMaxBildirim: _profil.gunlukOlcumHedefi,
        ozelAlarmSaatleri: _profil.ozelAlarmSaatleri,
      );

  /// Kritik değer / ani değişim otomatik yakın bildirimi ayarlarını günceller.
  Future<void> kritikBildirimAyarlariniGuncelle({
    bool? kritikOtomatikBildirim,
    String? kritikBildirimKapsami,
    int? kritikBeklemeDakika,
    String? asistanKonusmaTonu,
    String? asistanSesiCinsiyet,
  }) async {
    _profil = _profil.kopyala(
      kritikOtomatikBildirim: kritikOtomatikBildirim,
      kritikBildirimKapsami: kritikBildirimKapsami,
      kritikBeklemeDakika: kritikBeklemeDakika,
      asistanKonusmaTonu: asistanKonusmaTonu,
      asistanSesiCinsiyet: asistanSesiCinsiyet,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('kritik_oto_bildirim', _profil.kritikOtomatikBildirim);
    await prefs.setString(
      'kritik_bildirim_kapsami',
      _profil.kritikBildirimKapsami,
    );
    await prefs.setInt('kritik_bekleme_dk', _profil.kritikBeklemeDakika);
    await prefs.setString('asistan_konusma_tonu', _profil.asistanKonusmaTonu);
    await prefs.setString(
      'asistan_ses_cinsiyeti',
      _profil.asistanSesiCinsiyet,
    );
    if (asistanSesiCinsiyet != null) {
      await SesAsistaniServisi.ornek.sesCinsiyetiniAyarla(asistanSesiCinsiyet);
    }
    notifyListeners();
  }

  /// Bekleyen 5 saniyelik otomatik kritik yakın bildirimini iptal eder.
  void bekleyenKritikBildirimIptalEt() {
    _kritikBildirimZamanlayici?.cancel();
    _bekleyenKritikBildirimVarMi = false;
    notifyListeners();
  }

  Future<void> alarmiSustur() async {
    await HatirlatmaServisi.ornek.alarmiSustur();
    _alarmCaliniyorMu = false;
    notifyListeners();
  }

  /// Bugün yapılan ölçüm sayısını döndürür.
  int bugunkuOlcumSayisi() {
    final simdi = DateTime.now();
    return _kayitlar.where((k) {
      final t = DateTime.tryParse(k.tarihIso);
      if (t == null) return false;
      return t.year == simdi.year && t.month == simdi.month && t.day == simdi.day;
    }).length;
  }

  /// Kullanıcının günlük ölçüm hedefine ve son ölçüm zamanına göre
  /// anlaşılır, kullanıcı dostu hatırlatma bilgisi üretir.
  ({bool uyariVarMi, String baslik, String aciklama}) gunlukHatirlatmaDurumu() {
    final bugun = bugunkuOlcumSayisi();
    final hedef = _profil.gunlukOlcumHedefi;
    final son = sonKayit;

    if (son == null) {
      return (
        uyariVarMi: true,
        baslik: 'Bugün Henüz Ölçüm Yapmadınız',
        aciklama:
            'Günlük $hedef ölçüm hedefiniz için ilk şeker kaydınızı sesle veya yazıyla ekleyebilirsiniz.',
      );
    }

    final sonTarih = DateTime.tryParse(son.tarihIso);
    final gecenSaat = sonTarih != null
        ? DateTime.now().difference(sonTarih).inMinutes / 60.0
        : 0.0;

    if (_profil.hatirlatmaAktif && gecenSaat >= _profil.hatirlatmaAraligiSaat) {
      final saatStr = gecenSaat.floor();
      final dkStr = ((gecenSaat - saatStr) * 60).round();
      return (
        uyariVarMi: true,
        baslik: 'Ölçüm Zamanı Geldi ($bugun / $hedef)',
        aciklama:
            'Son ölçümünüzün üzerinden $saatStr saat $dkStr dakika geçti. '
            'Hedefiniz olan günde $hedef ölçüme ulaşmak için yeni ölçüm yapmanız önerilir.',
      );
    }

    if (bugun < hedef) {
      final kalan = hedef - bugun;
      return (
        uyariVarMi: false,
        baslik: 'Günlük Takip: $bugun / $hedef Ölçüm',
        aciklama:
            'Bugünkü hedefinize ulaşmak için $kalan ölçüm daha kaldı. Takibiniz düzenli ilerliyor.',
      );
    }

    return (
      uyariVarMi: false,
      baslik: 'Günlük Hedef Tamamlandı ($bugun / $hedef)',
      aciklama: 'Bugün planladığınız tüm ölçümleri tamamladınız. Harika gidiyorsunuz.',
    );
  }

  /// Kullanıcı ayarlarını günceller.
  Future<void> ayarlariGuncelle({
    double? yaziOlcegi,
    double? sesHizi,
    bool? standartKoyuTema,
    bool? otomatikSesliOkuma,
    bool? taramaDeseniAktif,
    bool? sesTusuylaBaslat,
  }) async {
    _profil = _profil.kopyala(
      yaziOlcegi: yaziOlcegi,
      sesHizi: sesHizi,
      standartKoyuTema: standartKoyuTema,
      otomatikSesliOkuma: otomatikSesliOkuma,
      taramaDeseniAktif: taramaDeseniAktif,
      sesTusuylaBaslat: sesTusuylaBaslat,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('yazi_olcegi', _profil.yaziOlcegi);
    await prefs.setDouble('ses_hizi', _profil.sesHizi);
    await prefs.setBool('standart_koyu_tema', _profil.standartKoyuTema);
    await prefs.setBool('otomatik_ses', _profil.otomatikSesliOkuma);
    await prefs.setBool('tarama_deseni', _profil.taramaDeseniAktif);
    notifyListeners();
  }

  /// Renk körlüğü backend testini değerlendirir, profili kaydeder ve
  /// uygulamanın tüm temasına anında yansıtır.
  Future<RenkTestSonucu> renkTestiniDegerlendirVeUygula(
    Map<int, String> yanitlar,
  ) async {
    final sonuc = RenkKorluguTestMotoru.degerlendir(yanitlar);
    _sonRenkTesti = sonuc;
    await renkProfiliniManuelSec(sonuc.belirlenenProfil);
    return sonuc;
  }

  /// Renk körlüğü alt profilini doğrudan seçer ve kaydeder.
  Future<void> renkProfiliniManuelSec(RenkKorluguProfili profil) async {
    _profil = _profil.kopyala(
      aktifMod: ErisebilirlikModu.renkKorlugu,
      renkProfili: profil,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('aktif_mod', ErisebilirlikModu.renkKorlugu.kod);
    await prefs.setString('renk_profili', profil.kod);
    notifyListeners();
  }

  /// Matematik çekirdeğini çalıştırarak yeni glikoz/öğün/egzersiz kaydı ekler,
  /// SQLite'a yazar ve 6 haneli kodla buluta senkronize eder.
  Future<GlikozKaydi> yeniKayitEkle({
    required double glikozMgDl,
    double karbonhidratG = 0.0,
    double egzersizDk = 0.0,
    String egzersizYogunlugu = 'orta',
    double insulinU = 0.0,
    String girisYontemi = 'ses',
    String notMetni = '',
    double sigmaCho = 5.0,
  }) async {
    final eMetSaat = GlikozMatematikMotoru.egzersizMetSaatHesapla(
      egzersizDk,
      yogunluk: egzersizYogunlugu,
    );
    final kiloParametreleri = GlikozMatematikMotoru.kiloIleParametreUyarla(
      _profil.kiloKg,
    );
    final sonuc = GlikozMatematikMotoru.tahminVeGuvenBandiniHesapla(
      g0: glikozMgDl,
      cho: karbonhidratG,
      egzersizMetSaat: eMetSaat,
      insulinU: insulinU,
      ufukDk: 30.0,
      sigmaCho: sigmaCho,
      params: kiloParametreleri,
    );

    final taslak = GlikozKaydi(
      kullaniciId: _profil.kullaniciId,
      tarihIso: DateTime.now().toIso8601String(),
      glikozMgDl: glikozMgDl,
      karbonhidratG: karbonhidratG,
      egzersizDk: egzersizDk,
      egzersizYogunlugu: egzersizYogunlugu,
      insulinU: insulinU,
      tahmin30Dk: double.parse(sonuc.tahminMgDl.toStringAsFixed(1)),
      altSinir95: double.parse(sonuc.altSinir95.toStringAsFixed(1)),
      ustSinir95: double.parse(sonuc.ustSinir95.toStringAsFixed(1)),
      durumEtiketi: sonuc.durumEtiketi,
      girisYontemi: girisYontemi,
      notMetni: notMetni,
      bulutSenkronMu: true,
    );

    final oncekiKayit = _kayitlar.isNotEmpty ? _kayitlar.first : null;
    await _db.glikozKaydiEkle(taslak);
    // Bulut senkronizasyonu çevrimdışıyken sesli yanıtı geciktirmesin diye arka planda çalışır.
    unawaited(
      BulutTakipServisi.ornek
          .kaydiSenkronizeEt(profil: _profil, kayit: taslak)
          .timeout(const Duration(seconds: 3), onTimeout: () => false),
    );
    unawaited(
      BulutTakipServisi.ornek
          .bekleyenBildirimleriSenkronizeEt()
          .timeout(const Duration(seconds: 3), onTimeout: () {}),
    );
    _kayitlar = await _db.glikozKayitlariniGetir(_profil.kullaniciId);
    // Alarm yeniden kurulumu sesli geri bildirimi geciktirmesin diye arka planda çalışır.
    unawaited(_alarmSayaciniGuncelle());

    final kritikKarar = KritikBildirimMotoru.degerlendir(
      yeniKayit: taslak,
      profil: _profil,
      oncekiKayit: oncekiKayit,
      sonBildirimZamani: _sonKritikBildirimZamani,
      sonBildirimTipi: _sonKritikBildirimTipi,
    );

    if (kritikKarar.gonderilmeliMi) {
      _kritikBildirimZamanlayici?.cancel();
      _bekleyenKritikBildirimVarMi = true;
      _kritikBildirimZamanlayici = Timer(const Duration(seconds: 5), () async {
        _bekleyenKritikBildirimVarMi = false;
        _sonKritikBildirimZamani = DateTime.now();
        _sonKritikBildirimTipi = kritikKarar.tip;
        await BulutTakipServisi.ornek.bildirimGonder(
          eslestirmeKodu: _profil.eslestirmeKodu,
          tip: kritikKarar.tip,
          baslik: kritikKarar.baslik,
          mesaj: kritikKarar.mesaj,
          seker: taslak.glikozMgDl,
          tahmin30Dk: taslak.tahmin30Dk,
          degisimHizi: kritikKarar.degisimHiziMgDlDk ?? 0.0,
          otomatikMi: true,
        );
        notifyListeners();
      });

      if (_profil.otomatikSesliOkuma) {
        await sesliOku(
          'Dikkat! Şeker ${glikozMgDl.round()}, 30 dakika tahmini ${taslak.tahmin30Dk.round()}. '
          'Yakınınıza otomatik uyarı gönderiyorum; iptal etmek isterseniz iptal et deyin.',
        );
      }
    } else if (_profil.otomatikSesliOkuma) {
      await sesliOku(
        'Kayıt eklendi. Mevcut şeker ${glikozMgDl.round()}, 30 dakika tahmini ${taslak.tahmin30Dk.round()} miligram desilitre, ${taslak.durumEtiketi}.',
      );
    }

    notifyListeners();
    return _kayitlar.first;
  }

  /// İnternet varken Gemini API, internet yokken öğrenen yerel motorla
  /// kullanıcı cümlesini çözer, eylemi uygular ve yanıtı seslendirir.
  Future<SesliEylemSonucu> akilliSesliKomutIsle(String cumle) async {
    final kucukCumle = cumle.toLowerCase();
    final takipciler = kucukCumle.contains('takip')
        ? await BulutTakipServisi.ornek
            .aktifTakipcileriGetir(_profil.eslestirmeKodu)
            .timeout(const Duration(milliseconds: 450), onTimeout: () => const [])
        : const <TakipciBilgisi>[];
    final sinir = DateTime.now().subtract(const Duration(hours: 24));
    final son24Saat = _kayitlar.where((k) {
      final t = DateTime.tryParse(k.tarihIso);
      return t != null && !t.isBefore(sinir);
    }).take(30);

    final sonGunOzeti = son24Saat.map((k) {
      final not = (k.notMetni ?? '').trim();
      final saat = k.tarihIso.length >= 16 ? k.tarihIso.substring(11, 16) : '';
      return '• Saat $saat: Şeker ${k.glikozMgDl.round()} mg/dL, '
          'KH ${k.karbonhidratG.round()} g, Egzersiz ${k.egzersizDk.round()} dk'
          '${not.isNotEmpty ? ', Öğün/Not: $not' : ''}';
    }).join('\n');

    final sonuc = await _sesBeyni.cumleyiIsle(
      cumle: cumle,
      kullaniciAdi: _profil.adSoyad,
      yemekKitabi: _yemekKitabi,
      aktifTakipciAdlari: takipciler.map((t) => '${t.adSoyad} (${t.rol})').toList(),
      konusmaTonu: _profil.asistanKonusmaTonu,
      asistanAdi: _profil.asistanAdi,
      sonSekerMgDl: sonKayit?.glikozMgDl,
      sonKayitlarOzeti:
          sonGunOzeti.isEmpty ? 'Son 24 saatte kayıt yok' : sonGunOzeti,
    );

    if (sonuc.yemekAdi != null) {
      _yemekKitabi = await _db.yemekKitabiniGetir();
    }

    switch (sonuc.niyet) {
      case 'sustur':
        await SesAsistaniServisi.ornek.konusmayiDurdur();
        break;
      case 'oturum_kapat':
        _canliSohbetAktif = false;
        break;
      case 'koyu_tema_ayarla':
        if (sonuc.koyuTemaMi != null) {
          await ayarlariGuncelle(standartKoyuTema: sonuc.koyuTemaMi);
        }
        break;
      case 'ekran_ac':
        _bekleyenAcilacakEkran = sonuc.ekranAdi;
        break;
      case 'iptal_et':
        bekleyenKritikBildirimIptalEt();
        break;
      case 'otomatik_bildirim_ayarla':
        if (sonuc.bildirimAktifMi != null) {
          await kritikBildirimAyarlariniGuncelle(
            kritikOtomatikBildirim: sonuc.bildirimAktifMi,
          );
        }
        break;
      case 'kontrolcuye_bildir':
        await BulutTakipServisi.ornek.bildirimGonder(
          eslestirmeKodu: _profil.eslestirmeKodu,
          tip: 'manuel_bilgi',
          baslik: '${_profil.adSoyad} Durum Paylaşımı',
          mesaj: '${_profil.adSoyad} iyi olduğunu ve durumunu paylaştı.',
          seker: sonKayit?.glikozMgDl ?? 110.0,
          tahmin30Dk: sonKayit?.tahmin30Dk ?? 110.0,
          otomatikMi: false,
        );
        break;
      case 'takipci_listele':
        final liste = await BulutTakipServisi.ornek.aktifTakipcileriGetir(
          _profil.eslestirmeKodu,
        );
        final mesaj = liste.isEmpty
            ? 'Şu anda sizi takip eden kimse görünmüyor.'
            : 'Sizi şu anda ${liste.map((t) => "${t.adSoyad} (${t.rol})").join(", ")} takip ediyor.';
        await sesliOku(mesaj);
        return SesliEylemSonucu(niyet: sonuc.niyet, yanitMetni: mesaj);
      case 'takipci_kaldir':
        final hedefAd = (sonuc.takipciAdi ?? '').toLowerCase();
        TakipciBilgisi? eslesen;
        for (final t in takipciler) {
          if (hedefAd.isNotEmpty && t.adSoyad.toLowerCase().contains(hedefAd.split(' ').first)) {
            eslesen = t;
            break;
          }
        }
        eslesen ??= takipciler.isNotEmpty ? takipciler.first : null;
        if (eslesen != null) {
          await BulutTakipServisi.ornek.takipciErisiminiKaldir(
            eslestirmeKodu: _profil.eslestirmeKodu,
            takipciId: eslesen.takipciId,
          );
        }
        break;
      case 'ozet_sor':
        if (!sonuc.geminiIleCozuldu || sonuc.yanitMetni.trim().isEmpty) {
          await sonDurumuSesliOku();
          return sonuc;
        }
        break;
      case 'mod_degistir':
        if (sonuc.modAdi != null) {
          await modDegistir(ErisebilirlikModu.koddanBul(sonuc.modAdi!));
        }
        break;
      case 'alarm_kur':
        if (sonuc.alarmSaat != null) {
          await alarmAyarlariniGuncelle(
            hatirlatmaAktif: true,
            hatirlatmaAraligiSaat: sonuc.alarmSaat!.clamp(1, 12),
          );
        }
        break;
      case 'son_kaydi_sil':
        if (_kayitlar.isNotEmpty && _kayitlar.first.id != null) {
          await _db.glikozKaydiSil(_kayitlar.first.id!, _profil.kullaniciId);
          _kayitlar = await _db.glikozKayitlariniGetir(_profil.kullaniciId);
          unawaited(_alarmSayaciniGuncelle());
          const msg = 'Son kayıt geçmişten silindi.';
          await sesliOku(msg);
          notifyListeners();
          return const SesliEylemSonucu(niyet: 'son_kaydi_sil', yanitMetni: msg);
        } else {
          const msg = 'Silinecek bir kayıt bulunamadı.';
          await sesliOku(msg);
          return const SesliEylemSonucu(niyet: 'son_kaydi_sil', yanitMetni: msg);
        }
      case 'son_kaydi_duzelt':
        if (_kayitlar.isNotEmpty && _kayitlar.first.id != null) {
          await _db.glikozKaydiSil(_kayitlar.first.id!, _profil.kullaniciId);
          _kayitlar = await _db.glikozKayitlariniGetir(_profil.kullaniciId);
        }
        if (sonuc.sekerMgDl != null ||
            sonuc.karbonhidratG != null ||
            sonuc.egzersizDk != null) {
          final kullanilacakSeker =
              sonuc.sekerMgDl ?? sonKayit?.glikozMgDl ?? 120.0;
          await yeniKayitEkle(
            glikozMgDl: kullanilacakSeker,
            karbonhidratG: sonuc.karbonhidratG ?? 0.0,
            egzersizDk: (sonuc.egzersizDk ?? 0).toDouble(),
            girisYontemi: 'sesli',
            notMetni: sonuc.yemekAdi != null
                ? 'Sesli öğün (düzeltme): ${sonuc.yemekAdi}'
                : 'Sesli düzeltme: $cumle',
          );
          if (sonuc.yanitMetni.trim().isNotEmpty &&
              (sonuc.geminiIleCozuldu || !_profil.otomatikSesliOkuma)) {
            await sesliOku(sonuc.yanitMetni);
          }
          return sonuc;
        }
        break;
      case 'kayit_ekle':
        if (sonuc.sekerMgDl != null ||
            sonuc.karbonhidratG != null ||
            sonuc.egzersizDk != null) {
          final kullanilacakSeker =
              sonuc.sekerMgDl ?? sonKayit?.glikozMgDl ?? 120.0;
          await yeniKayitEkle(
            glikozMgDl: kullanilacakSeker,
            karbonhidratG: sonuc.karbonhidratG ?? 0.0,
            egzersizDk: (sonuc.egzersizDk ?? 0).toDouble(),
            girisYontemi: 'sesli',
            notMetni: sonuc.yemekAdi != null
                ? 'Sesli öğün: ${sonuc.yemekAdi}'
                : 'Sesli kayıt: $cumle',
          );
          if (sonuc.yanitMetni.trim().isNotEmpty &&
              (sonuc.geminiIleCozuldu || !_profil.otomatikSesliOkuma)) {
            await sesliOku(sonuc.yanitMetni);
          }
          return sonuc;
        }
        break;
    }

    await sesliOku(sonuc.yanitMetni);
    notifyListeners();
    return sonuc;
  }

  /// Gerçek Türkçe mikrofon dinlemesini başlatır.
  Future<bool> mikrofonDinlemeyiBaslat({
    required void Function(String metin) onKismiSonuc,
    required void Function(String metin) onKesinSonuc,
    void Function(String hata)? onHata,
  }) async {
    final basladi = await SesAsistaniServisi.ornek.dinlemeyiBaslat(
      onKismiSonuc: onKismiSonuc,
      onKesinSonuc: onKesinSonuc,
      onHata: onHata,
    );
    notifyListeners();
    return basladi;
  }

  /// Aktif mikrofon dinlemesini durdurur.
  Future<void> mikrofonDinlemeyiDurdur() async {
    await SesAsistaniServisi.ornek.dinlemeyiDurdur();
    notifyListeners();
  }

  /// Gemini Live benzeri kesintisiz eller serbest sesli sohbet döngüsünü başlatır.
  ///
  /// Asistan konuşmasını bitirdiği anda mikrofon otomatik olarak yeniden açılır;
  /// kullanıcı konuşurken veya dokunduğunda asistan anında susup dinlemeye geçer.
  Future<void> canliSesliSohbetiBaslat() async {
    _canliSohbetAktif = true;
    _canliSesHatasi = '';
    _canliKismiMetin = '';
    SesAsistaniServisi.ornek.onKonusmaBitti = () {
      if (_canliSohbetAktif && !SesAsistaniServisi.ornek.dinliyor) {
        _canliDinlemeTurunuBaslat();
      }
    };
    await _canliDinlemeTurunuBaslat();
    notifyListeners();
  }

  /// Asistan o anda konuşuyorsa anında susturur ve dinlemeye geçer (Barge-In).
  Future<void> konusmayiKesVeDinle() async {
    await SesAsistaniServisi.ornek.konusmayiDurdur();
    if (!_canliSohbetAktif) {
      await canliSesliSohbetiBaslat();
      return;
    }
    await _canliDinlemeTurunuBaslat();
    notifyListeners();
  }

  /// Sürekli sesli sohbet oturumunu kapatır.
  Future<void> canliSesliSohbetiDurdur() async {
    _canliSohbetAktif = false;
    SesAsistaniServisi.ornek.onKonusmaBitti = null;
    await SesAsistaniServisi.ornek.konusmayiDurdur();
    await SesAsistaniServisi.ornek.dinlemeyiDurdur();
    notifyListeners();
  }

  Future<void> _canliDinlemeTurunuBaslat() async {
    if (!_canliSohbetAktif) return;
    _canliSesHatasi = '';
    final basladi = await SesAsistaniServisi.ornek.dinlemeyiBaslat(
      onKismiSonuc: (metin) {
        _canliKismiMetin = metin;
        notifyListeners();
      },
      onKesinSonuc: (metin) async {
        _canliKismiMetin = metin;
        notifyListeners();
        final eylem = await akilliSesliKomutIsle(metin);
        _canliAsistanYaniti = eylem.yanitMetni;
        if (eylem.niyet == 'oturum_kapat') {
          _canliSohbetAktif = false;
          SesAsistaniServisi.ornek.onKonusmaBitti = null;
        }
        notifyListeners();
      },
      onHata: (hata) {
        if (hata.isNotEmpty) {
          _canliSesHatasi = hata;
        }
        notifyListeners();
      },
      onDurdu: () {
        notifyListeners();
      },
    );

    if (!basladi) {
      _canliSohbetAktif = false;
      _canliSesHatasi = SesAsistaniServisi.ornek.sonHata.isNotEmpty
          ? SesAsistaniServisi.ornek.sonHata
          : 'Mikrofon başlatılamadı.';
      notifyListeners();
    }
  }

  /// Sesli metni ayrıştırır; özet veya yemek kitabı sorgusunu yanıtlar.
  Future<SesAyristirmaSonucu> sesliMetniIsle(String cumle) async {
    final sonuc = TurkceSesAyristirici.ayristir(cumle);
    if (sonuc.ozetIstegiMi) {
      await sonDurumuSesliOku();
    } else if (sonuc.yemekSorgusuMu) {
      final eslesen = _yemekKitabi.where(
        (y) => y.ad.toLowerCase().contains(sonuc.arananYemek),
      );
      if (eslesen.isNotEmpty) {
        final y = eslesen.first;
        await sesliOku('${y.ad}, ${y.porsiyon} için yaklaşık ${y.karbonhidratG.round()} gram karbonhidrat içerir.');
      } else {
        await sesliOku('Yemek kitabında bu öğün bulunamadı.');
      }
    }
    return sonuc;
  }

  /// Yemek kitabını filtreli döndürür ve yeni yemek eklenmesini sağlar.
  List<YemekOgesi> yemekAra(String arama, {bool sadeceSikYenen = false}) {
    final q = arama.trim().toLowerCase();
    return _yemekKitabi.where((y) {
      if (sadeceSikYenen && !y.sikYenenMi) return false;
      if (q.isNotEmpty && !y.ad.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  Future<void> yemekKitabinaEkle(YemekOgesi yemek) async {
    await _db.yemekEkle(yemek);
    _yemekKitabi = await _db.yemekKitabiniGetir();
    notifyListeners();
  }

  /// Takipçi (doktor/yakın) eşleştirme kodunu yalnızca Firestore'dan doğrular
  /// ve o hastanın izole verisiyle takipçi paneline geçirir.
  Future<bool> takipciOlarakBaglan(
    String kod, {
    String takipciAdi = 'Yakın / Doktor',
    String takipciRolu = 'Yakın',
  }) async {
    final hasta = await BulutTakipServisi.ornek.hastaProfiliniGetir(kod);
    if (hasta != null) {
      _takipEdilenHasta = hasta;
      _takipciModuMu = true;
      _girisYapildiMi = true;
      if (_aktifTakipciId.isEmpty) {
        _aktifTakipciId = 'tkp_${DateTime.now().millisecondsSinceEpoch}';
      }
      await BulutTakipServisi.ornek.takipciKaydet(
        eslestirmeKodu: hasta.eslestirmeKodu,
        takipciId: _aktifTakipciId,
        adSoyad: takipciAdi,
        rol: takipciRolu,
      );
      await HatirlatmaServisi.ornek.canliTakipSabitBildirimiGoster(
        hasta.adSoyad,
      );
      await _takipciBildirimAboneligi?.cancel();
      _takipciBildirimAboneligi = BulutTakipServisi.ornek
          .canliBildirimlerAkisi(hasta.eslestirmeKodu)
          .listen((liste) async {
        for (final b in liste) {
          if (!b.okunduMu && !_gosterilenBildirimIdleri.contains(b.id)) {
            _gosterilenBildirimIdleri.add(b.id);
            await HatirlatmaServisi.ornek.anlikTakipciUyarisiGoster(
              baslik: b.baslik,
              mesaj: b.mesaj,
            );
          }
        }
      });
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Hasta profilinden takipçi listesini canlı izlemek için akış döndürür.
  Stream<List<TakipciBilgisi>> aktifTakipcilerAkisi() {
    return BulutTakipServisi.ornek.aktifTakipcilerAkisi(
      _profil.eslestirmeKodu,
    );
  }

  /// Hasta seçtiği takipçinin erişimini iptal eder.
  Future<bool> takipciErisiminiKaldir(String takipciId) {
    return BulutTakipServisi.ornek.takipciErisiminiKaldir(
      eslestirmeKodu: _profil.eslestirmeKodu,
      takipciId: takipciId,
    );
  }

  /// Takipçi paneli için canlı bildirim akışı.
  Stream<List<BulutBildirimKaydi>> takipciBildirimAkisi() {
    return BulutTakipServisi.ornek.canliBildirimlerAkisi(
      _takipEdilenHasta?.eslestirmeKodu ?? _profil.eslestirmeKodu,
    );
  }

  /// Takipçinin erişiminin hâlâ aktif olup olmadığını canlı izler.
  Stream<bool> takipciErisimDurumuAkisi() {
    return BulutTakipServisi.ornek.takipciAktifMiAkisi(
      _takipEdilenHasta?.eslestirmeKodu ?? _profil.eslestirmeKodu,
      _aktifTakipciId,
    );
  }

  void takipciModundanCik() {
    _takipciModuMu = false;
    _takipEdilenHasta = null;
    _takipciBildirimAboneligi?.cancel();
    _takipciBildirimAboneligi = null;
    HatirlatmaServisi.ornek.canliTakipSabitBildiriminiKapat();
    HatirlatmaServisi.ornek.alarmiSustur();
    if (_profil.kullaniciId == 0) {
      _girisYapildiMi = false;
    }
    notifyListeners();
  }

  /// Son glikoz, öğün ve 30 dk eğilim özetini seslendirir.
  Future<void> sonDurumuSesliOku() async {
    final son = sonKayit;
    if (son == null) {
      await sesliOku('Henüz kayıtlı glikoz ölçümü veya öğün bulunmamaktadır.');
      return;
    }
    final not = (son.notMetni ?? '').trim();
    final ogunBilgisi = son.karbonhidratG > 0 || not.isNotEmpty
        ? ' Son öğün: ${son.karbonhidratG.round()} gram karbonhidrat${not.isNotEmpty ? " ($not)" : ""}.'
        : '';
    await sesliOku(
      'Son ölçüm ${son.glikozMgDl.round()} miligram desilitre, durum ${son.durumEtiketi}. '
      '30 dakikalık tahmin ${son.tahmin30Dk.round()} miligram desilitre.$ogunBilgisi',
    );
  }

  Future<void> sesliOku(String metin) async {
    _sonSesAltYazisi = metin;
    await SesAsistaniServisi.ornek.sesliOku(metin, hiz: _profil.sesHizi);
    notifyListeners();
  }

  /// Ortalama glikoz, hedef aralık yüzdesi (TIR) ve hipo/hiper sayılarını hesaplar.
  Map<String, dynamic> istatistikOzeti() {
    if (_kayitlar.isEmpty) {
      return {'ortalama': 0, 'tir': 0, 'hipo': 0, 'hiper': 0, 'toplam': 0};
    }
    var toplam = 0.0;
    var hedefte = 0;
    var hipo = 0;
    var hiper = 0;
    for (final k in _kayitlar) {
      toplam += k.glikozMgDl;
      if (k.glikozMgDl < _profil.hedefAlt) {
        hipo++;
      } else if (k.glikozMgDl > _profil.hedefUst) {
        hiper++;
      } else {
        hedefte++;
      }
    }
    return {
      'ortalama': (toplam / _kayitlar.length).round(),
      'tir': ((hedefte / _kayitlar.length) * 100).round(),
      'hipo': hipo,
      'hiper': hiper,
      'toplam': _kayitlar.length,
    };
  }

  /// Tüm kayıtları CSV tablo metni olarak dışa aktarır.
  String csvRaporuUret() {
    final satirlar = <String>[
      'Tarih,Glikoz(mg/dL),Karbonhidrat(g),Egzersiz(dk),Insulin(U),Tahmin30dk,Durum',
    ];
    for (final k in _kayitlar) {
      satirlar.add(
        '${k.tarihIso},${k.glikozMgDl},${k.karbonhidratG},${k.egzersizDk},${k.insulinU},${k.tahmin30Dk},${k.durumEtiketi}',
      );
    }
    return satirlar.join('\n');
  }

  /// Tüm kayıtları gerçek `.csv` dosyasına yazıp sistem paylaşım menüsünü açar.
  Future<void> csvDosyasiniPaylas() async {
    final csv = csvRaporuUret();
    final dizin = await getTemporaryDirectory();
    final dosya = File('${dizin.path}/glikoses_rapor.csv');
    await dosya.writeAsString(csv);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(dosya.path)],
        text: 'GlikoSes Glikoz Takip Raporu (Bilgilendirme Amaçlıdır)',
      ),
    );
  }

  /// Takipçi ekranı için 6 haneli kod üzerinden canlı Firestore akışı döndürür.
  Stream<List<GlikozKaydi>> takipciCanliAkisi() {
    return BulutTakipServisi.ornek.canliOlcumAkisi(
      _takipEdilenHasta?.eslestirmeKodu ?? _profil.eslestirmeKodu,
    );
  }

  Future<void> verileriSifirla() async {
    await _db.tumKayitlariTemizle(_profil.kullaniciId);
    _kayitlar = [];
    notifyListeners();
  }
}
