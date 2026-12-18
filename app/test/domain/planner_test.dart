import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/repositories/drift_content_repository.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/planner.dart';
import 'package:kanji_app/domain/services/srs.dart';

import '../support/test_db.dart';

void main() {
  // Angka-angka di bawah dihitung dengan jatah 15 per hari.
  Settings s15() => Settings()..newPerDay = 15;

  test('rem: >200 setengah, >300 nol, batas 0 = mati', () {
    expect(planDay(dueCount: 200, introducedToday: 0, s: s15()).newQuota, 15);
    final half = planDay(dueCount: 201, introducedToday: 0, s: s15());
    expect((half.newQuota, half.braked), (7, true));
    expect(planDay(dueCount: 301, introducedToday: 0, s: s15()).newQuota, 0);
    expect(planDay(dueCount: 900, introducedToday: 0, s: s15()..brakeLimit = 0).newQuota, 15);
  });

  test('kuota berkurang oleh yang sudah diperkenalkan hari ini, tambah 5 menambah', () {
    expect(planDay(dueCount: 0, introducedToday: 15, s: s15()).newQuota, 0);
    expect(planDay(dueCount: 0, introducedToday: 20, s: s15()).newQuota, 0);
    expect(planDay(dueCount: 0, introducedToday: 15, s: s15(), extraNew: 5).newQuota, 5);
  });

  test('perkiraan default 8 dtk + 45 dtk, lalu rata-rata nyata', () {
    expect(planDay(dueCount: 34, introducedToday: 0, s: s15()).estimate.inMinutes, 15); // 272+675 dtk
    expect(planDay(dueCount: 10, introducedToday: 0, s: Settings()..newPerDay = 0, avg: (reviewSec: 12, newSec: 60)).estimate,
        const Duration(seconds: 120));
  });

  group('DriftContentRepository', () {
    test('kanji baru: pending, lalu prioritas, lalu urutan belajar; mulai dari 日', () async {
      final r = DriftContentRepository(await openTestDb());
      expect(await r.nextNewCards(3, priority: [], pending: []), ['kanji:日', 'kanji:一', 'kanji:国']);
      expect(await r.nextNewCards(3, priority: ['休'], pending: ['kanji:木']), ['kanji:木', 'kanji:休', 'kanji:日']);
      await r.db.close();
    });

    test('kanji yang sudah punya kartu, duplikat, dan kanji di luar content dilewati', () async {
      final db = await openTestDb();
      final r = DriftContentRepository(db), u = DriftUserRepository(db);
      final card = Srs(fuzz: false).newCard('kanji:日', DateTime.utc(2026, 12, 5));
      await u.recordReview(card, Grade.ingat, at: DateTime(2026, 12, 5), durationMs: 1, isFirst: true);
      // 日 sudah dikenal, jadi ～日 terbuka dan didahulukan sebelum kanji baru.
      expect(await r.nextNewCards(3, priority: ['仝', '一', '日'], pending: ['kanji:一']),
          ['kanji:一', 'baca:～日|～にち', 'kanji:国']);
      expect(await r.nextNewCards(0, priority: [], pending: []), isEmpty);
      await db.close();
    });

    test('total per level', () async {
      final r = DriftContentRepository(await openTestDb());
      expect(await r.levelTotals(), {5: 79, 4: 166, 3: 367, 2: 367, 1: 1232});
      await r.db.close();
    });
  });
}
