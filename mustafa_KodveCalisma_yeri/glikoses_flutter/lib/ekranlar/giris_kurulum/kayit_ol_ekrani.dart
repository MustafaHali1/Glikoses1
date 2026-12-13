import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../durum/uygulama_durumu.dart';
import 'mod_secimi_ekrani.dart';

/// Yeni hasta profili oluşturma ve etik bilgilendirme onayı ekranı.
class KayitOlEkrani extends StatefulWidget {
  const KayitOlEkrani({super.key});

  @override
  State<KayitOlEkrani> createState() => _KayitOlEkraniState();
}

class _KayitOlEkraniState extends State<KayitOlEkrani> {
  final _adKontrol = TextEditingController(text: 'Zeynep Kaya');
  String _diyabetTipi = 'Tip 1 Diyabet';
  bool _etikOnay = true;

  @override
  void dispose() {
    _adKontrol.dispose();
    super.dispose();
  }

  Future<void> _kaydetVeDevam() async {
    if (!_etikOnay) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Devam etmek için bilgilendirme onayını işaretleyin.'),
        ),
      );
      return;
    }
    await context.read<UygulamaDurumu>().girisTamamla(
          adSoyad: _adKontrol.text.trim().isEmpty
              ? 'GlikoSes Kullanıcısı'
              : _adKontrol.text.trim(),
          diyabetTipi: _diyabetTipi,
          yeniHesapMi: true,
        );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ModSecimiEkrani()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kayıt Ol & Profil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _adKontrol,
              decoration: const InputDecoration(
                labelText: 'Ad Soyad',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _diyabetTipi,
              decoration: const InputDecoration(
                labelText: 'Diyabet Tipi',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Tip 1 Diyabet', child: Text('Tip 1 Diyabet')),
                DropdownMenuItem(value: 'Tip 2 Diyabet', child: Text('Tip 2 Diyabet')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _diyabetTipi = v);
              },
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              value: _etikOnay,
              onChanged: (v) => setState(() => _etikOnay = v ?? false),
              title: const Text(
                'Bilgilendirme amaçlıdır; tıbbi tanı koymaz ve insülin dozu önerisi sunmaz.',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _kaydetVeDevam,
              child: const Text('Profili Oluştur ve Mod Seç'),
            ),
          ],
        ),
      ),
    );
  }
}
