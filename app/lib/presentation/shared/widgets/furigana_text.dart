import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Kalimat Jepang dengan furigana (kana setengah ukuran) di atas kelompok [ruby]. Kata `ja[start, start + length)`
/// ditebalkan, atau kalau [blank] diganti `＿＿` tanpa furigana supaya bacaannya tidak membocorkan jawaban.
class FuriganaText extends StatelessWidget {
  const FuriganaText({
    super.key,
    required this.ja,
    required this.style,
    this.ruby = const [],
    this.start = 0,
    this.length = 0,
    this.blank = false,
  });

  final String ja;
  final TextStyle style;
  final List<Ruby> ruby;
  final int start, length;
  final bool blank;

  int get _end => start + length;
  bool _inWord(int a, int z) => length > 0 && a < _end && z > start;

  @override
  Widget build(BuildContext context) {
    final bold = style.copyWith(fontWeight: FontWeight.w600);
    final rubyStyle = TextStyle(fontSize: (style.fontSize ?? 14) / 2, height: 1.2, color: context.kc.muted);
    final spans = <InlineSpan>[];

    // Teks biasa [a, z), dipotong di batas kata.
    void plain(int a, int z) {
      for (final (x, y) in [(a, start.clamp(a, z)), (start.clamp(a, z), _end.clamp(a, z)), (_end.clamp(a, z), z)]) {
        if (x >= y) continue;
        if (!_inWord(x, y)) {
          spans.add(TextSpan(text: ja.substring(x, y)));
        } else if (!blank) {
          spans.add(TextSpan(text: ja.substring(x, y), style: bold));
        } else if (x == start) {
          spans.add(const TextSpan(text: '＿＿'));
        }
      }
    }

    var i = 0;
    for (final g in ruby) {
      final z = g.start + g.length;
      if (g.start < i || (blank && _inWord(g.start, z))) continue; // bagian kosong: teksnya diurus plain()
      plain(i, g.start);
      spans.add(
        WidgetSpan(
          // bawah kotak sejajar bawah baris, jadi kanji di dalamnya segaris dengan teks di sekitarnya
          alignment: PlaceholderAlignment.bottom,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: Text(g.text, style: rubyStyle)),
              Text(ja.substring(g.start, z), style: _inWord(g.start, z) ? bold : style),
            ],
          ),
        ),
      );
      i = z;
    }
    plain(i, ja.length);
    return Text.rich(TextSpan(children: spans), style: style);
  }
}
