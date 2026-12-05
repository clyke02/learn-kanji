import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/date_format.dart';

typedef DayCount = ({DateTime day, int reviews});

/// Batang tinta jumlah penilaian per hari, 14 hari. Satu seri, jadi tanpa legenda; ketuk atau geser
/// jari di atas grafik untuk melihat angka harinya (kolom sempit, jadi tidak perlu ketukan presisi).
/// Keyboard: panah kiri/kanan. Pembaca layar: total dan rata-rata sebagai label, hari terpilih
/// sebagai nilai yang bisa digeser naik/turun seperti slider.
class DailyChart extends StatefulWidget {
  const DailyChart(this.days, {super.key});

  final List<DayCount> days;

  @override
  State<DailyChart> createState() => _DailyChartState();
}

class _DailyChartState extends State<DailyChart> {
  static const _height = 96.0;
  late int _selected = widget.days.length - 1;
  final _focus = FocusNode(debugLabel: 'grafik harian');
  bool _focused = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _select(int i) => setState(() => _selected = i.clamp(0, widget.days.length - 1));

  String _caption(DayCount d) => '${formatTanggal(d.day)}: ${d.reviews} ulangan';

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final step = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowRight => 1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    _select(_selected + step);
    return KeyEventResult.handled;
  }

  String get _summary {
    final total = widget.days.fold<int>(0, (a, d) => a + d.reviews);
    final avg = (total / widget.days.length).toStringAsFixed(1).replaceAll('.', ',');
    return '$total ulangan dalam 14 hari terakhir, rata-rata $avg per hari';
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final last = days.length - 1;
    final sel = days[_selected.clamp(0, last)];
    String short(DateTime d) => '${d.day}/${d.month}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ulangan 14 hari terakhir', style: context.labelStyle),
      const SizedBox(height: 2),
      Text(_caption(sel), style: context.captionStyle),
      const SizedBox(height: 12),
      Semantics(
        container: true,
        label: _summary,
        value: _caption(sel),
        increasedValue: _selected < last ? _caption(days[_selected + 1]) : null,
        decreasedValue: _selected > 0 ? _caption(days[_selected - 1]) : null,
        onIncrease: _selected < last ? () => _select(_selected + 1) : null,
        onDecrease: _selected > 0 ? () => _select(_selected - 1) : null,
        child: ExcludeSemantics(
          child: Focus(
            focusNode: _focus,
            onKeyEvent: _onKey,
            onFocusChange: (f) => setState(() => _focused = f),
            child: LayoutBuilder(builder: (context, box) {
              void pick(double dx) {
                _focus.requestFocus();
                _select((dx / (box.maxWidth / days.length)).floor());
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (t) => pick(t.localPosition.dx),
                onHorizontalDragStart: (d) => pick(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
                child: CustomPaint(
                  size: Size(box.maxWidth, _height),
                  painter: _BarsPainter(days, _selected,
                      focused: _focused, ink: context.kc.ink, line: context.kc.line),
                ),
              );
            }),
          ),
        ),
      ),
      const SizedBox(height: 4),
      ExcludeSemantics(
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(short(days.first.day), style: context.smallStyle),
          Text(short(days.last.day), style: context.smallStyle),
        ]),
      ),
    ]);
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.days, this.selected, {required this.focused, required this.ink, required this.line});

  final List<DayCount> days;
  final int selected;

  /// Saat grafik difokus keyboard, kolom terpilih diberi garis tepi tinta (tanda fokus terlihat).
  final bool focused;
  final Color ink, line;

  @override
  void paint(Canvas canvas, Size size) {
    final col = size.width / days.length;
    final barW = min(col - 2, 14.0); // batang tipis, celah minimal 2 px
    final top = days.map((d) => d.reviews).fold(1, max);
    final base = size.height - 1;
    // Kolom terpilih diberi latar samar, bukan warna batang lain: warna tetap milik seri.
    final selectedRect = Rect.fromLTWH(col * selected, 0, col, size.height);
    canvas.drawRect(selectedRect, Paint()..color = line.withValues(alpha: 0.5));
    if (focused) {
      canvas.drawRect(
        selectedRect.deflate(1),
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    final bar = Paint()..color = ink;
    for (final (i, d) in days.indexed) {
      if (d.reviews == 0) continue;
      final h = max(2.0, (base - 4) * d.reviews / top);
      final x = col * i + (col - barW) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, base - h, barW, h),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        bar,
      );
    }
    canvas.drawLine(Offset(0, base + 0.5), Offset(size.width, base + 0.5), Paint()..color = line..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.days != days || old.selected != selected || old.focused != focused || old.ink != ink;
}
