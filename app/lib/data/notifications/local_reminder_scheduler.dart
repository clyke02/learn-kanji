import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/once_async.dart';
import '../../domain/services/reminders.dart';

/// Pengingat lewat notifikasi lokal Android. Jadwal tidak tepat menit (inexact) supaya tidak butuh
/// izin alarm tepat waktu.
class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  late final _init = OnceAsync(_initialize);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat_belajar',
      'Pengingat belajar',
      channelDescription: 'Pengingat harian untuk ulangan dan kartu baru',
    ),
  );

  /// Gagal (mis. zona waktu tidak terbaca) tidak disimpan: penjadwalan berikutnya mencoba lagi.
  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> requestPermission() async {
    await _init();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> replaceAll(List<DateTime> localTimes) async {
    await _init();
    await _plugin.cancelAll();
    for (final (i, t) in localTimes.indexed) {
      await _plugin.zonedSchedule(
        id: i,
        scheduledDate: tz.TZDateTime.from(t, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Waktunya belajar kanji',
        body: 'Buka aplikasi untuk ulangan dan kartu baru hari ini.',
      );
    }
  }
}
