import 'dart:math';

import '../entities/entities.dart';
import '../repositories/content_repository.dart';
import '../repositories/user_repository.dart';
import 'exam_question.dart';
import 'exam_rules.dart';
import 'srs.dart';

/// Ujian per level (spec bagian 5): status tiap level, menyusun soal, dan menyimpan hasil.
class ExamService {
  ExamService({
    required this.user,
    required this.content,
    required this.srs,
    required this.clock,
    Random? random,
  }) : _random = random ?? Random();

  final UserRepository user;
  final ContentRepository content;
  final Srs srs;
  final DateTime Function() clock;
  final Random _random;

  /// Status setiap level, urut N5 → N1.
  Future<List<ExamStatus>> statuses() async {
    final latest = await user.latestExams();
    return [
      for (final MapEntry(key: level, value: kanji) in (await content.levelProgress()).entries)
        examStatus(
          level: level,
          kanji: kanji,
          words: (await content.examWords(level)).length,
          last: latest[level],
          remaining: switch (latest[level]) {
            final a? when !a.passed => await user.unreviewedSince(a.lapsedCards, a.takenAt),
            _ => 0,
          },
        ),
    ];
  }

  /// Sampai 20 soal: 10 漢字読み lalu 10 表記, kata acak tanpa ganda. Kata yang soalnya kurang dari
  /// 4 opsi dilewati.
  Future<List<ExamQuestion>> build(int level) async {
    final words = (await content.examWords(level))..shuffle(_random);
    final out = <ExamQuestion>[];
    for (final id in words) {
      if (out.length == examPartSize * 2) break;
      final d = await content.vocab(id, user: user);
      if (d == null) continue;
      final q = buildExamQuestion(d, out.length < examPartSize ? CardKind.baca : CardKind.tulis, _random);
      if (q.options.length == 4) out.add(q);
    }
    return out;
  }

  /// Nilai jawaban, jadwalkan ulang kartu dari jawaban salah dengan Lupa (spec 4.2), lalu simpan.
  Future<ExamAttempt> submit(int level, List<ExamQuestion> qs, List<int> chosen, List<int> durationsMs) async {
    final now = clock();
    final wrong = <({ExamQuestion q, int chosen})>[];
    final wrongMs = <int>[];
    final cards = <String, CardState>{};
    for (final (i, q) in qs.indexed) {
      if (chosen[i] == q.correct) continue;
      wrong.add((q: q, chosen: chosen[i]));
      wrongMs.add(durationsMs[i]);
      final candidates = [
        CardState.vocabCardId(CardKind.baca, q.vocabId),
        CardState.vocabCardId(CardKind.tulis, q.vocabId),
        for (final r in q.written.runes) CardState.idFor(String.fromCharCode(r)),
      ];
      for (final id in candidates) {
        if (cards.containsKey(id)) continue;
        if (await user.card(id) case final c?) cards[id] = c;
      }
    }
    final ids = lapsedCards(wrong, cards.containsKey).where(cards.containsKey).toList();
    // Durasi kartu = waktu menjawab soal salah pertama yang menjadwalkannya.
    final ms = <String, int>{};
    for (final (i, w) in wrong.indexed) {
      for (final id in lapsedCards([w], cards.containsKey)) {
        ms.putIfAbsent(id, () => wrongMs[i]);
      }
    }
    final lapses = [
      for (final id in ids) (card: srs.review(cards[id]!, Grade.lupa, now, durationMs: ms[id]).card, durationMs: ms[id]!),
    ];
    final attempt = ExamAttempt(
      level: level,
      takenAt: now,
      correct: qs.length - wrong.length,
      total: qs.length,
      lapsedCards: ids,
    );
    await user.recordExam(attempt, lapses);
    return attempt;
  }
}
