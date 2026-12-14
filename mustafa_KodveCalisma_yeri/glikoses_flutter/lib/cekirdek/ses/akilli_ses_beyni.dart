import 'dart:io';

import '../../modeller/yemek_ogesi.dart';
import '../../servisler/gemini_ses_servisi.dart';
import '../../veritabani/veritabani_yardimcisi.dart';

/// Çok turlu sesli diyalogda beklenen yanıt bağlamı.
enum DiyalogBeklentisi {
  yok,
  bilinmeyenYemekKhBekleniyor,
  sekerTamamlamaBekleniyor,
}

/// Asistanın bir cümleyi çözümledikten sonra ürettiği eylem planı.
class SesliEylemSonucu {
  final String niyet;
  final double? sekerMgDl;
  final double? karbonhidratG;
  final int? egzersizDk;
  final String? yemekAdi;
  final double? porsiyonCarpani;
  final String? ekranAdi;
  final String? modAdi;
  final int? alarmSaat;
  final String? takipciAdi;
  final bool? bildirimAktifMi;
  final bool? koyuTemaMi;
  final String yanitMetni;
  final bool geminiIleCozuldu;
  final DiyalogBeklentisi sonrakiBeklenti;
  final String? bekleyenYemekAdi;

  const SesliEylemSonucu({
    required this.niyet,
    required this.yanitMetni,
    this.sekerMgDl,
    this.karbonhidratG,
    this.egzersizDk,
    this.yemekAdi,
    this.porsiyonCarpani,
    this.ekranAdi,
    this.modAdi,
    this.alarmSaat,
    this.takipciAdi,
    this.bildirimAktifMi,
    this.koyuTemaMi,
    this.geminiIleCozuldu = false,
    this.sonrakiBeklenti = DiyalogBeklentisi.yok,
    this.bekleyenYemekAdi,
  });
}

/// İnternet varken Gemini API'yi birincil yol olarak kullanan ve öğrendiklerini
/// yerel SQLite belleğine kaydederek internetsiz motoru güçlendiren ses beyni.
class AkilliSesBeyni {
  AkilliSesBeyni({
    GeminiSesServisi? geminiServisi,
    VeritabaniYardimcisi? veritabani,
  })  : _gemini = geminiServisi ?? GeminiSesServisi(),
        _db = veritabani ?? VeritabaniYardimcisi.ornek;

  final GeminiSesServisi _gemini;
  final VeritabaniYardimcisi _db;

  DiyalogBeklentisi _beklenti = DiyalogBeklentisi.yok;
  String? _bekleyenYemekAdi;
  double _bekleyenPorsiyon = 1.0;
  String? _oncekiSoru;
  final List<Map<String, String>> _sohbetGecmisi = [];

  DiyalogBeklentisi get aktifBeklenti => _beklenti;

  void _gecmiseEkle(String rol, String metin) {
    _sohbetGecmisi.add({'rol': rol, 'metin': metin});
    if (_sohbetGecmisi.length > 6) {
      _sohbetGecmisi.removeAt(0);
    }
  }

  void diyalogBaglaminiSifirla() {
    _beklenti = DiyalogBeklentisi.yok;
    _bekleyenYemekAdi = null;
    _bekleyenPorsiyon = 1.0;
    _oncekiSoru = null;
  }

