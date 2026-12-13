import 'dart:math' as math;

/// GlikoSes fizyolojik glikoz eğilim tahmini, belirsizlik yayılımı ve Kovatchev
/// asimetrik risk analizi matematik çekirdeği.
///
/// ÖNEMLİ ETİK VE KAPSAM NOTU:
/// - Uygulama tıbbi tanı koymaz ve kesinlikle insülin dozu önermez.
/// - Tüm çıktılar yalnızca bilgilendirme amaçlı kısa vadeli eğilim ve
///   %95 güven aralığı sağlar.
class GlikozParametreleri {
  const GlikozParametreleri({
    this.isf = 50.0,
    this.icr = 10.0,
    this.tauC = 40.0,
    this.tauI = 75.0,
    this.tauE = 30.0,
    this.alpha = 0.10,
    this.kE = 5.0,
    this.hipoEsik = 70.0,
    this.hiperEsik = 180.0,
    this.modelRmse = 7.59,
  });

  /// İnsülin duyarlılık faktörü (mg/dL / U).
  final double isf;

  /// İnsülin-karbonhidrat oranı (g / U).
  final double icr;

  /// Karbonhidrat emilim zaman sabiti (dk).
  final double tauC;

  /// İnsülin etki zaman sabiti (dk).
  final double tauI;

  /// Egzersiz etki zaman sabiti (dk).
  final double tauE;

  /// Egzersizin insülin duyarlılığını artırma katsayısı.
  final double alpha;

  /// Egzersiz doğrudan glikoz tüketim katsayısı.
  final double kE;

  /// Bilgilendirme amaçlı hipoglisemi eşiği (mg/dL).
  final double hipoEsik;

  /// Bilgilendirme amaçlı hiperglisemi eşiği (mg/dL).
  final double hiperEsik;

  /// Doğrulama deneyinden gelen 30 dk model kök ortalama kare hatası (mg/dL).
  final double modelRmse;

  /// Karbonhidrat duyarlılık faktörü: CSF = ISF / ICR (mg/dL / g).
  double get csf => isf / icr;
}

/// Bir zaman ufku için glikoz tahmini, %95 güven aralığı ve risk özeti.
class GlikozTahminSonucu {
  const GlikozTahminSonucu({
    required this.ufukDk,
    required this.tahminMgDl,
    required this.altSinir95,
    required this.ustSinir95,
    required this.kovatchevRisk,
    required this.durumEtiketi,
    required this.hipoRiski,
    required this.hiperRiski,
  });

  final double ufukDk;
  final double tahminMgDl;
  final double altSinir95;
  final double ustSinir95;
  final double kovatchevRisk;
  final String durumEtiketi;
  final bool hipoRiski;
  final bool hiperRiski;
}

/// Python `glikoses_math` çekirdeğinin birebir Dart uygulaması.
class GlikozMatematikMotoru {
  GlikozMatematikMotoru._();

  static const GlikozParametreleri varsayilan = GlikozParametreleri();

  /// Kişinin vücut ağırlığına (kg) göre glikoz dağılım hacmi (70 / kilo)
  /// ve egzersiz tüketim katsayısını uyarlar. Tıbbi doz önerisi içermez.
  static GlikozParametreleri kiloIleParametreUyarla(double kiloKg) {
    final guvenliKilo = kiloKg.clamp(35.0, 180.0);
    final dagilimOrani = 70.0 / guvenliKilo;
    return GlikozParametreleri(
      isf: varsayilan.isf * dagilimOrani,
      icr: varsayilan.icr,
      kE: varsayilan.kE * (guvenliKilo / 70.0),
    );
  }

  /// Egzersiz süresi (dk) ve yoğunluğunu MET-saat fazlasına çevirir.
  ///
  /// Formül: E = (sureDk / 60) * (MET - 1)
  static double egzersizMetSaatHesapla(double sureDk, {String yogunluk = 'orta'}) {
    if (sureDk <= 0) return 0.0;
    final met = switch (yogunluk.toLowerCase()) {
      'hafif' => 3.0,
      'yogun' || 'yoğun' => 8.0,
      _ => 5.0,
    };
    return (sureDk / 60.0) * (met - 1.0);
  }

