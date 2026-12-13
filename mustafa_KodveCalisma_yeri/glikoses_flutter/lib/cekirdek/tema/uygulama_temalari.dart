import 'package:flutter/material.dart';

import '../../modeller/erisebilirlik_modu.dart';
import 'renk_paleti.dart';

/// Seçili erişilebilirlik moduna ve renk profiline göre Flutter [ThemeData]
/// üreten merkezi tema fabrikası.
class UygulamaTemalari {
  UygulamaTemalari._();

  static ThemeData temaOlustur(
    ErisebilirlikModu mod, {
    RenkKorluguProfili renkProfili = RenkKorluguProfili.deuteranopi,
    double yaziOlcegi = 1.0,
    bool standartKoyuTema = false,
  }) {
    final r = RenkPaleti.setGetir(
      mod,
      renkProfili: renkProfili,
      standartKoyuTema: standartKoyuTema,
    );
    final modOlcek = switch (mod) {
      ErisebilirlikModu.azGoren => 1.25 * yaziOlcegi,
      ErisebilirlikModu.motorKisitlilik => 1.12 * yaziOlcegi,
      _ => yaziOlcegi,
    };
    final kenarlikKalinlik =
        (mod == ErisebilirlikModu.azGoren || mod == ErisebilirlikModu.motorKisitlilik)
            ? 2.2
            : 1.0;

    return ThemeData(
      useMaterial3: true,
      brightness: r.koyuTemaMi ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: r.arkaPlan,
      colorScheme: ColorScheme(
        brightness: r.koyuTemaMi ? Brightness.dark : Brightness.light,
        primary: r.birincil,
        onPrimary: r.birincilUzeri,
        secondary: r.vurgu,
        onSecondary: r.birincilUzeri,
        error: r.dusukDurum,
        onError: Colors.white,
        surface: r.kartYuzeyi,
        onSurface: r.birincilMetin,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: r.arkaPlan,
        foregroundColor: r.birincilMetin,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: r.birincilMetin,
          fontSize: 20 * modOlcek,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: r.kartYuzeyi,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: r.kenarlik, width: kenarlikKalinlik),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: r.birincil,
          foregroundColor: r.birincilUzeri,
          minimumSize: Size(
            double.infinity,
            mod == ErisebilirlikModu.motorKisitlilik ? 76 : 52,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: TextStyle(
            fontSize: 16 * modOlcek,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: r.birincilMetin,
          fontSize: 24 * modOlcek,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: r.birincilMetin,
          fontSize: 17 * modOlcek,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: r.birincilMetin,
          fontSize: 15 * modOlcek,
        ),
        bodyMedium: TextStyle(
          color: r.ikincilMetin,
          fontSize: 13.5 * modOlcek,
        ),
      ),
    );
  }
}
