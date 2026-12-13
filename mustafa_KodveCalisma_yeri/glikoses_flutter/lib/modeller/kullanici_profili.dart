import 'erisebilirlik_modu.dart';

/// Kullanıcının kişisel bilgileri, hedef aralıkları, takipçi eşleştirme kodu
/// ve aktif erişilebilirlik tercihlerini tutan profil modeli.
class KullaniciProfili {
  const KullaniciProfili({
    this.kullaniciId = 0,
    required this.adSoyad,
    this.eposta = '',
    required this.diyabetTipi,
    required this.hedefAlt,
    required this.hedefUst,
    required this.eslestirmeKodu,
    required this.aktifMod,
    required this.renkProfili,
    this.yasGrubu = 'Yetişkin',
    this.kiloKg = 70.0,
    this.gunlukOlcumHedefi = 4,
    this.hatirlatmaAktif = true,
    this.hatirlatmaAraligiSaat = 4,
    this.alarmSesiTipi = 'alarm',
    this.insulinKullaniyorMu = true,
    this.sesHizi = 1.0,
    this.yaziOlcegi = 1.0,
    this.standartKoyuTema = false,
    this.otomatikSesliOkuma = true,
    this.taramaDeseniAktif = true,
    this.sesTusuylaBaslat = true,
    this.kritikOtomatikBildirim = false,
    this.kritikBildirimKapsami = 'kritik_ve_egilim',
    this.kritikBeklemeDakika = 15,
    this.asistanKonusmaTonu = 'samimi',
    this.asistanSesiCinsiyet = 'kadin',
    this.ozelAlarmSaatleri = const [],
  });

  final int kullaniciId;
  final String adSoyad;
  final String eposta;
  final String diyabetTipi;
  final double hedefAlt;
  final double hedefUst;

  /// Takipçi (doktor/yakın) cihazının canlı takip için gireceği benzersiz 6 haneli kod.
  final String eslestirmeKodu;
  final ErisebilirlikModu aktifMod;
  final RenkKorluguProfili renkProfili;
  final String yasGrubu;
  final double kiloKg;
  final int gunlukOlcumHedefi;
  final bool hatirlatmaAktif;
  final int hatirlatmaAraligiSaat;
  final String alarmSesiTipi;
  final bool insulinKullaniyorMu;
  final double sesHizi;
  final double yaziOlcegi;
  final bool standartKoyuTema;
  final bool otomatikSesliOkuma;
  final bool taramaDeseniAktif;
  final bool sesTusuylaBaslat;

  /// Kritik değer (<70 / >180) veya ani eğilimde takipçiye otomatik uyarı gönderilsin mi?
  final bool kritikOtomatikBildirim;

  /// `'sadece_kritik'` veya `'kritik_ve_egilim'`.
  final String kritikBildirimKapsami;

  /// Aynı tip otomatik uyarılar arası bekleme süresi (dakika).
  final int kritikBeklemeDakika;

  /// Asistan konuşma tonu: `'samimi'` veya `'resmi'`.
  final String asistanKonusmaTonu;

  /// Asistan ses kişiliği: `'kadin'` (Dilvin) veya `'erkek'` (Srp).
  final String asistanSesiCinsiyet;

  /// Kullanıcının elle seçtiği özel alarm saatleri (`["09:00", "13:00", ...]`).
  final List<String> ozelAlarmSaatleri;

  /// Seçili sese göre aktif asistan adı.
  String get asistanAdi => asistanSesiCinsiyet == 'erkek' ? 'Srp' : 'Dilvin';

  static const KullaniciProfili bos = KullaniciProfili(
    kullaniciId: 0,
    adSoyad: '',
    eposta: '',
    diyabetTipi: 'Tip 1 Diyabet',
    hedefAlt: 70.0,
    hedefUst: 180.0,
    eslestirmeKodu: '',
    aktifMod: ErisebilirlikModu.standart,
    renkProfili: RenkKorluguProfili.normal,
  );

  KullaniciProfili kopyala({
    int? kullaniciId,
    String? adSoyad,
    String? eposta,
    String? diyabetTipi,
    double? hedefAlt,
    double? hedefUst,
    String? eslestirmeKodu,
    ErisebilirlikModu? aktifMod,
    RenkKorluguProfili? renkProfili,
    String? yasGrubu,
    double? kiloKg,
    int? gunlukOlcumHedefi,
    bool? hatirlatmaAktif,
    int? hatirlatmaAraligiSaat,
    String? alarmSesiTipi,
    bool? insulinKullaniyorMu,
    double? sesHizi,
    double? yaziOlcegi,
    bool? standartKoyuTema,
    bool? otomatikSesliOkuma,
    bool? taramaDeseniAktif,
    bool? sesTusuylaBaslat,
    bool? kritikOtomatikBildirim,
    String? kritikBildirimKapsami,
    int? kritikBeklemeDakika,
    String? asistanKonusmaTonu,
    String? asistanSesiCinsiyet,
    List<String>? ozelAlarmSaatleri,
  }) {
    return KullaniciProfili(
      kullaniciId: kullaniciId ?? this.kullaniciId,
      adSoyad: adSoyad ?? this.adSoyad,
      eposta: eposta ?? this.eposta,
      diyabetTipi: diyabetTipi ?? this.diyabetTipi,
      hedefAlt: hedefAlt ?? this.hedefAlt,
      hedefUst: hedefUst ?? this.hedefUst,
      eslestirmeKodu: eslestirmeKodu ?? this.eslestirmeKodu,
      aktifMod: aktifMod ?? this.aktifMod,
      renkProfili: renkProfili ?? this.renkProfili,
      yasGrubu: yasGrubu ?? this.yasGrubu,
      kiloKg: kiloKg ?? this.kiloKg,
      gunlukOlcumHedefi: gunlukOlcumHedefi ?? this.gunlukOlcumHedefi,
      hatirlatmaAktif: hatirlatmaAktif ?? this.hatirlatmaAktif,
      hatirlatmaAraligiSaat: hatirlatmaAraligiSaat ?? this.hatirlatmaAraligiSaat,
      alarmSesiTipi: alarmSesiTipi ?? this.alarmSesiTipi,
      insulinKullaniyorMu: insulinKullaniyorMu ?? this.insulinKullaniyorMu,
      sesHizi: sesHizi ?? this.sesHizi,
      yaziOlcegi: yaziOlcegi ?? this.yaziOlcegi,
      standartKoyuTema: standartKoyuTema ?? this.standartKoyuTema,
      otomatikSesliOkuma: otomatikSesliOkuma ?? this.otomatikSesliOkuma,
      taramaDeseniAktif: taramaDeseniAktif ?? this.taramaDeseniAktif,
      sesTusuylaBaslat: sesTusuylaBaslat ?? this.sesTusuylaBaslat,
      kritikOtomatikBildirim:
          kritikOtomatikBildirim ?? this.kritikOtomatikBildirim,
      kritikBildirimKapsami:
          kritikBildirimKapsami ?? this.kritikBildirimKapsami,
      kritikBeklemeDakika: kritikBeklemeDakika ?? this.kritikBeklemeDakika,
      asistanKonusmaTonu: asistanKonusmaTonu ?? this.asistanKonusmaTonu,
      asistanSesiCinsiyet: asistanSesiCinsiyet ?? this.asistanSesiCinsiyet,
      ozelAlarmSaatleri: ozelAlarmSaatleri ?? this.ozelAlarmSaatleri,
    );
  }
}
