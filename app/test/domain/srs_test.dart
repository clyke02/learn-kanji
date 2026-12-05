import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/srs.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 5, 7);

  test('kartu baru: Lupa 1 m, Ingat 10 m (learning steps)', () {
    final s = Srs(fuzz: false);
    final c = s.newCard('kanji:休', t0);
    expect(c.cardId, 'kanji:休');
    expect(c.card.state, fsrs.State.learning);
    final p = s.preview(c, t0);
    expect(p[Grade.lupa], const Duration(minutes: 1));
    expect(p[Grade.ingat], const Duration(minutes: 10));
    expect(p[Grade.mudah]!.inDays, greaterThanOrEqualTo(1));
  });

  test('review memakai tanggal UTC dan mempertahankan introducedAt', () {
    final s = Srs(fuzz: false);
    final c = s.newCard('kanji:休', t0);
    final r = s.review(c, Grade.ingat, t0.toLocal(), durationMs: 3000);
    expect(r.card.card.due, t0.add(const Duration(minutes: 10)));
    expect(r.card.introducedAt, c.introducedAt);
    expect(r.log.rating, fsrs.Rating.good);
  });

  test('dikuasai setelah stabilitas >= 21', () {
    final s = Srs(fuzz: false);
    var c = s.newCard('kanji:休', t0);
    expect(Srs.isMastered(c), isFalse);
    var now = t0;
    for (var i = 0; i < 6 && !Srs.isMastered(c); i++) {
      c = s.review(c, Grade.mudah, now).card;
      now = c.card.due;
    }
    expect(c.card.stability, greaterThanOrEqualTo(21));
    expect(Srs.isMastered(c), isTrue);
  });

  test('formatInterval', () {
    expect(formatInterval(const Duration(minutes: 10)), '10 m');
    expect(formatInterval(const Duration(seconds: 20)), '1 m');
    expect(formatInterval(const Duration(hours: 5)), '5 j');
    expect(formatInterval(const Duration(days: 3)), '3 h');
    expect(formatInterval(const Duration(days: 45)), '1 bln');
    expect(formatInterval(const Duration(days: 800)), '2 th');
  });
}
