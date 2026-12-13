import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import '../gorme_engelli/gorme_engelli_ana_ekrani.dart';
import 'ana_ekran.dart';
import 'gecmis_ozet_ekrani.dart';
import 'kullanici_profili_ekrani.dart';
import 'sesli_giris_ekrani.dart';

/// Aktif erişilebilirlik moduna göre uygulama kabuğunu seçen ana yönlendirici.
///
/// - Görme Engelli Modu -> OLED siyah [GormeEngelliAnaEkrani]
/// - Motor Kısıtlılık Modu -> Alt sekmesiz dev yığın navigasyonlu [AnaEkran]
/// - Standart / Az Gören / Renk Körlüğü -> 4 sekmeli temiz alt navigasyon
class AnaKabukEkrani extends StatefulWidget {
  const AnaKabukEkrani({super.key});

  @override
  State<AnaKabukEkrani> createState() => _AnaKabukEkraniState();
}

class _AnaKabukEkraniState extends State<AnaKabukEkrani> {
  int _seciliSekme = 0;

  @override
  Widget build(BuildContext context) {
    final mod = context.watch<UygulamaDurumu>().profil.aktifMod;

    if (mod == ErisebilirlikModu.gormeEngelli) {
      return const GormeEngelliAnaEkrani();
    }

    if (mod == ErisebilirlikModu.motorKisitlilik) {
      return const AnaEkran();
    }

    final sayfalar = [
      const AnaEkran(),
      SesliGirisEkrani(
        onKayitTamamlandi: () => setState(() => _seciliSekme = 0),
      ),
      const GecmisOzetEkrani(),
      const KullaniciProfiliEkrani(),
    ];

    return Scaffold(
      body: sayfalar[_seciliSekme],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _seciliSekme,
        onDestinationSelected: (i) => setState(() => _seciliSekme = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Ana Sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_none_rounded),
            selectedIcon: Icon(Icons.mic_rounded),
            label: 'Sesli Giriş',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Geçmiş',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
