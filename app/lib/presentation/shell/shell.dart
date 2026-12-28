import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../dictionary/dictionary_screen.dart';
import '../home/home_screen.dart';
import '../practice/practice_screen.dart';
import '../progress/progress_screen.dart';
import 'shell_controller.dart';

/// Empat tab: 学 Belajar, 辞 Kamus, 練 Latihan, 進 Progres.
class Shell extends GetView<ShellController> {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) => Obx(
    () => PopScope(
      // Back di tab lain kembali ke Belajar dulu, baru keluar dari aplikasi.
      canPop: controller.index.value == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: controller.index.value,
          children: const [HomeScreen(), DictionaryScreen(), PracticeScreen(), ProgressScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: controller.index.value,
          onDestinationSelected: controller.select,
          destinations: const [
            NavigationDestination(icon: _TabGlyph('学'), label: 'Belajar'),
            NavigationDestination(icon: _TabGlyph('辞'), label: 'Kamus'),
            NavigationDestination(icon: _TabGlyph('練'), label: 'Latihan'),
            NavigationDestination(icon: _TabGlyph('進'), label: 'Progres'),
          ],
        ),
      ),
    ),
  );
}

/// Ikon tab berupa kanji; labelnya sudah dibacakan oleh NavigationDestination.
class _TabGlyph extends StatelessWidget {
  const _TabGlyph(this.char);

  final String char;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(char, style: context.kanjiStyle(22, color: IconTheme.of(context).color)),
  );
}
