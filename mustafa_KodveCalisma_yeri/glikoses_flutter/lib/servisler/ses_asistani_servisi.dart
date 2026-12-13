import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Türkçe Sesli Asistan donanım servisi (TTS konuşma + STT mikrofon dinleme).
///
/// Arayüz katmanı (`ekranlar/`) doğrudan `flutter_tts` veya `speech_to_text`
/// ayrıntılarını bilmez; tüm konuşma ve dinleme işlemleri bu tekil servis
/// üzerinden yönetilir.
class SesAsistaniServisi {
  SesAsistaniServisi._();

  /// Tekil servis örneği.
  static final SesAsistaniServisi ornek = SesAsistaniServisi._();

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsHazir = false;
  bool _sttHazir = false;
  bool _dinliyor = false;
  bool _konusuyor = false;
  String _aktifCinsiyet = 'kadin';

  /// Aktif asistan adı (`Dilvin` veya `Srp`).
  String get asistanAdi => _aktifCinsiyet == 'erkek' ? 'Srp' : 'Dilvin';

  /// Ekranda alt yazı olarak gösterilen son okunan metin.
  String sonOkunanMetin = '';

  /// Mikrofon / STT başlatılamadığında kullanıcıya gösterilecek son hata.
  String sonHata = '';

  void Function(String hata)? _aktifHataGeriCagrisi;
  void Function()? _aktifDurumBittiGeriCagrisi;

  /// Mikrofonun o anda aktif dinlemede olup olmadığı.
  bool get dinliyor => _dinliyor;

  /// Asistanın o anda sesli konuşup konuşmadığı.
  bool get konusuyor => _konusuyor;

  /// Konuşma bittiğinde çağrılacak isteğe bağlı geri çağrı.
  VoidCallback? onKonusmaBitti;

