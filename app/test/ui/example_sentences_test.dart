import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/core/theme/theme.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/presentation/shared/widgets/example_sentences.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('kalimat tanpa romaji: hanya kalimat dan terjemahan', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: const Scaffold(
        body: ExampleSentences([ExampleSentence(ja: '本だ。', translation: 'Buku.', start: 0, length: 1)]),
      ),
    ));
    expect(find.byType(RichText), findsNWidgets(3)); // judul, kalimat, terjemahan
  });
}
