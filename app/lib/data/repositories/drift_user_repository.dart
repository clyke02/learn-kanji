import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import '../../domain/entities/entities.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/planner.dart' show defaultNewSec, defaultReviewSec;
import '../db/database.dart';

const _minLogsForAverage = 50;
const backupReminderAfter = Duration(days: 14);

DateTime startOfDay(DateTime local) => DateTime(local.year, local.month, local.day);
DateTime startOfNextDay(DateTime local) => DateTime(local.year, local.month, local.day + 1);

/// Semua akses tulis/baca ke `user.db`. `content.db` hanya dibaca untuk menyaring kanji yang hilang.
/// Batas durasi satu jawaban saat menghitung rata-rata: 2 menit.
const maxCountedDurationMs = 120000;

class DriftUserRepository implements UserRepository {
  DriftUserRepository(this.db);

  final AppDatabase db;

  CardState _toState(CardStateRow r) => CardState(
        cardId: r.cardId,
        card: fsrs.Card.fromMap(jsonDecode(r.fsrsJson) as Map<String, dynamic>),
        introducedAt: r.introducedAt,
      );

  @override
  Future<CardState?> card(String cardId) async {
    final r = await (db.select(db.cardStates)..where((t) => t.cardId.equals(cardId))).getSingleOrNull();
    return r == null ? null : _toState(r);
  }

  /// Kartu yang perlu diulang sekarang. Review: jatuh tempo sebelum awal besok (lokal).
  /// Learning/Relearning: jatuh tempo <= sekarang. Kartu yang kanji/katanya tidak ada di content disembunyikan.
  @override
  Future<List<CardState>> dueCards(DateTime nowLocal) async {
    final rows = await db.customSelect(
      'SELECT * FROM card_states '
      "WHERE ((card_id LIKE 'kanji:%' AND substr(card_id, 7) IN (SELECT literal FROM content.kanji)) "
      "OR ((card_id LIKE 'baca:%' OR card_id LIKE 'tulis:%') "
      "AND substr(card_id, instr(card_id, ':') + 1) IN (SELECT id FROM content.vocab))) "
      'AND ((state = ? AND due_utc < ?) OR (state <> ? AND due_utc <= ?)) '
      'ORDER BY due_utc',
      variables: [
        Variable.withInt(fsrs.State.review.value),
        Variable.withDateTime(startOfNextDay(nowLocal)),
        Variable.withInt(fsrs.State.review.value),
        Variable.withDateTime(nowLocal),
      ],
      readsFrom: {db.cardStates},
    ).get();
    return [for (final r in rows) _toState(db.cardStates.map(r.data))];
  }

  @override
  Future<void> recordReview(CardState updated, Grade g,
      {required DateTime at, required int durationMs, required bool isFirst}) {
    final c = updated.card;
    return db.transaction(() async {
      await db.into(db.cardStates).insertOnConflictUpdate(CardStatesCompanion.insert(
            cardId: updated.cardId,
            fsrsJson: jsonEncode(c.toMap()),
            state: c.state.value,
            stability: Value(c.stability),
            dueUtc: c.due,
            introducedAt: updated.introducedAt,
          ));
      await db.into(db.reviewLogs).insert(ReviewLogsCompanion.insert(
            cardId: updated.cardId,
            rating: g.toRating().value,
            reviewedAt: at,
            durationMs: durationMs,
            isFirst: isFirst,
          ));
      await (db.delete(db.pendingIntros)..where((t) => t.cardId.equals(updated.cardId))).go();
      if (updated.kind == CardKind.kanji) {
        await (db.delete(db.priorityQueue)..where((t) => t.literal.equals(updated.literal))).go();
      }
    });
  }

  /// Kartu yang diperkenalkan pada hari lokal itu: kartu baru + pengenalan yang sudah dilihat tapi belum dites.
  @override
  Future<int> introducedOn(DateTime localDay) async {
    final from = startOfDay(localDay), to = startOfNextDay(localDay);
    final cards = await (db.selectOnly(db.cardStates)
          ..addColumns([db.cardStates.cardId.count()])
          ..where(db.cardStates.introducedAt.isBiggerOrEqualValue(from) &
              db.cardStates.introducedAt.isSmallerThanValue(to)))
        .map((r) => r.read(db.cardStates.cardId.count())!)
        .getSingle();
    final pending = await (db.selectOnly(db.pendingIntros)
          ..addColumns([db.pendingIntros.cardId.count()])
          ..where(db.pendingIntros.seenAt.isBiggerOrEqualValue(from) &
              db.pendingIntros.seenAt.isSmallerThanValue(to)))
        .map((r) => r.read(db.pendingIntros.cardId.count())!)
        .getSingle();
    return cards + pending;
  }

  @override
  Future<KanjiNote?> note(String literal) async {
    final r = await (db.select(db.kanjiNotes)..where((t) => t.literal.equals(literal))).getSingleOrNull();
    return r == null
        ? null
        : KanjiNote(
            literal: r.literal,
            mnemonic: r.mnemonic,
            meaningOverride: r.meaningOverride,
            readingOverride: r.readingOverride,
          );
  }

