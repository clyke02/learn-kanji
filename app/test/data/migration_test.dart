import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:sqlite3/sqlite3.dart';

/// Buat `user.db` skema 1 dari `schema_v1.sql`, lalu jalankan [seed] pada koneksi mentah.
File userDbV1(Directory dir, void Function(Database raw) seed) {
  final f = File('${dir.path}/user.db');
  final raw = sqlite3.open(f.path)
    ..execute(File('test/support/schema_v1.sql').readAsStringSync())
    ..execute('PRAGMA user_version = 1');
  seed(raw);
  raw.close();
  return f;
}

void main() {
  late Directory dir;
  late File content;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('migrasi');
    content = await File('assets/content.db').copy('${dir.path}/content.db');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('skema 1 → 2: kartu, log, catatan kanji tetap; pelajaran tertunda jadi ID kartu', () async {
    final f = userDbV1(dir, (raw) {
      raw
        ..execute("INSERT INTO pending_lessons VALUES ('国', 1764900000)")
        ..execute("INSERT INTO pending_lessons VALUES ('人', 1764900100)")
        ..execute("INSERT INTO kanji_notes(literal, mnemonic) VALUES ('日', 'matahari')")
        ..execute("INSERT INTO review_logs(card_id, rating, reviewed_at, duration_ms, is_first) "
            "VALUES ('kanji:日', 3, 1764900000, 1000, 1)");
    });
    final db = AppDatabase(NativeDatabase(f, setup: (d) => attachContent(d, content)));
    final user = DriftUserRepository(db);
    expect(await user.pendingIntros(), ['kanji:国', 'kanji:人']);
    expect((await user.pendingSeenAt()).keys, ['kanji:国', 'kanji:人']);
    expect((await user.note('日'))!.mnemonic, 'matahari');
    expect(await user.vocabNote('一|いち'), isNull);
    expect(await user.reviewsOn(DateTime.fromMillisecondsSinceEpoch(1764900000 * 1000)), 1);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, AppDatabase.currentSchemaVersion);
    await db.close();
  });
}
