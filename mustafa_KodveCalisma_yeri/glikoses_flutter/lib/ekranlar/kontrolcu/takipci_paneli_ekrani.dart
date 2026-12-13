import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/durum_rozeti.dart';
import '../../bilesenler/glikoz_egilim_grafigi.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';

/// Doktor veya Hasta Yakını için salt-okunur canlı hasta takip paneli.
///
/// Hastanın son glikozunu, 30 dakikalık %95 güven aralıklı tahminini,
/// kritik `<70 / >180` uyarı zaman çizelgesini ve CSV rapor dışa aktarımını sunar.
class TakipciPaneliEkrani extends StatelessWidget {
  const TakipciPaneliEkrani({
    super.key,
    this.takipciRolu = 'Hasta Yakını',
  });

  final String takipciRolu;

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final son = durum.sonKayit;
    final ist = durum.istatistikOzeti();

    return Scaffold(
      appBar: AppBar(
        title: Text('Takipçi Paneli ($takipciRolu)'),
        actions: [
          IconButton(
            tooltip: 'Bağlantıyı Kaldır',
            icon: const Icon(Icons.logout),
            onPressed: () {
              durum.takipciModundanCik();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: r.birincil.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: r.birincil),
            ),
            child: Row(
              children: [
                Icon(Icons.cloud_done_outlined, color: r.birincil),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${durum.profil.adSoyad} (${durum.profil.diyabetTipi}) • Salt Okunur Takip',
                    style: TextStyle(
                      color: r.birincil,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (son != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${son.glikozMgDl.round()} mg/dL',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        DurumRozeti(glikozMgDl: son.glikozMgDl, renkler: r),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '30 dk tahmin: ${son.tahmin30Dk.round()} mg/dL '
                      '([${son.altSinir95.round()} - ${son.ustSinir95.round()}])',
                    ),
                    const SizedBox(height: 12),
                    GlikozEgilimGrafigi(
                      kayitlar: durum.kayitlar,
                      renkler: r,
                      mod: ErisebilirlikModu.standart,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _OzetSayac(baslik: 'Ortalama', deger: '${ist['ortalama']} mg/dL'),
                  _OzetSayac(baslik: 'Hedefte (TIR)', deger: '%${ist['tir']}'),
                  _OzetSayac(baslik: 'Hipo / Hiper', deger: '${ist['hipo']} / ${ist['hiper']}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Kritik Uyarılar & Zaman Çizelgesi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...durum.kayitlar.map(
            (k) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${k.glikozMgDl.round()} mg/dL — ${k.durumEtiketi}'),
                subtitle: Text(
                  'KH: ${k.karbonhidratG.round()}g • Egzersiz: ${k.egzersizDk.round()} dk',
                ),
                trailing: DurumRozeti(glikozMgDl: k.glikozMgDl, renkler: r),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              final csv = durum.csvRaporuUret();
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Klinik CSV Tablosu'),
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
            icon: const Icon(Icons.download_rounded),
            label: const Text('CSV Tablosu İndir / Görüntüle'),
          ),
        ],
      ),
    );
  }
}

class _OzetSayac extends StatelessWidget {
  const _OzetSayac({required this.baslik, required this.deger});
  final String baslik;
  final String deger;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(baslik, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(
          deger,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ],
    );
  }
}
