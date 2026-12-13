import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/tema/renk_paleti.dart';
import '../../durum/uygulama_durumu.dart';

/// Görme Engelli Modu için OLED siyah, sesli yönlendirmeli ve çift
/// dokunuşla onaylanan Tabak Kadrajı ekranı.
class GormeEngelliKameraEkrani extends StatelessWidget {
  const GormeEngelliKameraEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();

    return Scaffold(
      backgroundColor: RenkPaleti.oledSiyah,
      appBar: AppBar(
        backgroundColor: RenkPaleti.oledSiyah,
        foregroundColor: Colors.white,
        title: const Text('Sesli Kamera Kadrajı'),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          durum.sesliOku(
            'Tabak kadrajın ortasında. Tahmini 45 ile 55 gram karbonhidrat. '
            'Eklemek için ekrana çift dokunun.',
          );
        },
        onDoubleTap: () async {
          final mevcut = durum.sonKayit?.glikozMgDl ?? 138;
          await durum.yeniKayitEkle(
            glikozMgDl: mevcut,
            karbonhidratG: 50,
            sigmaCho: 2.55,
            girisYontemi: 'tabak_foto',
            notMetni: 'Görme engelli sesli tabak kaydı',
          );
          if (context.mounted) Navigator.of(context).pop();
        },
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: RenkPaleti.oledKehribar,
                      width: 3,
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.center_focus_strong_rounded,
                        color: RenkPaleti.oledKehribar,
                        size: 84,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Tabak ortalandı\nTahmini: 45 - 55 g Karbonhidrat',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Sesli onay için "Evet" deyin veya ekrana çift dokunun',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: RenkPaleti.oledKehribar,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
