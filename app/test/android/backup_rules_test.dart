import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Auto Backup Android maksimal 25 MB per app; content.db (±160 MB) harus dikecualikan,
/// kalau tidak user.db (progres) ikut tidak dibackup.
void main() {
  const res = 'android/app/src/main/res/xml';

  test('manifest memakai aturan backup', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, contains('android:allowBackup="true"'));
    expect(m, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(m, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
  });

  test('content.db dikecualikan di setiap jalur backup, user.db tidak', () {
    final legacy = File('$res/backup_rules.xml').readAsStringSync();
    final modern = File('$res/data_extraction_rules.xml').readAsStringSync();
    for (final file in ['content.db', 'content.db.tmp']) {
      final rule = '<exclude domain="file" path="$file" />';
      expect(legacy, contains(rule));
      expect(RegExp(RegExp.escape(rule)).allMatches(modern).length, 2, reason: 'cloud-backup dan device-transfer');
    }
    expect('$legacy$modern', isNot(contains('path="user.db')));
  });
}
