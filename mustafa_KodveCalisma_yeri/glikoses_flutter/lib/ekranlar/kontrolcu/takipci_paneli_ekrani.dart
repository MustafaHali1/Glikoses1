import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/durum_rozeti.dart';
import '../../bilesenler/glikoz_egilim_grafigi.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import '../../modeller/glikoz_kaydi.dart';

/// Doktor veya Hasta Yakını için salt-okunur canlı hasta takip paneli.
///
/// Firebase Firestore `StreamBuilder` ile hastanın 6 haneli eşleştirme
/// koduna gelen ölçümleri gerçek zamanlı dinler; bulutta henüz veri yoksa
/// yerel kayıtlarla önizleme sunar.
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
      body: StreamBuilder<List<GlikozKaydi>>(
        stream: durum.takipciCanliAkisi(),
        builder: (context, snapshot) {
          final takipHasta = durum.takipEdilenHasta;
          final kendiOnizlemesiMi = takipHasta == null ||
              takipHasta.eslestirmeKodu == durum.profil.eslestirmeKodu;
          final bulutListe = snapshot.data ?? const <GlikozKaydi>[];
          final gosterilecek = bulutListe.isNotEmpty
              ? bulutListe
              : (kendiOnizlemesiMi ? durum.kayitlar : const <GlikozKaydi>[]);
          final son = gosterilecek.isNotEmpty ? gosterilecek.first : null;

          final gosterilenAd = takipHasta?.adSoyad ?? durum.profil.adSoyad;
          final gosterilenTip = takipHasta?.diyabetTipi ?? durum.profil.diyabetTipi;
          final hedefAlt = takipHasta?.hedefAlt ?? durum.profil.hedefAlt;
          final hedefUst = takipHasta?.hedefUst ?? durum.profil.hedefUst;

          var toplam = 0.0;
          var hedefte = 0;
          var hipo = 0;
          var hiper = 0;
          for (final k in gosterilecek) {
            toplam += k.glikozMgDl;
            if (k.glikozMgDl < hedefAlt) {
              hipo++;
            } else if (k.glikozMgDl > hedefUst) {
              hiper++;
            } else {
              hedefte++;
            }
          }
          final ort = gosterilecek.isEmpty ? 0 : (toplam / gosterilecek.length).round();
          final tir = gosterilecek.isEmpty ? 0 : ((hedefte / gosterilecek.length) * 100).round();

          return ListView(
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
                        '$gosterilenAd ($gosterilenTip) • '
                        '${bulutListe.isNotEmpty ? 'Canlı Firestore' : 'Salt Okunur Takip'}',
                        style: TextStyle(
                          color: r.birincil,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (gosterilecek.isEmpty) ...[
                const SizedBox(height: 16),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Bu hastaya ait henüz buluta senkronize edilmiş glikoz ölçümü yok. '
                      'Hasta yeni bir ölçüm girdiğinde burada anında görünecektir.',
                    ),
                  ),
                ),
              ],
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
                          kayitlar: gosterilecek,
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
                      _OzetSayac(baslik: 'Ortalama', deger: '$ort mg/dL'),
                      _OzetSayac(baslik: 'Hedefte (TIR)', deger: '%$tir'),
                      _OzetSayac(baslik: 'Hipo / Hiper', deger: '$hipo / $hiper'),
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
              ...gosterilecek.map(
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
                onPressed: () async {
                  await durum.csvDosyasiniPaylas();
                },
                icon: const Icon(Icons.share_rounded),
                label: const Text('CSV Tablosu İndir / Paylaş'),
              ),
            ],
          );
        },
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
