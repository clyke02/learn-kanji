import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/presentation/writing/widgets/stroke_painter.dart';

Stroke line(Pt a, Pt b) => Stroke([Cubic(a, a, b, b)]);

void main() {
  const gap = 5.45; // 5% sisi kotak 109

  test('goresan tunggal: nomor di belakang titik awal', () {
    final p = numberPositions([line(const Pt(20, 50), const Pt(90, 50))], gap);
    expect(p.single.x, closeTo(20 - gap, 0.01));
    expect(p.single.y, closeTo(50, 0.01));
  });

  test('dua goresan dari titik yang sama (sapuan 木): nomor tidak bertumpuk dan tidak di atas tinta', () {
    final strokes = [
      line(const Pt(54, 15), const Pt(54, 95)), // tegak
      line(const Pt(54, 40), const Pt(20, 80)), // sapuan kiri, mulai di atas goresan tegak
      line(const Pt(54, 40), const Pt(90, 80)), // sapuan kanan, titik awal sama
    ];
    final p = numberPositions(strokes, gap);
    expect(p[1].distanceTo(p[2]), greaterThanOrEqualTo(gap));
    final ink = [for (final s in strokes) ...s.polyline(perSegment: 8)];
    for (final n in p.skip(1)) {
      expect(ink.every((q) => q.distanceTo(n) >= gap * 0.6), isTrue, reason: '$n');
    }
  });

  test('nomor tetap di dalam kotak', () {
    final p = numberPositions([line(const Pt(1, 1), const Pt(60, 60))], gap);
    expect(p.single.x, inInclusiveRange(gap / 2, 109 - gap / 2));
    expect(p.single.y, inInclusiveRange(gap / 2, 109 - gap / 2));
  });
}