  /// İki bölmeli Gamma-2 birikimli emilim/etki fonksiyonu.
  ///
  /// Formül: A(t; tau) = 1 - (1 + t / tau) * exp(-t / tau)
  static double gamma2Emilim(double tDk, double tau) {
    if (tDk <= 0 || tau <= 0) return 0.0;
    final oran = tDk / tau;
    return 1.0 - (1.0 + oran) * math.exp(-oran);
  }

  /// Ayrıştırılabilir fizyolojik glikoz tahmini G(t).
  static double glikozTahmini({
    required double g0,
    required double cho,
    required double egzersizMetSaat,
    required double insulinU,
    required double tDk,
    GlikozParametreleri params = varsayilan,
  }) {
    final ac = gamma2Emilim(tDk, params.tauC);
    final ai = gamma2Emilim(tDk, params.tauI);
    final ae = gamma2Emilim(tDk, params.tauE);

    final g = g0 +
        params.csf * cho * ac -
        params.isf * (1.0 + params.alpha * egzersizMetSaat) * insulinU * ai -
        params.kE * egzersizMetSaat * ae;
    return g.clamp(35.0, 500.0);
  }

  /// Kovatchev asimetrik glikoz risk fonksiyonu r(G).
  ///
  /// Hipoglisemi (<70) bölgesinde risk eğriliği hiperglisemiden ~17.4x daha diktir.
  static double kovatchevRiskSkoru(double glikozMgDl) {
    final g = math.max(glikozMgDl, 20.0);
    final lnG = math.log(g);
    final fBg = 1.509 * (math.pow(lnG, 1.084) - 5.381);
    return 10.0 * fBg * fBg;
  }

  /// Verilen zaman ufku için nokta tahmini + Jakobiyen belirsizlik yayılımı
  /// (%95 güven aralığı) ve kriz bilgilendirme durumunu üretir.
  static GlikozTahminSonucu tahminVeGuvenBandiniHesapla({
    required double g0,
    required double cho,
    required double egzersizMetSaat,
    required double insulinU,
    double ufukDk = 30.0,
    double sigmaCho = 5.0,
    double sigmaE = 0.15,
    double sigmaU = 0.2,
    GlikozParametreleri params = varsayilan,
  }) {
    final tahmin = glikozTahmini(
      g0: g0,
      cho: cho,
      egzersizMetSaat: egzersizMetSaat,
      insulinU: insulinU,
      tDk: ufukDk,
      params: params,
    );

    final ac = gamma2Emilim(ufukDk, params.tauC);
    final ai = gamma2Emilim(ufukDk, params.tauI);
    final ae = gamma2Emilim(ufukDk, params.tauE);

    // Girdi uzayındaki analitik kısmi türevler (gradyan)
    final dfDcho = params.csf * ac;
    final dfDe = -params.isf * params.alpha * insulinU * ai - params.kE * ae;
    final dfDu = -params.isf * (1.0 + params.alpha * egzersizMetSaat) * ai;

    final varJacobian = math.pow(dfDcho * sigmaCho, 2) +
        math.pow(dfDe * sigmaE, 2) +
        math.pow(dfDu * sigmaU, 2);
    final sigmaToplam = math.sqrt(varJacobian + math.pow(params.modelRmse, 2));

    final alt = math.max(35.0, tahmin - 1.96 * sigmaToplam);
    final ust = math.min(500.0, tahmin + 1.96 * sigmaToplam);
    final risk = kovatchevRiskSkoru(tahmin);

    final hipo = tahmin < params.hipoEsik;
    final hiper = tahmin > params.hiperEsik;
    final etiket = hipo
        ? 'Düşük Riski (<70)'
        : (hiper ? 'Yüksek (>180)' : 'Hedef Aralıkta');

    return GlikozTahminSonucu(
      ufukDk: ufukDk,
      tahminMgDl: tahmin,
      altSinir95: alt,
      ustSinir95: ust,
      kovatchevRisk: risk,
      durumEtiketi: etiket,
      hipoRiski: hipo,
      hiperRiski: hiper,
    );
  }
}
