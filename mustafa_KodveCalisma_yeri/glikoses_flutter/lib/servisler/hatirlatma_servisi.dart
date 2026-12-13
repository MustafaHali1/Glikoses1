import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Sayaç sıfırlamalı yüksek öncelikli Alarm & Bildirim yöneticisi.
///
/// Mantık:
/// - Kullanıcı yeni bir ölçüm girdiğinde bekleyen tüm alarmlar iptal edilir
///   ve sayaç sıfırlanarak `aralikSaat` sonrası için yeni alarm kurulur.
/// - Kullanıcının belirlediği `gunlukMaxBildirim` sayısına ulaşıldıysa
///   ekstra alarm kurulmaz.
/// - Bildirim kanalı `AudioAttributesUsage.alarm` ve `Importance.max`
///   kullandığı için sessiz bildirim yerine gerçek alarm gibi çalar ve titreşir.
class HatirlatmaServisi {
  HatirlatmaServisi._();
  static final HatirlatmaServisi ornek = HatirlatmaServisi._();

  final FlutterLocalNotificationsPlugin _eklenti =
      FlutterLocalNotificationsPlugin();
  bool _baslatildi = false;

  static const String _alarmKanalId = 'glikoses_olcum_alarm_kanali_v1';
  static const String _alarmKanalAdi = 'GlikoSes Ölçüm Alarmları';
  static const String _alarmKanalAciklama =
      'Ölçüm yapılmadığında çalan yüksek öncelikli glikoz takip alarmı';

  /// Bildirim eklentisini ve zaman dilimlerini başlatır, Android izinlerini ister.
  Future<void> baslat() async {
    if (_baslatildi || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidAyar = AndroidInitializationSettings('@mipmap/ic_launcher');
      const baslangicAyar = InitializationSettings(android: androidAyar);
      await _eklenti.initialize(settings: baslangicAyar);

      final androidEklenti = _eklenti
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidEklenti?.requestNotificationsPermission();
      await androidEklenti?.requestExactAlarmsPermission();
      _baslatildi = true;
    } catch (_) {
      // Test ortamında veya desteklenmeyen platformda sessizce atla
    }
  }

  NotificationDetails _alarmDetaylari() {
    final androidDetay = AndroidNotificationDetails(
      _alarmKanalId,
      _alarmKanalAdi,
      channelDescription: _alarmKanalAciklama,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      fullScreenIntent: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 600, 300, 600, 300, 800]),
      playSound: true,
      ticker: 'GlikoSes Ölçüm Alarmı',
    );
    return NotificationDetails(android: androidDetay);
  }

  /// Mevcut sayacı sıfırlar ve eğer günlük limite ulaşılmadıysa
  /// [aralikSaat] sonrası için alarm kurar.
  Future<void> sayaciSifirlaVeAlarmKur({
    required bool hatirlatmaAktif,
    required int aralikSaat,
    required int bugunkuOlcumSayisi,
    required int gunlukMaxBildirim,
  }) async {
    if (!_baslatildi) await baslat();
    if (!_baslatildi) return;

    await tumAlarmlariIptalEt();
    if (!hatirlatmaAktif || bugunkuOlcumSayisi >= gunlukMaxBildirim) return;

    final kalanBildirim = gunlukMaxBildirim - bugunkuOlcumSayisi;
    final simdi = tz.TZDateTime.now(tz.local);

    // Kullanıcının kalan günlük hakkı kadar aralıklarla sıradaki alarmları kur
    for (var i = 1; i <= kalanBildirim; i++) {
      final hedefZaman = simdi.add(Duration(hours: aralikSaat * i));
      await _eklenti.zonedSchedule(
        id: 100 + i,
        title: 'GlikoSes Ölçüm Alarmı',
        body:
            'Son ölçümünüzün üzerinden ${aralikSaat * i} saat geçti. Lütfen şeker ölçümünüzü kaydedin.',
        scheduledDate: hedefZaman,
        notificationDetails: _alarmDetaylari(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  /// Ayarlardan test etmek için 5 saniye sonrasına örnek alarm kurar.
  Future<void> testAlarmiGonder() async {
    if (!_baslatildi) await baslat();
    if (!_baslatildi) return;

    final hedef = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _eklenti.zonedSchedule(
      id: 999,
      title: 'GlikoSes Test Alarmı',
      body: 'Alarm ve bildirim sisteminiz yüksek ses/titreşimle aktif çalışıyor.',
      scheduledDate: hedef,
      notificationDetails: _alarmDetaylari(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// Tüm bekleyen ölçüm alarmlarını iptal eder.
  Future<void> tumAlarmlariIptalEt() async {
    if (!_baslatildi) return;
    await _eklenti.cancelAll();
  }
}
