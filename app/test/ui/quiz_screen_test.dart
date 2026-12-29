import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/presentation/quiz/quiz_screen.dart';
import 'package:kanji_app/presentation/quiz/widgets/quiz_question_view.dart';
import 'package:kanji_app/presentation/session/widgets/choice_option.dart';
import 'package:kanji_app/presentation/shared/widgets/example_sentences.dart';
import 'package:kanji_app/presentation/shared/widgets/furigana_text.dart';

import '../support/exam_seed.dart';
import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester, {bool seed = true}) async {
    if (seed) await tester.runAsync(() => seedN5(db, DriftUserRepository(db)));
    await pumpScreen(tester, db, const QuizScreen());
  }

  QuizQuestionView view(WidgetTester tester) => tester.widget<QuizQuestionView>(find.byType(QuizQuestionView));

  /// Jawab soal yang tampil: benar kalau [right], kalau tidak opsi sesudah jawaban benar.
  Future<void> answer(WidgetTester tester, {required bool right}) async {
    final q = view(tester).question;
    final i = right ? q.correct : (q.correct + 1) % q.options.length;
    final option = find.widgetWithText(ChoiceOption, q.options[i]);
    await tester.ensureVisible(option);
    await tester.tap(option);
    await settle(tester);
  }

  Future<void> next(WidgetTester tester) async {
    final b = find.text('Lanjut').evaluate().isEmpty ? find.text('Lihat hasil') : find.text('Lanjut');
    await tester.tap(b);
    await settle(tester);
  }

  testWidgets('soal: kalimat dengan ＿＿, terjemahan, 4 opsi', (tester) async {
    await open(tester);
    final q = view(tester).question, s = q.item.sentence;
    expect(find.text('Latihan'), findsOneWidget);
    final f = tester.widget<FuriganaText>(find.byType(FuriganaText));
    expect((f.ja, f.start, f.length, f.blank), (s.ja, s.start, s.length, true));
    expect(find.text(q.item.sentence.translation), findsOneWidget);
    expect(find.byType(ChoiceOption), findsNWidgets(4));
    expect(find.byType(ExampleSentences), findsNothing);
  });

  testWidgets('jawab benar: ditandai, kalimat utuh tampil, lalu Lanjut', (tester) async {
    await open(tester);
    final first = view(tester).question;
    await answer(tester, right: true);
    expect(find.text('Jawaban benar'), findsOneWidget);
    expect(find.byType(ExampleSentences), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FuriganaText && w.blank), findsNothing);
    await next(tester);
    expect(view(tester).question, isNot(same(first)));
    expect(find.text('Jawaban benar'), findsNothing);
  });

  testWidgets('semua benar: skor penuh, Main lagi mulai dari soal pertama', (tester) async {
    await open(tester);
    var n = 0;
    while (find.byType(QuizQuestionView).evaluate().isNotEmpty) {
      await answer(tester, right: true);
      await next(tester);
      n++;
    }
    expect(n, inInclusiveRange(1, 10));
    expect(find.text('$n / $n benar'), findsOneWidget);
    expect(find.text('Jawaban salah'), findsNothing);
    await tester.tap(find.text('Main lagi'));
    await settle(tester);
    expect(find.byType(QuizQuestionView), findsOneWidget);
    expect(find.text('Jawaban benar'), findsNothing);
  });

  testWidgets('jawaban salah masuk daftar dengan pilihanmu', (tester) async {
    await open(tester);
    final q = view(tester).question;
    await answer(tester, right: false);
    expect(find.text('Pilihanmu'), findsOneWidget);
    while (find.byType(QuizQuestionView).evaluate().isNotEmpty) {
      if (find.text('Jawaban benar').evaluate().isEmpty) await answer(tester, right: true);
      await next(tester);
    }
    expect(find.text('Jawaban salah'), findsOneWidget);
    expect(find.textContaining('${q.item.written}  ${q.item.reading}', findRichText: true), findsWidgets);
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    expect(find.text('buka'), findsOneWidget);
  });

  testWidgets('tanpa kata dipelajari: pesan kosong', (tester) async {
    await open(tester, seed: false);
    expect(find.text('Belum ada kalimat yang semua kanjinya sudah kamu pelajari.'), findsOneWidget);
  });

  testWidgets('back di tengah latihan langsung kembali tanpa dialog', (tester) async {
    await open(tester);
    await answer(tester, right: true);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('buka'), findsOneWidget);
  });
}
