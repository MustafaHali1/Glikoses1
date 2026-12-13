import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/diyalog_buton_satiri.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import '../../modeller/yemek_ogesi.dart';

/// Türk mutfağı karbonhidrat rehberi ve kullanıcının sık yediği öğünler ekranı.
///
/// Öğünler doğrudan SQLite `yemek_kitabi` tablosundan okunur; tek dokunuşla
/// sesli okutulabilir veya yeni glikoz/öğün kaydı olarak eklenebilir.
class YemekKitabiEkrani extends StatefulWidget {
  const YemekKitabiEkrani({super.key});

  @override
  State<YemekKitabiEkrani> createState() => _YemekKitabiEkraniState();
}

class _YemekKitabiEkraniState extends State<YemekKitabiEkrani> {
  String _arama = '';
  bool _sadeceSikYenen = false;

  void _yeniYemekEkleDialog() {
    final adK = TextEditingController();
    final porsiyonK = TextEditingController(text: '1 Porsiyon');
    final khK = TextEditingController(text: '30');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yemek Kitabına Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: adK,
              decoration: const InputDecoration(labelText: 'Yemek Adı'),
            ),
            TextField(
              controller: porsiyonK,
              decoration: const InputDecoration(labelText: 'Porsiyon'),
            ),
            TextField(
              controller: khK,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Karbonhidrat (g)'),
            ),
          ],
        ),
        actions: [
          DiyalogButonSatiri(
            iptalMetni: 'İptal',
            onayMetni: 'Kaydet',
            onIptal: () => Navigator.of(ctx).pop(),
            onOnay: () async {
              if (adK.text.trim().isEmpty) return;
              await context.read<UygulamaDurumu>().yemekKitabinaEkle(
                    YemekOgesi(
                      ad: adK.text.trim(),
                      porsiyon: porsiyonK.text.trim(),
                      karbonhidratG: double.tryParse(khK.text) ?? 30,
                      glisemikEtki: 'orta',
                      sikYenenMi: true,
                    ),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final motorMu = durum.profil.aktifMod == ErisebilirlikModu.motorKisitlilik;
    final yemekler = durum.yemekAra(_arama, sadeceSikYenen: _sadeceSikYenen);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yemek Kitabı (KH Rehberi)'),
        actions: [
          IconButton(
            tooltip: 'Yeni Yemek Ekle',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: _yeniYemekEkleDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _arama = v),
              decoration: const InputDecoration(
                hintText: 'Örn: Mercimek, Ekmek, Pilav...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  selected: _sadeceSikYenen,
                  label: const Text('Sık Yediklerim'),
                  onSelected: (v) => setState(() => _sadeceSikYenen = v),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Standart porsiyon ortalamaları',
                    style: Theme.of(context).textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.all(motorMu ? 18 : 16),
              itemCount: yemekler.length,
              separatorBuilder: (_, _) => SizedBox(height: motorMu ? 18 : 10),
              itemBuilder: (context, index) {
                final y = yemekler[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                y.ad,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: r.birincil.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '~${y.karbonhidratG.round()} g KH',
                                style: TextStyle(
                                  color: r.birincil,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(y.porsiyon),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  durum.sesliOku(
                                    '${y.ad}, ${y.porsiyon} yaklaşık ${y.karbonhidratG.round()} gram karbonhidrat içerir.',
                                  );
                                },
                                icon: const Icon(Icons.volume_up_outlined),
                                label: const Text('Sesli Dinle'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final mevcut = durum.sonKayit?.glikozMgDl ?? 135;
                                  await durum.yeniKayitEkle(
                                    glikozMgDl: mevcut,
                                    karbonhidratG: y.karbonhidratG,
                                    girisYontemi: 'yemek_kitabi',
                                    notMetni: y.ad,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${y.ad} (~${y.karbonhidratG.round()} g) eklendi.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Öğüne Ekle'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
