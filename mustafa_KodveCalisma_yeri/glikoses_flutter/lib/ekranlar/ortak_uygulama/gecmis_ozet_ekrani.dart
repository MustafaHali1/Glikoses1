import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/durum_rozeti.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';

/// Günlük/haftalık özet istatistiklerini, sesli özet dinleme butonunu ve
/// kronolojik glikoz kayıt listesini gösteren ekran.
class GecmisOzetEkrani extends StatelessWidget {
  const GecmisOzetEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final ist = durum.istatistikOzeti();
    final motorMu = durum.profil.aktifMod == ErisebilirlikModu.motorKisitlilik;

    return Scaffold(
      appBar: AppBar(title: const Text('Geçmiş & Eğilim Özeti')),
      body: ListView(
        padding: EdgeInsets.all(motorMu ? 18 : 16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Sayac(etiket: 'Ortalama', deger: '${ist['ortalama']} mg/dL'),
                      _Sayac(etiket: 'Düşük (<70)', deger: '${ist['hipo']}'),
                      _Sayac(etiket: 'Yüksek (>180)', deger: '${ist['hiper']}'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      durum.sesliOku(
                        'Toplam ${ist['toplam']} ölçümde ortalama glikoz ${ist['ortalama']} miligram desilitre. '
                        'Hedef aralıkta kalma oranı yüzde ${ist['tir']}.',
                      );
                    },
                    icon: const Icon(Icons.volume_up_outlined),
                    label: const Text('Özeti Sesli Dinle'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...durum.kayitlar.map(
            (k) => Card(
              margin: EdgeInsets.only(bottom: motorMu ? 16 : 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: Text(
                  '${k.glikozMgDl.round()} mg/dL  •  30 dk: ${k.tahmin30Dk.round()}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'KH: ${k.karbonhidratG.round()}g | Egzersiz: ${k.egzersizDk.round()} dk'
                  '${k.notMetni.isNotEmpty ? ' • ${k.notMetni}' : ''}',
                ),
                trailing: DurumRozeti(glikozMgDl: k.glikozMgDl, renkler: r),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              final csv = durum.csvRaporuUret();
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Raporu Dışa Aktar (CSV)'),
                  content: SingleChildScrollView(child: SelectableText(csv)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Kapat'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Raporu Dışa Aktar (CSV)'),
          ),
        ],
      ),
    );
  }
}

class _Sayac extends StatelessWidget {
  const _Sayac({required this.etiket, required this.deger});
  final String etiket;
  final String deger;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(etiket, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(
          deger,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ],
    );
  }
}
