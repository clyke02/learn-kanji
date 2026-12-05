import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_reminders.dart';
import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 5, 10);
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  testWidgets('pengaturan: kartu baru per hari 25 → 26, caption menit ikut berubah', (tester) async {
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('Pengaturan'));
    await settle(tester);
    expect(find.text('Kartu baru per hari'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('≈ 19 menit untuk kartu baru, belum termasuk ulangan'), findsOneWidget);
    await tester.tap(find.byTooltip('Tambah'));
    await settle(tester);
    expect(find.text('26'), findsOneWidget);
    expect(find.text('≈ 20 menit untuk kartu baru, belum termasuk ulangan'), findsOneWidget);
    expect((await tester.runAsync(() => DriftUserRepository(db).settings()))!.newPerDay, 26);
    await tester.pageBack();
    await settle(tester);
    expect(find.textContaining('+ 26 kartu baru'), findsOneWidget);
  });

  testWidgets('pengaturan: kartu baru per hari berhenti di 60', (tester) async {
    await tester.runAsync(() async {
      final u = DriftUserRepository(db);
      await u.saveSettings((await u.settings())..newPerDay = 59);
    });
    await pumpApp(tester, db, clock: () => now);
    await tester.tap(find.text('Pengaturan'));
    await settle(tester);
    await tester.tap(find.byTooltip('Tambah'));
    await settle(tester);
    expect(find.text('60'), findsOneWidget);
    final add = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add));
    expect(add.onPressed, isNull);
  });

  Future<void> openSettings(WidgetTester tester, FakeReminderScheduler fake) async {
    await pumpApp(tester, db, clock: () => now, reminders: fake);
    await tester.tap(find.text('Pengaturan'));
    await settle(tester);
  }

  testWidgets('pengingat: pilih jam, izin diterima, tampil 19.00', (tester) async {
    final fake = FakeReminderScheduler();
    await openSettings(tester, fake);
    expect(find.text('Pengingat harian'), findsOneWidget);
    expect(find.text('Mati'), findsWidgets);
    await tester.tap(find.text('Pengingat harian'));
    await settle(tester);
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.text('19.00'), findsOneWidget);
    expect((await tester.runAsync(() => DriftUserRepository(db).settings()))!.reminderMinutes, 19 * 60);
    expect(fake.calls.last, isNotEmpty);
    expect(fake.calls.last.first, DateTime(2026, 12, 5, 19));

    await tester.tap(find.text('Matikan'));
    await settle(tester);
    expect(find.text('19.00'), findsNothing);
    expect((await tester.runAsync(() => DriftUserRepository(db).settings()))!.reminderMinutes, isNull);
    expect(fake.calls.last, isEmpty);
  });

  testWidgets('izin ditolak: pesan tampil, tetap Mati', (tester) async {
    final fake = FakeReminderScheduler()..grant = false;
    await openSettings(tester, fake);
    await tester.tap(find.text('Pengingat harian'));
    await settle(tester);
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.text('Izin notifikasi ditolak. Aktifkan di pengaturan Android.'), findsOneWidget);
    expect(find.text('19.00'), findsNothing);
    expect((await tester.runAsync(() => DriftUserRepository(db).settings()))!.reminderMinutes, isNull);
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
    await tester.ensureVisible(find.text('Tentang'));
    await settle(tester);
    await tester.tap(find.text('Tentang'));
    await settle(tester);
    expect(find.textContaining('KANJIDIC2'), findsWidgets);
    expect(find.textContaining('Versi konten'), findsOneWidget);
  });
}
