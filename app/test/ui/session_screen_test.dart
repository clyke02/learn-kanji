import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/presentation/session/session_screen.dart';
import 'package:kanji_app/presentation/shared/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_reminders.dart';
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

  testWidgets('penilaian pertama di tengah sesi langsung menggeser pengingat hari ini ke besok', (tester) async {
    await tester.runAsync(() => user.saveSettings(Settings()
      ..newPerDay = 2
      ..reminderMinutes = 19 * 60));
    final fake = FakeReminderScheduler();
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now, reminders: fake);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Berikutnya'));
      await settle(tester);
    }
    await tester.tap(find.text('Tampilkan jawaban'));
    await settle(tester);
    await tester.tap(find.text('Ingat'));
    await settle(tester);
    expect(find.text('Tampilkan jawaban'), findsOneWidget, reason: 'sesi belum selesai');
    expect(fake.calls, isNotEmpty);
    expect(fake.calls.last, (today: null, daily: DateTime(2026, 12, 6, 19)));
  });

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
    expect(find.text('0 ulangan · 1 kartu baru'), findsOneWidget);
    final card = await tester.runAsync(() => user.card('kanji:日'));
    expect(card, isNotNull);
    final note = await tester.runAsync(() => user.note('日'));
    expect(note!.mnemonic, 'matahari bulat');
  });

  /// Kanji 一 sudah dikenal (jatuh tempo jauh di depan), jadi kata pertama yang terbuka adalah 一|いち.
  Future<void> knowIchi() => user.recordReview(
        CardState(
          cardId: 'kanji:一',
          card: fsrs.Card(cardId: 1, state: fsrs.State.review, stability: 30, difficulty: 5, due: DateTime.utc(2027)),
          introducedAt: DateTime(2026, 11, 1),
        ),
        Grade.ingat,
        at: DateTime(2026, 11, 1),
        durationMs: 1,
        isFirst: true,
      );

  Future<void> openWordChoice(WidgetTester tester) async {
    await tester.runAsync(() async {
      await setUp1();
      await knowIchi();
    });
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
    expect(find.text('Kosakata baru'), findsOneWidget);
    expect(find.text('Kata baru 1 / 1'), findsOneWidget);
    expect(find.text('satu'), findsWidgets);
    await tester.tap(find.text('Berikutnya'));
    await settle(tester);
    expect(find.text('Pilih bacaan yang benar'), findsOneWidget);
  }

  testWidgets('kata baru: pengenalan 一 いち lalu pilihan ganda, jawab benar, Lanjut', (tester) async {
    await openWordChoice(tester);
    expect(find.text('ichi'), findsOneWidget, reason: 'romaji di bawah opsi');
    await tester.tap(find.widgetWithText(OutlinedButton, 'いち'));
    await settle(tester);
    expect(find.text('Jawaban benar'), findsOneWidget);
    expect(find.text('Pilihanmu'), findsNothing);
    final logs = await tester.runAsync(() => db.customSelect("SELECT rating FROM review_logs WHERE card_id = 'baca:一|いち'").get());
    expect(logs!.single.read<int>('rating'), fsrs.Rating.good.value);
    await tester.tap(find.text('Lanjut'));
    await settle(tester);
    expect(find.text('0 ulangan · 1 kartu baru'), findsOneWidget);
  });

  testWidgets('jawab salah: Pilihanmu dan Jawaban benar tampil', (tester) async {
    await openWordChoice(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'いく'));
    await settle(tester);
    expect(find.text('Pilihanmu'), findsOneWidget);
    expect(find.text('Jawaban benar'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Lanjut'), findsOneWidget);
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

  testWidgets('pengenalan kanji baru: Latihan menulis, kembali, sesi dan mnemonik tetap', (tester) async {
    await tester.runAsync(() => setUp1());
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
    expect(find.text('Kanji baru 1 / 1'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'matahari bulat');
    await tester.ensureVisible(find.text('Latihan menulis'));
    await tester.tap(find.text('Latihan menulis'));
    await settle(tester);
    expect(find.text('Perhatikan urutan dan arah goresan.'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Kanji baru 1 / 1'), findsOneWidget);
    expect(find.text('matahari bulat'), findsOneWidget);
  });

  testWidgets('pengenalan kata baru 一: satu kalimat contoh tanpa judul', (tester) async {
    await tester.runAsync(() async {
      await setUp1();
      await knowIchi();
    });
    await pumpScreen(tester, db, const SessionScreen(), clock: () => now);
    expect(find.text('Kata baru 1 / 1'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FuriganaText && w.ja == 'ショッピングセンターは一マイル先です。'), findsOneWidget);
    expect(find.text('The shopping center is a mile further down the road.'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FuriganaText && w.ja == 'このとおりを一マイル行きなさい。'), findsNothing);
    expect(find.text('Contoh kalimat'), findsNothing);
  });
}