  @override
  Future<void> saveNote(KanjiNote n) async {
    if (n.isEmpty) {
      await (db.delete(db.kanjiNotes)..where((t) => t.literal.equals(n.literal))).go();
      return;
    }
    await db.into(db.kanjiNotes).insertOnConflictUpdate(KanjiNotesCompanion.insert(
          literal: n.literal,
          mnemonic: Value(n.mnemonic),
          meaningOverride: Value(n.meaningOverride),
          readingOverride: Value(n.readingOverride),
        ));
  }

  @override
  Future<Settings> settings() async {
    final m = {for (final r in await db.select(db.settingsTable).get()) r.key: r.value};
    final s = Settings();
    // Kunci lama `newPerDay` (kanji saja, tahap 1) sengaja diabaikan: jatahnya kini mencakup kata.
    if (m['newCardsPerDay'] case final v?) s.newPerDay = int.tryParse(v) ?? s.newPerDay;
    if (m['romaji'] case final v?) s.romaji = v == 'true';
    if (m['brakeLimit'] case final v?) s.brakeLimit = int.tryParse(v) ?? s.brakeLimit;
    if (m['themeMode'] case final v?) {
      s.themeMode = AppThemeMode.values.firstWhere((t) => t.name == v, orElse: () => AppThemeMode.system);
    }
    if (m['lastBackupAt'] case final v?) s.lastBackupAt = DateTime.tryParse(v)?.toLocal();
    if (m['reminderMinutes'] case final v?) s.reminderMinutes = int.tryParse(v);
    return s;
  }

  @override
  Future<void> saveSettings(Settings s) => db.batch((b) {
        final values = {
          'newCardsPerDay': '${s.newPerDay}',
          'romaji': '${s.romaji}',
          'brakeLimit': '${s.brakeLimit}',
          'themeMode': s.themeMode.name,
          if (s.lastBackupAt != null) 'lastBackupAt': s.lastBackupAt!.toUtc().toIso8601String(),
          if (s.reminderMinutes != null) 'reminderMinutes': '${s.reminderMinutes}',
        };
        b.insertAllOnConflictUpdate(db.settingsTable, [
          for (final e in values.entries) SettingsTableCompanion.insert(key: e.key, value: e.value),
        ]);
        if (s.lastBackupAt == null) b.deleteWhere(db.settingsTable, (t) => t.key.equals('lastBackupAt'));
        if (s.reminderMinutes == null) b.deleteWhere(db.settingsTable, (t) => t.key.equals('reminderMinutes'));
      });

  @override
  Future<void> enqueuePriority(String literal) =>
      db.into(db.priorityQueue).insert(
            PriorityQueueCompanion.insert(literal: literal, addedAt: DateTime.now()),
            mode: InsertMode.insertOrIgnore,
          );

  @override
  Future<List<String>> priorityQueue() async {
    final rows = await db.customSelect('SELECT literal FROM priority_queue ORDER BY added_at, rowid',
        readsFrom: {db.priorityQueue}).get();
    return [for (final r in rows) r.read<String>('literal')];
  }

  /// Catat bahwa halaman pengenalan kartu ini sudah dilihat. `seenAt` pertama dipertahankan.
  @override
  Future<void> markIntroSeen(String cardId, DateTime at) =>
      db.into(db.pendingIntros).insert(
            PendingIntrosCompanion.insert(cardId: cardId, seenAt: at),
            mode: InsertMode.insertOrIgnore,
          );

  /// Jumlah penilaian yang dicatat pada hari lokal itu.
  @override
  Future<int> reviewsOn(DateTime localDay) async {
    final n = db.reviewLogs.id.count();
    return (db.selectOnly(db.reviewLogs)
          ..addColumns([n])
          ..where(db.reviewLogs.reviewedAt.isBiggerOrEqualValue(startOfDay(localDay)) &
              db.reviewLogs.reviewedAt.isSmallerThanValue(startOfNextDay(localDay))))
        .map((r) => r.read(n)!)
        .getSingle();
  }

  /// Waktu pertama kali tiap pengenalan tertunda dilihat, dengan kunci ID kartu.
  @override
  Future<Map<String, DateTime>> pendingSeenAt() async {
    final rows = await db.customSelect('SELECT card_id, seen_at FROM pending_intros ORDER BY seen_at, rowid',
        readsFrom: {db.pendingIntros}).get();
    return {for (final r in rows) r.read<String>('card_id'): r.read<DateTime>('seen_at')};
  }

  @override
  Future<VocabNote?> vocabNote(String vocabId) async {
    final r = await (db.select(db.vocabNotes)..where((t) => t.vocabId.equals(vocabId))).getSingleOrNull();
    return r == null
        ? null
        : VocabNote(vocabId: r.vocabId, meaningOverride: r.meaningOverride, readingOverride: r.readingOverride);
  }

  @override
  Future<void> saveVocabNote(VocabNote n) async {
    if (n.isEmpty) {
      await (db.delete(db.vocabNotes)..where((t) => t.vocabId.equals(n.vocabId))).go();
      return;
    }
    await db.into(db.vocabNotes).insertOnConflictUpdate(VocabNotesCompanion.insert(
          vocabId: n.vocabId,
          meaningOverride: Value(n.meaningOverride),
          readingOverride: Value(n.readingOverride),
        ));
  }

