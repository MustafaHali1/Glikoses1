import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cekirdek/rotalar/uygulama_rotalari.dart';
import '../../durum/uygulama_durumu.dart';
import '../../modeller/erisebilirlik_modu.dart';
import '../ortak_uygulama/ana_kabuk_ekrani.dart';
import '../ortak_uygulama/renk_korlugu_test_ekrani.dart';
import 'hizli_kurulum_testi_ekrani.dart';

/// Kullanıcının 5 bilimsel erişilebilirlik modundan birini seçtiği ekran.
///
/// Renk Körlüğü Modu seçildiğinde, kullanıcı profilini bilmese bile otomatik
/// olarak 6 plakalık Mini Renk Görme Testini sunar.
class ModSecimiEkrani extends StatelessWidget {
  const ModSecimiEkrani({super.key, this.ilkKurulumMu = true});

  final bool ilkKurulumMu;

  IconData _modIkonu(ErisebilirlikModu mod) {
    return switch (mod) {
      ErisebilirlikModu.standart => Icons.tune_rounded,
      ErisebilirlikModu.azGoren => Icons.contrast_rounded,
      ErisebilirlikModu.motorKisitlilik => Icons.touch_app_rounded,
      ErisebilirlikModu.renkKorlugu => Icons.palette_outlined,
      ErisebilirlikModu.gormeEngelli => Icons.record_voice_over_rounded,
    };
  }

  Future<void> _moduSec(BuildContext context, ErisebilirlikModu mod) async {
    final durum = context.read<UygulamaDurumu>();
    await durum.modDegistir(mod);
    if (!context.mounted) return;

    if (mod == ErisebilirlikModu.renkKorlugu) {
      await UygulamaRotalari.git(context, const RenkKorluguTestEkrani());
      if (!context.mounted) return;
    }

    if (ilkKurulumMu) {
      await UygulamaRotalari.kokOlarakGit(
        context,
        const HizliKurulumTestiEkrani(),
      );
    } else {
      await UygulamaRotalari.kokOlarakGit(context, const AnaKabukEkrani());
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = context.watch<UygulamaDurumu>();
    final r = durum.renkler;

    return Scaffold(
      appBar: AppBar(title: const Text('Erişilebilirlik Modu Seçimi')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: ErisebilirlikModu.values.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final mod = ErisebilirlikModu.values[index];
          final secili = durum.profil.aktifMod == mod;
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: secili ? r.birincil : r.kenarlik,
                width: secili ? 2.4 : 1.0,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              leading: Icon(_modIkonu(mod), size: 32, color: r.birincil),
              title: Text(
                mod.baslik,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(mod.altBaslik),
              trailing: secili
                  ? Icon(Icons.check_circle, color: r.birincil)
                  : const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _moduSec(context, mod),
            ),
          );
        },
      ),
    );
  }
}
