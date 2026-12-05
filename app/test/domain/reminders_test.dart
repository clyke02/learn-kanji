import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/core/utils/clock.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/reminders.dart';
import 'package:kanji_app/domain/services/srs.dart';

import '../support/fake_reminders.dart';
import '../support/test_db.dart';

void main() {
  const at19 = 19 * 60;

  test('belum belajar, jam belum lewat: mulai hari ini', () {
    final t = reminderTimes(DateTime(2026, 12, 5, 10), at19, studiedToday: false);
    expect(t.length, 30);
    expect(t.first, DateTime(2026, 12, 5, 19));
    expect(t.last, DateTime(2027, 1, 3, 19));
  });

  test('sudah belajar hari ini: mulai besok', () {
    final t = reminderTimes(DateTime(2026, 12, 5, 10), at19, studiedToday: true);
    expect(t.first, DateTime(2026, 12, 6, 19));
    expect(t.length, 29);
  });

  test('jam sudah lewat: mulai besok', () {
    final t = reminderTimes(DateTime(2026, 12, 5, 19, 0, 1), at19, studiedToday: false);
    expect(t.first, DateTime(2026, 12, 6, 19));
    expect(t.length, 29);
  });

  test('batas hari lokal: 00.10 setelah belajar 23.50 kemarin masih menjadwalkan hari ini', () {
    final t = reminderTimes(DateTime(2026, 12, 6, 0, 10), 7 * 60, studiedToday: false);
    expect(t.first, DateTime(2026, 12, 6, 7));
  });

  group('ReminderService', () {
    late AppDatabase db;
    late DriftUserRepository user;
    late FakeReminderScheduler fake;
    final now = DateTime(2026, 12, 5, 10);
    setUp(() async {
      db = await openTestDb();
      user = DriftUserRepository(db);
      fake = FakeReminderScheduler();
    });
    tearDown(() => db.close());

    test('refresh dengan pengingat mati: replaceAll([])', () async {
      await ReminderService(user, fake, Clock(() => now)).refresh();
      expect(fake.calls, [isEmpty]);
    });

    test('refresh setelah penilaian hari ini: tidak ada jadwal hari ini', () async {
      await user.saveSettings((await user.settings())..reminderMinutes = at19);
      final service = ReminderService(user, fake, Clock(() => now));
      await service.refresh();
      expect(fake.calls.last.first, DateTime(2026, 12, 5, 19));

      final srs = Srs(fuzz: false);
      final c = srs.newCard('kanji:日', now.toUtc());
      await user.recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
      await service.refresh();
      expect(fake.calls.last.first, DateTime(2026, 12, 6, 19));
    });

    test('reminderMinutes tersimpan, null menghapus kunci', () async {
      await user.saveSettings((await user.settings())..reminderMinutes = at19);
      expect((await user.settings()).reminderMinutes, at19);
      await user.saveSettings((await user.settings())..reminderMinutes = null);
      expect((await user.settings()).reminderMinutes, isNull);
    });
  });
}
