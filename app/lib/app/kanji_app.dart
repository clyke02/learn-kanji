import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/theme.dart';
import '../presentation/settings/settings_controller.dart';
import '../presentation/shell/shell.dart';

class KanjiApp extends StatelessWidget {
  const KanjiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    return Obx(() => MaterialApp(
          title: 'Kanji',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.themeMode,
          home: const Shell(),
        ));
  }
}
