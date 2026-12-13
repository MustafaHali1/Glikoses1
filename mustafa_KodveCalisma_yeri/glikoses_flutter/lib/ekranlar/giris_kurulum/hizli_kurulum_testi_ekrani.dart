import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/rotalar/uygulama_rotalari.dart';
import '../../durum/uygulama_durumu.dart';
import '../ortak_uygulama/ana_kabuk_ekrani.dart';

/// Kullanıcıyı tanıyan 3 adımlı Kişiselleştirilmiş Kurulum Sihirbazı:
///
/// 1) Yaş grubu, insülin kullanımı ve kişisel hedef aralık
/// 2) Günlük ölçüm hedefi ve ölçüm yapılmadığında akıllı hatırlatma aralığı
/// 3) Yazı boyutu, ses hızı ve erişilebilirlik kalibrasyonu
class HizliKurulumTestiEkrani extends StatefulWidget {
  const HizliKurulumTestiEkrani({super.key});

  @override
  State<HizliKurulumTestiEkrani> createState() =>
      _HizliKurulumTestiEkraniState();
}

class _HizliKurulumTestiEkraniState extends State<HizliKurulumTestiEkrani> {
  int _adim = 0;
  late String _yasGrubu;
  late double _kiloKg;
  late bool _insulinKullaniyor;
  late double _hedefAlt;
  late double _hedefUst;
  late int _gunlukHedef;
  late bool _hatirlatmaAktif;
  late int _hatirlatmaSaat;

  @override
  void initState() {
    super.initState();
    final p = context.read<UygulamaDurumu>().profil;
    _yasGrubu = p.yasGrubu;
    _kiloKg = p.kiloKg;
    _insulinKullaniyor = p.insulinKullaniyorMu;
    _hedefAlt = p.hedefAlt;
    _hedefUst = p.hedefUst;
    _gunlukHedef = p.gunlukOlcumHedefi;
    _hatirlatmaAktif = p.hatirlatmaAktif;
    _hatirlatmaSaat = p.hatirlatmaAraligiSaat;
  }

