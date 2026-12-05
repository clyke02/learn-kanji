import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Token warna "kertas dan tinta" (spec bagian 10).
@immutable
class KanjiColors extends ThemeExtension<KanjiColors> {
  const KanjiColors({
    required this.background,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.border,
    required this.shu,
    required this.genko,
    required this.genkoGuide,
  });

  final Color background, surface, ink, muted, line, border, shu, genko, genkoGuide;

  static const light = KanjiColors(
    background: Color(0xFFF4EFE4),
    surface: Color(0xFFFAF6EE),
    ink: Color(0xFF1E1B16),
    muted: Color(0xFF5C554A),
    line: Color(0xFFE2DACA),
    border: Color(0xFFBFB4A0),
    shu: Color(0xFFA8321F),
    genko: Color(0xFFC4877A),
    genkoGuide: Color(0xFFDDB2A8),
  );

  static const dark = KanjiColors(
    background: Color(0xFF1A1814),
    surface: Color(0xFF24211C),
    ink: Color(0xFFEDE6D8),
    muted: Color(0xFFB3AA99),
    line: Color(0xFF38332B),
    border: Color(0xFF5A5246),
    shu: Color(0xFFE0705A),
    genko: Color(0xFF9A5E52),
    genkoGuide: Color(0xFF5E423C),
  );

  @override
  KanjiColors copyWith() => this;

  @override
  KanjiColors lerp(KanjiColors? other, double t) => t < 0.5 || other == null ? this : other;
}

double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

/// Rasio kontras WCAG 2.x antara dua warna.
double contrastRatio(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
