import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/theme.dart';
import '../core/utils/data_changes.dart';
import '../presentation/settings/settings_controller.dart';
import '../presentation/shell/shell.dart';

class KanjiApp extends StatefulWidget {
  const KanjiApp({super.key});

  @override
  State<KanjiApp> createState() => _KanjiAppState();
}

class _KanjiAppState extends State<KanjiApp> {
  // Aplikasi bisa tertinggal di latar belakang melewati tengah malam: muat ulang Hari ini, Progres,
  // dan jadwal pengingat setiap kali dibuka lagi.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: Get.find<DataChanges>().notify);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    return Obx(() => MaterialApp(
          title: 'Belajar Kanji',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.themeMode,
          home: const Shell(),
        ));
  }
}
