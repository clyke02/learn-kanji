import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'ui/dictionary_screen.dart';
import 'ui/home_screen.dart';
import 'ui/progress_screen.dart';
import 'ui/theme.dart';

class KanjiApp extends ConsumerWidget {
  const KanjiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(settingsProvider).value?.themeMode ?? ThemeMode.system;
    return MaterialApp(
      title: 'Kanji',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [HomeScreen(), DictionaryScreen(), ProgressScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(icon: _Glyph('学'), label: 'Belajar'),
            NavigationDestination(icon: _Glyph('辞'), label: 'Kamus'),
            NavigationDestination(icon: _Glyph('進'), label: 'Progres'),
          ],
        ),
      );
}

/// Ikon tab berupa kanji; labelnya sudah dibacakan oleh NavigationDestination.
class _Glyph extends StatelessWidget {
  const _Glyph(this.char);

  final String char;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Text(
          char,
          style: TextStyle(fontFamily: kanjiFont, fontWeight: FontWeight.w600, fontSize: 22, color: IconTheme.of(context).color),
        ),
      );
}
