import 'package:fsrs/fsrs.dart' as fsrs;

/// Status FSRS satu kartu kanji. `cardId` berbentuk `kanji:<karakter>`.
class CardState {
  const CardState({required this.cardId, required this.card, required this.introducedAt});

  final String cardId;
  final fsrs.Card card;
  final DateTime introducedAt;

  String get literal => cardId.substring(cardId.indexOf(':') + 1);

  static String idFor(String literal) => 'kanji:$literal';
}
