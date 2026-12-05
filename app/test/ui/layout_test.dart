import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/presentation/session/session_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

/// Layar kecil (320 × 568) dan teks diperbesar 1,3×, terang dan gelap: tidak boleh ada overflow.
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 5, 10);
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  void smallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('semua tab dan pengaturan muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await tester.runAsync(() async {
        final u = DriftUserRepository(db);
        await u.saveSettings((await u.settings())..themeMode = mode);
      });
      await pumpApp(tester, db, clock: () => now);
      expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
          mode == AppThemeMode.dark ? Brightness.dark : Brightness.light);
      for (final tab in ['辞', '進', '学']) {
        await tester.tap(find.text(tab));
        await settle(tester);
      }
      await tester.tap(find.text('Pengaturan'));
      await settle(tester);
      expect(find.text('Kanji baru per hari'), findsOneWidget);
    });

    testWidgets('sesi dan jawaban muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await tester.runAsync(() async {
        final u = DriftUserRepository(db);
        await u.saveSettings((await u.settings())
          ..themeMode = mode
          ..newPerDay = 1);
      });
      await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
      await tester.tap(find.text('Berikutnya'));
      await settle(tester);
      await tester.tap(find.text('Tampilkan jawaban'));
      await settle(tester);
      expect(find.text('Lupa'), findsOneWidget);
      // Label tombol penilaian tidak boleh terpotong ke baris kedua ("Lup / a").
      for (final g in ['Lupa', 'Sulit', 'Ingat', 'Mudah']) {
        final style = tester.widget<Text>(find.text(g)).style!;
        final oneLine = style.fontSize! * 1.3 * (style.height ?? 1.0) * 1.5;
        expect(tester.getSize(find.text(g)).height, lessThan(oneLine), reason: g);
      }
    });

    testWidgets('kata 9 karakter dan 4 opsi muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await tester.runAsync(() async {
        final u = DriftUserRepository(db);
        await u.saveSettings((await u.settings())
          ..themeMode = mode
          ..newPerDay = 0);
        await u.markIntroSeen('baca:行っていらっしゃい|いっていらっしゃい', now);
      });
      await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
      expect(find.text('Kata baru 1 / 1'), findsOneWidget);
      await tester.tap(find.text('Berikutnya'));
      await settle(tester);
      expect(find.text('Pilih bacaan yang benar'), findsOneWidget);
      await tester.tap(find.byType(OutlinedButton).first);
      await settle(tester);
      expect(find.text('Lanjut'), findsOneWidget);
    });
  }
}
