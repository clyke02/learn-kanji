import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/presentation/session/session_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftUserRepository user;
  final now = DateTime(2026, 12, 5, 10);
  setUp(() async {
    db = await openTestDb();
    user = DriftUserRepository(db);
  });
  tearDown(() async => db.close());

  Future<void> setUp1({bool romaji = true}) => user.saveSettings(Settings()
    ..newPerDay = 1
    ..romaji = romaji);

  testWidgets('satu kanji baru: pelajaran, tes, selesai, kartu tersimpan', (tester) async {
    await tester.runAsync(() => setUp1());
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
    expect(find.text('Kanji baru 1 / 1'), findsOneWidget);
    expect(find.textContaining('nichi'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'matahari bulat');
    await tester.tap(find.text('Berikutnya'));
    await settle(tester);
    expect(find.text('Ingat arti dan bacaannya'), findsOneWidget);
    await tester.tap(find.text('Tampilkan jawaban'));
    await settle(tester);
    for (final g in ['Lupa', 'Sulit', 'Ingat', 'Mudah']) {
      expect(find.text(g), findsOneWidget);
    }
    await tester.tap(find.text('Ingat'));
    await settle(tester);
    expect(find.text('Selesai untuk hari ini'), findsOneWidget);
    expect(find.text('0 ulangan · 1 kanji baru'), findsOneWidget);
    final card = await tester.runAsync(() => user.card('kanji:日'));
    expect(card, isNotNull);
    final note = await tester.runAsync(() => user.note('日'));
    expect(note!.mnemonic, 'matahari bulat');
  });

  testWidgets('romaji mati: teks romaji tidak tampil', (tester) async {
    await tester.runAsync(() => setUp1(romaji: false));
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
    expect(find.text('Kanji baru 1 / 1'), findsOneWidget);
    expect(find.textContaining('nichi'), findsNothing);
  });

  testWidgets('tombol kembali memunculkan dialog Akhiri sesi?', (tester) async {
    await tester.runAsync(() => setUp1());
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Akhiri sesi?'), findsOneWidget);
    await tester.tap(find.text('Lanjutkan'));
    await settle(tester);
    expect(find.text('Kanji baru 1 / 1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('Akhiri'));
    await settle(tester);
    expect(find.text('buka'), findsOneWidget);
  });
}

