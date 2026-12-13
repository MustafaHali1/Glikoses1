import 'package:flutter/material.dart';

import '../../modeller/erisebilirlik_modu.dart';

/// GlikoSes uygulamasının tüm renklerini merkezi olarak yöneten sınıf.
///
/// Hiçbir ekran veya bileşen içinde doğrudan sabit renk (Color(0x...)) yazılmaz;
/// tüm renkler bu sınıftan ve [TemaRenkSeti] üzerinden okunur.
class TemaRenkSeti {
  const TemaRenkSeti({
    required this.arkaPlan,
    required this.kartYuzeyi,
    required this.ikincilYuzey,
    required this.birincil,
    required this.birincilUzeri,
    required this.vurgu,
    required this.birincilMetin,
    required this.ikincilMetin,
    required this.kenarlik,
    required this.normalDurum,
    required this.yuksekDurum,
    required this.dusukDurum,
    required this.koyuTemaMi,
  });

  final Color arkaPlan;
  final Color kartYuzeyi;
  final Color ikincilYuzey;
  final Color birincil;
  final Color birincilUzeri;
  final Color vurgu;
  final Color birincilMetin;
  final Color ikincilMetin;
  final Color kenarlik;
  final Color normalDurum;
  final Color yuksekDurum;
  final Color dusukDurum;
  final bool koyuTemaMi;
}

/// Stitch tasarım sistemi ve bilimsel erişilebilirlik standartlarıyla %100 uyumlu
/// merkezi renk paleti sabitleri.
class RenkPaleti {
  RenkPaleti._();

  // --- Standart Mod (Klinik Medikal Mavi-Arduvaz, WCAG AA) ---
  static const Color standartArkaPlan = Color(0xFFF8FAFC);
  static const Color standartKart = Color(0xFFFFFFFF);
  static const Color standartIkincilYuzey = Color(0xFFF1F5F9);
  static const Color standartBirincil = Color(0xFF0F4C81);
  static const Color standartMetin = Color(0xFF0F172A);
  static const Color standartIkincilMetin = Color(0xFF475569);
  static const Color standartKenarlik = Color(0xFFE2E8F0);
  static const Color standartNormal = Color(0xFF0D9488);
  static const Color standartYuksek = Color(0xFFD97706);
  static const Color standartDusuk = Color(0xFFDC2626);

  // --- Az Gören Modu (Yüksek Kontrast Koyu Mat, WCAG 2.2 AAA >= 7:1) ---
  static const Color azGorenArkaPlan = Color(0xFF0B0F19);
  static const Color azGorenKart = Color(0xFF111827);
  static const Color azGorenIkincilYuzey = Color(0xFF1E293B);
  static const Color azGorenSari = Color(0xFFFACC15);
  static const Color azGorenCamgobegi = Color(0xFF38BDF8);
  static const Color azGorenNormal = Color(0xFF4ADE80);
  static const Color azGorenKritik = Color(0xFFFB7185);

  // --- Motor Kısıtlılık Modu (Koyu Teal + Kalın Çerçeve, Fitts Ergonomisi) ---
  static const Color motorBirincilTeal = Color(0xFF0F766E);
  static const Color motorAcikTeal = Color(0xFFCCFBF1);
  static const Color motorKoyuKenarlik = Color(0xFF1E293B);

  // --- Renk Körlüğü Modu (Okabe-Ito 2008 Bilimsel Palet) ---
  static const Color okabeMavi = Color(0xFF0072B2);
  static const Color okabeTuruncu = Color(0xFFE69F00);
  static const Color okabeVermilion = Color(0xFFD55E00);
  static const Color okabeMavimsiYesil = Color(0xFF009E73);
  static const Color okabeMorPembe = Color(0xFFCC79A7);
  static const Color okabeGokMavisi = Color(0xFF56B4E9);

  // --- Görme Engelli Modu (OLED Siyah + Kehribar Ses Küresi) ---
  static const Color oledSiyah = Color(0xFF000000);
  static const Color oledKart = Color(0xFF121212);
  static const Color oledKehribar = Color(0xFFF59E0B);
  static const Color oledYazi = Color(0xFFE2E8F0);

