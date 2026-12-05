import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 5, 10);
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  Future<void> openProgress(WidgetTester tester) async {
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('進'));
    await settle(tester);
  }

  testWidgets('progres kosong: tanpa data menampilkan belum ada data', (tester) async {
    await openProgress(tester);
    expect(find.text('Akurasi 30 hari: belum ada data'), findsOneWidget);
    expect(find.text('Streak: 0 hari'), findsOneWidget);
    expect(find.text('Belum ada kanji yang dipelajari.'), findsOneWidget);
  });

  testWidgets('progres dengan log: akurasi, streak, grafik tampil', (tester) async {
    await tester.runAsync(() async {
      final srs = Srs(fuzz: false), u = DriftUserRepository(db);
      for (final (at, g) in [
        (DateTime(2026, 12, 4, 20), Grade.ingat),
        (DateTime(2026, 12, 5, 8), Grade.ingat),
        (DateTime(2026, 12, 5, 9), Grade.ingat),
        (DateTime(2026, 12, 5, 9, 30), Grade.lupa),
      ]) {
        final c = srs.newCard('kanji:日', at.toUtc());
        await u.recordReview(srs.review(c, g, at).card, g, at: at, durationMs: 1, isFirst: true);
      }
    });
    final semantics = tester.ensureSemantics();
    await openProgress(tester);
    expect(find.text('Ulangan hari ini: 3'), findsOneWidget);
    expect(find.text('Akurasi 30 hari: 75%'), findsOneWidget);
    expect(find.text('Streak: 2 hari'), findsOneWidget);
    expect(find.text('22/11'), findsOneWidget);
    expect(find.text('5/12'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('4 ulangan dalam 14 hari terakhir')), findsOneWidget);
    // Default hari ini; geser jari ke kiri sepanjang grafik memilih hari pertama tanpa perlu ketukan presisi.
    expect(find.text('Sabtu, 5 Des: 3 ulangan'), findsOneWidget);
    final chart = find.byType(CustomPaint).last;
    await tester.dragFrom(tester.getCenter(chart), Offset(-tester.getSize(chart).width, 0));
    await settle(tester);
    expect(find.text('Minggu, 22 Nov: 0 ulangan'), findsOneWidget);
    // Keyboard: setelah grafik disentuh, panah kanan/kiri memindah hari.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle(tester);
    expect(find.text('Senin, 23 Nov: 0 ulangan'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await settle(tester);
    expect(find.text('Minggu, 22 Nov: 0 ulangan'), findsOneWidget);
    // Pembaca layar: grafik bisa digeser naik/turun seperti slider, nilainya hari terpilih.
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^4 ulangan dalam 14 hari terakhir'))),
      isSemantics(value: 'Minggu, 22 Nov: 0 ulangan', hasIncreaseAction: true, hasDecreaseAction: false),
    );
    await tester.scrollUntilVisible(find.text('Kosakata').first, 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    expect(find.text('0 diperkenalkan · 0 dikuasai · 510 total'), findsOneWidget);
    semantics.dispose();
  });
}
