import 'package:fsrs/fsrs.dart' as fsrs;

/// Jenis kartu, dari awalan ID: `kanji:<karakter>`, `baca:<id kata>`, `tulis:<id kata>`.
enum CardKind { kanji, baca, tulis }

/// Status FSRS satu kartu.
class CardState {
  const CardState({required this.cardId, required this.card, required this.introducedAt});

  final String cardId;
  final fsrs.Card card;
  final DateTime introducedAt;

  CardKind get kind => kindOf(cardId);

  /// Bagian setelah `:` pertama: karakter kanji atau ID kata.
  String get key => keyOf(cardId);

  /// Karakter kanji (untuk kartu `kanji:`).
  String get literal => key;

  static String idFor(String literal) => 'kanji:$literal';

  static String vocabCardId(CardKind kind, String vocabId) => '${kind.name}:$vocabId';

  static CardKind kindOf(String cardId) => CardKind.values.byName(cardId.substring(0, cardId.indexOf(':')));

  static String keyOf(String cardId) => cardId.substring(cardId.indexOf(':') + 1);
}
