import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/app.dart';
import 'package:kanji_app/data/database.dart';
import 'package:kanji_app/providers.dart';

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
