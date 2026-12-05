import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:fsrs/fsrs.dart' as fsrs;

enum Grade {
  lupa('Lupa'),
  sulit('Sulit'),
  ingat('Ingat'),
  mudah('Mudah');

  const Grade(this.label);
  final String label;

  fsrs.Rating toRating() => switch (this) {
        Grade.lupa => fsrs.Rating.again,
        Grade.sulit => fsrs.Rating.hard,
        Grade.ingat => fsrs.Rating.good,
        Grade.mudah => fsrs.Rating.easy,
      };
}

/// Status FSRS satu kartu kanji. `cardId` berbentuk `kanji:<karakter>`.
class CardState {
  const CardState({required this.cardId, required this.card, required this.introducedAt});

  final String cardId;
  final fsrs.Card card;
  final DateTime introducedAt;

  String get literal => cardId.substring(cardId.indexOf(':') + 1);

  static String idFor(String literal) => 'kanji:$literal';
}

class KanjiNote {
  const KanjiNote({required this.literal, this.mnemonic, this.meaningOverride, this.readingOverride});

  final String literal;
  final String? mnemonic, meaningOverride, readingOverride;

  bool get isEmpty => mnemonic == null && meaningOverride == null && readingOverride == null;
}

class Settings {
  int newPerDay = 15;
  bool romaji = true;
  int brakeLimit = 200;
  ThemeMode themeMode = ThemeMode.system;
  DateTime? lastBackupAt;
}
