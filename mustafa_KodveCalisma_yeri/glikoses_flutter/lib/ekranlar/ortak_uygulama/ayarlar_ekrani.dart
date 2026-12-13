import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bilesenler/diyalog_buton_satiri.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import '../giris_kurulum/mod_secimi_ekrani.dart';
import 'renk_korlugu_test_ekrani.dart';

/// Erişilebilirlik, sesli asistan hızı, yazı ölçeği, renk körlüğü testi
/// ve veri gizliliği kontrollerini barındıran merkezi Ayarlar ekranı.
class AyarlarEkrani extends StatelessWidget {
  const AyarlarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final p = durum.profil;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (p.aktifMod == ErisebilirlikModu.standart)
            SwitchListTile(
              title: const Text('Koyu Tema (Dark Mode)'),
              subtitle: const Text('Gece kullanımına uygun koyu arduvaz görünüm'),
              value: p.standartKoyuTema,
              onChanged: (v) => durum.ayarlariGuncelle(standartKoyuTema: v),
            ),
          SwitchListTile(
            title: const Text('Otomatik Sesli Okuma'),
            subtitle: const Text('Yeni kayıt ve özetleri otomatik seslendir'),
            value: p.otomatikSesliOkuma,
            onChanged: (v) => durum.ayarlariGuncelle(otomatikSesliOkuma: v),
          ),
          if (p.aktifMod == ErisebilirlikModu.renkKorlugu)
            SwitchListTile(
              title: const Text('Grafiklerde Tarama Deseni (///)'),
              subtitle: const Text('Renk körlüğü için desen ve şekil desteği'),
              value: p.taramaDeseniAktif,
              onChanged: (v) => durum.ayarlariGuncelle(taramaDeseniAktif: v),
            ),
          if (p.aktifMod == ErisebilirlikModu.gormeEngelli)
            SwitchListTile(
              title: const Text('Fiziksel Ses Tuşuyla Başlatma'),
              subtitle: const Text('Görme engelli hızlı ses asistanı kısayolu'),
              value: p.sesTusuylaBaslat,
              onChanged: (v) => durum.ayarlariGuncelle(sesTusuylaBaslat: v),
            ),
          const Divider(),
          ListTile(
            title: const Text('Sesli Asistan Hızı'),
            subtitle: Slider(
              min: 0.7,
              max: 1.4,
              divisions: 7,
              value: p.sesHizi,
              label: '${p.sesHizi.toStringAsFixed(1)}x',
              onChanged: (v) => durum.ayarlariGuncelle(sesHizi: v),
            ),
          ),
          ListTile(
            title: const Text('Yazı Boyutu Ölçeği'),
            subtitle: Slider(
              min: 0.9,
              max: 1.4,
              divisions: 5,
              value: p.yaziOlcegi,
              label: '${(p.yaziOlcegi * 100).round()}%',
              onChanged: (v) => durum.ayarlariGuncelle(yaziOlcegi: v),
            ),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Ölçüm Alarmı (Sayaç Sıfırlamalı)'),
            subtitle: const Text(
              'Ölçüm yapılmadığında yüksek ses/titreşimli alarm çalar; her ölçümde sayaç sıfırlanır',
            ),
            value: p.hatirlatmaAktif,
            onChanged: (v) =>
                durum.alarmAyarlariniGuncelle(hatirlatmaAktif: v),
          ),
          if (p.hatirlatmaAktif) ...[
            ListTile(
              title: Text(
                'Kaç Saat Sonra Alarm Çalsın? (${p.hatirlatmaAraligiSaat} saat)',
              ),
              subtitle: Wrap(
                spacing: 8,
                children: [1, 2, 3, 4, 6, 8]
                    .map(
                      (saat) => ChoiceChip(
                        label: Text('${saat}s'),
                        selected: p.hatirlatmaAraligiSaat == saat,
                        onSelected: (_) => durum.alarmAyarlariniGuncelle(
                          hatirlatmaAraligiSaat: saat,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            ListTile(
              title: Text(
                'Günde En Fazla Kaç Alarm? (${p.gunlukOlcumHedefi} kez)',
              ),
              subtitle: Wrap(
                spacing: 8,
                children: [2, 3, 4, 6, 8]
                    .map(
                      (kez) => ChoiceChip(
                        label: Text('$kez kez'),
                        selected: p.gunlukOlcumHedefi == kez,
                        onSelected: (_) => durum.alarmAyarlariniGuncelle(
                          gunlukOlcumHedefi: kez,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            ListTile(
              title: const Text('Alarm Sesi / Müzik Seçimi'),
              subtitle: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: const [
                  ('alarm', 'Varsayılan Alarm'),
                  ('zil', 'Telefon Zil Sesi'),
                  ('bildirim', 'Bildirim Melodisi'),
                  ('asistan', 'Asistan Konuşsun'),
                  ('titresim', 'Sadece Titreşim'),
                ]
                    .map(
                      (secenek) => ChoiceChip(
                        label: Text(secenek.$2),
                        selected: p.alarmSesiTipi == secenek.$1,
                        onSelected: (_) => durum.alarmAyarlariniGuncelle(
                          alarmSesiTipi: secenek.$1,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            ListTile(
              title: const Text('Özel Alarm Saatleri (İsteğe Bağlı)'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    p.ozelAlarmSaatleri.isEmpty
                        ? 'Seçili saat yok — otomatik ${p.hatirlatmaAraligiSaat} saat aralıkla çalar.'
                        : 'Seçtiğiniz saatlerde her gün otomatik alarm/bildirim çalar:',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final saat in p.ozelAlarmSaatleri)
                        InputChip(
                          label: Text(saat),
                          onDeleted: () {
                            final yeni = List<String>.from(p.ozelAlarmSaatleri)
                              ..remove(saat);
                            durum.ozelAlarmSaatleriniGuncelle(yeni);
                          },
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.add_alarm_outlined, size: 18),
                        label: const Text('Saat Ekle'),
                        onPressed: () async {
                          final secilen = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 9, minute: 0),
                          );
                          if (secilen == null) return;
                          final s =
                              '${secilen.hour.toString().padLeft(2, '0')}:${secilen.minute.toString().padLeft(2, '0')}';
                          final yeni = List<String>.from(p.ozelAlarmSaatleri)
                            ..add(s);
                          await durum.ozelAlarmSaatleriniGuncelle(yeni);
                        },
                      ),
                      if (p.ozelAlarmSaatleri.isNotEmpty)
                        ActionChip(
                          label: const Text('Aralık Moduna Dön'),
                          onPressed: () =>
                              durum.ozelAlarmSaatleriniGuncelle(const []),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        durum.testAlarmiCal();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('5 saniye sonra test alarmı çalacak!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.alarm_on_outlined),
                      label: const Text('5 sn Test Alarmı'),
                    ),
                  ),
                  if (durum.alarmCaliniyorMu) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => durum.alarmiSustur(),
                        icon: const Icon(Icons.alarm_off_outlined),
                        label: const Text('Alarmı Sustur'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: durum.renkler.birincil.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: durum.renkler.birincil.withValues(alpha: 0.35),
                  ),
                ),
                child: Builder(
                  builder: (context) {
                    final saatler = durum.planliAlarmSaatleri;
                    if (saatler.isEmpty) {
                      return const Text(
                        'Bugünkü ölçüm hedefinize ulaştığınız için bekleyen alarm yok.',
                      );
                    }
                    final bicimli = saatler
                        .map(
                          (z) =>
                              '${z.hour.toString().padLeft(2, '0')}:${z.minute.toString().padLeft(2, '0')}',
                        )
                        .join('  •  ');
                    return Text(
                      'Planlanan Alarm Saatleri:\n$bicimli',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    );
                  },
                ),
              ),
            ),
          ],
          const Divider(),
          SwitchListTile(
            value: p.kritikOtomatikBildirim,
            onChanged: (v) => durum.kritikBildirimAyarlariniGuncelle(
              kritikOtomatikBildirim: v,
            ),
            title: const Text('Kritik / Ani Değişimde Takipçiye Otomatik Bildir'),
            subtitle: const Text(
              'Değer <70 / >180 olduğunda veya ani iniş/çıkışta yakınına otomatik uyarı gönderir',
            ),
          ),
          if (p.kritikOtomatikBildirim) ...[
            ListTile(
              title: const Text('Otomatik Uyarı Kapsamı'),
              subtitle: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: const [
                  ('kritik_ve_egilim', 'Kritik + Ani Eğilim & 30 dk'),
                  ('sadece_kritik', 'Yalnızca Kritik (<70 / >180)'),
                ]
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s.$2),
                        selected: p.kritikBildirimKapsami == s.$1,
                        onSelected: (_) => durum.kritikBildirimAyarlariniGuncelle(
                          kritikBildirimKapsami: s.$1,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            ListTile(
              title: const Text('Tekrar Bekleme Süresi'),
              subtitle: Wrap(
                spacing: 8,
                children: [15, 30]
                    .map(
                      (dk) => ChoiceChip(
                        label: Text('$dk dk'),
                        selected: p.kritikBeklemeDakika == dk,
                        onSelected: (_) => durum.kritikBildirimAyarlariniGuncelle(
                          kritikBeklemeDakika: dk,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          ListTile(
            title: const Text('Asistan Sesi ve Adı'),
            subtitle: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: const [
                ('kadin', 'Dilvin (Kadın)'),
                ('erkek', 'Srp (Erkek)'),
              ]
                  .map(
                    (c) => ChoiceChip(
                      label: Text(c.$2),
                      selected: p.asistanSesiCinsiyet == c.$1,
                      onSelected: (_) async {
                        await durum.kritikBildirimAyarlariniGuncelle(
                          asistanSesiCinsiyet: c.$1,
                        );
                        await durum.sesliOku(
                          c.$1 == 'erkek'
                              ? 'Merhaba, ben Srp. Bundan sonra sesli asistanın benim.'
                              : 'Merhaba, ben Dilvin. Bundan sonra sesli asistanın benim.',
                        );
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
          ListTile(
            title: const Text('Asistan Konuşma Tonu'),
            subtitle: Wrap(
              spacing: 8,
              children: const [
                ('samimi', 'Samimi & Destekleyici'),
                ('resmi', 'Kısa & Resmi'),
              ]
                  .map(
                    (t) => ChoiceChip(
                      label: Text(t.$2),
                      selected: p.asistanKonusmaTonu == t.$1,
                      onSelected: (_) => durum.kritikBildirimAyarlariniGuncelle(
                        asistanKonusmaTonu: t.$1,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const Divider(),
          if (p.aktifMod == ErisebilirlikModu.renkKorlugu)
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Mini Renk Görme Testini Başlat'),
              subtitle: Text('Aktif Profil: ${p.renkProfili.baslik}'),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RenkKorluguTestEkrani()),
                );
              },
            ),
          ListTile(
            leading: const Icon(Icons.accessibility_new_rounded),
            title: const Text('Erişilebilirlik Modunu Değiştir'),
            subtitle: Text('Şu an: ${p.aktifMod.baslik}'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ModSecimiEkrani(ilkKurulumMu: false),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.lock_reset_outlined),
            title: const Text('Şifre Değiştir'),
            subtitle: const Text('Mevcut hesap şifrenizi güncelleyin'),
            onTap: () async {
              final mevcutK = TextEditingController();
              final yeniK = TextEditingController();
              await showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Şifre Değiştir'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: mevcutK,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Mevcut Şifre',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: yeniK,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Yeni Şifre (en az 6 karakter)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    DiyalogButonSatiri(
                      iptalMetni: 'Vazgeç',
                      onayMetni: 'Kaydet',
                      onIptal: () => Navigator.of(ctx).pop(),
                      onOnay: () async {
                        final ok = await durum.sifreDegistir(
                          mevcutSifre: mevcutK.text,
                          yeniSifre: yeniK.text,
                        );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Şifreniz başarıyla güncellendi.'
                                    : 'Mevcut şifre hatalı veya yeni şifre 6 karakterden kısa.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              );
              mevcutK.dispose();
              yeniK.dispose();
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final onay = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Verileri Temizlemek İstiyor musunuz?'),
                  content: const Text(
                    'Bu işlem telefonunuzdaki tüm yerel glikoz ölçüm geçmişini kalıcı olarak silecektir. Emin misiniz?',
                  ),
                  actions: [
                    DiyalogButonSatiri(
                      iptalMetni: 'Vazgeç',
                      onayMetni: 'Evet, Temizle',
                      onIptal: () => Navigator.of(ctx).pop(false),
                      onOnay: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              );
              if (onay != true) return;
              await durum.verileriSifirla();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Yerel ölçüm geçmişi temizlendi.')),
                );
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Yerel Ölçüm Verilerini Temizle'),
          ),
          const SizedBox(height: 12),
          if (p.aktifMod == ErisebilirlikModu.gormeEngelli)
            Text(
              'Kişisel Özet: ${p.adSoyad} • Kod: ${p.eslestirmeKodu}',
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}
