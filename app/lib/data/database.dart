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

@DriftDatabase(tables: [])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;
}
