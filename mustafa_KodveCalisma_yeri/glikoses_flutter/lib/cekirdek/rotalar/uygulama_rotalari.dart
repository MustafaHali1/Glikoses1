import 'package:flutter/material.dart';

/// Uygulama genelindeki tüm sayfa geçişlerini yumuşak ve tutarlı hale getiren
/// merkezi geçiş yardımcısı.
class UygulamaRotalari {
  UygulamaRotalari._();

  /// Standart yumuşak kayma + solma geçişi ile yeni ekrana gider.
  static Future<T?> git<T>(BuildContext context, Widget ekran) {
    return Navigator.of(context).push<T>(_yumusakRota<T>(ekran));
  }

  /// Mevcut ekranı değiştirerek yeni ekrana geçer.
  static Future<T?> degistir<T>(BuildContext context, Widget ekran) {
    return Navigator.of(context).pushReplacement<T, void>(_yumusakRota<T>(ekran));
  }

  /// Geçmiş yığınını temizleyerek kök ekrana geçer (giriş / çıkış / kurulum sonu).
  static Future<T?> kokOlarakGit<T>(BuildContext context, Widget ekran) {
    return Navigator.of(context).pushAndRemoveUntil<T>(
      _yumusakRota<T>(ekran),
      (_) => false,
    );
  }

  static PageRouteBuilder<T> _yumusakRota<T>(Widget ekran) {
    return PageRouteBuilder<T>(
      pageBuilder: (_, _, _) => ekran,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (_, animasyon, _, cocuk) {
        final egrili = CurvedAnimation(
          parent: animasyon,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: egrili,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(egrili),
            child: cocuk,
          ),
        );
      },
    );
  }
}
