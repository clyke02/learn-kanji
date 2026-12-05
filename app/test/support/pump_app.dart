import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kanji_app/app/dependencies.dart';
import 'package:kanji_app/app/kanji_app.dart';
import 'package:kanji_app/core/theme/theme.dart';
import 'package:kanji_app/core/utils/clock.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/domain/services/reminders.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_reminders.dart';

/// Daftarkan dependensi GetX dengan DB test, jam tetap, dan penjadwal pengingat palsu;
/// dibersihkan otomatis setelah test.
void registerTestDependencies(AppDatabase db, {DateTime Function()? clock, ReminderScheduler? reminders}) {
  Get.reset();
  registerDependencies(db: db, clock: Clock(clock), reminders: reminders ?? FakeReminderScheduler());
  addTearDown(Get.reset);
}

/// Pasang aplikasi penuh.
Future<void> pumpApp(WidgetTester tester, AppDatabase db, {DateTime Function()? clock, ReminderScheduler? reminders}) async {
  registerTestDependencies(db, clock: clock, reminders: reminders);
  await tester.pumpWidget(KanjiApp(key: UniqueKey()));
  await settle(tester);
}

/// Biarkan kueri drift (I/O nyata) selesai, lalu bangun ulang.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Pasang satu layar (dibuka dari layar "buka") di dalam MaterialApp bertema.
Future<void> pumpScreen(WidgetTester tester, AppDatabase db, Widget screen,
    {DateTime Function()? clock, ReminderScheduler? reminders}) async {
  registerTestDependencies(db, clock: clock, reminders: reminders);
  await tester.pumpWidget(MaterialApp(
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
  ));
  await tester.tap(find.text('buka'));
  await settle(tester);
}
