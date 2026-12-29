import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/core/theme/theme.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/presentation/shared/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

const _ja = '学校を休んだ。';
const List<Ruby> _ruby = [
  (start: 0, length: 1, text: 'がっ'),
  (start: 1, length: 1, text: 'こう'),
  (start: 3, length: 1, text: 'やす'),
];

Future<void> _pump(WidgetTester tester, Widget w) => tester.pumpWidget(
  MaterialApp(
    theme: buildTheme(Brightness.light),
    home: Scaffold(body: Center(child: w)),
  ),
);

void main() {
  testWidgets('kana kecil tepat di atas kanjinya', (tester) async {
    await _pump(tester, const FuriganaText(ja: _ja, ruby: _ruby, style: TextStyle(fontSize: 20)));
    for (final (rt, base) in [('がっ', '学'), ('こう', '校'), ('やす', '休')]) {
      final top = tester.getRect(find.text(rt)), bottom = tester.getRect(find.text(base));
      expect(top.bottom, lessThanOrEqualTo(bottom.top + 1), reason: '$rt di atas $base');
      expect((top.center.dx - bottom.center.dx).abs(), lessThan(1), reason: '$rt sejajar $base');
      expect(tester.widget<Text>(find.text(rt)).style!.fontSize, 10);
    }
    expect(find.textContaining('んだ。', findRichText: true), findsOneWidget);
  });

  testWidgets('kata dikosongkan: ＿＿ tanpa furigana di situ, furigana lain tetap', (tester) async {
    await _pump(
      tester,
      const FuriganaText(ja: _ja, ruby: _ruby, style: TextStyle(fontSize: 20), start: 3, length: 3, blank: true),
    );
    expect(find.text('やす'), findsNothing);
    expect(find.text('休'), findsNothing);
    expect(find.text('がっ'), findsOneWidget);
    expect(find.textContaining('＿＿', findRichText: true), findsOneWidget);
    expect(find.textContaining('んだ', findRichText: true), findsNothing);
  });

  testWidgets('kata ditebalkan, termasuk kanji berfurigana di dalamnya', (tester) async {
    await _pump(tester, const FuriganaText(ja: _ja, ruby: _ruby, style: TextStyle(fontSize: 20), start: 3, length: 3));
    expect(tester.widget<Text>(find.text('休')).style!.fontWeight, FontWeight.w600);
    expect(tester.widget<Text>(find.text('学')).style!.fontWeight, isNot(FontWeight.w600));
  });

  testWidgets('tanpa furigana: satu teks biasa', (tester) async {
    await _pump(tester, const FuriganaText(ja: _ja, style: TextStyle(fontSize: 20)));
    expect(find.text(_ja, findRichText: true), findsOneWidget);
  });
}
