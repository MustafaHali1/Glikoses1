import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/ses/turkce_ses_ayristirici.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import '../../servisler/ses_asistani_servisi.dart';

/// %90 Ses Odaklı veri girişi ekranı.
///
/// Ekranın ana alanını canlı sesli asistan (dalga formu, söylenen cümle,
/// ayrıştırılan glikoz/karbonhidrat/egzersiz etiketleri ve Onayla/Tekrar Söyle)
/// kaplar. Konuşamayan kullanıcılar için manuel form en alttaki ikincil
/// bağlantıdan açılır.
class SesliGirisEkrani extends StatefulWidget {
  const SesliGirisEkrani({
    super.key,
    this.baslangictaManuelAc = false,
    this.onKayitTamamlandi,
  });

  final bool baslangictaManuelAc;
  final VoidCallback? onKayitTamamlandi;

  @override
  State<SesliGirisEkrani> createState() => _SesliGirisEkraniState();
}

class _SesliGirisEkraniState extends State<SesliGirisEkrani> {
  final _cumleKontrol = TextEditingController();
  SesAyristirmaSonucu? _sonuc;
  bool _dinleniyor = false;
  bool _isleniyor = false;
  String _asistanYaniti = '';
  String _mikrofonHatasi = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.baslangictaManuelAc) {
        _manuelFormAc();
      } else {
        _dinlemeyiTetikle();
      }
    });
  }

  @override
  void dispose() {
    _cumleKontrol.dispose();
    super.dispose();
  }

  Future<void> _dinlemeyiTetikle() async {
    final durum = context.read<UygulamaDurumu>();
    if (_dinleniyor) {
      await durum.mikrofonDinlemeyiDurdur();
      if (mounted) {
        setState(() => _dinleniyor = false);
        if (_cumleKontrol.text.trim().isNotEmpty) {
          await _akilliAsistanaGonder(_cumleKontrol.text);
        }
      }
      return;
    }

    setState(() {
      _dinleniyor = true;
      _mikrofonHatasi = '';
      _cumleKontrol.clear();
      _sonuc = null;
    });

    final basladi = await durum.mikrofonDinlemeyiBaslat(
      onKismiSonuc: (metin) {
        if (!mounted) return;
        setState(() {
          _cumleKontrol.text = metin;
          _sonuc = TurkceSesAyristirici.ayristir(metin);
        });
      },
      onKesinSonuc: (metin) async {
        if (!mounted) return;
        setState(() {
          _dinleniyor = false;
          _cumleKontrol.text = metin;
          _sonuc = TurkceSesAyristirici.ayristir(metin);
        });
        await _akilliAsistanaGonder(metin);
      },
      onHata: (hata) {
        if (!mounted) return;
        setState(() {
          _dinleniyor = false;
          _mikrofonHatasi = 'Mikrofon hatası: $hata';
        });
      },
    );

    if (!basladi && mounted) {
      final hata = SesAsistaniServisi.ornek.sonHata.isNotEmpty
          ? SesAsistaniServisi.ornek.sonHata
          : 'Mikrofon izni veya ses tanıma servisi başlatılamadı.';
      setState(() {
        _dinleniyor = false;
        _mikrofonHatasi = hata;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(hata)),
      );
    }
  }

  Future<void> _akilliAsistanaGonder(String metin) async {
    if (metin.trim().isEmpty) return;
    setState(() => _isleniyor = true);
    final eylem = await context.read<UygulamaDurumu>().akilliSesliKomutIsle(
          metin,
        );
    if (!mounted) return;
    setState(() {
      _isleniyor = false;
      _asistanYaniti = eylem.yanitMetni;
      if (eylem.sekerMgDl != null || eylem.karbonhidratG != null) {
        _sonuc = SesAyristirmaSonucu(
          glikozMgDl: eylem.sekerMgDl ?? _sonuc?.glikozMgDl,
          karbonhidratG: eylem.karbonhidratG ?? _sonuc?.karbonhidratG ?? 0,
          egzersizDk: (eylem.egzersizDk ?? _sonuc?.egzersizDk ?? 0).toDouble(),
          egzersizYogunlugu: _sonuc?.egzersizYogunlugu ?? 'orta',
          insulinU: _sonuc?.insulinU ?? 0,
          ozetIstegiMi: eylem.niyet == 'ozet_sor',
          yemekSorgusuMu: eylem.niyet == 'yemek_sor',
          arananYemek: eylem.yemekAdi ?? '',
        );
      }
    });
  }

  Future<void> _onaylaVeKaydet() async {
    final s = _sonuc;
    if (s == null || s.glikozMgDl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen en azından kan şekeri değerini söyleyin veya yazın.'),
        ),
      );
      return;
    }

    await context.read<UygulamaDurumu>().yeniKayitEkle(
          glikozMgDl: s.glikozMgDl!,
          karbonhidratG: s.karbonhidratG,
          egzersizDk: s.egzersizDk,
          egzersizYogunlugu: s.egzersizYogunlugu,
          insulinU: s.insulinU,
          girisYontemi: 'ses',
          notMetni: _cumleKontrol.text,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kayıt eklendi ve 30 dk tahmini güncellendi.')),
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      widget.onKayitTamamlandi?.call();
    }
  }

  void _manuelFormAc() {
    final gKontrol = TextEditingController(
      text: (_sonuc?.glikozMgDl ?? 145).round().toString(),
    );
    final choKontrol = TextEditingController(
      text: (_sonuc?.karbonhidratG ?? 50).round().toString(),
    );
    final eKontrol = TextEditingController(
      text: (_sonuc?.egzersizDk ?? 0).round().toString(),
    );
    final uKontrol = TextEditingController(text: '0');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Manuel Veri Girişi (Yedek Yöntem)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: gKontrol,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kan Şekeri (mg/dL)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: choKontrol,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Karbonhidrat (g)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: eKontrol,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Egzersiz Süresi (dk)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: uKontrol,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kayıtlı İnsülin (U — yalnızca kayıt amaçlı)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final g = double.tryParse(gKontrol.text) ?? 140;
                final c = double.tryParse(choKontrol.text) ?? 0;
                final e = double.tryParse(eKontrol.text) ?? 0;
                final u = double.tryParse(uKontrol.text) ?? 0;
                Navigator.of(ctx).pop();
                await context.read<UygulamaDurumu>().yeniKayitEkle(
                      glikozMgDl: g,
                      karbonhidratG: c,
                      egzersizDk: e,
                      insulinU: u,
                      girisYontemi: 'manuel',
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Manuel kayıt eklendi.')),
                  );
                }
              },
              child: const Text('Kaydı Tamamla'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final motorMu = durum.profil.aktifMod == ErisebilirlikModu.motorKisitlilik;

    return Scaffold(
      appBar: AppBar(title: const Text('Sesli Giriş Asistanı')),
      body: ListView(
        padding: EdgeInsets.all(motorMu ? 20 : 16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _dinlemeyiTetikle,
                    child: Container(
                      width: motorMu ? 120 : 96,
                      height: motorMu ? 120 : 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: r.birincil.withValues(alpha: _dinleniyor ? 0.25 : 0.12),
                        border: Border.all(color: r.birincil, width: 3),
                      ),
                      child: Icon(
                        _dinleniyor ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                        size: 48,
                        color: r.birincil,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _dinleniyor
                        ? 'Sizi dinliyorum, konuşabilirsiniz...'
                        : 'Konuşmak için mikrofona dokunun',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _dinlemeyiTetikle,
                    icon: Icon(_dinleniyor ? Icons.stop_rounded : Icons.mic),
                    label: Text(
                      _dinleniyor ? 'Dinlemeyi Durdur' : 'Mikrofonu Başlat (Konuş)',
                    ),
                  ),
                  if (_mikrofonHatasi.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      _mikrofonHatasi,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: r.dusukDurum, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _cumleKontrol,
                    maxLines: 2,
                    onChanged: (v) =>
                        setState(() => _sonuc = TurkceSesAyristirici.ayristir(v)),
                    decoration: const InputDecoration(
                      labelText: 'Algılanan Sesli İfade (veya yazın)',
                      hintText: 'Örn: Şekerim 145, iki tabak mercimek çorbası yedim',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(
                          'Glikoz: ${_sonuc?.glikozMgDl?.round() ?? '-'} mg/dL',
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Karbonhidrat: ~${_sonuc?.karbonhidratG.round() ?? 0} g',
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Egzersiz: ${_sonuc?.egzersizDk.round() ?? 0} dk',
                        ),
                      ),
                    ],
                  ),
                  if (_isleniyor) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],
                  if (_asistanYaniti.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: r.birincil.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: r.birincil.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _asistanYaniti,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                  if (durum.bekleyenKritikBildirimVarMi) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        durum.bekleyenKritikBildirimIptalEt();
                        setState(
                          () => _asistanYaniti =
                              'Otomatik yakın bildirimi iptal edildi.',
                        );
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Otomatik Yakın Bildirimini İptal Et'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: motorMu ? 20 : 14),
          ElevatedButton.icon(
            onPressed: _onaylaVeKaydet,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Onayla ve Kaydet'),
          ),
          SizedBox(height: motorMu ? 18 : 10),
          OutlinedButton.icon(
            onPressed: () => _akilliAsistanaGonder(_cumleKontrol.text),
            icon: const Icon(Icons.assistant_outlined),
            label: const Text('Asistana Sor / Yorumlat'),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _manuelFormAc,
            child: const Text('Konuşamıyorsanız: Manuel Formu Aç'),
          ),
        ],
      ),
    );
  }
}
