import 'dart:math';

import '../entities/entities.dart';
import '../repositories/content_repository.dart';
import '../repositories/user_repository.dart';
import 'planner.dart';
import 'srs.dart';

const groupSize = 5;

sealed class SessionStep {
  const SessionStep();
}

class ReviewStep extends SessionStep {
  const ReviewStep(this.card, this.isNew);
  final CardState card;

  /// True untuk tes pertama kanji yang baru diperkenalkan di sesi ini.
  final bool isNew;
}

class LessonStep extends SessionStep {
  const LessonStep(this.literal, this.index, this.groupSize);
  final String literal;

  /// Mulai dari 1.
  final int index;
  final int groupSize;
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
}

/// Alur satu sesi: ulangan (acak, Lupa diulang di akhir), lalu kanji baru per 5:
/// lima pelajaran, lalu lima tes acak (Lupa diulang di akhir kelompok).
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
    final seen = await user.pendingSeenAt();
    _pending
      ..clear()
      ..addAll([
        for (final id in await user.pendingIntros())
          if (CardState.kindOf(id) == CardKind.kanji) CardState.keyOf(id),
      ]);
    _seenAt
      ..clear()
      ..addAll({for (final e in seen.entries) CardState.keyOf(e.key): e.value});
    await _advance();
  }

  Future<void> nextLesson() async {
    final s = _current;
    if (s is! LessonStep) throw StateError('Bukan langkah pelajaran');
    _lessonMs[s.literal] = clock().difference(_lessonShownAt!).inMilliseconds;
    _lessonIndex++;
    if (_lessonIndex < _lessons.length) {
      await _showLesson();
      return;
    }
    final now = clock().toUtc();
    _tests
      ..clear()
      ..addAll([
        for (final l in _lessons)
          _Test(
            CardState(
              cardId: CardState.idFor(l),
              card: srs.newCard(CardState.idFor(l), now).card,
              introducedAt: _seenAt[l] ?? now.toLocal(),
            ),
            true,
          ),
      ])
      ..shuffle(_random);
    _lessons = [];
    _lessonIndex = 0;
    await _advance();
  }

  Future<void> grade(Grade g, {required int durationMs}) async {
    final List<_Test> queue;
    if (_reviews.isNotEmpty) {
      queue = _reviews;
    } else if (_tests.isNotEmpty) {
      queue = _tests;
    } else {
      throw StateError('Tidak ada kartu untuk dinilai');
    }
    final t = queue.removeAt(0);
    final now = clock();
    final isFirst = t.isNew && !t.persisted;
    final ms = durationMs + (isFirst ? _lessonMs[t.card.literal] ?? 0 : 0);
    final r = srs.review(t.card, g, now, durationMs: ms);
    await user.recordReview(r.card, g, at: now, durationMs: ms, isFirst: isFirst);
    t
      ..card = r.card
      ..persisted = true;
    if (g == Grade.lupa) {
      queue.add(t);
    } else if (t.isNew) {
      _learned++;
    } else {
      _reviewed++;
    }
    await _advance();
  }

  Future<void> _advance() async {
    if (_reviews.isNotEmpty) {
      _current = ReviewStep(_reviews.first.card, false);
      return;
    }
    if (_tests.isNotEmpty) {
      _current = ReviewStep(_tests.first.card, true);
      return;
    }
    final n = min(groupSize, _budget + _pending.length);
    final next = n == 0
        ? <String>[]
        : [
            // Sementara (Task 4): hanya kartu kanji; kartu kosakata menyusul di Task 5.
            for (final id in await content.nextNewCards(n + 500,
                priority: await user.priorityQueue(), pending: [for (final l in _pending) CardState.idFor(l)]))
              if (CardState.kindOf(id) == CardKind.kanji) CardState.keyOf(id),
          ].take(n).toList();
    // Pelajaran tertunda tidak memakai kuota; kanji baru hanya selama kuota masih ada.
    final group = <String>[];
    // nextNewCards mengisi dari pending lebih dulu; kalau ia kurang dari n atau sudah mengambil
    // kanji non-pending, sisa pending pasti tidak valid (hilang dari content atau sudah punya kartu).
    final pendingExhausted = next.length < n || next.any((l) => !_pending.contains(l));
    for (final l in next) {
      if (_pending.remove(l)) {
        group.add(l);
      } else if (_budget > 0) {
        _budget--;
        group.add(l);
      }
    }
    if (pendingExhausted) _pending.clear();
    if (group.isEmpty) {
      _current = DoneStep(_reviewed, _learned);
      return;
    }
    _lessons = group;
    _lessonIndex = 0;
    await _showLesson();
  }

  Future<void> _showLesson() async {
    final l = _lessons[_lessonIndex];
    final now = clock();
    await user.markIntroSeen(CardState.idFor(l), now);
    _seenAt.putIfAbsent(l, () => now);
    _lessonShownAt = now;
    _current = LessonStep(l, _lessonIndex + 1, _lessons.length);
  }
}
