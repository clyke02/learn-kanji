import 'dart:math';

/// Titik dalam satuan kotak KanjiVG (0–109).
typedef Pt = Point<double>;

/// Satu segmen kubik Bézier.
class Cubic {
  const Cubic(this.p0, this.c1, this.c2, this.p3);

  final Pt p0, c1, c2, p3;

  Pt at(double t) {
    final u = 1 - t;
    final a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t;
    return Pt(a * p0.x + b * c1.x + c * c2.x + d * p3.x, a * p0.y + b * c1.y + c * c2.y + d * p3.y);
  }
}

/// Satu goresan acuan KanjiVG.
class Stroke {
  const Stroke(this.segments);

  /// Format dari pipeline: `M x,y C x1,y1 x2,y2 x,y …` (absolut).
  factory Stroke.parse(String path) {
    final t = path.trim().split(' ');
    if (t.length < 4 || !t.first.startsWith('M') || (t.length - 1) % 3 != 0) {
      throw FormatException('Path goresan tidak dikenal', path);
    }
    Pt pt(String s) {
      final xy = s.split(',');
      if (xy.length != 2) throw FormatException('Titik tidak dikenal', path);
      return Pt(double.parse(xy[0]), double.parse(xy[1]));
    }

    var cur = pt(t.first.substring(1));
    final segs = <Cubic>[];
    for (var i = 1; i < t.length; i += 3) {
      if (!t[i].startsWith('C')) throw FormatException('Hanya M dan C yang didukung', path);
      final s = Cubic(cur, pt(t[i].substring(1)), pt(t[i + 1]), pt(t[i + 2]));
      segs.add(s);
      cur = s.p3;
    }
    return Stroke(segs);
  }

  final List<Cubic> segments;

  Pt get start => segments.first.p0;
  Pt get end => segments.last.p3;

  /// Titik rapat sepanjang goresan, [perSegment] potongan per segmen.
  List<Pt> polyline({int perSegment = 16}) => [
        start,
        for (final s in segments)
          for (var i = 1; i <= perSegment; i++) s.at(i / perSegment),
      ];
}

double pathLength(List<Pt> line) {
  var len = 0.0;
  for (var i = 1; i < line.length; i++) {
    len += line[i].distanceTo(line[i - 1]);
  }
  return len;
}

/// [n] titik berjarak sama sepanjang lintasan [line] (n ≥ 2).
List<Pt> resample(List<Pt> line, int n) {
  final total = pathLength(line);
  if (total == 0) return List.filled(n, line.first);
  final out = <Pt>[line.first];
  var i = 1;
  var walked = 0.0; // panjang sampai line[i - 1]
  for (var k = 1; k < n - 1; k++) {
    final target = total * k / (n - 1);
    while (walked + line[i].distanceTo(line[i - 1]) < target) {
      walked += line[i].distanceTo(line[i - 1]);
      i++;
    }
    final seg = line[i].distanceTo(line[i - 1]);
    final f = seg == 0 ? 0.0 : (target - walked) / seg;
    out.add(Pt(line[i - 1].x + (line[i].x - line[i - 1].x) * f, line[i - 1].y + (line[i].y - line[i - 1].y) * f));
  }
  out.add(line.last);
  return out;
}
