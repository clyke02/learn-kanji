import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/presentation/exam/exam_screen.dart';
import 'package:kanji_app/presentation/exam/widgets/exam_question_view.dart';
import 'package:kanji_app/presentation/session/widgets/choice_option.dart';

import '../support/exam_seed.dart';
import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftUserRepository user;
  final now = DateTime(2026, 12, 18, 10);
  setUp(() async {
    db = await openTestDb();
    user = DriftUserRepository(db);
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.runAsync(() => seedN5(db, user));
    await pumpScreen(tester, db, const ExamScreen(5), clock: () => now);
  }

  /// Jawab soal yang tampil: benar kalau [right], kalau tidak opsi sesudah jawaban benar.
  Future<void> answer(WidgetTester tester, {required bool right}) async {
    final q = tester.widget<ExamQuestionView>(find.byType(ExamQuestionView)).question;
    final i = right ? q.correct : (q.correct + 1) % q.options.length;
    final option = find.widgetWithText(ChoiceOption, q.options[i]);
    await tester.ensureVisible(option);
    await tester.tap(option);
    await settle(tester);
  }

  testWidgets('perintah soal N5: もんだい1 untuk bacaan, もんだい2 untuk tulisan', (tester) async {
    await open(tester);
    expect(find.text('Ujian N5'), findsOneWidget);
    expect(find.text('もんだい1'), findsOneWidget);
    expect(find.text('＿＿の ことばは ひらがなで どう かきますか。'), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      await answer(tester, right: true);
    }
    expect(find.text('もんだい2'), findsOneWidget);
    expect(find.text('＿＿の ことばは どう かきますか。'), findsOneWidget);
  });

  testWidgets('semua benar: 合格 dan percobaan tersimpan', (tester) async {
    await open(tester);
    for (var i = 0; i < 20; i++) {
      await answer(tester, right: true);
    }
    expect(find.text('合格'), findsOneWidget);
    expect(find.text('20 / 20 benar (100%)'), findsOneWidget);
    expect(find.text('Jawaban salah'), findsNothing);
    final latest = await tester.runAsync(() => user.latestExams());
    expect(latest![5]!.correct, 20);
  });

  testWidgets('semua salah: 不合格, kartu baru N4 dikunci, daftar jawaban salah', (tester) async {
    await open(tester);
    for (var i = 0; i < 20; i++) {
      await answer(tester, right: false);
    }
    expect(find.text('不合格'), findsOneWidget);
    expect(find.text('0 / 20 benar (0%)'), findsOneWidget);
    expect(
        find.text('Kartu baru N4 dikunci sampai ujian N5 lulus. Ulangi kartu yang salah di sesi, lalu ujian bisa diulang.'),
        findsOneWidget);
    expect(find.text('Jawaban salah'), findsOneWidget);
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    expect(find.text('buka'), findsOneWidget);
  });

  testWidgets('keluar di tengah ujian: konfirmasi, tidak ada yang tersimpan', (tester) async {
    await open(tester);
    final logsBefore = await tester.runAsync(() => db.select(db.reviewLogs).get());
    for (var i = 0; i < 3; i++) {
      await answer(tester, right: false);
    }
    await tester.tap(find.byTooltip('Keluar dari ujian'));
    await settle(tester);
    expect(find.text('Keluar dari ujian?'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await settle(tester);
    expect(find.text('buka'), findsOneWidget);
    expect(await tester.runAsync(() => user.latestExams()), isEmpty);
    expect((await tester.runAsync(() => db.select(db.reviewLogs).get()))!.length, logsBefore!.length);
  });
}
