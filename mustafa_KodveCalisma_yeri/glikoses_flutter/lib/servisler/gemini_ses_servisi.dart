import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../cekirdek/gizli_yapilandirma.dart';

/// Gemini API üzerinden dönen yapılandırılmış Türkçe niyet ve varlık sonucu.
class GeminiSesYaniti {
  final String niyet;
  final double? sekerMgDl;
  final double? karbonhidratG;
  final int? egzersizDk;
  final String? yemekAdi;
  final double? porsiyonCarpani;
  final double? tahminEdilenYemekKhG;
  final String? ekranAdi;
  final String? modAdi;
  final int? alarmSaat;
  final String? takipciAdi;
  final bool? bildirimAktifMi;
  final bool? koyuTemaMi;
  final String yanitMetni;
  final String? eksikBilgiSorusu;

  const GeminiSesYaniti({
    required this.niyet,
    required this.yanitMetni,
    this.sekerMgDl,
    this.karbonhidratG,
    this.egzersizDk,
    this.yemekAdi,
    this.porsiyonCarpani,
    this.tahminEdilenYemekKhG,
    this.ekranAdi,
    this.modAdi,
    this.alarmSaat,
    this.takipciAdi,
    this.bildirimAktifMi,
    this.koyuTemaMi,
    this.eksikBilgiSorusu,
  });

