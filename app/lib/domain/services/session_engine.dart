import 'dart:math';

import '../entities/entities.dart';
import '../repositories/content_repository.dart';
import '../repositories/user_repository.dart';
import 'choice_question.dart';
import 'exam_rules.dart';
import 'planner.dart';
import 'srs.dart';

const groupSize = 5;

sealed class SessionStep {
  const SessionStep();
}

/// Kartu kanji: pengguna mengingat lalu menilai sendiri.
class ReviewStep extends SessionStep {
  const ReviewStep(this.card, this.isNew);
  final CardState card;

  /// True untuk tes pertama kartu yang baru diperkenalkan di sesi ini.
  final bool isNew;
}

/// Kartu baca/tulis: pilihan ganda, dinilai otomatis.
class ChoiceStep extends SessionStep {
  const ChoiceStep(this.card, this.isNew, this.question);
  final CardState card;
  final bool isNew;
  final ChoiceQuestion question;
}

/// Halaman pengenalan kanji atau kata baru.
class LessonStep extends SessionStep {
  const LessonStep(this.cardId, this.index, this.groupSize);
  final String cardId;

  /// Mulai dari 1.
  final int index;
  final int groupSize;

  CardKind get kind => CardState.kindOf(cardId);

  /// Karakter kanji atau ID kata.
  String get key => CardState.keyOf(cardId);
  String get literal => key;
}

class DoneStep extends SessionStep {
  const DoneStep(this.reviewed, this.learned);
  final int reviewed;
  final int learned;
}

class _Test {
  _Test(this.card, this.isNew);
  CardState card;
  final bool isNew;
  bool persisted = false;
  ChoiceQuestion? question;
}

