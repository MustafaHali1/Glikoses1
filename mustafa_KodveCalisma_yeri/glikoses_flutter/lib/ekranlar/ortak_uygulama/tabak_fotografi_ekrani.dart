import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';
import '../../servisler/gemini_gorsel_servisi.dart';

/// Gerçek kamera/galeri tabak fotoğrafından karbonhidrat aralığı çıkaran ekran.
///
/// Gemini Vision API (ve Nabih'in TürKomp/USDA referans aralıkları) üzerinden
/// tahmin edilen `[minKhG, maxKhG]` aralığı, Jakobiyen belirsizlik yayılımına
/// (`sigma_cho = (max - min) / 3.92`) aktarılır.
class TabakFotografiEkrani extends StatefulWidget {
  const TabakFotografiEkrani({super.key});

  @override
  State<TabakFotografiEkrani> createState() => _TabakFotografiEkraniState();
}

class _TabakFotografiEkraniState extends State<TabakFotografiEkrani> {
  final ImagePicker _secici = ImagePicker();
  final GeminiGorselServisi _gorselServis = GeminiGorselServisi();

  Uint8List? _secilenGorsel;
  bool _analizEdiliyor = false;
  double _choMin = 45;
  double _choMax = 55;
  String _tabakOzeti =
      'Tabağın fotoğrafını çekin veya galeriden seçin; yapay zeka yemekleri ve karbonhidrat aralığını hesaplasın.';

  Future<void> _fotografSecVeAnalizEt(ImageSource kaynak) async {
    try {
      final dosya = await _secici.pickImage(
        source: kaynak,
        maxWidth: 1024,
        imageQuality: 82,
      );
      if (dosya == null) return;
      final baytlar = await dosya.readAsBytes();
      if (!mounted) return;

      setState(() {
        _secilenGorsel = baytlar;
        _analizEdiliyor = true;
        _tabakOzeti = 'Tabak analiz ediliyor...';
      });

      final sonuc = await _gorselServis.tabakAnalizEt(baytlar);
      if (!mounted) return;

      if (sonuc != null) {
        setState(() {
          _analizEdiliyor = false;
          _choMin = sonuc.minKhG;
          _choMax = sonuc.maxKhG;
          _tabakOzeti = sonuc.ozetMetni;
        });
        final durum = context.read<UygulamaDurumu>();
        if (durum.profil.otomatikSesliOkuma) {
          await durum.sesliOku(
            '${sonuc.ozetMetni}. Tahmini ${sonuc.minKhG.round()} ile ${sonuc.maxKhG.round()} gram arası karbonhidrat.',
          );
        }
      } else {
        setState(() {
          _analizEdiliyor = false;
          _tabakOzeti =
              'Çevrimiçi analiz yapılamadı. İnterneti kontrol edin veya değerleri manuel/Yemek Kitabından seçin.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analizEdiliyor = false;
        _tabakOzeti = 'Kamera veya galeri açılamadı: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;

    return Scaffold(
      appBar: AppBar(title: const Text('Tabak Fotoğrafı (KH Analizi)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: r.ikincilYuzey,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: r.birincil, width: 2.5),
                ),
                child: _secilenGorsel != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_secilenGorsel!, fit: BoxFit.cover),
                          if (_analizEdiliyor)
                            Container(
                              color: Colors.black54,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.restaurant_rounded,
                            size: 72,
                            color: r.birincil,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tabağı çerçeve içine hizalayın',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Gerçek Kamera & Gemini Vision KH Analizi',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _analizEdiliyor
                        ? null
                        : () => _fotografSecVeAnalizEt(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Kamerayla Çek'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _analizEdiliyor
                        ? null
                        : () => _fotografSecVeAnalizEt(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Galeriden Seç'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tahmini Karbonhidrat Aralığı',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '~${_choMin.round()} - ${_choMax.round()} g Karbonhidrat',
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
              onPressed: _analizEdiliyor
                  ? null
                  : () async {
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
              label: const Text('Onayla ve Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
