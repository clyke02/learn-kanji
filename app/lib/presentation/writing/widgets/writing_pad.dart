import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/genko_box.dart';
import '../../../domain/entities/entities.dart';
import '../writing_controller.dart';
import 'stroke_painter.dart';

/// Kotak genko tempat menulis. Hanya jari pertama yang dicatat; gestur yang dibatalkan sistem dibuang.
class WritingPad extends StatefulWidget {
  const WritingPad(this.c, {super.key, required this.size});

  final WritingController c;
  final double size;

  @override
  State<WritingPad> createState() => _WritingPadState();
}

class _WritingPadState extends State<WritingPad> with SingleTickerProviderStateMixin {
  static const _gapMs = 150.0;
  late final List<(double, double)> _spans; // awal dan akhir tiap goresan (ms)
  late final List<Pt> _numbers = numberPositions(c.strokes, 109 * 0.05);
  late final AnimationController _anim;
  late final List<Worker> _workers;
  int? _pointer;
  List<Pt> _live = const [];

  WritingController get c => widget.c;

  @override
  void initState() {
    super.initState();
    var t = 0.0;
    _spans = [
      for (final s in c.strokes) (t, t += 250 + 6 * pathLength(s.polyline())),
    ];
    for (var i = 0; i < _spans.length; i++) {
      _spans[i] = (_spans[i].$1 + i * _gapMs, _spans[i].$2 + i * _gapMs);
    }
    _anim = AnimationController(vsync: this, duration: Duration(milliseconds: _spans.last.$2.ceil()));
    _workers = [
      ever(c.replay, (_) => _play()),
      ever(c.mode, (m) => m == WritingMode.urutan ? _play() : _anim.stop()),
    ];
    if (c.mode.value == WritingMode.urutan) _play();
  }

  void _play() => _anim.forward(from: 0);

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    _anim.dispose();
    super.dispose();
  }

  List<double> _progress() {
    final ms = _anim.value * _spans.last.$2;
    return [for (final (a, b) in _spans) ((ms - a) / (b - a)).clamp(0.0, 1.0)];
  }

  Pt _kvg(Offset p) => Pt(p.dx / widget.size * 109, p.dy / widget.size * 109);

  void _down(PointerDownEvent e) {
    if (_pointer != null || c.mode.value == WritingMode.urutan || c.finished) return;
    _pointer = e.pointer;
    setState(() => _live = [_kvg(e.localPosition)]);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer == _pointer) setState(() => _live = [..._live, _kvg(e.localPosition)]);
  }

  void _end(PointerEvent e, {required bool submit}) {
    if (e.pointer != _pointer) return;
    final drawn = _live;
    _pointer = null;
    setState(() => _live = const []);
    if (submit) c.submit(drawn);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kc;
    return Semantics(
      label: 'Kotak menulis ${c.literal}',
      child: Listener(
        key: const Key('writing-pad'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: (e) => _end(e, submit: true),
        onPointerCancel: (e) => _end(e, submit: false),
        child: Stack(children: [
          GenkoBox('', size: widget.size),
          Obx(() {
            // Dibaca di sini, bukan di builder AnimatedBuilder, supaya Obx melacaknya.
            final mode = c.mode.value, done = c.done.value, hint = c.hint;
            return AnimatedBuilder(
              animation: _anim,
              builder: (context, _) => CustomPaint(
                key: const Key('writing-canvas'),
                size: Size.square(widget.size),
                painter: StrokePainter(
                  strokes: c.strokes,
                  ink: k.ink,
                  accent: k.shu,
                  numberStyle: TextStyle(
                    fontFamily: Theme.of(context).textTheme.bodySmall?.fontFamily,
                    fontSize: widget.size * 0.045,
                    color: k.muted,
                  ),
                  shadow: switch (mode) {
                    WritingMode.jiplak => k.muted.withValues(alpha: 0.35),
                    WritingMode.samar => k.muted.withValues(alpha: 0.12),
                    _ => null,
                  },
                  done: done,
                  progress: mode == WritingMode.urutan ? _progress() : null,
                  hint: hint,
                  live: _live,
                  numbers: _numbers,
                ),
              ),
            );
          }),
        ]),
      ),
    );
  }
}