  /// Kullanıcı cümlesini çözer:
  /// 1) Önce bekleyen çok turlu diyalog yanıtını kontrol eder.
  /// 2) İnternet + Gemini API müsaitse birincil yol olarak Gemini'ye sorar ve
  ///    sonucu yerel SQLite `ogrenilen_ifadeler` / `yemek_kitabi` tablolarına öğretir.
  /// 3) İnternet yoksa veya Gemini başarısız olursa öğrenilmiş SQLite hafızası +
  ///    Türkçe porsiyon/niyet kurallarıyla çevrimdışı çözer.
  Future<SesliEylemSonucu> cumleyiIsle({
    required String cumle,
    required String kullaniciAdi,
    required List<YemekOgesi> yemekKitabi,
    required List<String> aktifTakipciAdlari,
    required String konusmaTonu,
    String asistanAdi = 'Dilvin',
    double? sonSekerMgDl,
    String? sonKayitlarOzeti,
    bool cevrimeIciDene = true,
  }) async {
    final temiz = cumle.trim();
    final kucuk = temiz.toLowerCase();

    // Anlık konuşma kesme ("sus / dur / beni dinle") ve kapatma komutları
    if (kucuk == 'sus' ||
        kucuk == 'dur' ||
        kucuk.contains('beni dinle') ||
        kucuk.contains('sus ve dinle')) {
      return const SesliEylemSonucu(
        niyet: 'sustur',
        yanitMetni: 'Tamam, dinliyorum.',
      );
    }
    if (kucuk == 'kapat' ||
        kucuk.contains('görüşürüz') ||
        kucuk.contains('tamam bitti') ||
        kucuk.contains('sohbeti bitir')) {
      return const SesliEylemSonucu(
        niyet: 'oturum_kapat',
        yanitMetni: 'Görüşürüz, ihtiyacın olduğunda buradayım.',
      );
    }

    // 0. Çok turlu bekleyen yanıt varsa (ör. bilinmeyen yemeğin KH gramı sorulduysa)
    if (_beklenti == DiyalogBeklentisi.bilinmeyenYemekKhBekleniyor &&
        _bekleyenYemekAdi != null) {
      final sayi = _ilkSayiyiCikar(kucuk);
      if (sayi != null && sayi >= 0 && sayi <= 300) {
        final yemekAd = _bekleyenYemekAdi!;
        final toplamKh = sayi * _bekleyenPorsiyon;
        await _db.yemekEkle(
          YemekOgesi(
            ad: yemekAd,
            porsiyon: '1 porsiyon (kullanıcı öğretti)',
            karbonhidratG: sayi,
            glisemikEtki: 'Orta (Öğrenilen)',
            sikYenenMi: true,
          ),
        );
        diyalogBaglaminiSifirla();
        return SesliEylemSonucu(
          niyet: 'kayit_ekle',
          karbonhidratG: toplamKh,
          yemekAdi: yemekAd,
          porsiyonCarpani: _bekleyenPorsiyon,
          yanitMetni:
              '$yemekAd için ${toplamKh.round()} gram karbonhidrat kaydedildi ve yemek kitabına eklendi.',
        );
      }
      if (kucuk.contains('fotoğraf') || kucuk.contains('kamera')) {
        diyalogBaglaminiSifirla();
        return const SesliEylemSonucu(
          niyet: 'ekran_ac',
          ekranAdi: 'kamera',
          yanitMetni: 'Tabak fotoğrafı ekranını açıyorum.',
        );
      }
    }

    // 1. İNTERNET VARKEN BİRİNCİL YOL: Hızlı DNS kontrolü + Gemini API
    if (cevrimeIciDene) {
      var internetVar = false;
      try {
        final lookup = await InternetAddress.lookup('generativelanguage.googleapis.com')
            .timeout(const Duration(milliseconds: 250));
        internetVar = lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
      } catch (_) {
        internetVar = false;
      }
      final geminiYanit = internetVar
          ? await _gemini.cumleyiCozumle(
        kullaniciCumlesi: temiz,
        kullaniciAdi: kullaniciAdi,
        mevcutYemekAdlari: yemekKitabi.map((y) => y.ad).toList(),
        aktifTakipciAdlari: aktifTakipciAdlari,
        konusmaTonu: konusmaTonu,
        asistanAdi: asistanAdi,
        sonSekerMgDl: sonSekerMgDl,
        sonKayitlarOzeti: sonKayitlarOzeti,
        oncekiAsistanSorusu: _oncekiSoru,
        sohbetGecmisi: _sohbetGecmisi,
      )
          : null;

      if (geminiYanit != null) {
        _gecmiseEkle('kullanici', temiz);
        _gecmiseEkle('asistan', geminiYanit.yanitMetni);
        // Öğrenme köprüsü: çevrimiçi çözülen ifadeyi çevrimdışı motor için kaydet.
        await _db.ogrenilenIfadeKaydet(
          kalipMetni: kucuk,
          niyetKodu: geminiYanit.niyet,
          cikarilanJson: geminiYanit.toJson(),
        );

        var hesaplananKh = geminiYanit.karbonhidratG;
        final carpan = (geminiYanit.porsiyonCarpani != null && geminiYanit.porsiyonCarpani! > 0)
            ? geminiYanit.porsiyonCarpani!
            : 1.0;
        if (hesaplananKh == null &&
            geminiYanit.yemekAdi != null &&
            geminiYanit.tahminEdilenYemekKhG != null) {
          hesaplananKh = geminiYanit.tahminEdilenYemekKhG! * carpan;
        }

        // Kitapta olmayan yeni yemeği (Gemini karbonhidratG döndürse bile) yerel yemek kitabına öğret.
        if (geminiYanit.yemekAdi != null &&
            geminiYanit.yemekAdi!.trim().isNotEmpty &&
            !geminiYanit.yemekAdi!.contains(',')) {
          final birimKh = geminiYanit.tahminEdilenYemekKhG ??
              (hesaplananKh != null ? hesaplananKh / carpan : null);
          if (birimKh != null) {
            final temizAd = geminiYanit.yemekAdi!
                .replaceFirst(RegExp(r'^\d+(?:[.,]\d+)?\s*(?:adet|tane|porsiyon|tabak|dilim|bardak)?\s*', caseSensitive: false), '')
                .trim();
            if (temizAd.isNotEmpty) {
              final kitaptaVar = yemekKitabi.any(
                (y) => y.ad.toLowerCase() == temizAd.toLowerCase(),
              );
              if (!kitaptaVar) {
                await _db.yemekEkle(
                  YemekOgesi(
                    ad: temizAd[0].toUpperCase() + temizAd.substring(1),
                    porsiyon: '1 porsiyon (Asistan öğretti)',
                    karbonhidratG: birimKh,
                    glisemikEtki: 'Orta (Öğrenilen)',
                  ),
                );
              }
            }
          }
        }

        _oncekiSoru = geminiYanit.eksikBilgiSorusu;
        return SesliEylemSonucu(
          niyet: geminiYanit.niyet,
          sekerMgDl: geminiYanit.sekerMgDl,
          karbonhidratG: hesaplananKh,
          egzersizDk: geminiYanit.egzersizDk,
          yemekAdi: geminiYanit.yemekAdi,
          porsiyonCarpani: geminiYanit.porsiyonCarpani,
          ekranAdi: geminiYanit.ekranAdi,
          modAdi: geminiYanit.modAdi,
          alarmSaat: geminiYanit.alarmSaat,
          takipciAdi: geminiYanit.takipciAdi,
          bildirimAktifMi: geminiYanit.bildirimAktifMi,
          koyuTemaMi: geminiYanit.koyuTemaMi,
          yanitMetni: geminiYanit.yanitMetni.isNotEmpty
              ? geminiYanit.yanitMetni
              : 'İsteğiniz işlendi.',
          geminiIleCozuldu: true,
        );
      }
    }

    // 2. İNTERNET YOKKEN YEDEK YOL: Öğrenilmiş SQLite Hafızası
    final ogrenilmis = await _db.ogrenilenIfadeBul(kucuk);
    if (ogrenilmis != null) {
      final yanit = GeminiSesYaniti.fromJson(ogrenilmis);
      return SesliEylemSonucu(
        niyet: yanit.niyet,
        sekerMgDl: yanit.sekerMgDl,
        karbonhidratG: yanit.karbonhidratG,
        egzersizDk: yanit.egzersizDk,
        yemekAdi: yanit.yemekAdi,
        porsiyonCarpani: yanit.porsiyonCarpani,
        ekranAdi: yanit.ekranAdi,
        modAdi: yanit.modAdi,
        alarmSaat: yanit.alarmSaat,
        takipciAdi: yanit.takipciAdi,
        bildirimAktifMi: yanit.bildirimAktifMi,
        yanitMetni: yanit.yanitMetni,
      );
    }

    // 3. YEREL KURAL VE PORSİYON MOTORU (Tamamen Çevrimdışı)
    return _yerelKurallarlaCoz(
      cumle: temiz,
      kucuk: kucuk,
      yemekKitabi: yemekKitabi,
      aktifTakipciAdlari: aktifTakipciAdlari,
      konusmaTonu: konusmaTonu,
    );
  }

