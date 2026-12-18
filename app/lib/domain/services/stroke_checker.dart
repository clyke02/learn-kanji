import '../entities/stroke.dart';

/// Toleransi rata-rata jarak titik (satuan KanjiVG, ±15% sisi kotak).
const strokeTolerance = 16.0;

/// Goresan lain harus lebih baik sejauh ini agar dianggap "urutan salah";
/// mencegah goresan sejajar yang berdekatan saling tertukar.
const orderMargin = 3.0;
const samplePoints = 24;

sealed class StrokeVerdict {
  const StrokeVerdict();
}

class StrokeAccepted extends StrokeVerdict {
  const StrokeAccepted();
}

class StrokeReversed extends StrokeVerdict {
  const StrokeReversed();
}

class StrokeWrongOrder extends StrokeVerdict {
  const StrokeWrongOrder(this.actual);

  /// Indeks (0-based) goresan yang sebenarnya digambar.
  final int actual;
}

class StrokeMismatch extends StrokeVerdict {
  const StrokeMismatch();
}

/// Sentuhan tanpa gerak: tidak dinilai.
class StrokeIgnored extends StrokeVerdict {
  const StrokeIgnored();
}

double _score(List<Pt> a, List<Pt> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i].distanceTo(b[i]);
  }
  return sum / a.length;
}

/// Nilai goresan [drawn] terhadap goresan ke-[expected] (0-based) dari [reference].
/// Goresan sebelum [expected] sudah ditulis dan tidak dibandingkan lagi.
StrokeVerdict checkStroke(List<Pt> drawn, List<Stroke> reference, int expected) {
  if (drawn.length < 2 || pathLength(drawn) < 1) return const StrokeIgnored();
  final d = resample(drawn, samplePoints);
  List<Pt> ref(int i) => resample(reference[i].polyline(), samplePoints);
  final own = _score(d, ref(expected));
  var best = expected;
  var bestScore = own;
  for (var i = expected + 1; i < reference.length; i++) {
    final s = _score(d, ref(i));
    if (s < bestScore) (best, bestScore) = (i, s);
  }
  if (best != expected && bestScore <= strokeTolerance && own - bestScore > orderMargin) {
    return StrokeWrongOrder(best);
  }
  if (own <= strokeTolerance) return const StrokeAccepted();
  final back = _score(d.reversed.toList(), ref(expected));
  if (back <= strokeTolerance && back < own) return const StrokeReversed();
  return const StrokeMismatch();
}
