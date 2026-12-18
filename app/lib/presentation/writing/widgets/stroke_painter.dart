import 'dart:math' show sqrt;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/entities.dart';

/// Path Flutter untuk satu goresan, diskalakan dari satuan KanjiVG ke piksel.
Path strokePath(Stroke s, double scale) {
  final p = Path()..moveTo(s.start.x * scale, s.start.y * scale);
  for (final c in s.segments) {
    p.cubicTo(c.c1.x * scale, c.c1.y * scale, c.c2.x * scale, c.c2.y * scale, c.p3.x * scale, c.p3.y * scale);
  }
  return p;
}

/// Posisi nomor goresan (satuan KanjiVG). Di belakang titik awal; kalau menabrak nomor lain,
/// atau tinta, coba serong kiri/kanan lalu lebih jauh. Selalu dijepit ke dalam kotak.
List<Pt> numberPositions(List<Stroke> strokes, double gap) {
  final ink = [for (final s in strokes) ...s.polyline(perSegment: 8)];
  final placed = <Pt>[];
  for (final s in strokes) {
    final first = s.segments.first;
    final toward = first.c1 == first.p0 ? first.p3 : first.c1;
    var (dx, dy) = (toward.x - s.start.x, toward.y - s.start.y);
    final len = sqrt(dx * dx + dy * dy);
    (dx, dy) = len == 0 ? (0.0, 1.0) : (dx / len, dy / len);
    double clamp(double v) => v.clamp(gap / 2, 109 - gap / 2);
    Pt at(double back, double side) =>
        Pt(clamp(s.start.x - (dx * back + dy * side) * gap), clamp(s.start.y - (dy * back - dx * side) * gap));
    final candidates = [
      for (final k in [1.0, 1.8, 2.6]) ...[at(k, 0), at(k * 0.7, k * 0.7), at(k * 0.7, -k * 0.7)],
    ];
    bool free(Pt p) => placed.every((q) => q.distanceTo(p) >= gap) && ink.every((q) => q.distanceTo(p) >= gap * 0.6);
    placed.add(candidates.firstWhere(free, orElse: () => candidates.first));
  }
  return placed;
}

/// Isi kotak latihan: bayangan, goresan yang sudah benar atau animasi, petunjuk, dan goresan yang sedang ditulis.
class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.strokes,
    required this.ink,
    required this.accent,
    required this.numberStyle,
    this.shadow,
    this.done = 0,
    this.progress,
    this.hint,
    this.live = const [],
    this.numbers = const [],
  });

  final List<Stroke> strokes;
  final Color ink, accent;

  /// Gaya nomor goresan (font tema; TextPainter tidak mewarisinya sendiri).
  final TextStyle numberStyle;

  /// Warna bayangan seluruh kanji (jiplak/samar), null = tanpa bayangan.
  final Color? shadow;

  /// Jumlah goresan yang sudah benar.
  final int done;

  /// Animasi: bagian tiap goresan yang sudah tergambar (0–1). Null = bukan animasi.
  final List<double>? progress;
  final int? hint;
  final List<Pt> live;

  /// Posisi nomor goresan dari [numberPositions], hanya dipakai saat animasi.
  final List<Pt> numbers;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 109;
    Paint pen(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.032
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final paths = [for (final s in strokes) strokePath(s, scale)];
    if (shadow != null) {
      for (final p in paths) {
        canvas.drawPath(p, pen(shadow!));
      }
    }
    if (hint != null) {
      canvas.drawPath(paths[hint!], pen(ink.withValues(alpha: 0.3)));
      final s = strokes[hint!].start;
      canvas.drawCircle(Offset(s.x * scale, s.y * scale), size.width * 0.03, Paint()..color = accent);
    }
    final prog = progress;
    if (prog == null) {
      for (final p in paths.take(done)) {
        canvas.drawPath(p, pen(ink));
      }
    } else {
      for (var i = 0; i < paths.length; i++) {
        if (prog[i] <= 0) continue;
        for (final PathMetric m in paths[i].computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * prog[i]), pen(ink));
        }
        if (i < numbers.length) _number(canvas, numbers[i], i + 1, scale);
      }
    }
    if (live.length > 1) {
      final p = Path()..moveTo(live.first.x * scale, live.first.y * scale);
      for (final q in live.skip(1)) {
        p.lineTo(q.x * scale, q.y * scale);
      }
      canvas.drawPath(p, pen(ink));
    }
  }

  void _number(Canvas canvas, Pt at, int n, double scale) {
    final tp = TextPainter(
      text: TextSpan(text: '$n', style: numberStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(at.x * scale - tp.width / 2, at.y * scale - tp.height / 2));
  }

  @override
  bool shouldRepaint(StrokePainter old) => true;
}
