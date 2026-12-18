import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_content_repository.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/exam_question.dart';
import 'package:kanji_app/domain/services/exam_service.dart';
import 'package:kanji_app/domain/services/srs.dart';

import '../support/test_db.dart';

/// Kartu tahap review yang belum jatuh tempo.
CardState reviewCard(String id) => CardState(
      cardId: id,
      card: fsrs.Card(cardId: 1, state: fsrs.State.review, stability: 30, difficulty: 5, due: DateTime.utc(2027, 6)),
      introducedAt: DateTime(2026, 11, 1),
    );

/// Semua kanji N5 dan kartu baca untuk 30 kata N5 pertama (urut `learn_order`), ditambah 学校.
Future<List<String>> seedN5(AppDatabase db, DriftUserRepository user) async {
  final kanji = await db.customSelect("SELECT 'kanji:' || literal AS id FROM content.kanji WHERE level = 5").get();
  final words = await db
      .customSelect('SELECT id FROM content.vocab WHERE in_path = 1 AND level = 5 ORDER BY learn_order LIMIT 30')
      .get();
  final ids = {for (final r in words) r.read<String>('id'), '学校|がっこう'}.toList();
  for (final id in [for (final r in kanji) r.read<String>('id'), for (final w in ids) 'baca:$w']) {
    await user.recordReview(reviewCard(id), Grade.ingat, at: DateTime(2026, 11, 1), durationMs: 1, isFirst: true);
  }
  return ids;
}

void main() {
  late AppDatabase db;
  late DriftUserRepository user;
  late DriftContentRepository content;
  late List<String> words;
  var now = DateTime(2026, 12, 18, 10);

  ExamService service() =>
      ExamService(user: user, content: content, srs: Srs(fuzz: false), clock: () => now, random: Random(1));

  setUp(() async {
    db = await openTestDb();
    user = DriftUserRepository(db);
    content = DriftContentRepository(db);
    now = DateTime(2026, 12, 18, 10);
    words = await seedN5(db, user);
  });
  tearDown(() => db.close());

  test('status: N5 terbuka, N4 dan N1 belum', () async {
    final s = {for (final x in await service().statuses()) x.level: x};
    expect(s.keys, containsAll([5, 4, 3, 2, 1]));
    expect(s[5]!.unlocked, isTrue);
    expect(s[4]!.unlocked, isFalse);
    expect(s[1]!.unlocked, isFalse);
  });

  test('20 soal: 10 baca lalu 10 tulis, kata unik, 4 opsi, konteks dari kalimat kata itu', () async {
    final qs = await service().build(5);
    expect(qs, hasLength(20));
    expect(qs.take(10).every((q) => q.kind == CardKind.baca), isTrue);
    expect(qs.skip(10).every((q) => q.kind == CardKind.tulis), isTrue);
    expect(qs.map((q) => q.vocabId).toSet(), hasLength(20));
    for (final q in qs) {
      final baca = q.kind == CardKind.baca;
      expect(q.options.toSet(), hasLength(4), reason: q.vocabId);
      expect(q.options[q.correct], baca ? q.reading : q.written, reason: q.vocabId);
      expect(q.target, baca ? q.written : q.reading);
      if (q.before.isEmpty && q.after.isEmpty) continue;
      final d = await content.vocab(q.vocabId, user: user);
      expect(d!.sentences.map((s) => s.ja), contains('${q.before}${q.written}${q.after}'), reason: q.vocabId);
    }
  });

  test('konteks: bentuk berubah tanpa kalimat; 表記 mengganti kata dengan bacaan', () async {
    final yasumu = buildExamQuestion((await content.vocab('休む|やすむ', user: user))!, CardKind.baca, Random(1));
    expect((yasumu.before, yasumu.target, yasumu.after), ('', '休む', ''));
    final gakkou = buildExamQuestion((await content.vocab('学校|がっこう', user: user))!, CardKind.tulis, Random(1));
    expect(gakkou.target, 'がっこう');
    expect('${gakkou.before}${gakkou.after}', isNot(contains('学校')));
    expect('${gakkou.before}学校${gakkou.after}', 'その休日にはすべての学校が休みになる。');
  });

  test('bacaan hasil edit sama dengan pengecoh: kata itu tidak jadi soal baca, ujian tetap 20', () async {
    final w = words.first;
    final d = (await content.vocab(w, user: user))!;
    await user.saveVocabNote(VocabNote(vocabId: w, readingOverride: d.bacaDistractors.first.text));
    final edited = (await content.vocab(w, user: user))!;
    expect(buildExamQuestion(edited, CardKind.baca, Random(1)).options, hasLength(3));
    final qs = await service().build(5);
    expect(qs, hasLength(20));
    expect(qs.where((q) => q.kind == CardKind.baca && q.vocabId == w), isEmpty);
  });

  test('semua benar: lulus, tanpa kartu dijadwalkan ulang', () async {
    final s = service();
    final qs = await s.build(5);
    final logs = (await db.select(db.reviewLogs).get()).length;
    final a = await s.submit(5, qs, [for (final q in qs) q.correct], List.filled(20, 1000));
    expect((a.correct, a.passed), (20, true));
    expect(a.lapsedCards, isEmpty);
    expect((await db.select(db.reviewLogs).get()).length, logs);
    expect((await user.latestExams())[5]!.correct, 20);
  });

  test('7 salah: gagal, kartu Lupa, ujian terbuka lagi setelah kartunya dinilai', () async {
    final s = service();
    final qs = await s.build(5);
    final chosen = [for (final (i, q) in qs.indexed) i < 7 ? (q.correct + 1) % 4 : q.correct];
    final a = await s.submit(5, qs, chosen, List.filled(20, 1000));
    expect((a.correct, a.passed), (13, false));
    expect(a.lapsedCards, isNotEmpty);
    for (final id in a.lapsedCards) {
      expect((await user.card(id))!.card.state, fsrs.State.relearning, reason: id);
    }
    var n5 = (await s.statuses()).firstWhere((x) => x.level == 5);
    expect((n5.failed, n5.remaining, n5.canStart), (true, a.lapsedCards.length, false));
    now = now.add(const Duration(minutes: 10));
    for (final id in a.lapsedCards) {
      await user.recordReview((await user.card(id))!, Grade.ingat, at: now, durationMs: 1, isFirst: false);
    }
    n5 = (await s.statuses()).firstWhere((x) => x.level == 5);
    expect(n5.canStart, isTrue);
  });
}
