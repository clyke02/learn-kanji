import '../../core/utils/clock.dart';
import '../repositories/user_repository.dart';

/// Pengingat sekali di [today] (null = dilewati), lalu setiap hari di jam yang sama mulai [daily].
typedef ReminderPlan = ({DateTime? today, DateTime daily});

/// Penjadwal notifikasi pengingat (Android di aplikasi, palsu di test).
abstract interface class ReminderScheduler {
  /// True kalau izin notifikasi diberikan.
  Future<bool> requestPermission();

  /// Batalkan semua pengingat lalu pasang [plan]; null = pengingat mati.
  Future<void> replace(ReminderPlan? plan);
}

/// Hari ini dilewati kalau sudah belajar atau jamnya sudah lewat. Yang harian berulang tanpa batas,
/// jadi tetap berbunyi walau aplikasi lama tidak dibuka.
ReminderPlan reminderPlan(DateTime nowLocal, int minutes, {required bool studiedToday}) {
  DateTime at(int dayOffset) =>
      DateTime(nowLocal.year, nowLocal.month, nowLocal.day + dayOffset, minutes ~/ 60, minutes % 60);
  final today = at(0);
  return (today: !studiedToday && today.isAfter(nowLocal) ? today : null, daily: at(1));
}

/// Menyelaraskan jadwal pengingat dengan pengaturan dan log hari ini.
class ReminderService {
  ReminderService(this._user, this._scheduler, this._clock);

  final UserRepository _user;
  final ReminderScheduler _scheduler;
  final Clock _clock;
  Future<void> _last = Future.value();

  /// Panggilan berurutan, supaya dua penjadwalan ulang tidak saling menimpa di tengah jalan.
  Future<void> refresh() {
    final next = _last.then((_) => _refresh());
    _last = next.then((_) {}, onError: (Object _) {});
    return next;
  }

  Future<void> _refresh() async {
    final minutes = (await _user.settings()).reminderMinutes;
    if (minutes == null) return _scheduler.replace(null);
    final now = _clock.now();
    final studied = await _user.reviewsOn(now) > 0;
    await _scheduler.replace(reminderPlan(now, minutes, studiedToday: studied));
  }
}
