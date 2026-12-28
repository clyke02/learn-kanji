import 'package:material_ui/material_ui.dart';

import 'colors.dart';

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
      // Bawaan M3 memakai onSecondaryContainer (= warna latar di skema ini), jadi kanji tab terpilih hilang.
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.ink : c.muted),
      ),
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
