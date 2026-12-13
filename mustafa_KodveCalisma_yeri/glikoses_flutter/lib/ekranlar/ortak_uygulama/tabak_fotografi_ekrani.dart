import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';

/// Tabak fotoğrafından karbonhidrat aralığı tahmini prototip ekranı.
///
/// Ekip üyesinin Model 1 çıktısı (`[choMin, choMax]`) bağlandığında
/// Jakobiyen belirsizlik yayılımına (`sigma_cho = (max - min) / 3.92`) aktarılır.
class TabakFotografiEkrani extends StatefulWidget {
  const TabakFotografiEkrani({super.key});

  @override
  State<TabakFotografiEkrani> createState() => _TabakFotografiEkraniState();
}

class _TabakFotografiEkraniState extends State<TabakFotografiEkrani> {
  double _choMin = 45;
  double _choMax = 55;
  String _tabakOzeti = 'Izgara Tavuk, Bulgur Pilavı (1 porsiyon), Mevsim Salata';

  void _yeniOrnekCek() {
    setState(() {
      if (_choMin == 45) {
        _choMin = 30;
        _choMax = 40;
        _tabakOzeti = 'Mercimek Çorbası + 1 Dilim Tam Buğday Ekmeği';
      } else {
        _choMin = 45;
        _choMax = 55;
        _tabakOzeti = 'Izgara Tavuk, Bulgur Pilavı (1 porsiyon), Mevsim Salata';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;

    return Scaffold(
      appBar: AppBar(title: const Text('Tabak Fotoğrafı (KH Prototipi)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: r.ikincilYuzey,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: r.birincil, width: 2.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.restaurant_rounded, size: 72, color: r.birincil),
                    const SizedBox(height: 12),
                    const Text(
                      'Tabağı çerçeve içine hizalayın',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Model 1 Prototip Kadrajı',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tahmini Karbonhidrat Aralığı',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_choMin.round()} - ${_choMax.round()} g Karbonhidrat',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(_tabakOzeti),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () async {
                final ort = (_choMin + _choMax) / 2.0;
                final sigma = (_choMax - _choMin) / 3.92;
                final mevcutG = durum.sonKayit?.glikozMgDl ?? 138;
                await durum.yeniKayitEkle(
                  glikozMgDl: mevcutG,
                  karbonhidratG: ort,
                  sigmaCho: sigma,
                  girisYontemi: 'tabak_foto',
                  notMetni: _tabakOzeti,
                );
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Sesle Onayla / Kaydet'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _yeniOrnekCek,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Yeniden Çek (Örnek Değiştir)'),
            ),
          ],
        ),
      ),
    );
  }
}
