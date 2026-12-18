import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:kanji_app/presentation/kanji_detail/kanji_detail_screen.dart';
import 'package:kanji_app/presentation/exam/widgets/exam_question_view.dart';
import 'package:kanji_app/presentation/session/session_screen.dart';
import 'package:kanji_app/presentation/session/widgets/choice_option.dart';
import 'package:kanji_app/presentation/shared/widgets/vocab_tile.dart';
import 'package:kanji_app/presentation/vocab_detail/vocab_detail_screen.dart';
import 'package:kanji_app/presentation/writing/writing_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/exam_seed.dart';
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

  Future<void> setMode(WidgetTester tester, AppThemeMode mode) => tester.runAsync(() async {
        final u = DriftUserRepository(db);
        await u.saveSettings((await u.settings())
          ..themeMode = mode
          ..reminderMinutes = 19 * 60);
      });

  /// Gulir setiap daftar yang tampil sampai bawah supaya semua barisnya ikut dibangun.
  Future<void> scrollToEnd(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -600), warnIfMissed: false);
      await settle(tester);
    }
  }

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('ujian: 20 soal, hasil gagal, dan blok beranda muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await setMode(tester, mode);
      await tester.runAsync(() => seedN5(db, DriftUserRepository(db)));
      await pumpApp(tester, db, clock: () => now);
      await scrollToEnd(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Mulai ujian N5'));
      await settle(tester);
      for (var i = 0; i < 20; i++) {
        final q = tester.widget<ExamQuestionView>(find.byType(ExamQuestionView)).question;
        final option = find.widgetWithText(ChoiceOption, q.options[(q.correct + 1) % q.options.length]);
        await tester.ensureVisible(option);
        await tester.tap(option);
        await settle(tester);
      }
      expect(find.text('不合格'), findsOneWidget);
      await scrollToEnd(tester);
      await tester.tap(find.text('Selesai'));
      await settle(tester);
      expect(find.textContaining('Ujian N5 belum lulus'), findsOneWidget);
      await scrollToEnd(tester);
    });

    testWidgets('kata dengan terjemahan kalimat terpanjang (日中) muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await setMode(tester, mode);
      await pumpScreen(tester, db, const VocabDetailScreen('日中|にっちゅう'), clock: () => now);
      await scrollToEnd(tester);
      expect(find.text('Contoh kalimat'), findsOneWidget);
      expect(find.text('Edit arti dan bacaan'), findsOneWidget);
    });

    testWidgets('latihan menulis 休, keempat langkah, muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await setMode(tester, mode);
      await pumpScreen(tester, db, const WritingScreen('休'), clock: () => now);
      expect(find.text('Putar ulang'), findsOneWidget);
      for (final step in ['Jiplak', 'Samar', 'Kosong']) {
        await tester.tap(find.text(step));
        await settle(tester);
        expect(find.text('Goresan 0 dari 6'), findsOneWidget, reason: step);
        await scrollToEnd(tester);
        expect(find.text('Ulangi'), findsOneWidget, reason: step);
      }
    });

    testWidgets('detail kosakata, detail kanji, kamus, progres, pengingat muat di layar kecil (${mode.name})',
        (tester) async {
      smallPhone(tester);
      await setMode(tester, mode);
      await tester.runAsync(() async {
        final srs = Srs(fuzz: false), u = DriftUserRepository(db);
        for (var d = 0; d < 14; d++) {
          final at = DateTime(2026, 11, 22 + d, 9);
          final c = srs.newCard('kanji:休', at.toUtc());
          await u.recordReview(srs.review(c, Grade.ingat, at).card, Grade.ingat, at: at, durationMs: 1, isFirst: true);
        }
      });
      await pumpScreen(tester, db, const VocabDetailScreen('行っていらっしゃい|いっていらっしゃい'), clock: () => now);
      await scrollToEnd(tester);
      expect(find.text('Edit arti dan bacaan'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, db, const KanjiDetailScreen('休'), clock: () => now);
      await scrollToEnd(tester);
      expect(find.text('Contoh kosakata'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, db, clock: () => now);
      await tester.tap(find.text('辞'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '休');
      await settle(tester);
      expect(find.text('Kosakata'), findsOneWidget);
      await scrollToEnd(tester);

      await tester.tap(find.text('進'));
      await settle(tester);
      expect(find.text('Ulangan 14 hari terakhir'), findsOneWidget);
      await scrollToEnd(tester);

      await tester.tap(find.text('学'));
      await settle(tester);
      await tester.tap(find.text('Pengaturan'));
      await settle(tester);
      expect(find.text('19.00'), findsOneWidget);
      expect(find.text('Matikan'), findsOneWidget);
    });

    testWidgets('kanji level 0, kata JMdict, dan arti terpanjang muat di layar kecil (${mode.name})', (tester) async {
      smallPhone(tester);
      await setMode(tester, mode);
      await pumpScreen(tester, db, const KanjiDetailScreen('嘘'), clock: () => now);
      await scrollToEnd(tester);
      expect(find.text('Tambahkan ke hafalan'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, db, const VocabDetailScreen('朝凪|あさなぎ'), clock: () => now);
      await scrollToEnd(tester);
      expect(find.text('Edit arti dan bacaan'), findsOneWidget);

      // 落ちる|おちる: kata JMdict ber-kanji dengan meaning_en terpanjang (±1.700 karakter)
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, db, clock: () => now);
      await tester.tap(find.text('辞'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '落ちる');
      await settle(tester);
      await tester.tap(find.descendant(of: find.byType(VocabTile), matching: find.text('落ちる')).first);
      await settle(tester);
      // artinya lebih tinggi dari beberapa layar: gulir sampai tombol terakhir terbangun
      await tester.scrollUntilVisible(find.text('Edit arti dan bacaan'), 500, scrollable: find.byType(Scrollable).last);
      expect(find.text('Edit arti dan bacaan'), findsOneWidget);
    });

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
      expect(find.text('Kartu baru per hari'), findsOneWidget);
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