  @override
  Future<Map<int, ExamAttempt>> latestExams() async {
    final rows = await (db.select(db.examAttempts)
          ..orderBy([(t) => OrderingTerm.asc(t.takenAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
    return {
      for (final r in rows)
        r.level: ExamAttempt(
          level: r.level,
          takenAt: r.takenAt,
          correct: r.correct,
          total: r.total,
          lapsedCards: r.lapsedCards.isEmpty ? const [] : r.lapsedCards.split('\n'),
        ),
    };
  }

  @override
  Future<int> unreviewedSince(List<String> cardIds, DateTime at) async {
    if (cardIds.isEmpty) return 0;
    final marks = List.filled(cardIds.length, '?').join(',');
    final r = await db.customSelect(
      'SELECT COUNT(*) AS n FROM card_states cs WHERE cs.card_id IN ($marks) AND NOT EXISTS '
      '(SELECT 1 FROM review_logs l WHERE l.card_id = cs.card_id AND l.reviewed_at > ?)',
      variables: [for (final id in cardIds) Variable.withString(id), Variable.withDateTime(at)],
      readsFrom: {db.cardStates, db.reviewLogs},
    ).getSingle();
    return r.read<int>('n');
  }

  @override
  Future<void> recordExam(ExamAttempt a, List<({CardState card, int durationMs})> lapses) => db.transaction(() async {
        await db.into(db.examAttempts).insert(ExamAttemptsCompanion.insert(
              level: a.level,
              takenAt: a.takenAt,
              correct: a.correct,
              total: a.total,
              passed: a.passed,
              lapsedCards: a.lapsedCards.join('\n'),
            ));
        for (final l in lapses) {
          await recordReview(l.card, Grade.lupa, at: a.takenAt, durationMs: l.durationMs, isFirst: false);
        }
      });

  @override
  Future<StudyStats> stats(DateTime nowLocal) async {
    final today = startOfDay(nowLocal);
    DateTime back(int days) => DateTime(today.year, today.month, today.day - days);
    // Semua waktu penilaian dikelompokkan per hari lokal di Dart (bukan SQL) supaya batas hari
    // sama persis dengan zona waktu aplikasi. Satu kolom per log, cukup ringan untuk data pribadi.
    final rows = await (db.selectOnly(db.reviewLogs)
          ..addColumns([db.reviewLogs.reviewedAt, db.reviewLogs.rating])
          ..where(db.reviewLogs.reviewedAt.isSmallerThanValue(startOfNextDay(nowLocal))))
        .get();
    final perDay = <DateTime, int>{};
    final since30 = back(29);
    var total30 = 0, correct30 = 0;
    for (final r in rows) {
      final day = startOfDay(r.read(db.reviewLogs.reviewedAt)!.toLocal());
      perDay[day] = (perDay[day] ?? 0) + 1;
      if (!day.isBefore(since30)) {
        total30++;
        if (r.read(db.reviewLogs.rating)! != fsrs.Rating.again.value) correct30++;
      }
    }
    var streak = 0;
    var d = perDay.containsKey(today) ? 0 : 1;
    while (perDay.containsKey(back(d))) {
      streak++;
      d++;
    }
    return StudyStats(
      accuracy30: total30 == 0 ? null : correct30 / total30,
      streak: streak,
      last14: [for (var i = 13; i >= 0; i--) (day: back(i), reviews: perDay[back(i)] ?? 0)],
    );
  }

  /// Rata-rata durasi nyata (detik), tiap jawaban paling lama [maxCountedDurationMs]. Null kalau log masih < 50.
  @override
  Future<({double reviewSec, double newSec})?> avgDurations() async {
    final r = await db.customSelect(
      'SELECT COUNT(*) AS n, '
      // Kartu yang ditinggal terbuka (HP dikunci) tidak boleh membengkakkan perkiraan waktu belajar.
      'AVG(CASE WHEN is_first = 0 THEN MIN(duration_ms, $maxCountedDurationMs) END) AS rev, '
      'AVG(CASE WHEN is_first = 1 THEN MIN(duration_ms, $maxCountedDurationMs) END) AS neu FROM review_logs',
      readsFrom: {db.reviewLogs},
    ).getSingle();
    if (r.read<int>('n') < _minLogsForAverage) return null;
    final rev = r.readNullable<double>('rev'), neu = r.readNullable<double>('neu');
    return (
      reviewSec: rev == null ? defaultReviewSec : rev / 1000,
      newSec: neu == null ? defaultNewSec : neu / 1000,
    );
  }

  @override
  Future<bool> backupDue(DateTime now) async {
    final first = await db.customSelect('SELECT MIN(introduced_at) AS t FROM card_states',
        readsFrom: {db.cardStates}).getSingle();
    final t = first.readNullable<int>('t');
    if (t == null) return false;
    final since = (await settings()).lastBackupAt ?? DateTime.fromMillisecondsSinceEpoch(t * 1000);
    return now.difference(since) > backupReminderAfter;
  }
}
