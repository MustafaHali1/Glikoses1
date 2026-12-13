import 'package:flutter/material.dart';

import '../cekirdek/tema/renk_paleti.dart';
import '../modeller/erisebilirlik_modu.dart';
import '../modeller/glikoz_kaydi.dart';

/// Glikoz geçmişini, 30 dakikalık ileri tahmini ve %95 güven bandını çizen
/// özel grafik bileşeni.
///
/// Renk Körlüğü Modunda kırmızı/yeşil dolgu yerine Okabe-Ito renkleri,
/// kesikli/düz çizgi ayrımı ve çapraz (`///`) tarama deseni kullanır.
class GlikozEgilimGrafigi extends StatelessWidget {
  const GlikozEgilimGrafigi({
    super.key,
    required this.kayitlar,
    required this.renkler,
    required this.mod,
    this.taramaDeseniAktif = true,
    this.yukseklik = 150,
  });

  final List<GlikozKaydi> kayitlar;
  final TemaRenkSeti renkler;
  final ErisebilirlikModu mod;
  final bool taramaDeseniAktif;
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: yukseklik,
      width: double.infinity,
      child: CustomPaint(
        painter: _GlikozGrafikRessami(
          kayitlar: kayitlar,
          renkler: renkler,
          kalinCizgiMi: mod == ErisebilirlikModu.azGoren,
          taramaDeseniMi:
              mod == ErisebilirlikModu.renkKorlugu && taramaDeseniAktif,
        ),
      ),
    );
  }
}

class _GlikozGrafikRessami extends CustomPainter {
  _GlikozGrafikRessami({
    required this.kayitlar,
    required this.renkler,
    required this.kalinCizgiMi,
    required this.taramaDeseniMi,
  });

  final List<GlikozKaydi> kayitlar;
  final TemaRenkSeti renkler;
  final bool kalinCizgiMi;
  final bool taramaDeseniMi;

  @override
  void paint(Canvas canvas, Size size) {
    final noktalar = kayitlar.reversed.toList();
    if (noktalar.isEmpty) return;

    const minY = 40.0;
    const maxY = 260.0;
    double yDonustur(double g) {
      final oran = ((g.clamp(minY, maxY) - minY) / (maxY - minY));
      return size.height - oran * (size.height - 16) - 8;
    }

    // Hedef aralık (70-180 mg/dL) bandı
    final y180 = yDonustur(180);
    final y70 = yDonustur(70);
    final hedefDikdortgen = Rect.fromLTRB(0, y180, size.width, y70);

    canvas.drawRect(
      hedefDikdortgen,
      Paint()..color = renkler.normalDurum.withValues(alpha: 0.08),
    );

    // Renk Körlüğü modunda hedef aralık dışı alan için çapraz tarama (///)
    if (taramaDeseniMi) {
      final taramaBoya = Paint()
        ..color = renkler.yuksekDurum.withValues(alpha: 0.25)
        ..strokeWidth = 1.2;
      for (double x = -size.height; x < size.width + size.height; x += 12) {
        canvas.drawLine(
          Offset(x, y180),
          Offset(x + y180, 0),
          taramaBoya,
        );
      }
    }

    // Eşik çizgileri
    final esikBoya = Paint()
      ..color = renkler.ikincilMetin.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, y180), Offset(size.width, y180), esikBoya);
    canvas.drawLine(Offset(0, y70), Offset(size.width, y70), esikBoya);

    // Ölçüm noktaları + son nokta tahmini
    final toplamNokta = noktalar.length + 1;
    final adimX = size.width / (toplamNokta > 1 ? toplamNokta - 1 : 1);

    final gercekYol = Path();
    for (var i = 0; i < noktalar.length; i++) {
      final p = Offset(i * adimX, yDonustur(noktalar[i].glikozMgDl));
      if (i == 0) {
        gercekYol.moveTo(p.dx, p.dy);
      } else {
        gercekYol.lineTo(p.dx, p.dy);
      }
    }

    canvas.drawPath(
      gercekYol,
      Paint()
        ..color = renkler.birincil
        ..strokeWidth = kalinCizgiMi ? 4.0 : 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Son noktadan 30 dk tahmine kesikli/vurgu uzantısı + güven bandı
    final son = noktalar.last;
    final sonP = Offset((noktalar.length - 1) * adimX, yDonustur(son.glikozMgDl));
    final tahminP = Offset(size.width - 4, yDonustur(son.tahmin30Dk));
    final altP = Offset(size.width - 4, yDonustur(son.altSinir95));
    final ustP = Offset(size.width - 4, yDonustur(son.ustSinir95));

    final guvenYolu = Path()
      ..moveTo(sonP.dx, sonP.dy)
      ..lineTo(ustP.dx, ustP.dy)
      ..lineTo(altP.dx, altP.dy)
      ..close();
    canvas.drawPath(
      guvenYolu,
      Paint()..color = renkler.vurgu.withValues(alpha: 0.20),
    );

    canvas.drawLine(
      sonP,
      tahminP,
      Paint()
        ..color = renkler.vurgu
        ..strokeWidth = kalinCizgiMi ? 4.0 : 2.5
        ..style = PaintingStyle.stroke,
    );

    for (var i = 0; i < noktalar.length; i++) {
      final p = Offset(i * adimX, yDonustur(noktalar[i].glikozMgDl));
      canvas.drawCircle(p, kalinCizgiMi ? 5.5 : 4.0, Paint()..color = renkler.birincil);
    }
    canvas.drawCircle(tahminP, kalinCizgiMi ? 6.0 : 4.5, Paint()..color = renkler.vurgu);
  }

  @override
  bool shouldRepaint(covariant _GlikozGrafikRessami oldDelegate) =>
      oldDelegate.kayitlar != kayitlar ||
      oldDelegate.renkler != renkler ||
      oldDelegate.taramaDeseniMi != taramaDeseniMi;
}