/// Alur satu sesi (spec 8.4, tahap 2):
/// 1. ulangan jatuh tempo semua jenis, diacak; yang Lupa diulang di akhir;
/// 2. kartu baru per kelompok (maksimal 5, satu jenis per kelompok, urutan dari [ContentRepository.nextNewCards]):
///    kanji dan kata baru dikenalkan dulu lalu dites acak, kartu tulis langsung dites.
/// Setiap penilaian langsung disimpan, jadi sesi boleh berhenti kapan saja.
class SessionEngine {
  SessionEngine({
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

  final _reviews = <_Test>[];
  final _tests = <_Test>[];
  List<String> _lessons = [];
  int _lessonIndex = 0;
  int _budget = 0;

  /// Level kunci dari ujian gagal (spec bagian 5, 4.3); 0 = tanpa kunci.
  int _lock = 0;
  final _pending = <String>[];
  final _seenAt = <String, DateTime>{};
  final _lessonMs = <String, int>{};
  DateTime? _lessonShownAt;
  int _reviewed = 0, _learned = 0;
  SessionStep _current = const DoneStep(0, 0);

  SessionStep get current => _current;

  ({int done, int total}) get progress {
    final done = _reviewed + _learned;
    final inGroup = _current is LessonStep ? _lessons.length : _tests.length;
    return (done: done, total: done + _reviews.length + inGroup + _budget + _pending.length);
  }

  Future<void> start({int extraNew = 0}) async {
    final now = clock();
    final due = await user.dueCards(now)
      ..shuffle(_random);
    final plan = planDay(
      dueCount: due.length,
      introducedToday: await user.introducedOn(now),
      s: await user.settings(),
      extraNew: extraNew,
      avg: await user.avgDurations(),
    );
    _reviews
      ..clear()
      ..addAll(due.map((c) => _Test(c, false)..persisted = true));
    _budget = plan.newQuota;
    _lock = examLockLevel((await user.latestExams()).values);
    final seen = await user.pendingSeenAt();
    _pending
      ..clear()
      ..addAll(seen.keys);
    _seenAt
      ..clear()
      ..addAll(seen);
    await _advance();
  }

  Future<void> nextLesson() async {
    final s = _current;
    if (s is! LessonStep) throw StateError('Bukan langkah pengenalan');
    _lessonMs[s.cardId] = clock().difference(_lessonShownAt!).inMilliseconds;
    _lessonIndex++;
    if (_lessonIndex < _lessons.length) {
      await _showLesson();
      return;
    }
    _startTests(_lessons);
    _lessons = [];
    _lessonIndex = 0;
    await _advance();
  }

  /// Nilai sendiri untuk kartu kanji.
  Future<void> grade(Grade g, {required int durationMs}) async {
    if (_current is! ReviewStep) throw StateError('Bukan kartu kanji');
    await _grade(g, durationMs);
  }

  /// Jawab pilihan ganda. Benar = Ingat, salah = Lupa. Mengembalikan true kalau benar.
  Future<bool> answer(int option, {required int durationMs}) async {
    final s = _current;
    if (s is! ChoiceStep) throw StateError('Bukan kartu pilihan ganda');
    final correct = option == s.question.correct;
    await _grade(correct ? Grade.ingat : Grade.lupa, durationMs);
    return correct;
  }

  Future<void> _grade(Grade g, int durationMs) async {
    final queue = _reviews.isNotEmpty ? _reviews : _tests;
    final t = queue.removeAt(0);
    final now = clock();
    final isFirst = t.isNew && !t.persisted;
    final ms = durationMs + (isFirst ? _lessonMs[t.card.cardId] ?? 0 : 0);
    final r = srs.review(t.card, g, now, durationMs: ms);
    await user.recordReview(r.card, g, at: now, durationMs: ms, isFirst: isFirst);
    t
      ..card = r.card
      ..persisted = true
      ..question = null; // kalau diulang, opsinya diacak lagi
    if (g == Grade.lupa) {
      queue.add(t);
    } else if (t.isNew) {
      _learned++;
    } else {
      _reviewed++;
    }
    await _advance();
  }

  void _startTests(List<String> cardIds) {
    final now = clock().toUtc();
    _tests
      ..clear()
      ..addAll([
        for (final id in cardIds)
          _Test(
            CardState(cardId: id, card: srs.newCard(id, now).card, introducedAt: _seenAt[id] ?? now.toLocal()),
            true,
          ),
      ])
      ..shuffle(_random);
  }

  Future<void> _advance() async {
    if (_reviews.isNotEmpty) {
      _current = await _stepFor(_reviews.first);
      return;
    }
    if (_tests.isNotEmpty) {
      _current = await _stepFor(_tests.first);
      return;
    }
    final group = await _nextGroup();
    if (group.isEmpty) {
      _current = DoneStep(_reviewed, _learned);
      return;
    }
    if (CardState.kindOf(group.first) == CardKind.tulis) {
      _startTests(group);
      await _advance();
      return;
    }
    _lessons = group;
    _lessonIndex = 0;
    await _showLesson();
  }

  /// Kelompok berikutnya: awalan satu jenis dari antrean kartu baru. Pengenalan tertunda tidak memakai
  /// jatah; kartu baru hanya selama jatah masih ada.
  Future<List<String>> _nextGroup() async {
    final n = min(groupSize, _budget + _pending.length);
    if (n == 0) return [];
    final next = await content.nextNewCards(n,
        priority: await user.priorityQueue(), pending: List.of(_pending), lockedBelow: _lock);
    // Pending selalu di depan. Kalau hasilnya kurang dari n atau sudah memuat item non-pending, pending
    // yang tidak muncul pasti tidak sah lagi (hilang dari konten atau sudah punya kartu).
    if (next.length < n || next.any((id) => !_pending.contains(id))) _pending.retainWhere(next.contains);
    final group = <String>[];
    for (final id in next) {
      if (group.isNotEmpty && CardState.kindOf(id) != CardState.kindOf(group.first)) break;
      if (_pending.remove(id)) {
        group.add(id);
      } else if (_budget > 0) {
        _budget--;
        group.add(id);
      } else {
        break;
      }
    }
    return group;
  }

  Future<SessionStep> _stepFor(_Test t) async {
    if (t.card.kind == CardKind.kanji) return ReviewStep(t.card, t.isNew);
    final q = t.question ??= await _question(t.card);
    return ChoiceStep(t.card, t.isNew, q);
  }

  Future<ChoiceQuestion> _question(CardState c) async {
    final d = await content.vocab(c.key, user: user);
    if (d == null) throw StateError('Kata ${c.key} tidak ada di konten');
    return buildQuestion(d, c.kind, _random);
  }

  Future<void> _showLesson() async {
    final id = _lessons[_lessonIndex];
    final now = clock();
    await user.markIntroSeen(id, now);
    _seenAt.putIfAbsent(id, () => now);
    _lessonShownAt = now;
    _current = LessonStep(id, _lessonIndex + 1, _lessons.length);
  }
}
