import 'package:flutter/material.dart';

import '../cekirdek/tema/renk_paleti.dart';

/// GlikoSes uygulamasının steteskop ve ses dalgası temalı vektörel logosu.
///
/// Renklerini doğrudan aktif [TemaRenkSeti] üzerinden alır; böylece tüm
/// erişilebilirlik modlarında (Açık, Koyu, OLED Siyah, Az Gören, Renk Körlüğü)
/// tema ile tam uyum sağlar.
class GlikoSesLogo extends StatelessWidget {
  const GlikoSesLogo({
    super.key,
    required this.renkler,
    this.boyut = 96,
  });

  final TemaRenkSeti renkler;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        color: renkler.birincil,
        borderRadius: BorderRadius.circular(boyut * 0.24),
        border: renkler.koyuTemaMi
            ? Border.all(color: renkler.kenarlik, width: 1.5)
            : null,
      ),
      child: CustomPaint(
        size: Size(boyut, boyut),
        painter: _GlikoSesLogoRessami(
          steteskopRengi: renkler.birincilUzeri,
          sesDalgasiRengi: renkler.koyuTemaMi
              ? renkler.birincilUzeri.withValues(alpha: 0.72)
              : const Color(0xFF99F6E4),
        ),
      ),
    );
  }
}

class _GlikoSesLogoRessami extends CustomPainter {
  const _GlikoSesLogoRessami({
    required this.steteskopRengi,
    required this.sesDalgasiRengi,
  });

  final Color steteskopRengi;
  final Color sesDalgasiRengi;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final u = size.width / 160.0;

    final dalgaBoya = Paint()
      ..color = sesDalgasiRengi
      ..style = PaintingStyle.fill;

    // 3 ses dalgası çubuğu (steteskopun içinde)
    final cubuklar = [(-22.0, 24.0), (0.0, 42.0), (22.0, 24.0)];
    for (final (dx, bh) in cubuklar) {
      final bw = 11.0 * u;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + dx * u, cy - 18 * u),
          width: bw,
          height: bh * u,
        ),
        Radius.circular(bw / 2),
      );
      canvas.drawRRect(rect, dalgaBoya);
    }

    final cizgiBoya = Paint()
      ..color = steteskopRengi
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5 * u
      ..strokeCap = StrokeCap.round;

    final dolguBoya = Paint()
      ..color = steteskopRengi
      ..style = PaintingStyle.fill;

    // Kulaklık uçları
    canvas.drawCircle(Offset(cx - 36 * u, cy - 46 * u), 6.5 * u, dolguBoya);
    canvas.drawCircle(Offset(cx + 36 * u, cy - 46 * u), 6.5 * u, dolguBoya);

    // Steteskop U gövdesi
    final yol = Path()
      ..moveTo(cx - 38 * u, cy - 44 * u)
      ..lineTo(cx - 38 * u, cy - 12 * u)
      ..arcToPoint(
        Offset(cx + 38 * u, cy - 12 * u),
        radius: Radius.circular(38 * u),
        clockwise: false,
      )
      ..lineTo(cx + 38 * u, cy - 44 * u);
    canvas.drawPath(yol, cizgiBoya);

    // Alt göğüs ucu kıvrımı
    final altYol = Path()
      ..moveTo(cx, cy + 25 * u)
      ..quadraticBezierTo(cx, cy + 44 * u, cx + 16 * u, cy + 44 * u);
    canvas.drawPath(altYol, cizgiBoya);

    // Göğüs ucu halkası
    final halkaMerkez = Offset(cx + 24 * u, cy + 44 * u);
    canvas.drawCircle(
      halkaMerkez,
      11.5 * u,
      Paint()
        ..color = steteskopRengi
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5 * u,
    );
    canvas.drawCircle(halkaMerkez, 4.5 * u, dalgaBoya);
  }

  @override
  bool shouldRepaint(covariant _GlikoSesLogoRessami oldDelegate) {
    return oldDelegate.steteskopRengi != steteskopRengi ||
        oldDelegate.sesDalgasiRengi != sesDalgasiRengi;
  }
}
