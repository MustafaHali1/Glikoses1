import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/durum_rozeti.dart';
import '../../bilesenler/glikoz_egilim_grafigi.dart';
import '../../cekirdek/rotalar/uygulama_rotalari.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import 'ayarlar_ekrani.dart';
import 'gecmis_ozet_ekrani.dart';
import 'kullanici_profili_ekrani.dart';
import 'sesli_giris_ekrani.dart';
import 'tabak_fotografi_ekrani.dart';
import 'yemek_kitabi_ekrani.dart';

/// Standart, Az Gören, Motor Kısıtlılık ve Renk Körlüğü modlarının
/// %90 Ses Odaklı ana ekranı.
///
/// Üstte kompakt glikoz + 30 dk tahmin + "Sesli Dinle"; merkezde belirgin
/// "Konuşmak İçin Dokunun" ses mikrofonu; altta ikincil yedekler yer alır.
/// Motor Kısıtlılık modunda ise altta ince sekme yoktur, dev tam-genişlik
/// bloklar kullanılır.
class AnaEkran extends StatelessWidget {
  const AnaEkran({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;
    final mod = durum.profil.aktifMod;
    final son = durum.sonKayit;
    final motorMu = mod == ErisebilirlikModu.motorKisitlilik;
    final hatirlatma = durum.gunlukHatirlatmaDurumu();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Merhaba, ${durum.profil.adSoyad.split(' ').first}'),
            Text(
              mod.baslik,
              style: TextStyle(fontSize: 12, color: r.birincil, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => UygulamaRotalari.git(context, const AyarlarEkrani()),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(motorMu ? 20 : 16),
        children: [
          // Günlük Ölçüm Hedefi & Akıllı Hatırlatma Kartı
          Card(
            color: hatirlatma.uyariVarMi
                ? r.yuksekDurum.withValues(alpha: 0.12)
                : r.kartYuzeyi,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: hatirlatma.uyariVarMi ? r.yuksekDurum : r.kenarlik,
                width: hatirlatma.uyariVarMi ? 1.8 : 1.0,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    hatirlatma.uyariVarMi
                        ? Icons.notifications_active_outlined
                        : Icons.task_alt_rounded,
                    color: hatirlatma.uyariVarMi ? r.yuksekDurum : r.normalDurum,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hatirlatma.baslik,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hatirlatma.aciklama,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hatırlatmayı Sesli Dinle',
                    icon: const Icon(Icons.volume_up_outlined),
                    onPressed: () => durum.sesliOku(
                      '${hatirlatma.baslik}. ${hatirlatma.aciklama}',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Üst kompakt özet kartı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        son != null ? '${son.glikozMgDl.round()} mg/dL' : '-- mg/dL',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      if (son != null)
                        DurumRozeti(
                          glikozMgDl: son.glikozMgDl,
                          renkler: r,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    son != null
                        ? '30 dk tahmin: ${son.tahmin30Dk.round()} mg/dL '
                            '([${son.altSinir95.round()} - ${son.ustSinir95.round()}])'
                        : 'Henüz ölçüm yok. İlk ölçümünüzü sesle veya yazıyla ekleyin.',
                  ),
                  if (!motorMu) ...[
                    const SizedBox(height: 10),
                    GlikozEgilimGrafigi(
                      kayitlar: durum.kayitlar,
                      renkler: r,
                      mod: mod,
                      taramaDeseniAktif: durum.profil.taramaDeseniAktif,
                      yukseklik: 110,
                    ),
                  ],
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => durum.sonDurumuSesliOku(),
                    icon: const Icon(Icons.volume_up_outlined),
                    label: const Text('Sesli Dinle'),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: motorMu ? 22 : 18),

          // MERKEZ ODAK: %90 Ses Odaklı Canlı Asistan Kartı
          Builder(
            builder: (context) {
              final acilacak = durum.bekleyenEkraniAlVeTemizle();
              if (acilacak != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!context.mounted) return;
                  if (acilacak == 'ayarlar') {
                    UygulamaRotalari.git(context, const AyarlarEkrani());
                  } else if (acilacak == 'yemek_kitabi') {
                    UygulamaRotalari.git(context, const YemekKitabiEkrani());
                  } else if (acilacak == 'gecmis') {
                    UygulamaRotalari.git(context, const GecmisOzetEkrani());
                  } else if (acilacak == 'profil') {
                    UygulamaRotalari.git(context, const KullaniciProfiliEkrani());
                  } else if (acilacak == 'kamera') {
                    UygulamaRotalari.git(context, const TabakFotografiEkrani());
                  }
                });
              }

              final canli = durum.canliSohbetAktif;
              final dinliyor = durum.dinliyorMu;
              final konusuyor = durum.konusuyorMu;

              return InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  if (!canli) {
                    durum.canliSesliSohbetiBaslat();
                  } else if (konusuyor) {
                    durum.konusmayiKesVeDinle();
                  } else {
                    durum.canliSesliSohbetiDurdur();
                  }
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    vertical: motorMu ? 32 : 24,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: canli ? r.vurgu : r.birincil,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: r.kenarlik, width: motorMu ? 3 : 1.5),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: motorMu ? 84 : 72,
                        height: motorMu ? 84 : 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: r.birincilUzeri.withValues(
                            alpha: dinliyor ? 0.30 : 0.18,
                          ),
                        ),
                        child: Icon(
                          dinliyor
                              ? Icons.graphic_eq_rounded
                              : (konusuyor
                                  ? Icons.volume_up_rounded
                                  : Icons.mic_rounded),
                          size: 40,
                          color: r.birincilUzeri,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        !canli
                            ? (motorMu
                                ? 'DOKUN VE KONUŞ\n(Eller Serbest Kayıt)'
                                : 'Konuşmak İçin Dokunun')
                            : (dinliyor
                                ? 'Sizi Dinliyorum, Konuşun...'
                                : (konusuyor
                                    ? 'Asistan Konuşuyor (Susturmak İçin Dokunun)'
                                    : 'Canlı Sesli Sohbet Aktif')),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: r.birincilUzeri,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        canli && durum.canliKismiMetin.isNotEmpty
                            ? '"${durum.canliKismiMetin}"'
                            : 'Örn: "Şekerim 145, iki tabak mercimek çorbası yedim"',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: r.birincilUzeri.withValues(alpha: 0.90),
                          fontSize: 13,
                        ),
                      ),
                      if (durum.canliSesHatasi.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          durum.canliSesHatasi,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: r.birincilUzeri,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (canli) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (konusuyor)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: r.birincilUzeri,
                                  side: BorderSide(color: r.birincilUzeri),
                                ),
                                onPressed: () => durum.konusmayiKesVeDinle(),
                                icon: const Icon(Icons.hearing_rounded, size: 18),
                                label: const Text('Sus & Beni Dinle'),
                              ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: r.birincilUzeri,
                                side: BorderSide(color: r.birincilUzeri),
                              ),
                              onPressed: () => durum.canliSesliSohbetiDurdur(),
                              icon: const Icon(Icons.stop_circle_outlined, size: 18),
                              label: const Text('Sohbeti Bitir'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),

          if (durum.sonSesAltYazisi.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Sesli Asistan: "${durum.sonSesAltYazisi}"',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ],

          SizedBox(height: motorMu ? 22 : 16),

          // Yedek yöntemler (2. yöntem: Yazıyla Gir / Yemek Kitabı / Tabak Fotoğrafı)
          if (motorMu) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 76),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const YemekKitabiEkrani()),
                );
              },
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Yemek Kitabı (Tek Dokunuş)'),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 76),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TabakFotografiEkrani()),
                );
              },
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Otomatik Tabak Fotoğrafı'),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 76),
              ),
              onPressed: () => UygulamaRotalari.git(context, const GecmisOzetEkrani()),
              icon: const Icon(Icons.history),
              label: const Text('Geçmiş Kayıtlar & Özet'),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 76),
              ),
              onPressed: () => UygulamaRotalari.git(
                context,
                const KullaniciProfiliEkrani(),
              ),
              icon: const Icon(Icons.person_outline),
              label: const Text('Kullanıcı Profili & Mod Değiştir'),
            ),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SesliGirisEkrani(
                          baslangictaManuelAc: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.keyboard_outlined, size: 18),
                  label: const Text('Yazıyla Gir'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const YemekKitabiEkrani(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: const Text('Yemek Kitabı'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TabakFotografiEkrani(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Tabak Fotoğrafı'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