  /// Seçili erişilebilirlik modu ve renk körlüğü alt profiline göre
  /// aktif [TemaRenkSeti] nesnesini döndürür.
  static TemaRenkSeti setGetir(
    ErisebilirlikModu mod, {
    RenkKorluguProfili renkProfili = RenkKorluguProfili.deuteranopi,
    bool standartKoyuTema = false,
  }) {
    switch (mod) {
      case ErisebilirlikModu.standart:
        if (standartKoyuTema) {
          return const TemaRenkSeti(
            arkaPlan: Color(0xFF0F172A),
            kartYuzeyi: Color(0xFF1E293B),
            ikincilYuzey: Color(0xFF334155),
            birincil: Color(0xFF38BDF8),
            birincilUzeri: Color(0xFF0F172A),
            vurgu: Color(0xFF2DD4BF),
            birincilMetin: Color(0xFFF8FAFC),
            ikincilMetin: Color(0xFF94A3B8),
            kenarlik: Color(0xFF334155),
            normalDurum: Color(0xFF2DD4BF),
            yuksekDurum: Color(0xFFFBBF24),
            dusukDurum: Color(0xFFF87171),
            koyuTemaMi: true,
          );
        }
        return const TemaRenkSeti(
          arkaPlan: standartArkaPlan,
          kartYuzeyi: standartKart,
          ikincilYuzey: standartIkincilYuzey,
          birincil: standartBirincil,
          birincilUzeri: Colors.white,
          vurgu: standartNormal,
          birincilMetin: standartMetin,
          ikincilMetin: standartIkincilMetin,
          kenarlik: standartKenarlik,
          normalDurum: standartNormal,
          yuksekDurum: standartYuksek,
          dusukDurum: standartDusuk,
          koyuTemaMi: false,
        );

      case ErisebilirlikModu.azGoren:
        return const TemaRenkSeti(
          arkaPlan: azGorenArkaPlan,
          kartYuzeyi: azGorenKart,
          ikincilYuzey: azGorenIkincilYuzey,
          birincil: azGorenSari,
          birincilUzeri: Colors.black,
          vurgu: azGorenCamgobegi,
          birincilMetin: Colors.white,
          ikincilMetin: Color(0xFFE2E8F0),
          kenarlik: azGorenSari,
          normalDurum: azGorenNormal,
          yuksekDurum: azGorenSari,
          dusukDurum: azGorenKritik,
          koyuTemaMi: true,
        );

      case ErisebilirlikModu.motorKisitlilik:
        return const TemaRenkSeti(
          arkaPlan: standartArkaPlan,
          kartYuzeyi: standartKart,
          ikincilYuzey: motorAcikTeal,
          birincil: motorBirincilTeal,
          birincilUzeri: Colors.white,
          vurgu: standartBirincil,
          birincilMetin: standartMetin,
          ikincilMetin: standartIkincilMetin,
          kenarlik: motorKoyuKenarlik,
          normalDurum: motorBirincilTeal,
          yuksekDurum: standartYuksek,
          dusukDurum: standartDusuk,
          koyuTemaMi: false,
        );

      case ErisebilirlikModu.renkKorlugu:
        // Tritanopi (mavi-sarı zayıflığı) durumunda mavi-turuncu yerine
        // vermilion-mavimsi yeşil yüksek kontrastlı alt paleti uygulanır.
        if (renkProfili == RenkKorluguProfili.tritanopi) {
          return const TemaRenkSeti(
            arkaPlan: Colors.white,
            kartYuzeyi: Color(0xFFF8FAFC),
            ikincilYuzey: standartIkincilYuzey,
            birincil: okabeMavimsiYesil,
            birincilUzeri: Colors.white,
            vurgu: okabeVermilion,
            birincilMetin: Colors.black,
            ikincilMetin: Color(0xFF1E293B),
            kenarlik: Colors.black,
            normalDurum: okabeMavimsiYesil,
            yuksekDurum: okabeMorPembe,
            dusukDurum: okabeVermilion,
            koyuTemaMi: false,
          );
        }
        return const TemaRenkSeti(
          arkaPlan: Colors.white,
          kartYuzeyi: Color(0xFFF8FAFC),
          ikincilYuzey: standartIkincilYuzey,
          birincil: okabeMavi,
          birincilUzeri: Colors.white,
          vurgu: okabeTuruncu,
          birincilMetin: Colors.black,
          ikincilMetin: Color(0xFF1E293B),
          kenarlik: Color(0xFF334155),
          normalDurum: okabeMavi,
          yuksekDurum: okabeTuruncu,
          dusukDurum: okabeVermilion,
          koyuTemaMi: false,
        );

      case ErisebilirlikModu.gormeEngelli:
        return const TemaRenkSeti(
          arkaPlan: oledSiyah,
          kartYuzeyi: oledKart,
          ikincilYuzey: Color(0xFF1F1F1F),
          birincil: oledKehribar,
          birincilUzeri: Colors.black,
          vurgu: oledKehribar,
          birincilMetin: Colors.white,
          ikincilMetin: oledYazi,
          kenarlik: oledKehribar,
          normalDurum: azGorenNormal,
          yuksekDurum: oledKehribar,
          dusukDurum: azGorenKritik,
          koyuTemaMi: true,
        );
    }
  }
}
