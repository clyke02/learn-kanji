import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kanji_app/app/app_env.dart';
import 'package:kanji_app/data/backup/backup.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/presentation/settings/settings_controller.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  test('restore yang gagal setelah DB ditutup tetap membuka ulang aplikasi dan memberi pesan', () async {
    final db = await openTestDb();
    final dir = await Directory.systemTemp.createTemp('restore');
    addTearDown(() => dir.deleteSync(recursive: true));
    registerTestDependencies(db);
    var restarted = false;
    Get.put(AppEnv(dir: dir, restart: () async => restarted = true));
    final backup = await exportBackup(db, dir, DateTime(2026, 12, 5));
    // Folder di tempat user.db: rename backup ke sana gagal, padahal DB sudah ditutup.
    Directory('${dir.path}/user.db').createSync();

    final error = await Get.find<SettingsController>().restore(backup);

    expect(error, 'Backup gagal dipulihkan. Coba lagi.');
    expect(restarted, isTrue, reason: 'DB sudah ditutup; tanpa buka ulang semua layar gagal');
    expect(Get.isRegistered<AppDatabase>(), isTrue);
  });
}
