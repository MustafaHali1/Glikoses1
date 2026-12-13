import 'package:flutter/material.dart';

/// Tüm `AlertDialog` pencerelerinde iptal ve onay butonlarını aynı boyutta,
/// yan yana (`Expanded` + `48dp` yükseklik) hizalayan ortak bileşen.
class DiyalogButonSatiri extends StatelessWidget {
  const DiyalogButonSatiri({
    super.key,
    required this.iptalMetni,
    required this.onayMetni,
    required this.onIptal,
    required this.onOnay,
  });

  final String iptalMetni;
  final String onayMetni;
  final VoidCallback onIptal;
  final VoidCallback onOnay;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onIptal,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(iptalMetni),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onOnay,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(onayMetni),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
