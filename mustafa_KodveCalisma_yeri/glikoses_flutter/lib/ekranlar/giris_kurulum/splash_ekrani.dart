import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/glikoses_logo.dart';
import '../../durum/uygulama_durumu.dart';

/// Aktif tema ve erişilebilirlik moduna göre arka plan rengi otomatik değişen
/// sade, animasyonlu açılış (splash) ekranı.
class SplashEkrani extends StatefulWidget {
  const SplashEkrani({
    super.key,
    required this.onTamamlandi,
  });

  final VoidCallback onTamamlandi;

  @override
  State<SplashEkrani> createState() => _SplashEkraniState();
}

class _SplashEkraniState extends State<SplashEkrani>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kontrol;
  late final Animation<double> _opaklik;
  late final Animation<double> _olcek;

  @override
  void initState() {
    super.initState();
    _kontrol = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _opaklik = CurvedAnimation(parent: _kontrol, curve: Curves.easeOut);
    _olcek = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _kontrol, curve: Curves.easeOutBack),
    );
    _kontrol.forward();

    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) widget.onTamamlandi();
    });
  }

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.watch<UygulamaDurumu>().renkler;

    return Scaffold(
      backgroundColor: r.arkaPlan,
      body: Center(
        child: FadeTransition(
          opacity: _opaklik,
          child: ScaleTransition(
            scale: _olcek,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlikoSesLogo(renkler: r, boyut: 104),
                const SizedBox(height: 20),
                Text(
                  'GlikoSes',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: r.birincilMetin,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