  Future<void> _tamamla() async {
    final durum = context.read<UygulamaDurumu>();
    await durum.kisiselKurulumKaydet(
      yasGrubu: _yasGrubu,
      kiloKg: _kiloKg,
      gunlukOlcumHedefi: _gunlukHedef,
      hatirlatmaAktif: _hatirlatmaAktif,
      hatirlatmaAraligiSaat: _hatirlatmaSaat,
      insulinKullaniyorMu: _insulinKullaniyor,
      hedefAlt: _hedefAlt,
      hedefUst: _hedefUst,
    );
    if (!mounted) return;
    await UygulamaRotalari.kokOlarakGit(context, const AnaKabukEkrani());
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final p = durum.profil;
    final r = durum.renkler;

    return Scaffold(
      appBar: AppBar(
        title: Text('Kişisel Kurulum (${_adim + 1} / 3)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          LinearProgressIndicator(value: (_adim + 1) / 3),
          const SizedBox(height: 18),
          if (_adim == 0) ...[
            Text(
              'Sizi Daha Yakından Tanıyalım',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Bu bilgiler eğilim analizini ve hatırlatmaları size göre uyarlamak içindir.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Yaş Grubunuz',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['Çocuk', 'Ergen', 'Yetişkin', 'İleri Yaş']
                          .map(
                            (grup) => ChoiceChip(
                              label: Text(grup),
                              selected: _yasGrubu == grup,
                              onSelected: (_) => setState(() => _yasGrubu = grup),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Vücut Ağırlığınız: ${_kiloKg.round()} kg',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Egzersiz tüketimi ve glikoz dağılım hacmi kalibrasyonu için (doz önerilmez)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Slider(
                      min: 40,
                      max: 150,
                      divisions: 110,
                      value: _kiloKg,
                      label: '${_kiloKg.round()} kg',
                      onChanged: (v) => setState(() => _kiloKg = v),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Dışsal İnsülin Kullanıyorum'),
                      subtitle: const Text(
                        'Yalnızca kayıt ve eğilim modeli içindir; doz önerilmez',
                      ),
                      value: _insulinKullaniyor,
                      onChanged: (v) => setState(() => _insulinKullaniyor = v),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Kişisel Hedef Aralığınız: ${_hedefAlt.round()} - ${_hedefUst.round()} mg/dL',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    RangeSlider(
                      min: 60,
                      max: 220,
                      divisions: 16,
                      values: RangeValues(_hedefAlt, _hedefUst),
                      onChanged: (v) {
                        if (v.end - v.start >= 40) {
                          setState(() {
                            _hedefAlt = v.start;
                            _hedefUst = v.end;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ] else if (_adim == 1) ...[
            Text(
              'Ölçüm Hedefi ve Akıllı Hatırlatma',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Ölçüm yapmayı unuttuğunuzda uygulama sizi anlayacağınız sade bir dille uyarır.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Günde Kaç Kez Ölçüm Yapmalısınız?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [2, 3, 4, 6]
                          .map(
                            (sayi) => ChoiceChip(
                              label: Text('Günde $sayi Kez'),
                              selected: _gunlukHedef == sayi,
                              onSelected: (_) => setState(() => _gunlukHedef = sayi),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Vücut Ağırlığınız: ${_kiloKg.round()} kg',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Egzersiz tüketimi ve glikoz dağılım hacmi kalibrasyonu için (doz önerilmez)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Slider(
                      min: 40,
                      max: 150,
                      divisions: 110,
                      value: _kiloKg,
                      label: '${_kiloKg.round()} kg',
                      onChanged: (v) => setState(() => _kiloKg = v),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Ölçüm Yapmazsam Hatırlat'),
                      subtitle: const Text(
                        'Belirlenen süre geçerse Ana Ekranda ve sesli uyarıda gösterilir',
                      ),
                      value: _hatirlatmaAktif,
                      onChanged: (v) => setState(() => _hatirlatmaAktif = v),
                    ),
                    if (_hatirlatmaAktif) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Ölçüm Yapılmadığında Uyarı Süresi',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [2, 3, 4, 6]
                            .map(
                              (saat) => ChoiceChip(
                                label: Text('$saat Saatte Bir'),
                                selected: _hatirlatmaSaat == saat,
                                onSelected: (_) =>
                                    setState(() => _hatirlatmaSaat = saat),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ] else ...[
            Text(
              'Yazı ve Ses Kalibrasyonu',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Yazı Boyutu Önizleme',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Örnek Ölçüm: 138 mg/dL — Hedef Aralıkta',
                      style: TextStyle(
                        fontSize: 18 * p.yaziOlcegi,
                        fontWeight: FontWeight.w700,
                        color: r.birincil,
                      ),
                    ),
                    Slider(
                      min: 0.9,
                      max: 1.4,
                      divisions: 5,
                      value: p.yaziOlcegi,
                      label: '${(p.yaziOlcegi * 100).round()}%',
                      onChanged: (v) => durum.ayarlariGuncelle(yaziOlcegi: v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2. Sesli Asistan Hızı (${p.sesHizi.toStringAsFixed(1)}x)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Yavaş (0.8x)'),
                          selected: p.sesHizi <= 0.85,
                          onSelected: (_) => durum.ayarlariGuncelle(sesHizi: 0.8),
                        ),
                        ChoiceChip(
                          label: const Text('Normal (1.0x)'),
                          selected: p.sesHizi > 0.85 && p.sesHizi < 1.15,
                          onSelected: (_) => durum.ayarlariGuncelle(sesHizi: 1.0),
                        ),
                        ChoiceChip(
                          label: const Text('Hızlı (1.2x)'),
                          selected: p.sesHizi >= 1.15,
                          onSelected: (_) => durum.ayarlariGuncelle(sesHizi: 1.2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        durum.sesliOku(
                          'Merhaba ${p.adSoyad}. Günde $_gunlukHedef ölçüm hedefiniz '
                          've ${p.aktifMod.baslik} tercihiniz kaydedildi.',
                        );
                      },
                      icon: const Icon(Icons.volume_up_outlined),
                      label: const Text('Sesi Test Et'),
                    ),
                    if (durum.sonSesAltYazisi.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Sesli Çıktı: "${durum.sonSesAltYazisi}"',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              if (_adim > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: () => setState(() => _adim--),
                    child: const Text('Geri'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_adim < 2) {
                      setState(() => _adim++);
                    } else {
                      _tamamla();
                    }
                  },
                  icon: Icon(
                    _adim < 2 ? Icons.arrow_forward : Icons.check_circle_outline,
                  ),
                  label: Text(
                    _adim < 2 ? 'Devam Et' : 'Kurulumu Tamamla',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
