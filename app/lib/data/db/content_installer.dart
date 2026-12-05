import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Versi `content.db` yang terpasang, atau 0 kalau file tidak ada atau rusak.
int installedContentVersion(File f) {
  if (!f.existsSync()) return 0;
  try {
    final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
    try {
      final rows = db.select("SELECT value FROM meta WHERE key='content_version'");
      return rows.isEmpty ? 0 : int.tryParse('${rows.first['value']}') ?? 0;
    } finally {
      db.close();
    }
  } on SqliteException {
    return 0;
  }
}

/// Pasang `content.db` bundel ke [appDir] kalau belum ada atau versinya lebih lama.
/// Penggantian lewat file sementara lalu rename, jadi tidak pernah setengah tertulis.
Future<File> installContent({
  required Directory appDir,
  required int bundledVersion,
  required Future<List<int>> Function() readBundled,
}) async {
  final target = File('${appDir.path}/content.db');
  if (installedContentVersion(target) >= bundledVersion) return target;
  final tmp = File('${appDir.path}/content.db.tmp');
  await tmp.writeAsBytes(await readBundled(), flush: true);
  return tmp.rename(target.path);
}
