import '../../domain/entities/entities.dart';
import '../../domain/services/srs.dart';

/// "belum dipelajari", "dikuasai", atau "sedang dipelajari · berikutnya 3 h".
String cardStatusText(CardState? card, DateTime now) {
  if (card == null) return 'belum dipelajari';
  if (Srs.isMastered(card)) return 'dikuasai';
  final left = card.card.due.difference(now.toUtc());
  return left <= Duration.zero ? 'sedang dipelajari · jatuh tempo' : 'sedang dipelajari · berikutnya ${formatInterval(left)}';
}

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
