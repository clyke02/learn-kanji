import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'data/content_installer.dart';
import 'data/database.dart';
import 'providers.dart';
import 'ui/theme.dart';
import 'ui/widgets/state_views.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await start();
}

Future<void> start() async {
  try {
    final dir = await getApplicationSupportDirectory();
    final version = int.parse((await rootBundle.loadString('assets/content_version.txt')).trim());
    final content = await installContent(
      appDir: dir,
      bundledVersion: version,
      readBundled: () async => (await rootBundle.load('assets/content.db')).buffer.asUint8List(),
    );
    final db = AppDatabase(openExecutor(userDb: File('${dir.path}/user.db'), contentDb: content));
    await db.customSelect('SELECT 1 FROM content.kanji LIMIT 1').get();
    runApp(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        appEnvProvider.overrideWithValue(AppEnv(dir: dir, restart: start)),
      ],
      child: const KanjiApp(),
    ));
  } catch (_) {
    runApp(MaterialApp(
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const Scaffold(body: ErrorView('Data aplikasi gagal dibuka.', onRetry: start)),
    ));
  }
}
