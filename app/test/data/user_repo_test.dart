import 'package:drift/drift.dart' show QueryExecutor, QueryInterceptor;
import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';

import '../support/test_db.dart';

CardState cs(String id, {fsrs.State state = fsrs.State.review, required DateTime due, DateTime? introduced, double? stability}) =>
    CardState(
      cardId: id,
      card: fsrs.Card(cardId: 1, state: state, step: state == fsrs.State.review ? null : 0, stability: stability ?? 5, difficulty: 5, due: due.toUtc()),
      introducedAt: introduced ?? DateTime(2026, 12, 1, 9),
    );

void main() {
  late AppDatabase db;
  late DriftUserRepository repo;
  setUp(() async {
    db = await openTestDb();
    repo = DriftUserRepository(db);
  });
  tearDown(() => db.close());

  final now = DateTime(2026, 12, 5, 14, 0); // lokal

  test('review tersimpan dan terbaca kembali sama persis', () async {
    final c = cs('kanji:休', due: DateTime(2026, 12, 8, 10));
    await repo.recordReview(c, Grade.ingat, at: now, durationMs: 4200, isFirst: true);
    final back = await repo.card('kanji:休');
    expect(back!.card, c.card);
    expect(back.literal, '休');
    expect(back.introducedAt, c.introducedAt);
  });

  test('dueCards mengikuti batas hari lokal', () async {
    await repo.recordReview(cs('kanji:日', due: DateTime(2026, 12, 5, 23)), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('kanji:一', due: DateTime(2026, 12, 6, 0, 30)), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('kanji:国', state: fsrs.State.learning, due: now.add(const Duration(minutes: 5))), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('kanji:人', state: fsrs.State.relearning, due: now.subtract(const Duration(minutes: 1))), Grade.lupa, at: now, durationMs: 1, isFirst: false);
    final due = (await repo.dueCards(now)).map((c) => c.literal).toSet();
    expect(due, {'日', '人'});
  });

  test('kartu yang kanjinya hilang dari content disembunyikan, barisnya tetap', () async {
    await repo.recordReview(cs('kanji:仝', due: DateTime(2026, 12, 1)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.dueCards(now), isEmpty);
    expect(await repo.card('kanji:仝'), isNotNull);
  });

  test('introducedOn menghitung kartu dan pelajaran tertunda hari itu', () async {
    await repo.recordReview(cs('kanji:日', due: now, introduced: DateTime(2026, 12, 5, 8)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    await repo.recordReview(cs('kanji:一', due: now, introduced: DateTime(2026, 12, 4, 23, 59)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    await repo.markIntroSeen('kanji:国', DateTime(2026, 12, 5, 9));
    await repo.markIntroSeen('kanji:国', DateTime(2026, 12, 6, 9)); // seenAt pertama dipertahankan
    expect((await repo.pendingSeenAt()).keys, ['kanji:国']);
    expect(await repo.introducedOn(DateTime(2026, 12, 5)), 2);
    expect(await repo.introducedOn(DateTime(2026, 12, 6)), 0);
  });

  test('recordReview menghapus dari pending dan antrean prioritas', () async {
    await repo.markIntroSeen('kanji:休', now);
    await repo.markIntroSeen('baca:休む|やすむ', now);
    await repo.enqueuePriority('休');
    await repo.enqueuePriority('木');
    expect(await repo.priorityQueue(), ['休', '木']);
    await repo.recordReview(cs('kanji:休', due: now), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect((await repo.pendingSeenAt()).keys, ['baca:休む|やすむ']);
    expect(await repo.priorityQueue(), ['木']);
  });

  test('saveNote dengan semua field null menghapus baris', () async {
    await repo.saveNote(const KanjiNote(literal: '休', mnemonic: 'orang bersandar di pohon'));
    expect((await repo.note('休'))!.mnemonic, 'orang bersandar di pohon');
    await repo.saveNote(const KanjiNote(literal: '休'));
    expect(await repo.note('休'), isNull);
  });

  test('settings default lalu tersimpan', () async {
    final s = await repo.settings();
    expect((s.newPerDay, s.romaji, s.brakeLimit, s.themeMode, s.lastBackupAt), (25, true, 200, AppThemeMode.system, null));
    await repo.saveSettings(s
      ..newPerDay = 10
      ..romaji = false
      ..brakeLimit = 0
      ..themeMode = AppThemeMode.dark
      ..lastBackupAt = DateTime(2026, 12, 5, 10));
    final t = await repo.settings();
    expect((t.newPerDay, t.romaji, t.brakeLimit, t.themeMode, t.lastBackupAt), (10, false, 0, AppThemeMode.dark, DateTime(2026, 12, 5, 10)));
  });

  test('kunci lama newPerDay=15 tidak memengaruhi default 25', () async {
    await db.customStatement("INSERT INTO settings(key, value) VALUES ('newPerDay', '15')");
    expect((await repo.settings()).newPerDay, 25);
    await repo.saveSettings((await repo.settings())..newPerDay = 30);
    final rows = await db.customSelect("SELECT value FROM settings WHERE key = 'newCardsPerDay'").get();
    expect(rows.single.read<String>('value'), '30');
  });

  test('avgDurations null kalau log < 50, lalu rata-rata nyata', () async {
    for (var i = 0; i < 49; i++) {
      await repo.recordReview(cs('kanji:日', due: now), Grade.ingat, at: now, durationMs: 6000, isFirst: false);
    }
    expect(await repo.avgDurations(), isNull);
    await repo.recordReview(cs('kanji:一', due: now), Grade.ingat, at: now, durationMs: 30000, isFirst: true);
    expect(await repo.avgDurations(), (reviewSec: 6.0, newSec: 30.0));
  });

  test('avgDurations: kartu yang ditinggal lama dihitung paling lama 2 menit', () async {
    for (var i = 0; i < 49; i++) {
      await repo.recordReview(cs('kanji:日', due: now), Grade.ingat, at: now, durationMs: 0, isFirst: false);
    }
    await repo.recordReview(cs('kanji:日', due: now), Grade.ingat, at: now, durationMs: 3600000, isFirst: false);
    expect((await repo.avgDurations())!.reviewSec, closeTo(120 / 50, 1e-9));
  });

  test('backupDue: tanpa kartu false, 15 hari setelah kartu pertama true, setelah backup false', () async {
    expect(await repo.backupDue(now), isFalse);
    await repo.recordReview(cs('kanji:日', due: now, introduced: DateTime(2026, 11, 20, 9)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.backupDue(DateTime(2026, 12, 2, 9)), isFalse);
    expect(await repo.backupDue(DateTime(2026, 12, 5, 9)), isTrue);
    await repo.saveSettings((await repo.settings())..lastBackupAt = DateTime(2026, 12, 5, 9));
    expect(await repo.backupDue(DateTime(2026, 12, 6)), isFalse);
  });

  test('kartu kata yang hilang dari konten disembunyikan dari ulangan', () async {
    final due = DateTime(2026, 12, 1, 9);
    await repo.recordReview(cs('baca:運転|うんてんする', due: due), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('baca:休む|やすむ', due: due), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('tulis:休む|やすむ', due: due), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    final ids = (await repo.dueCards(now)).map((c) => c.cardId).toList();
    expect(ids, unorderedEquals(['baca:休む|やすむ', 'tulis:休む|やすむ']));
    expect(await repo.card('baca:運転|うんてんする'), isNotNull); // disembunyikan, tidak dihapus
  });

  test('kartu kosakata tidak menghapus antrean prioritas kanji', () async {
    await repo.enqueuePriority('休');
    await repo.recordReview(cs('baca:休|きゅう', due: now), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.priorityQueue(), ['休']);
  });

  test('ID kartu ber-jenis', () {
    final c = cs('tulis:一日|ついたち', due: now);
    expect(c.kind, CardKind.tulis);
    expect(c.key, '一日|ついたち');
    expect(CardState.vocabCardId(CardKind.baca, '一|いち'), 'baca:一|いち');
    expect(cs('kanji:日', due: now).kind, CardKind.kanji);
  });

  test('catatan kosakata: simpan, baca, kosong menghapus', () async {
    await repo.saveVocabNote(const VocabNote(vocabId: '一|いち', meaningOverride: 'satu buah'));
    expect((await repo.vocabNote('一|いち'))!.meaningOverride, 'satu buah');
    await repo.saveVocabNote(const VocabNote(vocabId: '一|いち'));
    expect(await repo.vocabNote('一|いち'), isNull);
  });

  group('stats', () {
    final srs = Srs(fuzz: false);
    Future<void> log(DateTime at, [Grade g = Grade.ingat]) async {
      final c = srs.newCard('kanji:日', at.toUtc());
      await repo.recordReview(srs.review(c, g, at).card, g, at: at, durationMs: 1, isFirst: false);
    }

    test('streak: belajar 3 hari berturut-turut sampai kemarin, hari ini belum → 3', () async {
      for (final d in [2, 3, 4]) {
        await log(DateTime(2026, 12, d, 20));
      }
      expect((await repo.stats(DateTime(2026, 12, 5, 10))).streak, 3);
      await log(DateTime(2026, 12, 5, 9));
      expect((await repo.stats(DateTime(2026, 12, 5, 10))).streak, 4, reason: 'hari ini ikut dihitung');
    });

    test('streak putus: ada hari kosong → hitung dari hari sesudahnya', () async {
      for (final d in [1, 3, 4]) {
        await log(DateTime(2026, 12, d, 20));
      }
      expect((await repo.stats(DateTime(2026, 12, 5, 10))).streak, 2);
      expect((await repo.stats(DateTime(2026, 12, 6, 10))).streak, 0, reason: 'kemarin kosong');
    });

    test('23.50 dan 00.10 dihitung dua hari', () async {
      await log(DateTime(2026, 12, 3, 23, 50));
      await log(DateTime(2026, 12, 4, 0, 10));
      final s = await repo.stats(DateTime(2026, 12, 4, 10));
      expect(s.streak, 2);
      expect(s.last14.reversed.take(2).map((d) => d.reviews), [1, 1]);
    });

    test('akurasi: 3 Ingat + 1 Lupa → 0,75; tanpa log → null', () async {
      final now = DateTime(2026, 12, 5, 10);
      expect((await repo.stats(now)).accuracy30, isNull);
      for (final g in [Grade.ingat, Grade.mudah, Grade.sulit, Grade.lupa]) {
        await log(DateTime(2026, 12, 5, 9), g);
      }
      await log(DateTime(2026, 11, 1, 9), Grade.lupa); // lebih dari 30 hari lalu, tidak dihitung
      expect((await repo.stats(now)).accuracy30, 0.75);
    });

    test('last14: 14 item, hari ini terakhir', () async {
      await log(DateTime(2026, 12, 5, 8));
      await log(DateTime(2026, 12, 5, 9));
      await log(DateTime(2026, 11, 22, 9));
      await log(DateTime(2026, 11, 21, 9)); // di luar 14 hari
      final l = (await repo.stats(DateTime(2026, 12, 5, 10))).last14;
      expect(l.length, 14);
      expect((l.first.day, l.first.reviews), (DateTime(2026, 11, 22), 1));
      expect((l.last.day, l.last.reviews), (DateTime(2026, 12, 5), 2));
      expect(l.fold<int>(0, (a, d) => a + d.reviews), 3);
    });
  });

  group('ujian', () {
    ExamAttempt attempt(DateTime at, int correct, List<String> lapsed) =>
        ExamAttempt(level: 5, takenAt: at, correct: correct, total: 20, lapsedCards: lapsed);

    test('recordExam menyimpan percobaan dan menilai kartu lapse dengan Lupa', () async {
      await repo.recordReview(cs('baca:日本|にほん', due: now), Grade.ingat, at: now, durationMs: 1, isFirst: true);
      await repo.recordExam(attempt(now, 18, []), []);
      final at = now.add(const Duration(hours: 1));
      final lapse = cs('baca:日本|にほん', state: fsrs.State.relearning, due: at);
      await repo.recordExam(attempt(at, 10, ['baca:日本|にほん', 'kanji:日']), [(card: lapse, durationMs: 3000)]);
      final last = (await repo.latestExams())[5]!;
      expect((last.correct, last.passed, last.takenAt), (10, false, at));
      expect(last.lapsedCards, ['baca:日本|にほん', 'kanji:日']);
      final logs = await db.select(db.reviewLogs).get();
      expect((logs.last.cardId, logs.last.rating, logs.last.reviewedAt, logs.last.isFirst),
          ('baca:日本|にほん', Grade.lupa.toRating().value, at, false));
      expect((await repo.card('baca:日本|にほん'))!.card.state, fsrs.State.relearning);
    });

    test('unreviewedSince: kartu yang belum dinilai lagi, kartu yang hilang tidak ditunggu', () async {
      await repo.recordReview(cs('baca:a', due: now), Grade.lupa, at: now, durationMs: 1, isFirst: false);
      expect(await repo.unreviewedSince(['baca:a', 'baca:hilang'], now), 1);
      await repo.recordReview(cs('baca:a', due: now), Grade.ingat,
          at: now.add(const Duration(minutes: 1)), durationMs: 1, isFirst: false);
      expect(await repo.unreviewedSince(['baca:a', 'baca:hilang'], now), 0);
      expect(await repo.unreviewedSince([], now), 0);
    });

    test('recordExam gagal di tengah: percobaan tidak tersimpan', () async {
      final failing = await openTestDb(interceptor: _FailOnReviewLog());
      final r = DriftUserRepository(failing);
      await expectLater(
          r.recordExam(attempt(now, 3, ['baca:a']), [(card: cs('baca:a', due: now), durationMs: 1)]), throwsA(anything));
      expect(await r.latestExams(), isEmpty);
      await failing.close();
    });
  });
}

class _FailOnReviewLog extends QueryInterceptor {
  @override
  Future<int> runInsert(QueryExecutor executor, String statement, List<Object?> args) {
    if (statement.contains('review_logs')) throw StateError('gagal');
    return super.runInsert(executor, statement, args);
  }
}
