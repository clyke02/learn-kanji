import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/app.dart';
import 'package:kanji_app/data/database.dart';
import 'package:kanji_app/providers.dart';
import 'package:kanji_app/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Pasang aplikasi penuh dengan DB test dan jam tetap.
Future<void> pumpApp(WidgetTester tester, AppDatabase db, {DateTime Function()? clock}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (clock != null) clockProvider.overrideWithValue(clock),
    ],
    child: const KanjiApp(),
  ));
  await settle(tester);
}

/// Biarkan kueri drift (I/O nyata) selesai, lalu bangun ulang.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Pasang satu layar di dalam MaterialApp bertema, dengan DB test.
Future<void> pumpScreen(WidgetTester tester, AppDatabase db, Widget screen, {DateTime Function()? clock}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (clock != null) clockProvider.overrideWithValue(clock),
    ],
    child: MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('buka'));
  await settle(tester);
}
