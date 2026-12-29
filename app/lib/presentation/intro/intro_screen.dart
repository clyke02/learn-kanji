import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/genko_box.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../writing/widgets/stroke_painter.dart';

/// Lama intro: goresan 字 lalu nama app.
const introDuration = Duration(milliseconds: 1600);
const _strokesEnd = 0.7; // bagian waktu untuk menggores; sisanya nama app muncul dan diam sejenak

/// Layar pembuka setelah splash bawaan Android: 字 ditulis goresan demi goresan di kotak genkō, lalu
/// "Belajar Kanji". Ketuk untuk lewati. Langsung selesai kalau animasi dimatikan atau goresan tidak ada.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: introDuration);
  List<Stroke> _strokes = const [];
  List<(double, double)> _spans = const []; // awal dan akhir tiap goresan (0–1 dari waktu menggores)
  var _done = false;

  @override
  void initState() {
    super.initState();
    _anim.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _load();
  }

  Future<void> _load() async {
    try {
      _strokes = [for (final p in await Get.find<ContentRepository>().strokePaths('字')) Stroke.parse(p)];
    } catch (_) {
      _strokes = const [];
    }
    if (!mounted) return;
    if (_strokes.isEmpty || MediaQuery.disableAnimationsOf(context)) return _finish();
    // Panjang tiap goresan + jeda tetap, dibagi rata ke waktu menggores.
    final lengths = [for (final s in _strokes) pathLength(s.polyline()) + 30];
    final total = lengths.reduce((a, b) => a + b);
    var t = 0.0;
    setState(() => _spans = [for (final l in lengths) (t / total, (t += l) / total)]);
    _anim.forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Center(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) {
              final t = _anim.value / _strokesEnd;
              return Column(mainAxisSize: MainAxisSize.min, children: [
                Stack(children: [
                  const GenkoBox('', size: 160),
                  CustomPaint(
                    size: const Size.square(160),
                    painter: StrokePainter(
                      strokes: _strokes,
                      ink: c.ink,
                      accent: c.shu,
                      numberStyle: const TextStyle(),
                      progress: [for (final (a, b) in _spans) ((t - a) / (b - a)).clamp(0.0, 1.0)],
                    ),
                  ),
                ]),
                const SizedBox(height: 24),
                Opacity(
                  opacity: ((_anim.value - _strokesEnd) / 0.15).clamp(0.0, 1.0),
                  child: Text('Belajar Kanji', style: context.titleStyle),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}
