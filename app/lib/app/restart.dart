import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/theme.dart';
import '../core/widgets/state_views.dart';
import '../data/db/database.dart';

/// Buang semua dependensi sebelum aplikasi dibangun ulang (awal start dan setelah restore).
/// Kalau aplikasi sudah berjalan, pohon widget lama dilepas dulu supaya tidak ada layar
/// yang masih memakai controller atau DB yang sudah dibuang.
Future<void> resetApp() async {
  if (Get.isRegistered<AppDatabase>()) {
    runApp(MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: LoadingView())));
    await WidgetsBinding.instance.endOfFrame;
  }
  Get.reset();
}
