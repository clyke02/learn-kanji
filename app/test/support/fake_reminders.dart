import 'package:kanji_app/domain/services/reminders.dart';

/// Penjadwal palsu: mencatat setiap `replace` dan menjawab izin sesuai [grant].
class FakeReminderScheduler implements ReminderScheduler {
  bool grant = true;
  final calls = <ReminderPlan?>[];

  @override
  Future<bool> requestPermission() async => grant;

  @override
  Future<void> replace(ReminderPlan? plan) async => calls.add(plan);
}
