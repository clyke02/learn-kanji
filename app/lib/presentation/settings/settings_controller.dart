import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_env.dart';
import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../data/backup/backup.dart';
import '../../data/db/database.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/planner.dart' show defaultNewSec;
import '../../domain/services/reminders.dart';

const brakeOptions = [0, 100, 150, 200, 300, 500];
const minNewPerDay = 1, maxNewPerDay = 60;

class SettingsController extends GetxController with AsyncLoader {
  final UserRepository _user = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();
  final ReminderScheduler _reminders = Get.find();

  final state = Rx<AsyncState<Settings>>(const AsyncLoading());

  ThemeMode get themeMode => switch (state.value.valueOrNull?.themeMode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  @override
  void onInit() {
    super.onInit();
    load();
  }

  /// Rata-rata detik per kartu baru (dari log, atau bawaan 45).
  double _newSec = defaultNewSec;

  Future<void> load() => loadInto(state, () async {
        _newSec = (await _user.avgDurations())?.newSec ?? defaultNewSec;
        return _user.settings();
      });

  /// Perkiraan menit untuk [n] kartu baru, dibulatkan ke atas.
  int newCardMinutes(int n) => (n * _newSec / 60).ceil();

  Future<void> _change(void Function(Settings s) edit) async {
    final s = state.value.valueOrNull;
    if (s == null) return;
    edit(s);
    await _user.saveSettings(s);
    state.value = AsyncData(s);
    _changes.notify();
  }

  Future<void> stepNewPerDay(int delta) =>
      _change((s) => s.newPerDay = (s.newPerDay + delta).clamp(minNewPerDay, maxNewPerDay));
  Future<void> setRomaji(bool v) => _change((s) => s.romaji = v);
  Future<void> setBrakeLimit(int v) => _change((s) => s.brakeLimit = v);
  Future<void> setThemeMode(AppThemeMode m) => _change((s) => s.themeMode = m);

  /// Simpan jam pengingat (null = mati). Penjadwalan ulang berjalan lewat [DataChanges].
  /// Mengembalikan pesan kalau izin notifikasi ditolak; pengingat tetap mati.
  Future<String?> setReminder(int? minutes) async {
    if (minutes != null && !await _reminders.requestPermission()) {
      return 'Izin notifikasi ditolak. Aktifkan di pengaturan Android.';
    }
    await _change((s) => s.reminderMinutes = minutes);
    return null;
  }

  /// Buat backup lalu buka lembar bagikan. False kalau pengguna menutup lembar tanpa memilih.
  Future<bool> backup() async {
    final now = _clock.now();
    final file = await exportBackup(Get.find<AppDatabase>(), await getTemporaryDirectory(), now);
    final r = await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Backup Kanji'));
    if (r.status == ShareResultStatus.dismissed) return false;
    await _change((s) => s.lastBackupAt = now);
    return true;
  }

  Future<File?> pickBackupFile() async {
    final picked = await FilePicker.pickFiles();
    final path = picked.isEmpty ? null : picked.first.path;
    return path == null ? null : File(path);
  }

  /// Alasan penolakan, atau null kalau backup bisa dipakai.
  Future<String?> checkBackup(File f) async => switch (await validateBackup(f)) {
        BackupInvalid(:final reason) => reason,
        BackupOk() => null,
      };

  /// Pulihkan lalu buka ulang aplikasi. Mengembalikan alasan kalau gagal.
  /// Galat I/O bisa terjadi setelah DB ditutup, jadi aplikasi tetap dibuka ulang.
  Future<String?> restore(File f) async {
    final env = Get.find<AppEnv>();
    try {
      await restoreBackup(f, userDb: env.userDb, closeDb: Get.find<AppDatabase>().close, now: _clock.now());
    } on BackupException catch (e) {
      return e.reason;
    } catch (_) {
      await env.restart();
      return 'Backup gagal dipulihkan. Coba lagi.';
    }
    await env.restart();
    return null;
  }
}
