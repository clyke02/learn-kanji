import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../db/database.dart';

sealed class BackupCheck {
  const BackupCheck();
}

class BackupOk extends BackupCheck {
  const BackupOk();
}

class BackupInvalid extends BackupCheck {
  const BackupInvalid(this.reason);
  final String reason;
}

class BackupException implements Exception {
  const BackupException(this.reason);
  final String reason;

  @override
  String toString() => reason;
}

const _requiredTables = {'card_states', 'review_logs', 'settings'};
const _sqliteHeader = 'SQLite format 3\u0000';

String _two(int n) => n.toString().padLeft(2, '0');
String _ymd(DateTime d) => '${d.year}${_two(d.month)}${_two(d.day)}';

/// Salin `user.db` (tanpa content) ke `kanji-backup-YYYYMMDD.db` di [tmp].
Future<File> exportBackup(AppDatabase db, Directory tmp, DateTime now) async {
  final out = File('${tmp.path}/kanji-backup-${_ymd(now)}.db');
  if (out.existsSync()) out.deleteSync();
  await db.customStatement('VACUUM main INTO ?', [out.path]);
  return out;
}

Future<BackupCheck> validateBackup(File f) async {
  const notBackup = BackupInvalid('File ini bukan file backup aplikasi Kanji.');
  if (!f.existsSync()) return notBackup;
  final head = await f.openRead(0, 16).fold<List<int>>([], (a, b) => a..addAll(b));
  if (head.length < 16 || String.fromCharCodes(head) != _sqliteHeader) return notBackup;
  try {
    final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
    try {
      final tables = {
        for (final r in db.select("SELECT name FROM sqlite_master WHERE type = 'table'")) r['name'] as String,
      };
      if (!tables.containsAll(_requiredTables)) {
        return const BackupInvalid('Database ini bukan backup aplikasi ini.');
      }
      final version = db.select('PRAGMA user_version').first.values.first as int;
      if (version > AppDatabase.currentSchemaVersion) {
        return const BackupInvalid('Backup ini dibuat oleh versi aplikasi yang lebih baru. Perbarui aplikasi dulu.');
      }
      return const BackupOk();
    } finally {
      db.close();
    }
  } on SqliteException {
    return notBackup;
  }
}

/// Ganti `user.db` dengan isi backup. File lama disimpan sebagai `user.db.sebelum-restore-<waktu>`.
/// Backup yang tidak valid atau gagal disalin ditolak sebelum DB ditutup, jadi data sekarang tidak
/// berubah. Setelah DB ditutup hanya ada rename di folder yang sama.
Future<void> restoreBackup(
  File f, {
  required File userDb,
  required Future<void> Function() closeDb,
  required DateTime now,
}) async {
  if (await validateBackup(f) case BackupInvalid(:final reason)) throw BackupException(reason);
  final File tmp;
  try {
    tmp = await f.copy('${userDb.path}.restore.tmp');
  } on FileSystemException {
    throw const BackupException('Backup gagal disalin. Pastikan memori HP cukup, lalu coba lagi.');
  }
  await closeDb();
  final stamp = '${_ymd(now)}-${_two(now.hour)}${_two(now.minute)}${_two(now.second)}';
  if (userDb.existsSync()) await userDb.rename('${userDb.path}.sebelum-restore-$stamp');
  await tmp.rename(userDb.path);
  for (final suffix in ['-wal', '-shm', '-journal']) {
    final side = File('${userDb.path}$suffix');
    if (side.existsSync()) side.deleteSync();
  }
}
