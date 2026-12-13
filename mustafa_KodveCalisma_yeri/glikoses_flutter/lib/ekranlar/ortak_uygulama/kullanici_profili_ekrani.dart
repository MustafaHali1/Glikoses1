import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/rotalar/uygulama_rotalari.dart';
import '../../durum/uygulama_durumu.dart';
import '../../servisler/bulut_takip_servisi.dart';
import '../giris_kurulum/giris_ekrani.dart';
import '../giris_kurulum/hizli_kurulum_testi_ekrani.dart';
import '../giris_kurulum/mod_secimi_ekrani.dart';
import '../kontrolcu/takipci_paneli_ekrani.dart';
import 'ayarlar_ekrani.dart';
import 'yemek_kitabi_ekrani.dart';

/// Kullanıcının kişisel bilgilerini, son ölçüm/öğün/egzersiz alışkanlıklarını,
/// 6 haneli Takipçi Eşleştirme Kodunu ve mod değiştirme aksiyonlarını tutan profil ekranı.
class KullaniciProfiliEkrani extends StatelessWidget {
  const KullaniciProfiliEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final p = durum.profil;
    final son = durum.sonKayit;
    final ist = durum.istatistikOzeti();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kullanıcı Profili'),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AyarlarEkrani()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: r.birincil,
                foregroundColor: r.birincilUzeri,
                child: const Icon(Icons.person_outline),
              ),
              title: Text(
                p.adSoyad.isEmpty ? 'Hesap' : p.adSoyad,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${p.eposta.isNotEmpty ? '${p.eposta}\n' : ''}'
                '${p.diyabetTipi} (${p.yasGrubu}, ${p.kiloKg.round()} kg)\n'
                'Hedef: ${p.hedefAlt.round()}-${p.hedefUst.round()} mg/dL • Günde ${p.gunlukOlcumHedefi} Ölçüm',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kişisel Ölçüm & Alışkanlık Özeti',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Text('Ortalama Glikoz: ${ist['ortalama']} mg/dL'),
                  Text(
                    'Son Öğün (KH): ${son?.karbonhidratG.round() ?? 0} g'
                    '${(son?.notMetni ?? '').isNotEmpty ? ' (${son!.notMetni})' : ''}',
                  ),
                  Text('Son Egzersiz: ${son?.egzersizDk.round() ?? 0} dk (${son?.egzersizYogunlugu ?? 'orta'})'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Takipçi Eşleştirme Kodu (Doktor / Yakın)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        p.eslestirmeKodu.length == 6
                            ? '${p.eslestirmeKodu.substring(0, 3)} ${p.eslestirmeKodu.substring(3)}'
                            : '------',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                          color: r.birincil,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TakipciPaneliEkrani(
                                takipciRolu: 'Doktor Önizleme',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Paneli Gör'),
                      ),
                    ],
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
                    'Beni Takip Edenler',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<List<TakipciBilgisi>>(
                    stream: durum.aktifTakipcilerAkisi(),
                    builder: (context, snapshot) {
                      final liste = snapshot.data ?? const [];
                      if (liste.isEmpty) {
                        return const Text(
                          'Şu anda aktif takipçiniz yok. Yakınınız 6 haneli kodunuzla bağlandığında burada listelenir.',
                        );
                      }
                      return Column(
                        children: liste
                            .map(
                              (t) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.person_outline,
                                  color: r.birincil,
                                ),
                                title: Text('${t.adSoyad} (${t.rol})'),
                                subtitle: const Text('Canlı takip erişimi açık'),
                                trailing: TextButton(
                                  onPressed: () async {
                                    final onay = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text(
                                          'Takipçiyi Çıkarmak İstiyor musunuz?',
                                        ),
                                        content: Text(
                                          '${t.adSoyad} (${t.rol}) artık canlı glikoz verilerinizi göremeyecek. Emin misiniz?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(ctx).pop(false),
                                            child: const Text('Vazgeç'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Navigator.of(ctx).pop(true),
                                            child: const Text('Evet, Çıkar'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (onay != true) return;
                                    await durum.takipciErisiminiKaldir(
                                      t.takipciId,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${t.adSoyad} erişimi kaldırıldı.',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: const Text('Erişimi Kaldır'),
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const YemekKitabiEkrani()),
              );
            },
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Yemek Kitabı (KH Rehberi)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              UygulamaRotalari.git(context, const HizliKurulumTestiEkrani());
            },
            icon: const Icon(Icons.tune_rounded),
            label: const Text('Kişisel Rutin & Hatırlatma Ayarla'),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: () {
              UygulamaRotalari.git(
                context,
                const ModSecimiEkrani(ilkKurulumMu: false),
              );
            },
            icon: const Icon(Icons.accessibility_new_rounded),
            label: Text('Mod Değiştir (${p.aktifMod.baslik})'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () async {
              await durum.cikisYap();
              if (!context.mounted) return;
              await UygulamaRotalari.kokOlarakGit(context, const GirisEkrani());
            },
            icon: const Icon(Icons.logout),
            label: const Text('Hesap Değiştir / Takipçi Girişine Dön'),
          ),
        ],
      ),
    );
  }
}
