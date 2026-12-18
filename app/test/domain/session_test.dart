import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/data/repositories/drift_content_repository.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/session_engine.dart';
import 'package:kanji_app/domain/services/srs.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftUserRepository user;
  late DriftContentRepository content;
  var now = DateTime(2026, 12, 5, 10);
  final srs = Srs(fuzz: false);

  SessionEngine engine() =>
      SessionEngine(user: user, content: content, srs: srs, clock: () => now, random: Random(1));

  Future<void> setNewPerDay(int n) async => user.saveSettings((await user.settings())..newPerDay = n);

  Future<void> seedDue(String literal) async {
    final c = srs.newCard(CardState.idFor(literal), DateTime(2026, 11, 1).toUtc());
    final r = srs.review(c, Grade.mudah, DateTime(2026, 11, 1));
    await user.recordReview(r.card, Grade.mudah, at: DateTime(2026, 11, 1), durationMs: 1, isFirst: true);
  }

  /// Kartu tahap review dengan jatuh tempo [due] (default: jauh di depan, jadi tidak muncul sebagai ulangan).
  Future<void> seedCard(String cardId, {double stability = 30, DateTime? due}) => user.recordReview(
        CardState(
          cardId: cardId,
          card: fsrs.Card(cardId: 1, state: fsrs.State.review, stability: stability, difficulty: 5,
              due: (due ?? DateTime(2027, 6, 1)).toUtc()),
          introducedAt: DateTime(2026, 11, 1),
        ),
        Grade.ingat,
        at: DateTime(2026, 11, 1),
        durationMs: 1,
        isFirst: true,
      );

  Future<void> knowKanji(List<String> literals) async {
    for (final l in literals) {
      await seedCard(CardState.idFor(l));
    }
  }

  setUp(() async {
    db = await openTestDb();
    user = DriftUserRepository(db);
    content = DriftContentRepository(db);
    now = DateTime(2026, 12, 5, 10);
  });
  tearDown(() => db.close());

  test('urutan: ulangan, lalu 5 pelajaran, lalu 5 tes acak', () async {
    await setNewPerDay(5);
    // 曜 dan 週 tidak membuka kata apa pun, jadi kelompok baru tetap kanji.
    await seedDue('曜');
    await seedDue('週');
    final e = engine();
    await e.start();
    final reviewed = <String>{};
    for (var i = 0; i < 2; i++) {
      final s = e.current as ReviewStep;
      expect(s.isNew, isFalse);
      reviewed.add(s.card.literal);
      await e.grade(Grade.ingat, durationMs: 4000);
    }
    expect(reviewed, {'曜', '週'});
    final lessons = <String>[];
    for (var i = 1; i <= 5; i++) {
      final s = e.current as LessonStep;
      expect((s.index, s.groupSize), (i, 5));
      lessons.add(s.literal);
      await e.nextLesson();
    }
    expect(lessons, ['日', '一', '国', '人', '年']);
    final tested = <String>[];
    for (var i = 0; i < 5; i++) {
      final s = e.current as ReviewStep;
      expect(s.isNew, isTrue);
      tested.add(s.card.literal);
      await e.grade(Grade.ingat, durationMs: 3000);
    }
    expect(tested.toSet(), lessons.toSet());
    expect(tested, isNot(lessons), reason: 'urutan tes diacak');
    final d = e.current as DoneStep;
    expect((d.reviewed, d.learned), (2, 5));
    expect(await user.card('kanji:年'), isNotNull);
  });

  test('Lupa diulang di akhir kelompok dan dinilai lagi', () async {
    await setNewPerDay(2);
    final e = engine();
    await e.start();
    await e.nextLesson();
    await e.nextLesson();
    final first = (e.current as ReviewStep).card.literal;
    await e.grade(Grade.lupa, durationMs: 1000);
    final second = (e.current as ReviewStep).card.literal;
    expect(second, isNot(first));
    await e.grade(Grade.ingat, durationMs: 1000);
    final again = e.current as ReviewStep;
    expect((again.card.literal, again.isNew), (first, true));
    await e.grade(Grade.ingat, durationMs: 1000);
    expect(e.current, isA<DoneStep>());
    final firsts = await db.customSelect('SELECT COUNT(*) AS n FROM review_logs WHERE is_first = 1').getSingle();
    expect(firsts.read<int>('n'), 2);
    expect(e.progress, (done: 2, total: 2));
  });

  test('sesi terputus: pelajaran yang sudah dilihat muncul lagi tanpa memakan kuota dua kali', () async {
    final e1 = engine();
    await e1.start();
    await e1.nextLesson();
    await e1.nextLesson();
    expect((e1.current as LessonStep).literal, '国');
    expect(await user.introducedOn(now), 3);

    now = now.add(const Duration(hours: 2));
    final e2 = engine();
    await e2.start();
    final seen = <String>[];
    for (var i = 0; i < 5; i++) {
      seen.add((e2.current as LessonStep).literal);
      await e2.nextLesson();
    }
    expect(seen.take(3), ['日', '一', '国']);
    expect(await user.introducedOn(now), 5);
    await e2.grade(Grade.ingat, durationMs: 1000);
    expect(await user.introducedOn(now), 5, reason: 'kartu dari pelajaran tertunda tidak dihitung ulang');
  });

  test('kuota 0 dan tanpa ulangan langsung selesai', () async {
    await setNewPerDay(0);
    final e = engine();
    await e.start();
    final d = e.current as DoneStep;
    expect((d.reviewed, d.learned), (0, 0));
  });

  test('pelajaran tertunda yang kanjinya hilang dari content tidak memakai kuota', () async {
    await setNewPerDay(0);
    await user.markIntroSeen('kanji:仝', now);
    final e = engine();
    await e.start();
    expect(e.current, isA<DoneStep>());
  });

  test('lebih dari 5 pelajaran tertunda: semuanya muncul di dua kelompok', () async {
    await setNewPerDay(0);
    for (final l in ['日', '一', '国', '人', '年', '大', '十']) {
      await user.markIntroSeen(CardState.idFor(l), now);
    }
    final e = engine();
    await e.start();
    final seen = <String>[];
    while (e.current is! DoneStep) {
      final s = e.current;
      if (s is LessonStep) {
        seen.add(s.literal);
        await e.nextLesson();
      } else {
        await e.grade(Grade.ingat, durationMs: 1);
      }
    }
    expect(seen, ['日', '一', '国', '人', '年', '大', '十']);
  });

  test('tambah 5 kanji setelah kuota habis', () async {
    await setNewPerDay(0);
    final e = engine();
    await e.start(extraNew: 5);
    expect((e.current as LessonStep).groupSize, 5);
  });

  Future<int> answerCorrectly(SessionEngine e) async {
    final s = e.current as ChoiceStep;
    expect(await e.answer(s.question.correct, durationMs: 2000), isTrue);
    return s.question.correct;
  }

  test('kata baru: 5 pengenalan baca, lalu 5 pilihan ganda', () async {
    await knowKanji(['日', '一']);
    await setNewPerDay(5);
    final e = engine();
    await e.start();
    final lessons = <String>[];
    for (var i = 1; i <= 5; i++) {
      final s = e.current as LessonStep;
      expect((s.kind, s.index, s.groupSize), (CardKind.baca, i, 5));
      lessons.add(s.cardId);
      await e.nextLesson();
    }
    expect(lessons, ['baca:～日|～にち', 'baca:一|いち', 'baca:一つ|ひとつ', 'baca:一日|いちにち', 'baca:一日|ついたち']);
    final tested = <String>{};
    for (var i = 0; i < 5; i++) {
      final s = e.current as ChoiceStep;
      expect((s.isNew, s.question.kind), (true, CardKind.baca));
      tested.add(s.card.cardId);
      await answerCorrectly(e);
    }
    expect(tested, lessons.toSet());
    final d = e.current as DoneStep;
    expect((d.reviewed, d.learned), (0, 5));
    expect(await user.card('baca:一|いち'), isNotNull);
  });

  test('jawaban benar = Ingat; salah = Lupa dan diulang di akhir kelompok', () async {
    await knowKanji(['一']);
    await setNewPerDay(2);
    final e = engine();
    await e.start();
    await e.nextLesson();
    await e.nextLesson();
    final first = e.current as ChoiceStep;
    final wrong = (first.question.correct + 1) % first.question.options.length;
    expect(await e.answer(wrong, durationMs: 1000), isFalse);
    final second = e.current as ChoiceStep;
    expect(second.card.cardId, isNot(first.card.cardId));
    await answerCorrectly(e);
    final again = e.current as ChoiceStep;
    expect(again.card.cardId, first.card.cardId);
    await answerCorrectly(e);
    expect(e.current, isA<DoneStep>());
    final ratings = await db.customSelect('SELECT rating FROM review_logs WHERE card_id = ? ORDER BY id',
        variables: [Variable.withString(first.card.cardId)]).get();
    expect(ratings.map((r) => r.read<int>('rating')), [fsrs.Rating.again.value, fsrs.Rating.good.value]);
  });

  test('kelompok tulis langsung pilihan ganda tanpa pengenalan', () async {
    await knowKanji(['一']);
    await seedCard('baca:一|いち', stability: 10);
    await seedCard('baca:一つ|ひとつ', stability: 1);
    await setNewPerDay(1);
    final e = engine();
    await e.start();
    final s = e.current as ChoiceStep;
    expect((s.card.cardId, s.isNew, s.question.kind), ('tulis:一|いち', true, CardKind.tulis));
    expect(s.question.options[s.question.correct], '一');
    await answerCorrectly(e);
    expect(e.current, isA<DoneStep>());
    expect(await user.card('tulis:一|いち'), isNotNull);
  });

  test('pengenalan kata yang terputus dilanjutkan tanpa memakai jatah', () async {
    await knowKanji(['一']);
    await setNewPerDay(2);
    final e1 = engine();
    await e1.start();
    await e1.nextLesson();
    expect((e1.current as LessonStep).cardId, 'baca:一つ|ひとつ');
    expect(await user.introducedOn(now), 2);

    now = now.add(const Duration(hours: 2));
    final e2 = engine();
    await e2.start();
    final seen = <String>[];
    while (e2.current is LessonStep) {
      seen.add((e2.current as LessonStep).cardId);
      await e2.nextLesson();
    }
    expect(seen, ['baca:一|いち', 'baca:一つ|ひとつ']);
    expect(await user.introducedOn(now), 2);
  });

  test('pengenalan tertunda beda jenis tidak hilang', () async {
    await knowKanji(['一']);
    await setNewPerDay(0);
    await user.markIntroSeen('baca:一|いち', now);
    await user.markIntroSeen('kanji:国', now.add(const Duration(minutes: 1)));
    final e = engine();
    await e.start();
    final seen = <String>[];
    while (e.current is! DoneStep) {
      final s = e.current;
      if (s is LessonStep) {
        seen.add(s.cardId);
        await e.nextLesson();
      } else if (s is ChoiceStep) {
        await answerCorrectly(e);
      } else {
        await e.grade(Grade.ingat, durationMs: 1);
      }
    }
    expect(seen, ['baca:一|いち', 'kanji:国']);
  });

  test('kartu baca jatuh tempo muncul sebagai ChoiceStep di antara ulangan', () async {
    await knowKanji(['一']);
    await seedCard('baca:一|いち', stability: 3, due: DateTime(2026, 12, 4));
    await setNewPerDay(0);
    final e = engine();
    await e.start();
    final s = e.current as ChoiceStep;
    expect((s.card.cardId, s.isNew), ('baca:一|いち', false));
    expect(s.question.options, contains('いち'));
    await answerCorrectly(e);
    final d = e.current as DoneStep;
    expect((d.reviewed, d.learned), (1, 0));
  });

  test('ujian N5 gagal: kartu baru N4 tidak diberikan; lulus membuka lagi', () async {
    await setNewPerDay(10);
    final n5 = await db.customSelect(
      "SELECT 'kanji:' || literal AS id FROM content.kanji WHERE level = 5 UNION ALL "
      "SELECT 'baca:' || id FROM content.vocab WHERE in_path = 1 AND level = 5",
    ).get();
    for (final r in n5) {
      await seedCard(r.read<String>('id'), stability: 1); // stabilitas rendah: kartu tulis belum terbuka
    }
    ExamAttempt attempt(int correct, DateTime at) =>
        ExamAttempt(level: 5, takenAt: at, correct: correct, total: 20, lapsedCards: const []);
    await user.recordExam(attempt(5, DateTime(2026, 12, 4)), []);
    final locked = engine();
    await locked.start();
    expect(locked.current, isA<DoneStep>());
    await user.recordExam(attempt(18, DateTime(2026, 12, 4, 12)), []);
    final open = engine();
    await open.start();
    expect(open.current, isA<LessonStep>());
  });
}
