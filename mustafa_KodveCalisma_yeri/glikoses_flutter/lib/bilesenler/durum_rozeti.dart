import 'package:flutter/material.dart';

import '../cekirdek/tema/renk_paleti.dart';

/// Glikoz durumunu (Hedef Aralıkta / Yüksek / Düşük Riski) her zaman
/// **renk + geometrik ikon + Türkçe metin** üçlüsüyle gösteren erişilebilir rozet.
///
/// Renk körlüğü erişilebilirliği (WCAG 1.4.1) gereği hiçbir zaman yalnızca renge
/// dayanmaz.
class DurumRozeti extends StatelessWidget {
  const DurumRozeti({
    super.key,
    required this.glikozMgDl,
    required this.renkler,
    this.buyukMu = false,
  });

  final double glikozMgDl;
  final TemaRenkSeti renkler;
  final bool buyukMu;

  @override
  Widget build(BuildContext context) {
    final bool dusuk = glikozMgDl < 70.0;
    final bool yuksek = glikozMgDl > 180.0;

    final Color renk = dusuk
        ? renkler.dusukDurum
        : (yuksek ? renkler.yuksekDurum : renkler.normalDurum);
    final IconData ikon = dusuk
        ? Icons.warning_amber_rounded
        : (yuksek ? Icons.change_history_rounded : Icons.check_circle_outline);
    final String etiket = dusuk
        ? 'Düşük (<70)'
        : (yuksek ? 'Yüksek (>180)' : 'Hedef Aralıkta');

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: buyukMu ? 14 : 10,
        vertical: buyukMu ? 8 : 5,
      ),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: renk, width: buyukMu ? 1.8 : 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, color: renk, size: buyukMu ? 20 : 16),
          const SizedBox(width: 6),
          Text(
            etiket,
            style: TextStyle(
              color: renk,
              fontWeight: FontWeight.w700,
              fontSize: buyukMu ? 14 : 12,
            ),
          ),
        ],
      ),
    );
  }
}
