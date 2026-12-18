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

/// Isi kotak latihan: bayangan, goresan yang sudah benar atau animasi, petunjuk, dan goresan yang sedang ditulis.
class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.strokes,
    required this.ink,
    required this.accent,
    required this.numberColor,
    this.shadow,
    this.done = 0,
    this.progress,
    this.hint,
    this.live = const [],
  });

  final List<Stroke> strokes;
  final Color ink, accent, numberColor;

  /// Warna bayangan seluruh kanji (jiplak/samar), null = tanpa bayangan.
  final Color? shadow;

  /// Jumlah goresan yang sudah benar.
  final int done;

  /// Animasi: bagian tiap goresan yang sudah tergambar (0–1). Null = bukan animasi.
  final List<double>? progress;
  final int? hint;
  final List<Pt> live;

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
        _number(canvas, strokes[i], i + 1, scale, size.width * 0.075);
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

  /// Nomor goresan sedikit di belakang titik awal, berlawanan arah awal goresan.
  void _number(Canvas canvas, Stroke s, int n, double scale, double gap) {
    final first = s.segments.first;
    final toward = first.c1 == first.p0 ? first.p3 : first.c1;
    final dir = Offset(toward.x - s.start.x, toward.y - s.start.y);
    final unit = dir.distance == 0 ? const Offset(0, 1) : dir / dir.distance;
    final tp = TextPainter(
      text: TextSpan(text: '$n', style: TextStyle(fontSize: gap * 0.9, color: numberColor)),
      textDirection: TextDirection.ltr,
    )..layout();
    final at = Offset(s.start.x * scale, s.start.y * scale) - unit * gap;
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(StrokePainter old) => true;
}
