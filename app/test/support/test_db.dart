import 'dart:io';

import 'package:drift/drift.dart' show ApplyInterceptor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:sqlite3/sqlite3.dart';

/// `content.db` asli dari assets dipasang langsung (tidak disalin, ±160 MB); `user.db` di memori.
/// Test tidak boleh menulis ke skema `content`. [interceptor] untuk test yang menghitung query.
Future<AppDatabase> openTestDb({QueryInterceptor? interceptor}) async {
  final executor = NativeDatabase.memory(setup: attachTestContent);
  return AppDatabase(interceptor == null ? executor : executor.interceptWith(interceptor));
}

/// Banyak proses test memasang file yang sama; tanpa busy_timeout, rebutan kunci baca di Windows jadi galat.
void attachTestContent(Database db) {
  db.execute('PRAGMA busy_timeout = 10000');
  attachContent(db, File('assets/content.db'));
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