  SesliEylemSonucu _yerelKurallarlaCoz({
    required String cumle,
    required String kucuk,
    required List<YemekOgesi> yemekKitabi,
    required List<String> aktifTakipciAdlari,
    required String konusmaTonu,
  }) {
    if (kucuk.contains('iptal') || kucuk.contains('gönderme')) {
      return const SesliEylemSonucu(
        niyet: 'iptal_et',
        yanitMetni: 'Bekleyen otomatik bildirim iptal edildi.',
      );
    }

    if ((kucuk.contains('sil') && !kucuk.contains('takipçi')) ||
        kucuk.contains('geri al') ||
        (kucuk.contains('yanlış') && kucuk.contains('kayıt'))) {
      return const SesliEylemSonucu(
        niyet: 'son_kaydi_sil',
        yanitMetni: 'Son kayıt geçmişten silindi.',
      );
    }

    if (kucuk.contains('kim') && kucuk.contains('takip')) {
      final liste = aktifTakipciAdlari.isEmpty
          ? 'Şu anda sizi takip eden kimse görünmüyor.'
          : 'Sizi şu anda ${aktifTakipciAdlari.join(", ")} takip ediyor.';
      return SesliEylemSonucu(niyet: 'takipci_listele', yanitMetni: liste);
    }

    if ((kucuk.contains('takibini kaldır') ||
            kucuk.contains('takipçiyi sil') ||
            kucuk.contains('erişimini kes') ||
            kucuk.contains('takipçi kaldır')) &&
        aktifTakipciAdlari.isNotEmpty) {
      String? hedef;
      for (final ad in aktifTakipciAdlari) {
        final ilkKelime = ad.split(' ').first.toLowerCase();
        if (kucuk.contains(ilkKelime)) {
          hedef = ad;
          break;
        }
      }
      hedef ??= aktifTakipciAdlari.first;
      return SesliEylemSonucu(
        niyet: 'takipci_kaldir',
        takipciAdi: hedef,
        yanitMetni: '$hedef için takip erişimini kaldırıyorum.',
      );
    }

    if (kucuk.contains('otomatik bildirim') ||
        (kucuk.contains('yakın') && kucuk.contains('bildir'))) {
      if (kucuk.contains('kapat') || kucuk.contains('durdur')) {
        return const SesliEylemSonucu(
          niyet: 'otomatik_bildirim_ayarla',
          bildirimAktifMi: false,
          yanitMetni: 'Kritik durumda otomatik yakın bildirimi kapatıldı.',
        );
      }
      if (kucuk.contains('aç') || kucuk.contains('aktif')) {
        return const SesliEylemSonucu(
          niyet: 'otomatik_bildirim_ayarla',
          bildirimAktifMi: true,
          yanitMetni:
              'Kritik ve ani değişimlerde otomatik yakın bildirimi açıldı.',
        );
      }
      return const SesliEylemSonucu(
        niyet: 'kontrolcuye_bildir',
        yanitMetni: 'Yakınınıza iyi olduğunuz bilgisi gönderiliyor.',
      );
    }

    if (kucuk.contains('özet') ||
        kucuk.contains('durumum nasıl') ||
        kucuk.contains('ne yedim') ||
        kucuk.contains('son yemek') ||
        kucuk.contains('son öğün')) {
      return const SesliEylemSonucu(
        niyet: 'ozet_sor',
        yanitMetni: 'Son ölçümlerinizi ve öğününüzü özetliyorum.',
      );
    }

    if (kucuk.contains('yemek kitabı') && !kucuk.contains('yedim')) {
      return const SesliEylemSonucu(
        niyet: 'ekran_ac',
        ekranAdi: 'yemek_kitabi',
        yanitMetni: 'Yemek kitabını açıyorum.',
      );
    }
    if (kucuk.contains('ayarlar') || kucuk.contains('ayarları aç')) {
      return const SesliEylemSonucu(
        niyet: 'ekran_ac',
        ekranAdi: 'ayarlar',
        yanitMetni: 'Ayarlar ekranını açıyorum.',
      );
    }
    if (kucuk.contains('profil')) {
      return const SesliEylemSonucu(
        niyet: 'ekran_ac',
        ekranAdi: 'profil',
        yanitMetni: 'Profil ekranını açıyorum.',
      );
    }
    if (kucuk.contains('geçmiş')) {
      return const SesliEylemSonucu(
        niyet: 'ekran_ac',
        ekranAdi: 'gecmis',
        yanitMetni: 'Geçmiş ölçümlerinizi açıyorum.',
      );
    }

    final carpan = porsiyonCarpaniniCikar(kucuk);
    final sekerEslesme = RegExp(
      r'(?:şeker(?:im)?|ölçüm(?:üm)?|glikoz(?:um)?)\s*(?:değeri)?\s*(\d+(?:[.,]\d+)?)',
      caseSensitive: false,
    ).firstMatch(kucuk);
    final khEslesme = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:g|gr|gram)?\s*(?:karbonhidrat|kh)',
      caseSensitive: false,
    ).firstMatch(kucuk);
    final egzersizEslesme = RegExp(
      r'(\d+)\s*(?:dk|dakika)\s*(?:yürüyüş|egzersiz|koşu|spor)?',
      caseSensitive: false,
    ).firstMatch(kucuk);

    final mmolMu = RegExp(
      r'(?:mmol|milimol|milli\s*mol|mol\s*/?\s*(?:l|lt|litre))',
      caseSensitive: false,
    ).hasMatch(kucuk);
    double? seker = sekerEslesme != null
        ? double.tryParse(sekerEslesme.group(1)!.replaceAll(',', '.'))
        : null;
    if (seker != null && mmolMu && seker > 0 && seker <= 40) {
      seker = double.parse((seker * 18.0182).toStringAsFixed(1));
    }
    double? kh = khEslesme != null
        ? double.tryParse(khEslesme.group(1)!.replaceAll(',', '.'))
        : null;
    final int? egzersiz =
        egzersizEslesme != null ? int.tryParse(egzersizEslesme.group(1)!) : null;

    // Cümlede eşleşen yemek var mı? (Önce tam ad, yoksa çekirdek besin kelimesi)
    YemekOgesi? bulunanYemek;
    for (final y in yemekKitabi) {
      if (kucuk.contains(y.ad.toLowerCase())) {
        bulunanYemek = y;
        break;
      }
    }
    if (bulunanYemek == null) {
      const genelKelimeler = {
        'tabak',
        'porsiyon',
        'dilim',
        'bardak',
        'kaşık',
        'gram',
        'adet',
        'tane',
        'çorbası',
        'yemeği',
        'sade',
        'haşlanmış',
        'kızarmış',
        'fırın',
      };
      for (final y in yemekKitabi) {
        final parcalar = y.ad
            .toLowerCase()
            .split(RegExp(r'[\s,/()-]+'))
            .where((w) => w.length >= 4 && !genelKelimeler.contains(w));
        if (parcalar.any((w) => kucuk.contains(w))) {
          bulunanYemek = y;
          break;
        }
      }
    }

    if (bulunanYemek != null) {
      kh ??= bulunanYemek.karbonhidratG * carpan;
      if (kucuk.contains('kaç') || kucuk.contains('ne kadar')) {
        return SesliEylemSonucu(
          niyet: 'yemek_sor',
          yemekAdi: bulunanYemek.ad,
          porsiyonCarpani: carpan,
          karbonhidratG: kh,
          yanitMetni:
              '${carpan == 1.0 ? "" : "${carpan.toStringAsFixed(carpan % 1 == 0 ? 0 : 1)} porsiyon "}${bulunanYemek.ad} yaklaşık ${kh.round()} gram karbonhidrat içerir.',
        );
      }
    }

    // "Yedim / içtim" dedi ama yemek kitabında yoksa ve internet de kapalıysa sorarak öğren
    if ((kucuk.contains('yedim') || kucuk.contains('içtim')) &&
        kh == null &&
        bulunanYemek == null) {
      final adAdayi = _bilinmeyenYemekAdiniCikar(cumle);
      _beklenti = DiyalogBeklentisi.bilinmeyenYemekKhBekleniyor;
      _bekleyenYemekAdi = adAdayi;
      _bekleyenPorsiyon = carpan;
      final soru =
          'Şu an internet yok ve "$adAdayi" yemek kitabında kayıtlı değil. Kaç gram karbonhidrat olduğunu söyleyebilir misiniz veya tabak fotoğrafı çekelim mi?';
      _oncekiSoru = soru;
      return SesliEylemSonucu(
        niyet: 'sohbet',
        yemekAdi: adAdayi,
        porsiyonCarpani: carpan,
        yanitMetni: soru,
        sonrakiBeklenti: DiyalogBeklentisi.bilinmeyenYemekKhBekleniyor,
        bekleyenYemekAdi: adAdayi,
      );
    }

    // Tek başına sayı söylendiyse ve başka ipucu yoksa glikoz varsay
    if (seker == null && kh == null && egzersiz == null) {
      final tekSayi = RegExp(r'^\s*(\d{2,3})\s*$').firstMatch(kucuk);
      if (tekSayi != null) {
        seker = double.tryParse(tekSayi.group(1)!);
      }
    }

    if (seker != null || kh != null || egzersiz != null) {
      final parcalar = <String>[];
      if (seker != null) parcalar.add('${seker.round()} mg/dL glikoz');
      if (kh != null) parcalar.add('${kh.round()} g karbonhidrat');
      if (egzersiz != null) parcalar.add('$egzersiz dk egzersiz');
      final samimiMi = konusmaTonu != 'resmi';
      return SesliEylemSonucu(
        niyet: 'kayit_ekle',
        sekerMgDl: seker,
        karbonhidratG: kh,
        egzersizDk: egzersiz,
        yemekAdi: bulunanYemek?.ad,
        porsiyonCarpani: carpan,
        yanitMetni: samimiMi
            ? 'Anlaştık, ${parcalar.join(" ve ")} bilgisini kaydediyorum.'
            : '${parcalar.join(", ")} kaydedildi.',
      );
    }

    return const SesliEylemSonucu(
      niyet: 'sohbet',
      yanitMetni:
          'Sizi duydum; "Şekerim 145, iki tabak mercimek çorbası yedim" veya "Beni kimler takip ediyor" gibi komutlar verebilirsiniz.',
    );
  }

  /// Türkçe porsiyon ve sayı çarpanlarını (`iki tabak`, `yarım`, `bir buçuk`) çözer.
  static double porsiyonCarpaniniCikar(String metin) {
    final m = metin.toLowerCase();
    if (m.contains('bir buçuk') || m.contains('1.5') || m.contains('1,5')) {
      return 1.5;
    }
    if (m.contains('yarım')) return 0.5;
    if (m.contains('çeyrek')) return 0.25;

    final rakamli = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:tabak|kase|porsiyon|dilim|adet|bardak|tane)',
    ).firstMatch(m);
    if (rakamli != null) {
      return double.tryParse(rakamli.group(1)!.replaceAll(',', '.')) ?? 1.0;
    }

    const sozcukler = <String, double>{
      'iki ': 2.0,
      'üç ': 3.0,
      'dört ': 4.0,
      'beş ': 5.0,
    };
    for (final e in sozcukler.entries) {
      if (m.contains(e.key)) return e.value;
    }
    return 1.0;
  }

  double? _ilkSayiyiCikar(String metin) {
    final eslesme = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(metin);
    if (eslesme == null) return null;
    return double.tryParse(eslesme.group(1)!.replaceAll(',', '.'));
  }

  String _bilinmeyenYemekAdiniCikar(String cumle) {
    var temiz = cumle
        .replaceAll(
            RegExp(r'\b(yedim|içtim|aldım|bir|iki|üç|yarım|tabak|kase|porsiyon)\b',
                caseSensitive: false),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (temiz.isEmpty) return 'Yeni Öğün';
    return temiz[0].toUpperCase() + temiz.substring(1);
  }
}
