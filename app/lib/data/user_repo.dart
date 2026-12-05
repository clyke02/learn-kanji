import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:fsrs/fsrs.dart' as fsrs;

import '../domain/models.dart';
import '../domain/planner.dart' show defaultNewSec, defaultReviewSec;
import 'database.dart';

const _minLogsForAverage = 50;
const backupReminderAfter = Duration(days: 14);

DateTime startOfDay(DateTime local) => DateTime(local.year, local.month, local.day);
DateTime startOfNextDay(DateTime local) => DateTime(local.year, local.month, local.day + 1);

/// Semua akses tulis/baca ke `user.db`. `content.db` hanya dibaca untuk menyaring kanji yang hilang.
class UserRepo {
  UserRepo(this.db);

  final AppDatabase db;

  CardState _toState(CardStateRow r) => CardState(
        cardId: r.cardId,
        card: fsrs.Card.fromMap(jsonDecode(r.fsrsJson) as Map<String, dynamic>),
        introducedAt: r.introducedAt,
      );

  Future<CardState?> card(String cardId) async {
    final r = await (db.select(db.cardStates)..where((t) => t.cardId.equals(cardId))).getSingleOrNull();
    return r == null ? null : _toState(r);
  }

  /// Kartu yang perlu diulang sekarang. Review: jatuh tempo sebelum awal besok (lokal).
  /// Learning/Relearning: jatuh tempo <= sekarang. Kartu yang kanjinya tidak ada di content disembunyikan.
  Future<List<CardState>> dueCards(DateTime nowLocal) async {
    final rows = await db.customSelect(
      'SELECT * FROM card_states '
      "WHERE substr(card_id, 7) IN (SELECT literal FROM content.kanji) "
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

  /// Semua kartu yang kanjinya masih ada di content.
  Future<List<CardState>> allCards() async {
    final rows = await db.customSelect(
      'SELECT * FROM card_states WHERE substr(card_id, 7) IN (SELECT literal FROM content.kanji)',
      readsFrom: {db.cardStates},
    ).get();
    return [for (final r in rows) _toState(db.cardStates.map(r.data))];
  }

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
      await (db.delete(db.pendingLessons)..where((t) => t.literal.equals(updated.literal))).go();
      await (db.delete(db.priorityQueue)..where((t) => t.literal.equals(updated.literal))).go();
    });
  }

  /// Kanji yang diperkenalkan pada hari lokal itu: kartu baru + pelajaran yang sudah dilihat tapi belum dites.
  Future<int> introducedOn(DateTime localDay) async {
    final from = startOfDay(localDay), to = startOfNextDay(localDay);
    final cards = await (db.selectOnly(db.cardStates)
          ..addColumns([db.cardStates.cardId.count()])
          ..where(db.cardStates.introducedAt.isBiggerOrEqualValue(from) &
              db.cardStates.introducedAt.isSmallerThanValue(to)))
        .map((r) => r.read(db.cardStates.cardId.count())!)
        .getSingle();
    final pending = await (db.selectOnly(db.pendingLessons)
          ..addColumns([db.pendingLessons.literal.count()])
          ..where(db.pendingLessons.seenAt.isBiggerOrEqualValue(from) &
              db.pendingLessons.seenAt.isSmallerThanValue(to)))
        .map((r) => r.read(db.pendingLessons.literal.count())!)
        .getSingle();
    return cards + pending;
  }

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

  Future<Settings> settings() async {
    final m = {for (final r in await db.select(db.settingsTable).get()) r.key: r.value};
    final s = Settings();
    if (m['newPerDay'] case final v?) s.newPerDay = int.tryParse(v) ?? s.newPerDay;
    if (m['romaji'] case final v?) s.romaji = v == 'true';
    if (m['brakeLimit'] case final v?) s.brakeLimit = int.tryParse(v) ?? s.brakeLimit;
    if (m['themeMode'] case final v?) {
      s.themeMode = ThemeMode.values.firstWhere((t) => t.name == v, orElse: () => ThemeMode.system);
    }
    if (m['lastBackupAt'] case final v?) s.lastBackupAt = DateTime.tryParse(v)?.toLocal();
    return s;
  }

  Future<void> saveSettings(Settings s) => db.batch((b) {
        final values = {
          'newPerDay': '${s.newPerDay}',
          'romaji': '${s.romaji}',
          'brakeLimit': '${s.brakeLimit}',
          'themeMode': s.themeMode.name,
          if (s.lastBackupAt != null) 'lastBackupAt': s.lastBackupAt!.toUtc().toIso8601String(),
        };
        b.insertAllOnConflictUpdate(db.settingsTable, [
          for (final e in values.entries) SettingsTableCompanion.insert(key: e.key, value: e.value),
        ]);
        if (s.lastBackupAt == null) b.deleteWhere(db.settingsTable, (t) => t.key.equals('lastBackupAt'));
      });

  Future<void> enqueuePriority(String literal) =>
      db.into(db.priorityQueue).insert(
            PriorityQueueCompanion.insert(literal: literal, addedAt: DateTime.now()),
            mode: InsertMode.insertOrIgnore,
          );

  Future<List<String>> priorityQueue() async {
    final rows = await db.customSelect('SELECT literal FROM priority_queue ORDER BY added_at, rowid',
        readsFrom: {db.priorityQueue}).get();
    return [for (final r in rows) r.read<String>('literal')];
  }

  /// Catat bahwa pelajaran kanji ini sudah dilihat. `seenAt` pertama dipertahankan.
  Future<void> markLessonSeen(String literal, DateTime at) =>
      db.into(db.pendingLessons).insert(
            PendingLessonsCompanion.insert(literal: literal, seenAt: at),
            mode: InsertMode.insertOrIgnore,
          );

  Future<List<String>> pendingLessons() async {
    final rows = await db.customSelect('SELECT literal FROM pending_lessons ORDER BY seen_at, rowid',
        readsFrom: {db.pendingLessons}).get();
    return [for (final r in rows) r.read<String>('literal')];
  }

  /// Jumlah penilaian yang dicatat pada hari lokal itu.
  Future<int> reviewsOn(DateTime localDay) async {
    final n = db.reviewLogs.id.count();
    return (db.selectOnly(db.reviewLogs)
          ..addColumns([n])
          ..where(db.reviewLogs.reviewedAt.isBiggerOrEqualValue(startOfDay(localDay)) &
              db.reviewLogs.reviewedAt.isSmallerThanValue(startOfNextDay(localDay))))
        .map((r) => r.read(n)!)
        .getSingle();
  }

  /// Waktu pertama kali tiap pelajaran tertunda dilihat.
  Future<Map<String, DateTime>> pendingSeenAt() async {
    final rows = await db.select(db.pendingLessons).get();
    return {for (final r in rows) r.literal: r.seenAt};
  }

  /// Rata-rata durasi nyata (detik). Null kalau log masih < 50.
  Future<({double reviewSec, double newSec})?> avgDurations() async {
    final r = await db.customSelect(
      'SELECT COUNT(*) AS n, '
      'AVG(CASE WHEN is_first = 0 THEN duration_ms END) AS rev, '
      'AVG(CASE WHEN is_first = 1 THEN duration_ms END) AS neu FROM review_logs',
      readsFrom: {db.reviewLogs},
    ).getSingle();
    if (r.read<int>('n') < _minLogsForAverage) return null;
    final rev = r.readNullable<double>('rev'), neu = r.readNullable<double>('neu');
    return (
      reviewSec: rev == null ? defaultReviewSec : rev / 1000,
      newSec: neu == null ? defaultNewSec : neu / 1000,
    );
  }

  Future<bool> backupDue(DateTime now) async {
    final first = await db.customSelect('SELECT MIN(introduced_at) AS t FROM card_states',
        readsFrom: {db.cardStates}).getSingle();
    final t = first.readNullable<int>('t');
    if (t == null) return false;
    final since = (await settings()).lastBackupAt ?? DateTime.fromMillisecondsSinceEpoch(t * 1000);
    return now.difference(since) > backupReminderAfter;
  }
}
