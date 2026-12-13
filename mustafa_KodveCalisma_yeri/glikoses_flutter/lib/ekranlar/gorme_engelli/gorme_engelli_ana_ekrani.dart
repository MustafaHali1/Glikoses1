import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/tema/renk_paleti.dart';
import '../../durum/uygulama_durumu.dart';
import '../ortak_uygulama/ayarlar_ekrani.dart';
import 'gorme_engelli_kamera_ekrani.dart';

/// Görme Engelli Modu için Heinemann (2016) ve TalkBack ilkelerine göre
/// tasarlanmış %90 boş OLED siyah, ses odaklı ve butonsuz onay ekranı.
class GormeEngelliAnaEkrani extends StatefulWidget {
  const GormeEngelliAnaEkrani({super.key});

  @override
  State<GormeEngelliAnaEkrani> createState() => _GormeEngelliAnaEkraniState();
}

class _GormeEngelliAnaEkraniState extends State<GormeEngelliAnaEkrani> {
  bool _onayBekleniyor = false;
  double _bekleyenGlikoz = 145;
  double _bekleyenCho = 60;
  double _bekleyenEgzersiz = 0;
  double _bekleyenInsulin = 0;

  Future<void> _sesliKomutSimuleEt(String cumle) async {
    final durum = context.read<UygulamaDurumu>();
    final sonuc = await durum.sesliMetniIsle(cumle);
    if (sonuc.ozetIstegiMi || sonuc.yemekSorgusuMu) return;

    if (sonuc.glikozMgDl != null) {
      setState(() {
        _bekleyenGlikoz = sonuc.glikozMgDl!;
        _bekleyenCho = sonuc.karbonhidratG;
        _bekleyenEgzersiz = sonuc.egzersizDk;
        _bekleyenInsulin = sonuc.insulinU;
        _onayBekleniyor = true;
      });
      await durum.sesliOku(
        '${_bekleyenGlikoz.round()} miligram desilitre şeker ve '
        '${_bekleyenCho.round()} gram karbonhidrat kaydedilsin mi? '
        'Onaylamak için Evet deyin veya ekrana çift dokunun.',
      );
    }
  }

  Future<void> _ciftDokunuslaOnayla() async {
    final durum = context.read<UygulamaDurumu>();
    if (!_onayBekleniyor) {
      final basladi = await durum.mikrofonDinlemeyiBaslat(
        onKismiSonuc: (_) {},
        onKesinSonuc: (metin) async {
          await durum.akilliSesliKomutIsle(metin);
        },
        onHata: (_) async {
          await _sesliKomutSimuleEt('Şekerim 145, 60 gram karbonhidrat yedim');
        },
      );
      if (!basladi) {
        await _sesliKomutSimuleEt('Şekerim 145, 60 gram karbonhidrat yedim');
      }
      return;
    }
    await durum.yeniKayitEkle(
      glikozMgDl: _bekleyenGlikoz,
      karbonhidratG: _bekleyenCho,
      egzersizDk: _bekleyenEgzersiz,
      insulinU: _bekleyenInsulin,
      girisYontemi: 'ses',
      notMetni: 'Görme engelli sesli onay',
    );
    if (!mounted) return;
    setState(() => _onayBekleniyor = false);
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final altYazi = durum.sonSesAltYazisi;

    return Scaffold(
      backgroundColor: RenkPaleti.oledSiyah,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => durum.sonDurumuSesliOku(),
          onDoubleTap: _ciftDokunuslaOnayla,
          onLongPress: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const GormeEngelliKameraEkrani(),
              ),
            );
          },
          child: Stack(
            children: [
              // Sağ üst köşede tek küçük ayarlar dişlisi (TalkBack odaklanabilir)
              Positioned(
                top: 12,
                right: 12,
                child: Semantics(
                  label: 'Ayarlar ve Kullanıcı Profili',
                  button: true,
                  child: IconButton(
                    icon: const Icon(
                      Icons.settings_outlined,
                      color: RenkPaleti.oledYazi,
                      size: 28,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AyarlarEkrani()),
                      );
                    },
                  ),
                ),
              ),

              // Merkez: Kehribar ses küresi (buton kalabalığı yok)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: RenkPaleti.oledKehribar.withValues(alpha: 0.14),
                          border: Border.all(
                            color: RenkPaleti.oledKehribar,
                            width: 3,
                          ),
                        ),
                        child: Icon(
                          _onayBekleniyor
                              ? Icons.graphic_eq_rounded
                              : Icons.mic_none_rounded,
                          color: RenkPaleti.oledKehribar,
                          size: 76,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        _onayBekleniyor
                            ? '${_bekleyenGlikoz.round()} mg/dL ve ${_bekleyenCho.round()} g karbonhidrat kaydedilsin mi?\n\nOnaylamak için "Evet" deyin veya ekrana çift dokunun.'
                            : 'Sizi dinliyorum...\n\nTek dokunuş: Son durumu dinle\nÇift dokunuş: Sesli kayıt başlat / onayla\nUzun basış: Tabak kamerasını aç',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                      if (altYazi.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          altYazi,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: RenkPaleti.oledKehribar,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // En altta sakin örnek cümle
              const Positioned(
                left: 24,
                right: 24,
                bottom: 24,
                child: Text(
                  'Örnek: "Şekerim 145, 60 g yedim" veya "Mercimek çorbası kaç karbonhidrat?"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: RenkPaleti.oledYazi,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
