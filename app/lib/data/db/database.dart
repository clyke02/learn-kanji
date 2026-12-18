import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

part 'database.g.dart';

/// Pasang `content.db` sebagai skema `content` pada koneksi `user.db`.
void attachContent(Database db, File contentDb) {
  db.execute('ATTACH DATABASE ? AS content', [contentDb.path]);
}

QueryExecutor openExecutor({required File userDb, required File contentDb}) =>
    NativeDatabase.createInBackground(userDb, setup: (db) => attachContent(db, contentDb));

@DataClassName('CardStateRow')
class CardStates extends Table {
  TextColumn get cardId => text()();
  TextColumn get fsrsJson => text()();
  IntColumn get state => integer()();
  RealColumn get stability => real().nullable()();
  DateTimeColumn get dueUtc => dateTime()();
  DateTimeColumn get introducedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {cardId};
}

@DataClassName('ReviewLogRow')
class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get cardId => text()();
  IntColumn get rating => integer()();
  DateTimeColumn get reviewedAt => dateTime()();
  IntColumn get durationMs => integer()();
  BoolColumn get isFirst => boolean()();
}

@DataClassName('KanjiNoteRow')
class KanjiNotes extends Table {
  TextColumn get literal => text()();
  TextColumn get mnemonic => text().nullable()();
  TextColumn get meaningOverride => text().nullable()();
  TextColumn get readingOverride => text().nullable()();

  @override
  Set<Column> get primaryKey => {literal};
}

@DataClassName('PriorityRow')
class PriorityQueue extends Table {
  TextColumn get literal => text()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {literal};
}

/// Item yang halaman pengenalannya sudah dilihat tapi belum dites. Kunci: ID kartu.
@DataClassName('PendingIntroRow')
class PendingIntros extends Table {
  TextColumn get cardId => text()();
  DateTimeColumn get seenAt => dateTime()();

  @override
  Set<Column> get primaryKey => {cardId};
}

@DataClassName('VocabNoteRow')
class VocabNotes extends Table {
  TextColumn get vocabId => text()();
  TextColumn get meaningOverride => text().nullable()();
  TextColumn get readingOverride => text().nullable()();

  @override
  Set<Column> get primaryKey => {vocabId};
}

@DataClassName('SettingRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Percobaan ujian per level yang selesai (tahap 3 bagian 5). `lapsed_cards`: ID kartu dipisah baris baru.
@DataClassName('ExamAttemptRow')
class ExamAttempts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get level => integer()();
  DateTimeColumn get takenAt => dateTime()();
  IntColumn get correct => integer()();
  IntColumn get total => integer()();
  BoolColumn get passed => boolean()();
  TextColumn get lapsedCards => text()();
}

@DriftDatabase(
    tables: [CardStates, ReviewLogs, KanjiNotes, PriorityQueue, PendingIntros, VocabNotes, SettingsTable, ExamAttempts])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static const currentSchemaVersion = 3;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Tahap 2: antrean pengenalan memakai ID kartu (kanji dan kosakata), dan catatan kosakata.
            await m.createTable(pendingIntros);
            await customStatement(
                "INSERT INTO pending_intros (card_id, seen_at) SELECT 'kanji:' || literal, seen_at FROM pending_lessons");
            await customStatement('DROP TABLE pending_lessons');
            await m.createTable(vocabNotes);
          }
          if (from < 3) await m.createTable(examAttempts);
        },
      );
}
