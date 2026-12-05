import 'package:fsrs/fsrs.dart' as fsrs;

import '../entities/entities.dart';

const masteredStability = 21.0;

/// Pembungkus penjadwal FSRS dengan parameter dari spec (retensi 0,9; langkah 1m/10m; relearning 10m).
class Srs {
  Srs({bool fuzz = true}) : _scheduler = fsrs.Scheduler(desiredRetention: 0.9, enableFuzzing: fuzz);

  final fsrs.Scheduler _scheduler;

  CardState newCard(String cardId, DateTime nowUtc) => CardState(
        cardId: cardId,
        card: fsrs.Card(cardId: cardId.hashCode, due: nowUtc.toUtc()),
        introducedAt: nowUtc.toLocal(),
      );

  ({CardState card, fsrs.ReviewLog log}) review(CardState s, Grade g, DateTime now, {int? durationMs}) {
    final r = _scheduler.reviewCard(s.card, g.toRating(), reviewDateTime: now.toUtc(), reviewDuration: durationMs);
    return (
      card: CardState(cardId: s.cardId, card: r.card, introducedAt: s.introducedAt),
      log: r.reviewLog,
    );
  }

  /// Interval berikutnya untuk tiap penilaian, untuk ditampilkan di bawah tombol.
  Map<Grade, Duration> preview(CardState s, DateTime now) => {
        for (final g in Grade.values) g: review(s, g, now).card.card.due.difference(now.toUtc()),
      };

  static bool isMastered(CardState s) => (s.card.stability ?? 0) >= masteredStability;
}

/// `10 m`, `5 j`, `3 h`, `2 bln`, `1 th`.
String formatInterval(Duration d) {
  if (d < const Duration(hours: 1)) return '${d.inMinutes < 1 ? 1 : d.inMinutes} m';
  if (d < const Duration(days: 1)) return '${d.inHours} j';
  if (d.inDays < 30) return '${d.inDays} h';
  if (d.inDays < 365) return '${d.inDays ~/ 30} bln';
  return '${d.inDays ~/ 365} th';
}
