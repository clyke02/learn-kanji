import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/date_format.dart';

typedef DayCount = ({DateTime day, int reviews});

/// Batang tinta jumlah penilaian per hari, 14 hari. Satu seri, jadi tanpa legenda; ketuk atau geser
/// jari di atas grafik untuk melihat angka harinya (kolom sempit, jadi tidak perlu ketukan presisi).
/// Pembaca layar mendapat total dan rata-rata.
class DailyChart extends StatefulWidget {
  const DailyChart(this.days, {super.key});

  final List<DayCount> days;

  @override
  State<DailyChart> createState() => _DailyChartState();
}

class _DailyChartState extends State<DailyChart> {
  static const _height = 96.0;
  late int _selected = widget.days.length - 1;

  String get _summary {
    final total = widget.days.fold<int>(0, (a, d) => a + d.reviews);
    final avg = (total / widget.days.length).toStringAsFixed(1).replaceAll('.', ',');
    return '$total ulangan dalam 14 hari terakhir, rata-rata $avg per hari';
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final sel = days[_selected.clamp(0, days.length - 1)];
    String short(DateTime d) => '${d.day}/${d.month}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ulangan 14 hari terakhir', style: context.labelStyle),
      const SizedBox(height: 2),
      Text('${formatTanggal(sel.day)}: ${sel.reviews} ulangan', style: context.captionStyle),
      const SizedBox(height: 12),
      Semantics(
        container: true,
        label: _summary,
        child: ExcludeSemantics(
          child: LayoutBuilder(builder: (context, box) {
            void pick(double dx) => setState(
                  () => _selected = (dx / (box.maxWidth / days.length)).floor().clamp(0, days.length - 1),
                );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (t) => pick(t.localPosition.dx),
              onHorizontalDragStart: (d) => pick(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
              child: CustomPaint(
                size: Size(box.maxWidth, _height),
                painter: _BarsPainter(days, _selected, ink: context.kc.ink, line: context.kc.line),
              ),
            );
          }),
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
  _BarsPainter(this.days, this.selected, {required this.ink, required this.line});

  final List<DayCount> days;
  final int selected;
  final Color ink, line;

  @override
  void paint(Canvas canvas, Size size) {
    final col = size.width / days.length;
    final barW = min(col - 2, 14.0); // batang tipis, celah minimal 2 px
    final top = days.map((d) => d.reviews).fold(1, max);
    final base = size.height - 1;
    // Kolom terpilih diberi latar samar, bukan warna batang lain: warna tetap milik seri.
    canvas.drawRect(Rect.fromLTWH(col * selected, 0, col, size.height), Paint()..color = line.withValues(alpha: 0.5));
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
  bool shouldRepaint(_BarsPainter old) => old.days != days || old.selected != selected || old.ink != ink;
}
