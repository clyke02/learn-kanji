import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:kanji_app/core/utils/date_format.dart';
import 'package:kanji_app/presentation/about/about_screen.dart';
import 'package:kanji_app/presentation/home/widgets/level_status.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 5, 10);
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  test('formatTanggal memakai nama hari dan bulan Indonesia', () {
    expect(formatTanggal(DateTime(2026, 12, 5)), 'Sabtu, 5 Des');
    expect(formatTanggal(DateTime(2026, 8, 17)), 'Senin, 17 Agu');
  });

  testWidgets('semua level diperkenalkan: pesan menyebut N5 sampai N1', (tester) async {
    await pumpScreen(tester, db, const Scaffold(body: LevelStatus(levels: {}, active: null)));
    expect(find.text('Semua kanji N5 sampai N1 sudah diperkenalkan.'), findsOneWidget);
  });

  testWidgets('Tentang menyebut jumlah kanji N5 sampai N1', (tester) async {
    await pumpScreen(tester, db, const AboutScreen());
    expect(find.textContaining('2.211 kanji N5 sampai N1'), findsOneWidget);
  });

  testWidgets('Tentang menyebut KanjiVG sebagai sumber goresan', (tester) async {
    await pumpScreen(tester, db, const AboutScreen());
    expect(find.text('KanjiVG'), findsOneWidget);
    expect(find.text('Tanaka Corpus dan Tatoeba'), findsOneWidget);
    expect(find.textContaining('CC BY-SA 3.0'), findsOneWidget);
  });

  testWidgets('hari pertama: 0 ulangan, 25 kartu baru, tombol Mulai sesi', (tester) async {
    await pumpApp(tester, db, clock: () => now);
    expect(find.text('Sabtu, 5 Des'), findsOneWidget);
    expect(find.text('Ulangan jatuh tempo'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('+ 25 kartu baru · ≈ 19 menit'), findsOneWidget);
    expect(find.text('0 / 79 diperkenalkan'), findsOneWidget);
    expect(find.text('terkunci'), findsOneWidget);
    final start = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Mulai sesi'));
    expect(start.onPressed, isNotNull);
  });

  testWidgets('kuota habis: Belajar lagi besok nonaktif, Tambah 5 kartu ada', (tester) async {
    await tester.runAsync(() async {
      final u = DriftUserRepository(db), srs = Srs(fuzz: false);
      for (final l in '日一国人年大十二中長出三時行見月後前生五上下今四六'.split('')) {
        final c = srs.newCard(CardState.idFor(l), now.toUtc());
        await u.recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
      }
    });
    await pumpApp(tester, db, clock: () => now);
    expect(find.text('Tidak ada ulangan. Sampai besok.'), findsOneWidget);
    final later = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Belajar lagi besok'));
    expect(later.onPressed, isNull);
    expect(find.widgetWithText(OutlinedButton, 'Tambah 5 kartu'), findsOneWidget);
    expect(find.text('25 / 79 diperkenalkan'), findsOneWidget);
  });

  testWidgets('dibuka lagi keesokan harinya: Hari ini dimuat ulang', (tester) async {
    await tester.runAsync(() async {
      final u = DriftUserRepository(db), srs = Srs(fuzz: false);
      for (final l in '日一国人年大十二中長出三時行見月後前生五上下今四六'.split('')) {
        final c = srs.newCard(CardState.idFor(l), now.toUtc());
        await u.recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
      }
    });
    var clock = now;
    await pumpApp(tester, db, clock: () => clock);
    expect(find.widgetWithText(FilledButton, 'Belajar lagi besok'), findsOneWidget);
    clock = DateTime(2026, 12, 6, 8);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused,
        AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
    expect(find.text('Minggu, 6 Des'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mulai sesi'), findsOneWidget);
  });

  testWidgets('pengingat backup muncul setelah 14 hari', (tester) async {
    await tester.runAsync(() async {
      final u = DriftUserRepository(db), srs = Srs(fuzz: false);
      final old = DateTime(2026, 11, 1, 9);
      final c = srs.newCard('kanji:日', old.toUtc());
      await u.recordReview(srs.review(c, Grade.mudah, old).card, Grade.mudah, at: old, durationMs: 1, isFirst: true);
    });
    await pumpApp(tester, db, clock: () => now);
    expect(find.text('Sudah lebih dari 14 hari sejak backup terakhir.'), findsOneWidget);
    expect(find.text('Backup sekarang'), findsOneWidget);
  });

  testWidgets('tab Kamus bisa diketuk dan punya label semantik', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, db, clock: () => now);
    expect(find.bySemanticsLabel(RegExp('Kamus')), findsWidgets);
    await tester.tap(find.text('辞'));
    await settle(tester);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    handle.dispose();
  });
}
