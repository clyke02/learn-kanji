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

@DataClassName('PendingLessonRow')
class PendingLessons extends Table {
  TextColumn get literal => text()();
  DateTimeColumn get seenAt => dateTime()();

  @override
  Set<Column> get primaryKey => {literal};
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

@DriftDatabase(tables: [CardStates, ReviewLogs, KanjiNotes, PriorityQueue, PendingLessons, SettingsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static const currentSchemaVersion = 1;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(onCreate: (m) => m.createAll());
}
