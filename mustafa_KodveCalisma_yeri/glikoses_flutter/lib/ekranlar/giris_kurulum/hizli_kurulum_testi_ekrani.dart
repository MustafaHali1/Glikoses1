import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';
import '../ortak_uygulama/ana_kabuk_ekrani.dart';

/// Mod seçiminden sonra kullanıcının yazı boyutunu, kontrastı ve sesli
/// okumayı canlı test edip onayladığı Hızlı Kurulum Testi ekranı.
class HizliKurulumTestiEkrani extends StatelessWidget {
  const HizliKurulumTestiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final p = durum.profil;
    final r = durum.renkler;

    return Scaffold(
      appBar: AppBar(title: const Text('Hızlı Kurulum Testi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '1. Yazı Boyutu Önizleme',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Örnek Ölçüm: 138 mg/dL — Hedef Aralıkta',
                    style: TextStyle(
                      fontSize: 18 * p.yaziOlcegi,
                      fontWeight: FontWeight.w700,
                      color: r.birincil,
                    ),
                  ),
                  Slider(
                    min: 0.9,
                    max: 1.4,
                    divisions: 5,
                    value: p.yaziOlcegi,
                    label: '${(p.yaziOlcegi * 100).round()}%',
                    onChanged: (v) => durum.ayarlariGuncelle(yaziOlcegi: v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '2. Sesli Asistan Testi',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Seçili mod: ${p.aktifMod.baslik}. Sesli geri bildirimi test etmek için butona dokunun.',
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      durum.sesliOku(
                        'GlikoSes kurulum testi başarılı. Seçili modunuz ${p.aktifMod.baslik}.',
                      );
                    },
                    icon: const Icon(Icons.volume_up_outlined),
                    label: const Text('Sesi Test Et'),
                  ),
                  if (durum.sonSesAltYazisi.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Sesli Çıktı: "${durum.sonSesAltYazisi}"',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AnaKabukEkrani()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Kurulumu Tamamla ve Başla'),
          ),
        ],
      ),
    );
  }
}
