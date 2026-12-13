import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../cekirdek/gizli_yapilandirma.dart';

/// Tabak fotoğrafı analizinden dönen yapılandırılmış karbonhidrat tahmini.
class TabakAnalizSonucu {
  final double minKhG;
  final double maxKhG;
  final String ozetMetni;
  final String guvenNotu;

  const TabakAnalizSonucu({
    required this.minKhG,
    required this.maxKhG,
    required this.ozetMetni,
    this.guvenNotu = '',
  });

  double get ortaKhG => (minKhG + maxKhG) / 2.0;

  /// Jakobiyen belirsizlik yayılımı için %95 güven aralığı standart sapması.
  double get sigmaCho => ((maxKhG - minKhG) / 3.92).clamp(1.0, 35.0);
}

/// Tabak fotoğrafından yemek adı, gramaj ve karbonhidrat aralığı çıkaran
/// Gemini Vision servisi (Nabih'in TürKomp/USDA referans aralıklarıyla uyumlu).
class GeminiGorselServisi {
  GeminiGorselServisi({http.Client? httpIstemci})
      : _istemci = httpIstemci ?? http.Client();

  final http.Client _istemci;

  /// Verilen tabak fotoğrafını analiz eder; internet veya anahtar yoksa `null` döner.
  Future<TabakAnalizSonucu?> tabakAnalizEt(Uint8List gorselBaytlari) async {
    final anahtar = GizliYapilandirma.geminiApiAnahtari.trim();
    if (anahtar.isEmpty || anahtar == 'BURAYA_GEMINI_API_ANAHTARI_YAZIN') {
      return null;
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '${GizliYapilandirma.geminiModel}:generateContent?key=$anahtar',
    );

    const talimat = '''
Sen GlikoSes uygulamasının besin ve tabak karbonhidrat analiz asistanısın.
Fotoğraftaki tabağı TürKomp ve USDA besin değerlerine göre incele.
Türk yemeklerini (pilav, makarna, mercimek çorbası, börek, kebap, pide, salata vb.) ve yan ürünleri (ekmek, ayran) tanı.
KESİN KURAL: İnsülin dozu veya tıbbi tavsiye verme. Yalnızca şu JSON formatını döndür:
{
  "minKhG": number (en düşük olası toplam karbonhidrat gramı, >= 0),
  "maxKhG": number (en yüksek olası toplam karbonhidrat gramı, >= minKhG),
  "ozetMetni": "Tabaktaki yemekler ve tahmini porsiyon/gramları (kısa Türkçe)",
  "guvenNotu": "Tahmini değerdir; porsiyon farklarına göre sesle düzeltebilirsiniz."
}
''';

    final govde = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': talimat},
            {
              'inlineData': {
                'mimeType': 'image/jpeg',
                'data': base64Encode(gorselBaytlari),
              },
            },
          ],
        }
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
      },
    });

    try {
      final yanit = await _istemci
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: govde,
          )
          .timeout(const Duration(seconds: 15));
      if (yanit.statusCode != 200) return null;

      final veri = jsonDecode(yanit.body) as Map<String, dynamic>;
      final adaylar = veri['candidates'] as List?;
      if (adaylar == null || adaylar.isEmpty) return null;
      final parcalar = adaylar.first['content']?['parts'] as List?;
      if (parcalar == null || parcalar.isEmpty) return null;
      final ham = (parcalar.first['text'] ?? '').toString().trim();
      if (ham.isEmpty) return null;

      final jsonMap = jsonDecode(ham) as Map<String, dynamic>;
      final minKh =
          ((jsonMap['minKhG'] as num?)?.toDouble() ?? 30.0).clamp(0.0, 400.0);
      final maxKh = ((jsonMap['maxKhG'] as num?)?.toDouble() ?? minKh + 10.0)
          .clamp(minKh, 450.0);
      final ozet = (jsonMap['ozetMetni'] ?? 'Tabak analiz edildi').toString();
      final not = (jsonMap['guvenNotu'] ?? '').toString();
      return TabakAnalizSonucu(
        minKhG: minKh,
        maxKhG: maxKh,
        ozetMetni: ozet,
        guvenNotu: not,
      );
    } catch (_) {
      return null;
    }
  }
}
