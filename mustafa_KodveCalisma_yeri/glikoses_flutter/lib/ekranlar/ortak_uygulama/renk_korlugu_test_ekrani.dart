import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/renk_korlugu_testi.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';

/// Kullanıcının tıbbi terim bilmesine gerek kalmadan 6 iso-parlaklıklı
/// koni-kontrast plakasıyla renk görme profilini belirleyen ekran.
///
/// Cevaplar doğrudan [RenkKorluguTestMotoru] backend'ine gönderilir ve sonuç
/// tüm uygulamanın Okabe-Ito renklerine anında yansıtılır.
class RenkKorluguTestEkrani extends StatefulWidget {
  const RenkKorluguTestEkrani({super.key});

  @override
  State<RenkKorluguTestEkrani> createState() => _RenkKorluguTestEkraniState();
}

class _RenkKorluguTestEkraniState extends State<RenkKorluguTestEkrani> {
  int _adim = 0;
  final Map<int, String> _yanitlar = {};
  RenkTestSonucu? _sonuc;

  Future<void> _secenekSec(String secenek) async {
    final plakalar = RenkKorluguTestMotoru.plakalar;
    _yanitlar[plakalar[_adim].id] = secenek;

    if (_adim + 1 < plakalar.length) {
      setState(() => _adim++);
      return;
    }

    final sonuc = await context
        .read<UygulamaDurumu>()
        .renkTestiniDegerlendirVeUygula(_yanitlar);
    if (!mounted) return;
    setState(() => _sonuc = sonuc);
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final plakalar = RenkKorluguTestMotoru.plakalar;

    if (_sonuc != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Renk Testi Sonucu')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle, size: 52, color: r.birincil),
                      const SizedBox(height: 12),
                      Text(
                        _sonuc!.belirlenenProfil.baslik,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _sonuc!.aciklama,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Koni Hata Skorları — Protan: ${_sonuc!.protanHata} | '
                        'Deutan: ${_sonuc!.deutanHata} | Tritan: ${_sonuc!.tritanHata}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Temayı Uygula ve Devam Et'),
              ),
            ],
          ),
        ),
      );
    }

    final plaka = plakalar[_adim];

    return Scaffold(
      appBar: AppBar(
        title: Text('Mini Renk Görme Testi (${_adim + 1}/${plakalar.length})'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(value: (_adim + 1) / plakalar.length),
            const SizedBox(height: 20),
            Text(
              plaka.soruMetni,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: plaka.zeminRengi,
                  border: Border.all(color: r.kenarlik, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  plaka.dogruSecenek,
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: plaka.sekilRengi,
                    letterSpacing: 4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ...plaka.secenekler.map(
              (secenek) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 54),
                  ),
                  onPressed: () => _secenekSec(secenek),
                  child: Text(
                    secenek,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () async {
                await durum.renkProfiliniManuelSec(RenkKorluguProfili.deuteranopi);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Profilimi Zaten Biliyorum (Varsayılan Deuteranopi)'),
            ),
          ],
        ),
      ),
    );
  }
}
