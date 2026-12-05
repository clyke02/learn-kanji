import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'colors.dart';

/// Gaya teks yang dipakai berulang, diambil dari token warna tema aktif.
extension KanjiThemeX on BuildContext {
  KanjiColors get kc => Theme.of(this).extension<KanjiColors>()!;

  TextStyle get titleStyle => TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: kc.ink);
  TextStyle get labelStyle => TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kc.ink);
  TextStyle get bodyStyle => TextStyle(fontSize: 16, color: kc.ink);
  TextStyle get mutedStyle => TextStyle(fontSize: 15, color: kc.muted);
  TextStyle get captionStyle => TextStyle(fontSize: 13, color: kc.muted);
  TextStyle get smallStyle => TextStyle(fontSize: 12, color: kc.muted);

  /// Teks kanji/kana dengan Noto Serif JP.
  TextStyle kanjiStyle(double size, {Color? color, String family = kanjiFont}) =>
      TextStyle(fontFamily: family, fontWeight: FontWeight.w600, fontSize: size, height: 1.1, color: color ?? kc.ink);
}
