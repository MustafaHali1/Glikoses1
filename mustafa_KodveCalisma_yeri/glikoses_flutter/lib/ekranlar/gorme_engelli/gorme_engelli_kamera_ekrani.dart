import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/tema/renk_paleti.dart';
import '../../durum/uygulama_durumu.dart';
import '../../servisler/gemini_gorsel_servisi.dart';

/// Görme Engelli Modu için OLED siyah, sesli yönlendirmeli, gerçek kameralı
/// ve çift dokunuşla onaylanan Tabak Kadrajı ekranı.
class GormeEngelliKameraEkrani extends StatefulWidget {
  const GormeEngelliKameraEkrani({super.key});

  @override
  State<GormeEngelliKameraEkrani> createState() =>
      _GormeEngelliKameraEkraniState();
}

class _GormeEngelliKameraEkraniState extends State<GormeEngelliKameraEkrani> {
  final ImagePicker _secici = ImagePicker();
  final GeminiGorselServisi _gorselServis = GeminiGorselServisi();

  double _choMin = 45;
  double _choMax = 55;
  String _ozet = 'Tabak fotoğrafı bekleniyor';
  bool _fotografCekildi = false;

  Future<void> _kameraylaCekVeAnalizEt() async {
    final durum = context.read<UygulamaDurumu>();
    await durum.sesliOku('Kamera açılıyor, lütfen tabağı çekin.');
    final dosya = await _secici.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      imageQuality: 82,
    );
    if (dosya == null) return;
    final baytlar = await dosya.readAsBytes();
    final sonuc = await _gorselServis.tabakAnalizEt(baytlar);
    if (!mounted) return;
    if (sonuc != null) {
      setState(() {
        _choMin = sonuc.minKhG;
        _choMax = sonuc.maxKhG;
        _ozet = sonuc.ozetMetni;
        _fotografCekildi = true;
      });
      await durum.sesliOku(
        '${sonuc.ozetMetni}. Tahmini ${sonuc.minKhG.round()} ile ${sonuc.maxKhG.round()} gram karbonhidrat. '
        'Kaydetmek için ekrana çift dokunun.',
      );
    }
  }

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
        onTap: _kameraylaCekVeAnalizEt,
        onDoubleTap: () async {
          if (!_fotografCekildi) {
            await _kameraylaCekVeAnalizEt();
            return;
          }
          final mevcut = durum.sonKayit?.glikozMgDl ?? 138;
          await durum.yeniKayitEkle(
            glikozMgDl: mevcut,
            karbonhidratG: (_choMin + _choMax) / 2.0,
            sigmaCho: (_choMax - _choMin) / 3.92,
            girisYontemi: 'tabak_foto',
            notMetni: _ozet,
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.center_focus_strong_rounded,
                        color: RenkPaleti.oledKehribar,
                        size: 84,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _fotografCekildi
                            ? '$_ozet\n(~${_choMin.round()}–${_choMax.round()} g KH)\n\nKaydetmek için çift dokunun'
                            : 'Kamerayı açmak için ekrana dokunun',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _fotografCekildi
                    ? 'Onaylamak için çift dokunun'
                    : 'Tek dokunuş: Fotoğraf çek • Çift dokunuş: Kaydet',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: RenkPaleti.oledKehribar,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
