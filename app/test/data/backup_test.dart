import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/backup/backup.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late File content;
  final now = DateTime(2026, 12, 5, 10);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('backup');
    content = await File('assets/content.db').copy('${dir.path}/content.db');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase open(File userDb) => AppDatabase(NativeDatabase(userDb, setup: (db) => attachContent(db, content)));

  Future<void> addCard(AppDatabase db, String literal) async {
    final srs = Srs(fuzz: false);
    final c = srs.newCard(CardState.idFor(literal), now.toUtc());
    await DriftUserRepository(db).recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
  }

  test('ekspor, validasi, lalu pulihkan memulihkan kartu', () async {
    final phoneA = open(File('${dir.path}/a.db'));
    await addCard(phoneA, '休');
    final backup = await exportBackup(phoneA, dir, now);
    expect(backup.path, endsWith('kanji-backup-20261205.db'));
    await phoneA.close();
    expect(await validateBackup(backup), isA<BackupOk>());

    final userB = File('${dir.path}/b.db');
    var phoneB = open(userB);
    await addCard(phoneB, '日');
    await restoreBackup(backup, userDb: userB, closeDb: phoneB.close, now: now);
    phoneB = open(userB);
    final repo = DriftUserRepository(phoneB);
    expect(await repo.card('kanji:休'), isNotNull);
    expect(await repo.card('kanji:日'), isNull);
    expect(dir.listSync().map((f) => f.uri.pathSegments.last), contains(startsWith('b.db.sebelum-restore-')));
    await phoneB.close();
  });

  test('backup gagal disalin (mis. memori penuh): DB tidak ditutup dan user.db tidak berubah', () async {
    final userDb = File('${dir.path}/user.db');
    final db = open(userDb);
    await addCard(db, '休');
    final backup = await exportBackup(db, dir, now);
    await db.close();
    final before = userDb.readAsBytesSync();
    Directory('${userDb.path}.restore.tmp').createSync(); // penyalinan ke sini pasti gagal

    var closed = false;
    await expectLater(
      restoreBackup(backup, userDb: userDb, closeDb: () async => closed = true, now: now),
      throwsA(isA<BackupException>().having((e) => e.reason, 'reason', contains('memori HP'))),
    );
    expect(closed, isFalse);
    expect(userDb.readAsBytesSync(), before);
  });

  group('file backup tidak valid ditolak dan user.db tidak berubah', () {
    Future<void> expectRejected(File bad, String reasonPart) async {
      final userDb = File('${dir.path}/user.db');
      final db = open(userDb);
      await addCard(db, '休');
      await db.close();
      final before = userDb.readAsBytesSync();

      final check = await validateBackup(bad);
      expect(check, isA<BackupInvalid>());
      expect((check as BackupInvalid).reason, contains(reasonPart));
      var closed = false;
      await expectLater(
        restoreBackup(bad, userDb: userDb, closeDb: () async => closed = true, now: now),
        throwsA(isA<BackupException>()),
      );
      expect(closed, isFalse, reason: 'DB tidak ditutup kalau backup ditolak');
      expect(userDb.readAsBytesSync(), before);
    }

    test('file teks', () async {
      final f = File('${dir.path}/catatan.txt')..writeAsStringSync('bukan database');
      await expectRejected(f, 'bukan file backup');
    });

    test('SQLite milik aplikasi lain', () async {
      final f = File('${dir.path}/lain.db');
      sqlite3.open(f.path)
        ..execute('CREATE TABLE notes(x)')
        ..close();
      await expectRejected(f, 'bukan backup aplikasi ini');
    });

    test('versi skema lebih baru', () async {
      final f = File('${dir.path}/baru.db');
      final db = open(f);
      await addCard(db, '日');
      await db.customStatement('PRAGMA user_version = 99');
      await db.close();
      await expectRejected(f, 'versi aplikasi yang lebih baru');
    });

    test('backup skema 1 lolos validasi', () async {
      final f = File('${dir.path}/v1.db');
      sqlite3.open(f.path)
        ..execute(File('test/support/schema_v1.sql').readAsStringSync())
        ..execute('PRAGMA user_version = 1')
        ..close();
      expect(await validateBackup(f), isA<BackupOk>());
    });

    test('file kosong', () async {
      await expectRejected(File('${dir.path}/kosong.db')..writeAsBytesSync([]), 'bukan file backup');
    });
  });
}
