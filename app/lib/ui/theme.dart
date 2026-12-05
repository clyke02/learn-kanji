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

const kanjiFont = 'NotoSerifJP';
const handFont = 'KleeOne';

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? KanjiColors.dark : KanjiColors.light;
  final scheme = ColorScheme(
    brightness: b,
    primary: c.ink,
    onPrimary: c.background,
    secondary: c.muted,
    onSecondary: c.background,
    error: c.shu,
    onError: c.background,
    surface: c.background,
    onSurface: c.ink,
    onSurfaceVariant: c.muted,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surface,
    surfaceContainerHighest: c.surface,
    outline: c.border,
    outlineVariant: c.line,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Literata',
    fontFamilyFallback: const [kanjiFont],
    scaffoldBackgroundColor: c.background,
    dividerColor: c.line,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [c],
  );
  final border = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.background,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      indicatorShape: UnderlineInputBorder(borderSide: BorderSide(color: c.shu, width: 2)),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Literata',
          fontSize: 12,
          color: s.contains(WidgetState.selected) ? c.ink : c.muted,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.ink,
        foregroundColor: c.background,
        disabledBackgroundColor: c.line,
        disabledForegroundColor: c.muted,
        minimumSize: const Size(48, 52),
        shape: border,
        textStyle: const TextStyle(fontFamily: 'Literata', fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        side: BorderSide(color: c.border),
        minimumSize: const Size(48, 48),
        shape: border,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.ink, minimumSize: const Size(48, 48)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderSide: BorderSide(color: c.border)),
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: c.border)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: c.ink, width: 2)),
      labelStyle: TextStyle(color: c.muted),
      hintStyle: TextStyle(color: c.muted),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.ink, linearTrackColor: c.line),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.background : c.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.line),
      trackOutlineColor: WidgetStatePropertyAll(c.border),
    ),
    dialogTheme: DialogThemeData(backgroundColor: c.surface, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(backgroundColor: c.ink, contentTextStyle: TextStyle(color: c.background)),
  );
}

extension KanjiColorsX on BuildContext {
  KanjiColors get kc => Theme.of(this).extension<KanjiColors>()!;
}
