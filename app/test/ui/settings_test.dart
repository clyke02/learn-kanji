import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 5, 10);
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  testWidgets('Kanji baru per hari jadi 10, tersimpan, Hari ini ikut berubah', (tester) async {
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('Pengaturan'));
    await settle(tester);
    expect(find.text('15'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('Kurangi'));
      await settle(tester);
    }
    expect(find.text('10'), findsOneWidget);
    expect((await tester.runAsync(() => DriftUserRepository(db).settings()))!.newPerDay, 10);
    await tester.pageBack();
    await settle(tester);
    expect(find.textContaining('+ 10 kanji baru'), findsOneWidget);
  });

  testWidgets('romaji, batas rem, dan tema tersimpan', (tester) async {
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('Pengaturan'));
    await settle(tester);
    await tester.tap(find.text('Tampilkan romaji'));
    await settle(tester);
    await tester.tap(find.text('Gelap'));
    await settle(tester);
    await tester.tap(find.text('200'));
    await settle(tester);
    await tester.tap(find.text('Mati').last);
    await settle(tester);
    final s = (await tester.runAsync(() => DriftUserRepository(db).settings()))!;
    expect((s.romaji, s.themeMode, s.brakeLimit), (false, AppThemeMode.dark, 0));
  });

  testWidgets('Progres: kosong lalu terisi', (tester) async {
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('進'));
    await settle(tester);
    expect(find.text('Belum ada kanji yang dipelajari.'), findsOneWidget);

    await tester.runAsync(() async {
      final srs = Srs(fuzz: false), u = DriftUserRepository(db);
      final c = srs.newCard('kanji:日', now.toUtc());
      await u.recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
    });
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('進'));
    await settle(tester);
    expect(find.text('1 diperkenalkan · 0 dikuasai · 79 total'), findsOneWidget);
    expect(find.text('Ulangan hari ini: 1'), findsOneWidget);
  });

  testWidgets('Tentang menampilkan atribusi dan versi konten', (tester) async {
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('Pengaturan'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Tentang'), 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.tap(find.text('Tentang'));
    await settle(tester);
    expect(find.textContaining('KANJIDIC2'), findsWidgets);
    expect(find.textContaining('Versi konten'), findsOneWidget);
  });
}
