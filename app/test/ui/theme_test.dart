import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/core/theme/theme.dart';

void main() {
  test('semua pasangan teks lolos WCAG AA di terang dan gelap', () {
    for (final c in [KanjiColors.light, KanjiColors.dark]) {
      expect(contrastRatio(c.ink, c.background), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.muted, c.background), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.muted, c.surface), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.shu, c.background), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.background, c.ink), greaterThanOrEqualTo(4.5)); // teks di tombol utama
    }
  });

  test('contrastRatio hitam di atas putih = 21', () {
    expect(contrastRatio(Colors.black, Colors.white), closeTo(21, 0.01));
  });

  test('buildTheme memasang KanjiColors dan font Literata', () {
    final t = buildTheme(Brightness.dark);
    expect(t.extension<KanjiColors>(), KanjiColors.dark);
    expect(t.textTheme.bodyMedium!.fontFamily, 'Literata');
  });
}
