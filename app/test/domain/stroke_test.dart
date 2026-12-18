import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/stroke_checker.dart';

Stroke line(Pt a, Pt b) => Stroke([Cubic(a, a, b, b)]);

/// Titik sepanjang garis a→b, [n] titik.
List<Pt> drawLine(Pt a, Pt b, {int n = 12}) =>
    [for (var i = 0; i < n; i++) Pt(a.x + (b.x - a.x) * i / (n - 1), a.y + (b.y - a.y) * i / (n - 1))];

void main() {
  final ju = [line(const Pt(12, 51), const Pt(97, 46)), line(const Pt(52, 12), const Pt(54, 99))];

  group('Stroke.parse', () {
    test('M lalu C absolut', () {
      final s = Stroke.parse('M10,10 C10,20 10,30 10,40');
      expect(s.segments, hasLength(1));
      expect(s.start, const Pt(10, 10));
      expect(s.end, const Pt(10, 40));
    });

    test('beberapa segmen, angka negatif dan desimal', () {
      final s = Stroke.parse('M1.5,0.5 C1.5,0.5 1.83,-0.5 2.5,0.5 C3,1 4,1 5,2');
      expect(s.segments, hasLength(2));
      expect(s.segments[0].c2, const Pt(1.83, -0.5));
      expect(s.end, const Pt(5, 2));
    });

    for (final bad in ['M1,1 L2,2', 'M1,1', 'M1,1 C1,1 2,2', '']) {
      test('menolak "$bad"', () => expect(() => Stroke.parse(bad), throwsFormatException));
    }

    test('polyline mulai di awal dan berakhir di ujung goresan', () {
      final p = Stroke.parse('M0,0 C0,10 10,10 10,0').polyline(perSegment: 8);
      expect(p.first, const Pt(0, 0));
      expect(p.last, const Pt(10, 0));
      expect(p, hasLength(9));
    });
  });

  test('resample: titik berjarak sama sepanjang lintasan', () {
    final r = resample([const Pt(0, 0), const Pt(10, 0), const Pt(30, 0)], 4);
    expect([for (final p in r) p.x], [0, 10, 20, 30].map((x) => closeTo(x, 1e-9)).toList());
    expect(pathLength([const Pt(0, 0), const Pt(3, 4)]), 5);
  });

  group('checkStroke pada 十', () {
    test('mendatar kiri ke kanan diterima', () {
      expect(checkStroke(drawLine(const Pt(12, 51), const Pt(97, 46)), ju, 0), isA<StrokeAccepted>());
    });

    test('mendatar kanan ke kiri: arah terbalik', () {
      expect(checkStroke(drawLine(const Pt(97, 46), const Pt(12, 51)), ju, 0), isA<StrokeReversed>());
    });

    test('tegak dulu: urutan salah, itu goresan indeks 1', () {
      final v = checkStroke(drawLine(const Pt(52, 12), const Pt(54, 99)), ju, 0);
      expect(v, isA<StrokeWrongOrder>().having((w) => w.actual, 'actual', 1));
    });

    test('diagonal: tidak mirip', () {
      expect(checkStroke(drawLine(const Pt(12, 12), const Pt(97, 99)), ju, 0), isA<StrokeMismatch>());
    });

    test('satu titik atau tanpa gerak diabaikan', () {
      expect(checkStroke([const Pt(50, 50)], ju, 0), isA<StrokeIgnored>());
      expect(checkStroke([const Pt(50, 50), const Pt(50.2, 50)], ju, 0), isA<StrokeIgnored>());
    });

    test('goresan yang sudah ditulis tidak dibandingkan lagi', () {
      // Mendatar saat yang diharapkan goresan 2: bukan "urutan salah" ke goresan 1.
      expect(checkStroke(drawLine(const Pt(12, 51), const Pt(97, 46)), ju, 1), isA<StrokeMismatch>());
    });
  });

  test('getaran jari dan jarak titik tidak rata tetap diterima', () {
    final rnd = Random(7);
    final pts = <Pt>[];
    var x = 12.0;
    while (x < 97) {
      pts.add(Pt(x, 51 - (x - 12) * 5 / 85 + (rnd.nextDouble() * 3 - 1.5)));
      x += rnd.nextDouble() * (x < 50 ? 0.3 : 2.5);
    }
    pts.add(const Pt(97, 46));
    expect(pts.length, greaterThan(150));
    expect(checkStroke(pts, ju, 0), isA<StrokeAccepted>());
  });

  group('goresan sejajar berdekatan', () {
    final three = [for (final y in [30.0, 36.0, 42.0]) line(Pt(20, y), Pt(90, y))];

    test('lebih dekat ke goresan berikutnya tapi selisih < 3: tetap diterima', () {
      expect(checkStroke(drawLine(const Pt(20, 39.5), const Pt(90, 39.5)), three, 1), isA<StrokeAccepted>());
    });

    test('tepat di goresan berikutnya: urutan salah', () {
      final v = checkStroke(drawLine(const Pt(20, 42), const Pt(90, 42)), three, 1);
      expect(v, isA<StrokeWrongOrder>().having((w) => w.actual, 'actual', 2));
    });
  });

  test('lengkung kait yang awal dan akhirnya berdekatan: arah terbalik terdeteksi', () {
    const hook = Cubic(Pt(20, 20), Pt(90, 20), Pt(90, 90), Pt(25, 30));
    final ref = [Stroke(const [hook])];
    final forward = ref.first.polyline();
    expect(checkStroke(forward, ref, 0), isA<StrokeAccepted>());
    expect(checkStroke(forward.reversed.toList(), ref, 0), isA<StrokeReversed>());
  });
}
