import 'package:kanji_app/domain/services/reminders.dart';

/// Penjadwal palsu: mencatat setiap `replaceAll` dan menjawab izin sesuai [grant].
class FakeReminderScheduler implements ReminderScheduler {
  bool grant = true;
  final calls = <List<DateTime>>[];

  @override
  Future<bool> requestPermission() async => grant;

  @override
  Future<void> replaceAll(List<DateTime> localTimes) async => calls.add(List.of(localTimes));
}
