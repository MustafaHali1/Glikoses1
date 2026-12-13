import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/rotalar/uygulama_rotalari.dart';
import '../../durum/uygulama_durumu.dart';
import 'mod_secimi_ekrani.dart';

/// Gerçek kullanıcı hesabı oluşturma ekranı (Ad Soyad, E-posta, Şifre,
/// Diyabet Tipi ve Bilgilendirme Onayı).
///
/// Şifre SQLite'ta SHA-256 özeti olarak saklanır ve her yeni hesaba
/// benzersiz 6 haneli takipçi eşleştirme kodu üretilir.
class KayitOlEkrani extends StatefulWidget {
  const KayitOlEkrani({super.key});

  @override
  State<KayitOlEkrani> createState() => _KayitOlEkraniState();
}

class _KayitOlEkraniState extends State<KayitOlEkrani> {
  final _adKontrol = TextEditingController();
  final _epostaKontrol = TextEditingController();
  final _sifreKontrol = TextEditingController();
  String _diyabetTipi = 'Tip 1 Diyabet';
  bool _etikOnay = false;
  bool _yukleniyor = false;

  @override
  void dispose() {
    _adKontrol.dispose();
    _epostaKontrol.dispose();
    _sifreKontrol.dispose();
    super.dispose();
  }

  Future<void> _kaydetVeDevam() async {
    final ad = _adKontrol.text.trim();
    final eposta = _epostaKontrol.text.trim();
    final sifre = _sifreKontrol.text;

    if (ad.length < 2 || !eposta.contains('@') || sifre.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen geçerli Ad Soyad, E-posta ve en az 6 karakterli şifre girin.',
          ),
        ),
      );
      return;
    }
    if (!_etikOnay) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Devam etmek için bilgilendirme onayını işaretleyin.'),
        ),
      );
      return;
    }

    setState(() => _yukleniyor = true);
    final basarili = await context.read<UygulamaDurumu>().yeniHesapOlustur(
          adSoyad: ad,
          eposta: eposta,
          sifre: sifre,
          diyabetTipi: _diyabetTipi,
        );
    if (!mounted) return;
    setState(() => _yukleniyor = false);

    if (!basarili) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu e-posta adresiyle zaten bir hesap kayıtlı.'),
        ),
      );
      return;
    }

    await UygulamaRotalari.degistir(context, const ModSecimiEkrani());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni Hesap Oluştur')),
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
            const SizedBox(height: 14),
            TextField(
              controller: _epostaKontrol,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'E-posta Adresi',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _sifreKontrol,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Şifre (en az 6 karakter)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 14),
            CheckboxListTile(
              value: _etikOnay,
              onChanged: (v) => setState(() => _etikOnay = v ?? false),
              title: const Text(
                'Bilgilendirme amaçlıdır; tıbbi tanı koymaz ve insülin dozu önerisi sunmaz.',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _yukleniyor ? null : _kaydetVeDevam,
              child: Text(
                _yukleniyor ? 'Oluşturuluyor...' : 'Hesabı Oluştur ve Mod Seç',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