  /// TTS motorunu Türkçe (`tr-TR`) ve seçili cinsiyete (`Dilvin`/`Srp`) göre başlatır.
  Future<void> _ttsHazirla() async {
    if (_ttsHazir) return;
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.awaitSpeakCompletion(true);
      await _sesProfiliniUygula();

      _tts.setCompletionHandler(() {
        _konusuyor = false;
        onKonusmaBitti?.call();
      });
      _tts.setCancelHandler(() {
        _konusuyor = false;
      });
      _tts.setErrorHandler((_) {
        _konusuyor = false;
      });
      _ttsHazir = true;
    } on MissingPluginException {
      // Birim testlerinde platform kanalı yokken sessizce devam edilir.
      _ttsHazir = false;
    } catch (_) {
      _ttsHazir = false;
    }
  }

  /// Seçilen cinsiyete (`'kadin'` -> Dilvin, `'erkek'` -> Srp) göre
  /// uygun Türkçe sesi ve ses perdesini ayarlar.
  Future<void> sesCinsiyetiniAyarla(String cinsiyet) async {
    _aktifCinsiyet = cinsiyet == 'erkek' ? 'erkek' : 'kadin';
    await _ttsHazirla();
    if (_ttsHazir) {
      await _sesProfiliniUygula();
    }
  }

  Future<void> _sesProfiliniUygula() async {
    try {
      final erkekMi = _aktifCinsiyet == 'erkek';
      await _tts.setPitch(erkekMi ? 0.88 : 1.06);

      final rawVoices = await _tts.getVoices;
      if (rawVoices is List) {
        final trSesler = <Map<String, String>>[];
        for (final v in rawVoices) {
          if (v is! Map) continue;
          final locale = (v['locale'] ?? '').toString().toLowerCase();
          if (!locale.startsWith('tr')) continue;
          trSesler.add({
            'name': '${v['name']}',
            'locale': '${v['locale']}',
            'gender': '${v['gender'] ?? ''}'.toLowerCase(),
          });
        }
        if (trSesler.isNotEmpty) {
          Map<String, String>? secilen;
          for (final s in trSesler) {
            final n = s['name']!.toLowerCase();
            final g = s['gender']!;
            if (erkekMi &&
                (g.contains('male') && !g.contains('female') ||
                    n.contains('male') && !n.contains('female') ||
                    n.contains('tmc') ||
                    n.contains('mfu'))) {
              secilen = {'name': s['name']!, 'locale': s['locale']!};
              break;
            }
            if (!erkekMi &&
                (g.contains('female') ||
                    n.contains('female') ||
                    n.contains('efu') ||
                    n.contains('tma'))) {
              secilen = {'name': s['name']!, 'locale': s['locale']!};
              break;
            }
          }
          secilen ??= {
            'name': trSesler.first['name']!,
            'locale': trSesler.first['locale']!,
          };
          await _tts.setVoice(secilen);
        }
      }
    } catch (_) {}
  }

  /// Kullanıcıya metni sesli okur ve alt yazı için [sonOkunanMetin]'i günceller.
  ///
  /// [hiz] parametresi `0.5` (yavaş) ile `1.6` (hızlı) arasında ölçeklenir.
  Future<void> sesliOku(String metin, {double hiz = 1.0}) async {
    final temiz = metin.trim();
    if (temiz.isEmpty) return;
    sonOkunanMetin = temiz;

    await _ttsHazirla();
    if (!_ttsHazir) return;

    try {
      if (_dinliyor) {
        await dinlemeyiDurdur();
      }
      // flutter_tts Android'de 0.5 doğal konuşma hızına yakındır.
      final ttsHiz = (0.48 * hiz).clamp(0.28, 0.85);
      await _tts.setSpeechRate(ttsHiz);
      _konusuyor = true;
      await _tts.speak(temiz);
    } on MissingPluginException {
      _konusuyor = false;
    } catch (_) {
      _konusuyor = false;
    }
  }

  /// Devam eden sesli okumayı hemen durdurur.
  Future<void> konusmayiDurdur() async {
    _konusuyor = false;
    try {
      await _tts.stop();
    } catch (_) {
      // Platform kanalı yoksa yoksay.
    }
  }

  /// Mikrofon iznini ve Türkçe STT motorunu hazırlar.
  Future<bool> mikrofonuHazirla({
    void Function(String hata)? onHata,
  }) async {
    if (onHata != null) _aktifHataGeriCagrisi = onHata;
    if (_sttHazir) return true;
    try {
      _sttHazir = await _stt.initialize(
        onError: (SpeechRecognitionError e) {
          _dinliyor = false;
          final msg = _turkceSttHatasi(e.errorMsg);
          sonHata = msg;
          if (msg.isNotEmpty) {
            _aktifHataGeriCagrisi?.call(msg);
          } else {
            _aktifDurumBittiGeriCagrisi?.call();
          }
        },
        onStatus: (String durum) {
          if (durum == 'done' || durum == 'notListening') {
            _dinliyor = false;
            _aktifDurumBittiGeriCagrisi?.call();
          }
        },
      );
      if (!_sttHazir) {
        sonHata =
            'Mikrofon izni verilmedi veya cihazda Google Ses Tanıma servisi etkin değil.';
        _aktifHataGeriCagrisi?.call(sonHata);
      }
      return _sttHazir;
    } on MissingPluginException {
      sonHata = 'Ses tanıma eklentisi bu ortamda kullanılamıyor.';
      return false;
    } catch (e) {
      sonHata = 'Mikrofon başlatma hatası: $e';
      _aktifHataGeriCagrisi?.call(sonHata);
      return false;
    }
  }

  /// Türkçe (`tr_TR`) canlı mikrofon dinlemesini başlatır.
  ///
  /// Konuşma sırasında ara sonuçları [onKismiSonuc] ile, konuşma tamamlandığında
  /// kesin metni [onKesinSonuc] ile iletir.
  Future<bool> dinlemeyiBaslat({
    required void Function(String metin) onKismiSonuc,
    required void Function(String metin) onKesinSonuc,
    void Function(String hata)? onHata,
    void Function()? onDurdu,
    Duration dinlemeSuresi = const Duration(seconds: 20),
    Duration duraklamaSuresi = const Duration(milliseconds: 1600),
  }) async {
    sonHata = '';
    _aktifHataGeriCagrisi = onHata;
    _aktifDurumBittiGeriCagrisi = onDurdu;
    await konusmayiDurdur();
    final hazir = await mikrofonuHazirla(onHata: onHata);
    if (!hazir) return false;

    try {
      _dinliyor = true;
      await _stt.listen(
        localeId: 'tr_TR',
        listenFor: dinlemeSuresi,
        pauseFor: duraklamaSuresi,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
        onResult: (SpeechRecognitionResult sonuc) {
          final metin = sonuc.recognizedWords.trim();
          if (metin.isEmpty) return;
          if (sonuc.finalResult) {
            _dinliyor = false;
            onKesinSonuc(metin);
          } else {
            onKismiSonuc(metin);
          }
        },
      );
      return true;
    } on MissingPluginException {
      _dinliyor = false;
      return false;
    } catch (e) {
      _dinliyor = false;
      onHata?.call('$e');
      return false;
    }
  }

  /// Aktif mikrofon dinlemesini durdurur.
  Future<void> dinlemeyiDurdur() async {
    _dinliyor = false;
    try {
      await _stt.stop();
    } catch (_) {
      // Platform kanalı yoksa yoksay.
    }
  }

  /// Android/iOS STT teknik hata kodlarını kullanıcı dostu Türkçeye çevirir.
  ///
  /// Sessizlik kaynaklı `error_no_match` ve `error_speech_timeout` durumlarında
  /// korkutucu hata göstermemek için boş string döndürür.
  static String _turkceSttHatasi(String kod) {
    final k = kod.toLowerCase();
    if (k.contains('no_match') || k.contains('speech_timeout')) {
      return '';
    }
    if (k.contains('permission')) {
      return 'Mikrofon izni verilmedi.';
    }
    if (k.contains('audio')) {
      return 'Mikrofon sesi alınamadı.';
    }
    if (k.contains('network')) {
      return 'Ses tanıma ağına ulaşılamadı.';
    }
    return 'Ses algılanamadı, tekrar dokunabilirsiniz.';
  }
}