  factory GeminiSesYaniti.fromJson(Map<String, dynamic> json) {
    double? sayi(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
    int? tam(dynamic v) => v is int ? v : int.tryParse('$v');

    return GeminiSesYaniti(
      niyet: (json['niyet'] ?? 'sohbet').toString(),
      sekerMgDl: sayi(json['sekerMgDl']),
      karbonhidratG: sayi(json['karbonhidratG']),
      egzersizDk: tam(json['egzersizDk']),
      yemekAdi: json['yemekAdi']?.toString(),
      porsiyonCarpani: sayi(json['porsiyonCarpani']),
      tahminEdilenYemekKhG: sayi(json['tahminEdilenYemekKhG']),
      ekranAdi: json['ekranAdi']?.toString(),
      modAdi: json['modAdi']?.toString(),
      alarmSaat: tam(json['alarmSaat']),
      takipciAdi: json['takipciAdi']?.toString(),
      bildirimAktifMi: json['bildirimAktifMi'] is bool
          ? json['bildirimAktifMi'] as bool
          : null,
      koyuTemaMi:
          json['koyuTemaMi'] is bool ? json['koyuTemaMi'] as bool : null,
      yanitMetni: (json['yanitMetni'] ?? '').toString(),
      eksikBilgiSorusu: json['eksikBilgiSorusu']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'niyet': niyet,
        'sekerMgDl': sekerMgDl,
        'karbonhidratG': karbonhidratG,
        'egzersizDk': egzersizDk,
        'yemekAdi': yemekAdi,
        'porsiyonCarpani': porsiyonCarpani,
        'tahminEdilenYemekKhG': tahminEdilenYemekKhG,
        'ekranAdi': ekranAdi,
        'modAdi': modAdi,
        'alarmSaat': alarmSaat,
        'takipciAdi': takipciAdi,
        'bildirimAktifMi': bildirimAktifMi,
        'koyuTemaMi': koyuTemaMi,
        'yanitMetni': yanitMetni,
        'eksikBilgiSorusu': eksikBilgiSorusu,
      };
}

/// İnternet varken birincil yol olarak çalışan Gemini API sesli anlama istemcisi.
///
/// Çözdüğü her cümleyi yapılandırılmış JSON olarak döndürür; böylece
/// [AkilliSesBeyni] sonucu hem uygular hem de yerel SQLite hafızasına öğretir.
class GeminiSesServisi {
  GeminiSesServisi({http.Client? httpIstemci})
      : _istemci = httpIstemci ?? http.Client();

  final http.Client _istemci;

  /// Yapılandırılmış JSON yanıtı üretmek için Gemini REST API'ye istek atar.
  ///
  /// İnternet yoksa, zaman aşımı olursa (`7 sn`) veya anahtar geçersizse
  /// `null` döner ve sistem otomatik olarak yerel çevrimdışı motora düşer.
  Future<GeminiSesYaniti?> cumleyiCozumle({
    required String kullaniciCumlesi,
    required String kullaniciAdi,
    required List<String> mevcutYemekAdlari,
    required List<String> aktifTakipciAdlari,
    required String konusmaTonu,
    String asistanAdi = 'Dilvin',
    double? sonSekerMgDl,
    String? sonKayitlarOzeti,
    String? oncekiAsistanSorusu,
    List<Map<String, String>> sohbetGecmisi = const [],
  }) async {
    final anahtar = GizliYapilandirma.geminiApiAnahtari.trim();
    if (anahtar.isEmpty || anahtar == 'BURAYA_GEMINI_API_ANAHTARI_YAZIN') {
      return null;
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '${GizliYapilandirma.geminiModel}:generateContent?key=$anahtar',
    );

    final tonAciklamasi = konusmaTonu == 'resmi'
        ? 'Kısa, net ve resmi Türkçe kullan.'
        : 'Sıcak, samimi ve destekleyici Türkçe kullan (kullanıcının adıyla hitap edebilirsin).';

    final sistemTalimati = '''
Sen GlikoSes diyabet takip uygulamasının Türkçe sesli asistanı $asistanAdi'sin.
Kullanıcı adı: $kullaniciAdi. Son glikoz: ${sonSekerMgDl?.round() ?? 'yok'} mg/dL.
Son 24 saatteki tüm kayıtlar (saat, şeker, yenen yemek/KH, egzersiz, not):
${sonKayitlarOzeti ?? 'Son 24 saatte kayıt yok'}
Kullanıcı ne yediğini söylerse (şeker değeri söylemese bile, örn. "1 yumurta, 3 patates ve 1.5 lavaş ekmeği yedim"), "niyet": "kayit_ekle" döndür, tüm yiyeceklerin toplam karbonhidrat gramını "karbonhidratG" alanına yaz ve "yemekAdi" alanında yenenleri listele.
Kullanıcı "sabah kahvaltıda ne yedim", "bugün öğlen ne yaptım", "en son ne yedim" gibi gün içi geçmişe dönük bir soru sorarsa yukarıdaki saatli listeden bakarak "sohbet" niyetiyle doğrudan net cevap ver.
Kullanıcı kan şekerini mmol/L (milimol) cinsinden söylerse (ör. "şekerim 7.5 mmol"), "sekerMgDl" alanına mutlaka 18.0182 ile çarparak mg/dL karşılığını (ör. 135) yaz ve yanıtta hem mmol/L hem yaklaşık mg/dL değerini belirt.
Kullanıcı yanlışlıkla fazla veya hatalı kayıt girdiğini söyleyip silmek isterse ("son kaydı sil", "diğerini sil", "birini sil", "geri al", "yanlışlıkla ekledim sil") ASLA yeni kayıt ekleme, "niyet": "son_kaydi_sil" döndür.
Kullanıcı bir önceki kaydı düzeltmek isterse ("yanlış söyledim aslında 1 tane yedim", "düzelt 80 değil 90") "niyet": "son_kaydi_duzelt" döndür ve güncel değerleri yaz.
Ton: $tonAciklamasi
Önceki asistan sorusu: ${oncekiAsistanSorusu ?? 'yok'}.
Yemek kitabındaki örnek yemekler: ${mevcutYemekAdlari.take(25).join(', ')}.
Aktif takipçiler: ${aktifTakipciAdlari.isEmpty ? 'yok' : aktifTakipciAdlari.join(', ')}.

KESİN TIBBİ KURAL: Asla insülin dozu, ilaç değişikliği veya tıbbi tanı önerme.

Yalnızca şu JSON şemasını döndür:
{
  "niyet": "kayit_ekle | son_kaydi_sil | son_kaydi_duzelt | yemek_sor | ne_olur_simulasyon | ekran_ac | mod_degistir | koyu_tema_ayarla | alarm_kur | otomatik_bildirim_ayarla | kontrolcuye_bildir | takipci_listele | takipci_kaldir | iptal_et | sustur | oturum_kapat | ozet_sor | sohbet",
  "sekerMgDl": number veya null,
  "karbonhidratG": number veya null,
  "egzersizDk": integer veya null,
  "yemekAdi": string veya null,
  "porsiyonCarpani": number veya null (ör: yarım=0.5, iki tabak=2.0),
  "tahminEdilenYemekKhG": number veya null (yemek kitabında yoksa 1 porsiyon tahmini KH gramı),
  "ekranAdi": "ana | sesli | yemek_kitabi | gecmis | profil | ayarlar | takipci | kamera" veya null,
  "modAdi": "standart | az_goren | yasli | motor | renk_koru | gorme_engelli" veya null,
  "alarmSaat": integer veya null,
  "takipciAdi": string veya null,
  "bildirimAktifMi": boolean veya null,
  "koyuTemaMi": boolean veya null,
  "yanitMetni": "Kullanıcıya sesli okunacak doğal, kısa ve akıcı Türkçe yanıt",
  "eksikBilgiSorusu": string veya null
}
''';

    final gecmisMesajlar = <Map<String, dynamic>>[
      for (final m in sohbetGecmisi.take(6))
        {
          'role': m['rol'] == 'asistan' ? 'model' : 'user',
          'parts': [
            {'text': m['metin'] ?? ''}
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': kullaniciCumlesi}
        ],
      },
    ];

    final govde = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': sistemTalimati}
        ],
      },
      'contents': gecmisMesajlar,
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 240,
        'responseMimeType': 'application/json',
        if (GizliYapilandirma.geminiModel.contains('2.5'))
          'thinkingConfig': {'thinkingBudget': 0},
      },
    });

    try {
      final yanit = await _istemci
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: govde,
          )
          .timeout(const Duration(seconds: 4));

      if (yanit.statusCode != 200) return null;

      final veri = jsonDecode(yanit.body) as Map<String, dynamic>;
      final adaylar = veri['candidates'] as List?;
      if (adaylar == null || adaylar.isEmpty) return null;

      final parcalar = adaylar.first['content']?['parts'] as List?;
      if (parcalar == null || parcalar.isEmpty) return null;

      final hamMetin = (parcalar.first['text'] ?? '').toString().trim();
      if (hamMetin.isEmpty) return null;

      final cozumlenen = jsonDecode(hamMetin) as Map<String, dynamic>;
      return GeminiSesYaniti.fromJson(cozumlenen);
    } catch (_) {
      // Ağ hatası veya zaman aşımında yerel çevrimdışı asistana düşülür.
      return null;
    }
  }
}
