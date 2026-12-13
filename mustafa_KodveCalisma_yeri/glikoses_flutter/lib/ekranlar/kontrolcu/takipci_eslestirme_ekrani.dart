import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';
import 'takipci_paneli_ekrani.dart';

/// Takipçinin (Doktor veya Hasta Yakını) hastanın 6 haneli Eşleştirme Kodunu
/// girerek canlı takip paneline bağlandığı ekran.
class TakipciEslestirmeEkrani extends StatefulWidget {
  const TakipciEslestirmeEkrani({super.key});

  @override
  State<TakipciEslestirmeEkrani> createState() =>
      _TakipciEslestirmeEkraniState();
}

class _TakipciEslestirmeEkraniState extends State<TakipciEslestirmeEkrani> {
  final _kodKontrol = TextEditingController(text: '482915');
  String _rol = 'Hasta Yakını';

  @override
  void dispose() {
    _kodKontrol.dispose();
    super.dispose();
  }

  Future<void> _baglan() async {
    final durum = context.read<UygulamaDurumu>();
    final basarili = await durum.takipciOlarakBaglan(_kodKontrol.text);
    if (!mounted) return;

    if (!basarili) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kod eşleşmedi. Hasta profilindeki 6 haneli kodu (${durum.profil.eslestirmeKodu}) girin.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TakipciPaneliEkrani(takipciRolu: _rol),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.watch<UygulamaDurumu>().renkler;

    return Scaffold(
      appBar: AppBar(title: const Text('Takipçi Eşleştirme')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '6 Haneli Hasta Eşleştirme Kodu',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hastanın profilindeki 6 haneli kodu girerek gerçek zamanlı glikoz özetini ve kritik uyarıları görüntüleyin.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _kodKontrol,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: TextStyle(
                        fontSize: 24,
                        letterSpacing: 6,
                        fontWeight: FontWeight.w700,
                        color: r.birincil,
                      ),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: '482915',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Hasta Yakını', label: Text('Hasta Yakını')),
                        ButtonSegment(value: 'Doktor', label: Text('Doktor')),
                      ],
                      selected: {_rol},
                      onSelectionChanged: (s) => setState(() => _rol = s.first),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _baglan,
              icon: const Icon(Icons.link_rounded),
              label: const Text('Canlı Takibi Başlat'),
            ),
          ],
        ),
      ),
    );
  }
}
