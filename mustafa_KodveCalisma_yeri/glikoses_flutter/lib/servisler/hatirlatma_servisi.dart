import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'ses_asistani_servisi.dart';

/// Sayaç sıfırlamalı yüksek öncelikli Alarm & Bildirim yöneticisi.
///
/// - Kullanıcı yeni ölçüm girdiğinde bekleyen alarmlar iptal edilir ve sayaç
///   sıfırlanarak `aralikSaat` sonrası için yeniden kurulur.
/// - Kullanıcının seçtiği ses/müzik tipine (`alarm`, `zil`, `bildirim`, `titresim`)
///   göre ayrı bildirim kanalı ve gerçek Android zil/alarm sesi çalar.
class HatirlatmaServisi {
  HatirlatmaServisi._();
  static final HatirlatmaServisi ornek = HatirlatmaServisi._();

  final FlutterLocalNotificationsPlugin _eklenti =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _sesKanali = MethodChannel('com.glikoses/alarm_sesi');
  bool _baslatildi = false;
  Timer? _testZamanlayici;

  /// Bildirim eklentisini, zaman dilimlerini ve Android izinlerini başlatır.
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
      // Test veya desteklenmeyen platformlarda sessizce atla
    }
  }

  NotificationDetails _alarmDetaylari(String sesTipi) {
    final sessizMi = sesTipi == 'titresim';
    final kanalId = 'glikoses_alarm_${sesTipi}_v2';
    final androidDetay = AndroidNotificationDetails(
      kanalId,
      'GlikoSes Alarm ($sesTipi)',
      channelDescription: 'Ölçüm yapılmadığında çalan glikoz takip alarmı',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: sesTipi == 'bildirim'
          ? AudioAttributesUsage.notification
          : AudioAttributesUsage.alarm,
      fullScreenIntent: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 600, 300, 600, 300, 800]),
      playSound: !sessizMi,
      ticker: 'GlikoSes Ölçüm Alarmı',
    );
    return NotificationDetails(android: androidDetay);
  }

  /// Seçilen alarm/müzik tipine göre cihazın gerçek sesini çalar veya
  /// kullanıcı `asistan` seçeneğini seçtiyse sesli asistanı konuşturur.
  Future<void> gercekSesiCal(
    String sesTipi, {
    String kullaniciAdi = 'Kullanıcı',
  }) async {
    if (kIsWeb || sesTipi == 'titresim') return;
    if (sesTipi == 'asistan') {
      final ad = kullaniciAdi.trim().isEmpty ? 'Dostum' : kullaniciAdi.trim();
      final asistan = SesAsistaniServisi.ornek.asistanAdi;
      await SesAsistaniServisi.ornek.sesliOku(
        'Merhaba $ad, ben $asistan. Ölçüm zamanın geldi, şekerini ölçüp bana sesle söylemek ister misin?',
      );
      return;
    }
    try {
      await _sesKanali.invokeMethod('cal', {'tip': sesTipi});
    } catch (_) {}
  }

  /// Çalan alarm/zil sesini ve varsa konuşan alarmı durdurur.
  Future<void> alarmiSustur() async {
    _testZamanlayici?.cancel();
    await SesAsistaniServisi.ornek.konusmayiDurdur();
    if (kIsWeb) return;
    try {
      await _sesKanali.invokeMethod('sustur');
    } catch (_) {}
  }

  /// Kullanıcıya Ayarlar'da gösterilmek üzere sıradaki alarm saatlerini hesaplar.
  List<DateTime> planliAlarmSaatleriniHesapla({
    required bool hatirlatmaAktif,
    required int aralikSaat,
    required int bugunkuOlcumSayisi,
    required int gunlukMaxBildirim,
    List<String> ozelAlarmSaatleri = const [],
  }) {
    if (!hatirlatmaAktif) return const [];
    final simdi = DateTime.now();

    if (ozelAlarmSaatleri.isNotEmpty) {
      final liste = <DateTime>[];
      for (final s in ozelAlarmSaatleri) {
        final p = s.split(':');
        if (p.length != 2) continue;
        final saat = int.tryParse(p[0]);
        final dk = int.tryParse(p[1]);
        if (saat == null || dk == null) continue;
        var aday = DateTime(simdi.year, simdi.month, simdi.day, saat, dk);
        if (!aday.isAfter(simdi)) {
          aday = aday.add(const Duration(days: 1));
        }
        liste.add(aday);
      }
      liste.sort();
      return liste;
    }

    if (bugunkuOlcumSayisi >= gunlukMaxBildirim) return const [];
    final kalan = gunlukMaxBildirim - bugunkuOlcumSayisi;
    return List<DateTime>.generate(
      kalan,
      (i) => simdi.add(Duration(hours: aralikSaat * (i + 1))),
    );
  }

  /// Mevcut sayacı sıfırlar; özel saatler varsa o saatlere günlük tekrarlı,
  /// yoksa günlük limite ulaşılmadıysa [aralikSaat] aralıklarla alarm kurar.
  Future<void> sayaciSifirlaVeAlarmKur({
    required bool hatirlatmaAktif,
    required int aralikSaat,
    required int bugunkuOlcumSayisi,
    required int gunlukMaxBildirim,
    String alarmSesiTipi = 'alarm',
    List<String> ozelAlarmSaatleri = const [],
  }) async {
    if (!_baslatildi) await baslat();
    if (!_baslatildi) return;

    await tumAlarmlariIptalEt();
    if (!hatirlatmaAktif) return;

    if (ozelAlarmSaatleri.isNotEmpty) {
      final simdi = tz.TZDateTime.now(tz.local);
      for (var i = 0; i < ozelAlarmSaatleri.length; i++) {
        final p = ozelAlarmSaatleri[i].split(':');
        if (p.length != 2) continue;
        final saat = int.tryParse(p[0]);
        final dk = int.tryParse(p[1]);
        if (saat == null || dk == null) continue;
        var hedef = tz.TZDateTime(
          tz.local,
          simdi.year,
          simdi.month,
          simdi.day,
          saat,
          dk,
        );
        if (!hedef.isAfter(simdi)) {
          hedef = hedef.add(const Duration(days: 1));
        }
        try {
          await _eklenti.zonedSchedule(
            id: 200 + i,
            title: 'GlikoSes Ölçüm Alarmı (${ozelAlarmSaatleri[i]})',
            body: 'Planladığınız ${ozelAlarmSaatleri[i]} şeker ölçüm saati geldi.',
            scheduledDate: hedef,
            notificationDetails: _alarmDetaylari(alarmSesiTipi),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (_) {}
      }
      return;
    }

    if (bugunkuOlcumSayisi >= gunlukMaxBildirim) return;

    final kalanBildirim = gunlukMaxBildirim - bugunkuOlcumSayisi;
    final simdi = tz.TZDateTime.now(tz.local);

    for (var i = 1; i <= kalanBildirim; i++) {
      final hedefZaman = simdi.add(Duration(hours: aralikSaat * i));
      try {
        await _eklenti.zonedSchedule(
          id: 100 + i,
          title: 'GlikoSes Ölçüm Alarmı',
          body:
              'Son ölçümünüzün üzerinden ${aralikSaat * i} saat geçti. Lütfen şeker ölçümünüzü kaydedin.',
          scheduledDate: hedefZaman,
          notificationDetails: _alarmDetaylari(alarmSesiTipi),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (_) {
        await _eklenti.zonedSchedule(
          id: 100 + i,
          title: 'GlikoSes Ölçüm Alarmı',
          body:
              'Son ölçümünüzün üzerinden ${aralikSaat * i} saat geçti. Lütfen şeker ölçümünüzü kaydedin.',
          scheduledDate: hedefZaman,
          notificationDetails: _alarmDetaylari(alarmSesiTipi),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  /// 5 saniye sonra hem sistem bildirimini gösterir hem de seçili alarm sesini çalar.
  void testAlarmiPlanla({
    required String alarmSesiTipi,
    required VoidCallback alarmBasladiginda,
    String kullaniciAdi = 'Kullanıcı',
  }) {
    _testZamanlayici?.cancel();
    _testZamanlayici = Timer(const Duration(seconds: 5), () async {
      alarmBasladiginda();
      if (!_baslatildi) await baslat();
      if (_baslatildi) {
        try {
          await _eklenti.show(
            id: 999,
            title: 'GlikoSes Test Alarmı',
            body: alarmSesiTipi == 'asistan'
                ? 'Konuşan Asistan alarmı aktif!'
                : 'Seçtiğiniz alarm sesi ve bildirim kanalı aktif çalışıyor.',
            notificationDetails: _alarmDetaylari(alarmSesiTipi),
          );
        } catch (_) {}
      }
      await gercekSesiCal(alarmSesiTipi, kullaniciAdi: kullaniciAdi);
    });
  }

  /// Takipçi cihazında hastadan gelen acil/kritik durum bildirimini kilitli
  /// ekranda bile yazılı bildirim + alarm sesiyle gösterir.
  Future<void> anlikTakipciUyarisiGoster({
    required String baslik,
    required String mesaj,
  }) async {
    if (!_baslatildi) await baslat();
    if (_baslatildi) {
      try {
        final detay = AndroidNotificationDetails(
          'glikoses_takipci_acil_v1',
          'GlikoSes Acil Takipçi Uyarıları',
          channelDescription:
              'Hastada kritik şeker veya ani değişim olduğunda kilit ekranında çalar',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          fullScreenIntent: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 700, 250, 700, 250, 900]),
          playSound: true,
          styleInformation: BigTextStyleInformation(
            mesaj,
            contentTitle: baslik,
          ),
          ticker: baslik,
        );
        await _eklenti.show(
          id: DateTime.now().millisecondsSinceEpoch % 100000,
          title: baslik,
          body: mesaj,
          notificationDetails: NotificationDetails(android: detay),
        );
      } catch (_) {}
    }
    await gercekSesiCal('alarm');
  }

  /// Takipçi modunda uygulamanın arka planda uyutulmasını azaltmak için
  /// bildirim çubuğunda sessiz, sabit canlı takip bildirimi gösterir.
  Future<void> canliTakipSabitBildirimiGoster(String hastaAdi) async {
    if (!_baslatildi) await baslat();
    if (!_baslatildi) return;
    try {
      const detay = AndroidNotificationDetails(
        'glikoses_canli_takip_durum_v1',
        'GlikoSes Canlı Takip Durumu',
        channelDescription: 'Takipçi bağlantısı aktifken bildirim çubuğunda kalır',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        playSound: false,
        enableVibration: false,
        visibility: NotificationVisibility.public,
      );
      await _eklenti.show(
        id: 777,
        title: 'GlikoSes Canlı Takip Aktif',
        body: '$hastaAdi canlı izleniyor • Kritik durumda kilit ekranında alarm çalar',
        notificationDetails: const NotificationDetails(android: detay),
      );
    } catch (_) {}
  }

  /// Takipçi çıkış yaptığında sabit canlı takip bildirimini kapatır.
  Future<void> canliTakipSabitBildiriminiKapat() async {
    if (!_baslatildi) return;
    try {
      await _eklenti.cancel(id: 777);
    } catch (_) {}
  }

  /// Tüm bekleyen ölçüm alarmlarını iptal eder.
  Future<void> tumAlarmlariIptalEt() async {
    if (!_baslatildi) return;
    await _eklenti.cancelAll();
  }
}
