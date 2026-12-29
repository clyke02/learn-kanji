import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app_env.dart';
import 'app/dependencies.dart';
import 'app/kanji_app.dart';
import 'app/restart.dart';
import 'core/theme/theme.dart';
import 'core/widgets/state_views.dart';
import 'data/db/content_installer.dart';
import 'data/db/database.dart';
import 'domain/services/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await start();
}

var _started = false;

/// Pasang konten, buka DB, daftarkan dependensi, lalu jalankan aplikasi. Dipanggil lagi setelah restore.
Future<void> start() async {
  await resetApp();
  try {
    final dir = await getApplicationSupportDirectory();
    final version = int.parse((await rootBundle.loadString('assets/content_version.txt')).trim());
    final content = await installContent(
      appDir: dir,
      bundledVersion: version,
      readBundled: () async => (await rootBundle.load('assets/content.db')).buffer.asUint8List(),
    );
    final env = AppEnv(dir: dir, restart: start);
    final db = AppDatabase(openExecutor(userDb: env.userDb, contentDb: content));
    await db.customSelect('SELECT 1 FROM content.kanji LIMIT 1').get();
    registerDependencies(db: db, env: env);
    Get.find<ReminderService>().refresh().ignore();
    // key baru: pohon widget dibangun ulang dengan controller baru. Intro hanya saat pertama dibuka.
    runApp(KanjiApp(key: UniqueKey(), intro: !_started));
    _started = true;
  } catch (_) {
    runApp(MaterialApp(
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const Scaffold(body: ErrorView('Data aplikasi gagal dibuka.', onRetry: start)),
    ));
  }
}
