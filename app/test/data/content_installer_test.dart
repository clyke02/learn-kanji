import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/content_installer.dart';

import '../support/test_db.dart';

void main() {
  late Directory tmp;
  setUp(() async => tmp = await Directory.systemTemp.createTemp('installer'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<File> install(int v) => installContent(
        appDir: tmp,
        bundledVersion: v,
        readBundled: () async => fakeContentBytes(tmp, v),
      );

  test('pasang pertama kali, lalu lewati versi sama, ganti versi baru', () async {
    var reads = 0;
    Future<File> counted(int v) => installContent(
          appDir: tmp,
          bundledVersion: v,
          readBundled: () async {
            reads++;
            return fakeContentBytes(tmp, v);
          },
        );
    final f = await counted(1);
    expect(installedVersion(f), 1);
    await counted(1);
    expect(reads, 1, reason: 'versi sama tidak disalin ulang');
    await counted(2);
    expect(installedVersion(f), 2);
    expect(reads, 2);
    expect(tmp.listSync().whereType<File>().where((x) => x.path.endsWith('.tmp')), isEmpty);
  });

  test('file terpasang yang rusak diganti', () async {
    File('${tmp.path}/content.db').writeAsStringSync('bukan sqlite');
    final f = await install(3);
    expect(installedVersion(f), 3);
  });

  test('update konten tidak menyentuh user.db', () async {
    final userDb = File('${tmp.path}/user.db')..writeAsBytesSync([1, 2, 3]);
    final before = userDb.readAsBytesSync();
    await install(1);
    await install(2);
    expect(userDb.readAsBytesSync(), before);
  });

  test('FTS5 tersedia di SQLite bundel', () async {
    final db = await openTestDb();
    final r = await db
        .customSelect("SELECT literal FROM content.kanji_fts WHERE kanji_fts MATCH 'yasu*'")
        .get();
    expect(r.map((x) => x.read<String>('literal')), contains('休'));
    await db.close();
  });
}
