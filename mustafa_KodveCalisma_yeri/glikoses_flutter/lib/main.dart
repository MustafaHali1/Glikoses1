import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'cekirdek/tema/uygulama_temalari.dart';
import 'durum/uygulama_durumu.dart';
import 'ekranlar/giris_kurulum/giris_ekrani.dart';
import 'ekranlar/giris_kurulum/splash_ekrani.dart';
import 'ekranlar/ortak_uygulama/ana_kabuk_ekrani.dart';
import 'servisler/hatirlatma_servisi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase yapılandırması yoksa offline SQLite ile çalışmaya devam eder.
  }
  await HatirlatmaServisi.ornek.baslat();
  runApp(const GlikoSesUygulamasi());
}

/// GlikoSes mobil uygulamasının kök widget'ı.
///
/// Tüm durum ve tema yönetimi [UygulamaDurumu] üzerinden sağlanır; ekranlar
/// seçili erişilebilirlik moduna göre otomatik olarak güncellenir.
class GlikoSesUygulamasi extends StatefulWidget {
  const GlikoSesUygulamasi({super.key, this.testDurumu});

  final UygulamaDurumu? testDurumu;

  @override
  State<GlikoSesUygulamasi> createState() => _GlikoSesUygulamasiState();
}

class _GlikoSesUygulamasiState extends State<GlikoSesUygulamasi> {
  late bool _splashBitti = widget.testDurumu != null;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<UygulamaDurumu>(
      create: (_) {
        final d = widget.testDurumu ?? UygulamaDurumu();
        if (widget.testDurumu == null) {
          d.baslat();
        }
        return d;
      },
      child: Consumer<UygulamaDurumu>(
        builder: (context, durum, _) {
          final p = durum.profil;
          return MaterialApp(
            title: 'GlikoSes',
            debugShowCheckedModeBanner: false,
            theme: UygulamaTemalari.temaOlustur(
              p.aktifMod,
              renkProfili: p.renkProfili,
              yaziOlcegi: p.yaziOlcegi,
              standartKoyuTema: p.standartKoyuTema,
            ),
            home: (!_splashBitti || durum.yukleniyor)
                ? SplashEkrani(
                    onTamamlandi: () {
                      if (mounted) setState(() => _splashBitti = true);
                    },
                  )
                : (durum.girisYapildiMi
                    ? const AnaKabukEkrani()
                    : const GirisEkrani()),
          );
        },
      ),
    );
  }
}
