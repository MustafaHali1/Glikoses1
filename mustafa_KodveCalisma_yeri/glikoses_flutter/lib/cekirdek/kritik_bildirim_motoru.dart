import '../modeller/glikoz_kaydi.dart';
import '../modeller/kullanici_profili.dart';

/// Kritik değer veya ani glikoz değişimi tespit edildiğinde üretilen karar.
class KritikBildirimKarari {
  final bool gonderilmeliMi;
  final String tip;
  final bool ciddiAcilMi;
  final double? degisimHiziMgDlDk;
  final String baslik;
  final String mesaj;

  const KritikBildirimKarari({
    required this.gonderilmeliMi,
    required this.tip,
    required this.ciddiAcilMi,
    required this.baslik,
    required this.mesaj,
    this.degisimHiziMgDlDk,
  });

  static const KritikBildirimKarari yok = KritikBildirimKarari(
    gonderilmeliMi: false,
    tip: 'yok',
    ciddiAcilMi: false,
    baslik: '',
    mesaj: '',
  );
}

/// Ani yükseliş/düşüş ve kritik eşik ihlallerini değerlendiren karar motoru.
///
/// Tıbbi etik sınırı gereği ürettiği uyarı mesajlarında hiçbir zaman insülin
/// dozu veya ilaç değişikliği önermez; yalnızca ölçümü, 30 dk öngörüsünü ve
/// değişim yönünü paylaşır.
class KritikBildirimMotoru {
  KritikBildirimMotoru._();

  /// Yeni ölçümü, önceki ölçüm ve kullanıcı ayarlarıyla birlikte değerlendirir.
  static KritikBildirimKarari degerlendir({
    required GlikozKaydi yeniKayit,
    required KullaniciProfili profil,
    GlikozKaydi? oncekiKayit,
    DateTime? sonBildirimZamani,
    String? sonBildirimTipi,
  }) {
    if (!profil.kritikOtomatikBildirim) {
      return KritikBildirimKarari.yok;
    }

    final seker = yeniKayit.glikozMgDl;
    final tahmin = yeniKayit.tahmin30Dk;
    final altEsik = profil.hedefAlt;
    final ustEsik = profil.hedefUst;

    double? degisimFarki;
    double? degisimHizi;
    if (oncekiKayit != null) {
      final yeniTarih = DateTime.tryParse(yeniKayit.tarihIso);
      final oncekiTarih = DateTime.tryParse(oncekiKayit.tarihIso);
      degisimFarki = seker - oncekiKayit.glikozMgDl;
      if (yeniTarih != null && oncekiTarih != null) {
        final gecenDk = yeniTarih.difference(oncekiTarih).inMinutes.abs();
        if (gecenDk >= 1 && gecenDk <= 180) {
          degisimHizi = degisimFarki / gecenDk;
        }
      }
    }

    final ciddiHipo = seker < 54.0;
    final ciddiHiper = seker > 250.0;
    final ciddiAcil = ciddiHipo || ciddiHiper;

    String? tespitTipi;
    String? baslik;
    String? mesaj;

    final kapsamEgilimDahil =
        profil.kritikBildirimKapsami != 'sadece_kritik';

    if (seker < altEsik) {
      tespitTipi = 'kritik_hipo';
      baslik = ciddiHipo
          ? 'ACİL Düşük Şeker (<54 mg/dL)'
          : 'Kritik Düşük Şeker (<${altEsik.round()} mg/dL)';
      mesaj =
          '${profil.adSoyad} için son ölçüm ${seker.round()} mg/dL (30 dk öngörü: ${tahmin.round()} mg/dL). Lütfen hastayla iletişime geçin.';
    } else if (seker > ustEsik) {
      tespitTipi = 'kritik_hiper';
      baslik = ciddiHiper
          ? 'ACİL Yüksek Şeker (>250 mg/dL)'
          : 'Kritik Yüksek Şeker (>${ustEsik.round()} mg/dL)';
      mesaj =
          '${profil.adSoyad} için son ölçüm ${seker.round()} mg/dL (30 dk öngörü: ${tahmin.round()} mg/dL). Lütfen hastayla iletişime geçin.';
    } else if (kapsamEgilimDahil) {
      final aniDusus = (degisimFarki != null && degisimFarki <= -45.0) ||
          (degisimHizi != null && degisimHizi <= -2.0) ||
          tahmin < altEsik;
      final aniYukselis = (degisimFarki != null && degisimFarki >= 45.0) ||
          (degisimHizi != null && degisimHizi >= 2.0) ||
          tahmin > ustEsik;

      if (aniDusus) {
        tespitTipi = 'ani_dusus';
        baslik = 'Ani Düşüş Eğilimi Tespit Edildi';
        mesaj =
            '${profil.adSoyad} şekeri ${seker.round()} mg/dL, ancak 30 dk öngörüsü ${tahmin.round()} mg/dL seviyesine iniyor. Kontrol edilmesi önerilir.';
      } else if (aniYukselis) {
        tespitTipi = 'ani_yukselis';
        baslik = 'Ani Yükseliş Eğilimi Tespit Edildi';
        mesaj =
            '${profil.adSoyad} şekeri ${seker.round()} mg/dL, ancak 30 dk öngörüsü ${tahmin.round()} mg/dL seviyesine çıkıyor. Kontrol edilmesi önerilir.';
      }
    }

    if (tespitTipi == null || baslik == null || mesaj == null) {
      return KritikBildirimKarari.yok;
    }

    // Bekleme süresi (spam koruması): ciddi acil durumda (<54 / >250) ezilir.
    if (!ciddiAcil &&
        sonBildirimZamani != null &&
        sonBildirimTipi == tespitTipi) {
      final gecenDk = DateTime.now().difference(sonBildirimZamani).inMinutes;
      if (gecenDk < profil.kritikBeklemeDakika) {
        return KritikBildirimKarari.yok;
      }
    }

    return KritikBildirimKarari(
      gonderilmeliMi: true,
      tip: tespitTipi,
      ciddiAcilMi: ciddiAcil,
      degisimHiziMgDlDk: degisimHizi,
      baslik: baslik,
      mesaj: mesaj,
    );
  }
}
