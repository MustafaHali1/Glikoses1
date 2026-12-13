import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/diyalog_buton_satiri.dart';
import '../../bilesenler/glikoses_logo.dart';
import '../../cekirdek/rotalar/uygulama_rotalari.dart';
import '../../durum/uygulama_durumu.dart';
import '../kontrolcu/takipci_eslestirme_ekrani.dart';
import '../ortak_uygulama/ana_kabuk_ekrani.dart';
import 'kayit_ol_ekrani.dart';

/// GlikoSes uygulamasının gerçek kimlik doğrulamalı giriş ekranı.
///
/// Sahte/demo hesap içermez; yalnızca `kullanicilar` tablosunda SHA-256
/// şifre özeti doğrulanan gerçek kullanıcıların oturumunu açar.
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _epostaKontrol = TextEditingController();
  final _sifreKontrol = TextEditingController();
  bool _yukleniyor = false;

  @override
  void dispose() {
    _epostaKontrol.dispose();
    _sifreKontrol.dispose();
    super.dispose();
  }

  Future<void> _girisYap() async {
    final eposta = _epostaKontrol.text.trim();
    final sifre = _sifreKontrol.text;
    if (eposta.isEmpty || sifre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen e-posta ve şifrenizi girin.')),
      );
      return;
    }

    setState(() => _yukleniyor = true);
    final basarili = await context.read<UygulamaDurumu>().epostaVeSifreIleGiris(
          eposta: eposta,
          sifre: sifre,
        );
    if (!mounted) return;
    setState(() => _yukleniyor = false);

    if (!basarili) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'E-posta veya şifre hatalı. Hesabınız yoksa lütfen Kayıt Olun.',
          ),
        ),
      );
      return;
    }

    await UygulamaRotalari.kokOlarakGit(context, const AnaKabukEkrani());
  }

  Future<void> _sifreSifirlamaAc() async {
    final epostaK = TextEditingController(text: _epostaKontrol.text.trim());
    final dogrulamaK = TextEditingController();
    final yeniSifreK = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Şifre Sıfırla'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Hesabınızı doğrulamak için kayıtlı e-postanızı ve Ad Soyad (veya 6 haneli kodunuzu) girin.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: epostaK,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Kayıtlı E-posta',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dogrulamaK,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad veya 6 Haneli Kod',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: yeniSifreK,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Yeni Şifre (en az 6 karakter)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          DiyalogButonSatiri(
            iptalMetni: 'Vazgeç',
            onayMetni: 'Şifreyi Güncelle',
            onIptal: () => Navigator.of(ctx).pop(),
            onOnay: () async {
              final ok = await context.read<UygulamaDurumu>().sifreSifirla(
                    eposta: epostaK.text,
                    dogrulamaBilgisi: dogrulamaK.text,
                    yeniSifre: yeniSifreK.text,
                  );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Şifreniz sıfırlandı. Yeni şifrenizle giriş yapabilirsiniz.'
                        : 'Bilgiler eşleşmedi veya yeni şifre 6 karakterden kısa.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
    epostaK.dispose();
    dogrulamaK.dispose();
    yeniSifreK.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.watch<UygulamaDurumu>().renkler;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: r.kartYuzeyi,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: r.kenarlik),
                ),
                child: Column(
                  children: [
                    GlikoSesLogo(renkler: r, boyut: 68),
                    const SizedBox(height: 12),
                    Text(
                      'GlikoSes',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ses Odaklı ve Uyarlanabilir Glikoz Takip Asistanı',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _epostaKontrol,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'E-posta veya Kullanıcı Adı (Ad Soyad)',
                  hintText: 'ornek@eposta.com veya Ahmet Yılmaz',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _sifreKontrol,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Şifre',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _sifreSifirlamaAc,
                  child: const Text('Şifremi Unuttum / Sıfırla'),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _yukleniyor ? null : _girisYap,
                icon: const Icon(Icons.login),
                label: Text(_yukleniyor ? 'Doğrulanıyor...' : 'Giriş Yap'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  UygulamaRotalari.git(context, const KayitOlEkrani());
                },
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Yeni Hesap Oluştur (Kayıt Ol)'),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  UygulamaRotalari.git(context, const TakipciEslestirmeEkrani());
                },
                icon: const Icon(Icons.monitor_heart_outlined),
                label: const Text('Kontrolcü / Doktor & Yakın Girişi'),
              ),
              const SizedBox(height: 16),
              Text(
                'Bilgilendirme: Uygulama tıbbi tanı koymaz ve insülin dozu önerisi sunmaz.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
