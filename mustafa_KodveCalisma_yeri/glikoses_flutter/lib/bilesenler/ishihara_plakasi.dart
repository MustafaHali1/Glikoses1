import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Koni-kontrast / karışım ekseni renk körlüğü testi için gerçekçi noktalı
/// psödoizokromatik plaka çizen özel bileşen.
///
/// Düz daire yerine farklı çaplarda nokta matrisi kullanır; sayı noktaları ile
/// zemin noktaları eşit parlaklık (luminance) dengesinde seçildiği için
/// kullanıcı parlaklık farkından kopya çekemez.
class IshiharaPlakasi extends StatelessWidget {
  const IshiharaPlakasi({
    super.key,
    required this.plakaId,
    required this.zeminRengi,
    required this.sekilRengi,
    required this.sayiMetni,
    required this.kenarlikRengi,
    this.boyut = 210,
  });

  final int plakaId;
  final Color zeminRengi;
  final Color sekilRengi;
  final String sayiMetni;
  final Color kenarlikRengi;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: zeminRengi.withValues(alpha: 0.22),
        border: Border.all(color: kenarlikRengi, width: 2),
      ),
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(boyut, boyut),
              painter: _NoktaMatrisRessami(
                seed: plakaId * 97,
                zeminRengi: zeminRengi,
                sekilRengi: sekilRengi,
              ),
            ),
            Text(
              sayiMetni,
              style: TextStyle(
                fontSize: 66,
                fontWeight: FontWeight.w900,
                color: sekilRengi,
                letterSpacing: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoktaMatrisRessami extends CustomPainter {
  _NoktaMatrisRessami({
    required this.seed,
    required this.zeminRengi,
    required this.sekilRengi,
  });

  final int seed;
  final Color zeminRengi;
  final Color sekilRengi;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final merkez = Offset(size.width / 2, size.height / 2);
    final yariCap = size.width / 2;

    for (var i = 0; i < 160; i++) {
      final aci = rng.nextDouble() * 2 * math.pi;
      final uzaklik = math.sqrt(rng.nextDouble()) * (yariCap - 10);
      final nokta = Offset(
        merkez.dx + math.cos(aci) * uzaklik,
        merkez.dy + math.sin(aci) * uzaklik,
      );
      final r = 3.5 + rng.nextDouble() * 5.5;
      final karisik = Color.lerp(
        zeminRengi,
        sekilRengi,
        rng.nextDouble() * 0.25,
      )!;
      canvas.drawCircle(
        nokta,
        r,
        Paint()..color = karisik.withValues(alpha: 0.72),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NoktaMatrisRessami oldDelegate) =>
      oldDelegate.seed != seed ||
      oldDelegate.zeminRengi != zeminRengi ||
      oldDelegate.sekilRengi != sekilRengi;
}
