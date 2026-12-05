import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/content_repo.dart';
import 'package:kanji_app/data/database.dart';
import 'package:kanji_app/data/user_repo.dart';
import 'package:kanji_app/domain/models.dart';
import 'package:kanji_app/domain/session.dart';
import 'package:kanji_app/domain/srs.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late UserRepo user;
  late ContentRepo content;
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

  setUp(() async {
    db = await openTestDb();
    user = UserRepo(db);
    content = ContentRepo(db);
    now = DateTime(2026, 12, 5, 10);
  });
  tearDown(() => db.close());

  test('urutan: ulangan, lalu 5 pelajaran, lalu 5 tes acak', () async {
    await setNewPerDay(5);
    await seedDue('水');
    await seedDue('火');
    final e = engine();
    await e.start();
    final reviewed = <String>{};
    for (var i = 0; i < 2; i++) {
      final s = e.current as ReviewStep;
      expect(s.isNew, isFalse);
      reviewed.add(s.card.literal);
      await e.grade(Grade.ingat, durationMs: 4000);
    }
    expect(reviewed, {'水', '火'});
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
    await user.markLessonSeen('鬱', now);
    final e = engine();
    await e.start();
    expect(e.current, isA<DoneStep>());
  });

  test('lebih dari 5 pelajaran tertunda: semuanya muncul di dua kelompok', () async {
    await setNewPerDay(0);
    for (final l in ['日', '一', '国', '人', '年', '大', '十']) {
      await user.markLessonSeen(l, now);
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
}
