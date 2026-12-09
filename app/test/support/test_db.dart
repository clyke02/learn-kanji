import 'dart:io';

import 'package:drift/drift.dart' show ApplyInterceptor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:sqlite3/sqlite3.dart';

/// `content.db` asli (dari assets) disalin ke folder temp; `user.db` di memori.
/// [interceptor] untuk test yang menghitung query.
Future<AppDatabase> openTestDb({QueryInterceptor? interceptor}) async {
  final dir = await Directory.systemTemp.createTemp('kanji_test');
  final content = File('${dir.path}/content.db');
  await File('assets/content.db').copy(content.path);
  final executor = NativeDatabase.memory(setup: (db) => attachContent(db, content));
  return AppDatabase(interceptor == null ? executor : executor.interceptWith(interceptor));
}

/// Isi file SQLite kecil yang hanya punya `meta.content_version`.
List<int> fakeContentBytes(Directory tmp, int version) {
  final f = File('${tmp.path}/fake_$version.db');
  if (f.existsSync()) f.deleteSync();
  final db = sqlite3.open(f.path);
  db.execute('CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT)');
  db.execute("INSERT INTO meta VALUES ('content_version', '$version')");
  db.close();
  return f.readAsBytesSync();
}

int installedVersion(File f) {
  final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
  try {
    return int.parse(db.select("SELECT value FROM meta WHERE key='content_version'").first['value'] as String);
  } finally {
    db.close();
  }
}
