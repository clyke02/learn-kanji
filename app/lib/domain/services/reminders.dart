import '../../core/utils/clock.dart';
import '../repositories/user_repository.dart';

/// Penjadwal notifikasi pengingat (Android di aplikasi, palsu di test).
abstract interface class ReminderScheduler {
  /// True kalau izin notifikasi diberikan.
  Future<bool> requestPermission();

  /// Batalkan semua pengingat lalu jadwalkan [localTimes].
  Future<void> replaceAll(List<DateTime> localTimes);
}

/// Jam pengingat untuk [days] hari kalender mulai hari ini. Hari ini dilewati kalau sudah belajar
/// atau jamnya sudah lewat.
List<DateTime> reminderTimes(DateTime nowLocal, int minutes, {required bool studiedToday, int days = 30}) => [
      for (var i = 0; i < days; i++)
        if (DateTime(nowLocal.year, nowLocal.month, nowLocal.day + i, minutes ~/ 60, minutes % 60) case final t
            when i > 0 || (!studiedToday && t.isAfter(nowLocal)))
          t,
    ];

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
    if (minutes == null) return _scheduler.replaceAll(const []);
    final now = _clock.now();
    final studied = await _user.reviewsOn(now) > 0;
    await _scheduler.replaceAll(reminderTimes(now, minutes, studiedToday: studied));
  }
}
