import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';
import '../kontrolcu/takipci_eslestirme_ekrani.dart';
import 'kayit_ol_ekrani.dart';
import 'mod_secimi_ekrani.dart';

/// GlikoSes uygulamasının temiz ve erişilebilir giriş ekranı.
///
/// Hasta girişinin yanı sıra "Kayıt Ol" ve 6 haneli eşleştirme koduyla
/// açılan "Kontrolcü / Yakın Girişi" akışlarına yönlendirir.
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _epostaKontrol = TextEditingController(text: 'zeynep@glikoses.app');
  final _sifreKontrol = TextEditingController(text: '123456');

  @override
  void dispose() {
    _epostaKontrol.dispose();
    _sifreKontrol.dispose();
    super.dispose();
  }

  Future<void> _girisYap() async {
    final durum = context.read<UygulamaDurumu>();
    await durum.girisTamamla();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ModSecimiEkrani()),
    );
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
                    Icon(Icons.graphic_eq_rounded, size: 52, color: r.birincil),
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
                decoration: const InputDecoration(
                  labelText: 'E-posta veya Telefon',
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
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _girisYap,
                icon: const Icon(Icons.login),
                label: const Text('Giriş Yap ve Mod Seç'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const KayitOlEkrani()),
                  );
                },
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Yeni Hesap Oluştur (Kayıt Ol)'),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TakipciEslestirmeEkrani(),
                    ),
                  );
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
