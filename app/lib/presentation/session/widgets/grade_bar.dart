import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/entities.dart';
import '../../../domain/services/srs.dart';
import '../../../core/theme/theme.dart';

/// Empat tombol penilaian dengan interval berikutnya di bawah label.
class GradeBar extends StatelessWidget {
  const GradeBar({super.key, required this.intervals, required this.onGrade, this.enabled = true});

  final Map<Grade, Duration> intervals;
  final ValueChanged<Grade> onGrade;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    // Empat kolom sempit: label tetap satu baris dan mengecil kalau benar-benar tidak muat.
    Widget label(Grade g, Color color) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(g.label, maxLines: 1, softWrap: false, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
            if (intervals[g] case final d?)
              Text(formatInterval(d), maxLines: 1, softWrap: false, style: TextStyle(fontSize: 12, color: color)),
          ]),
        );
    const padding = EdgeInsets.symmetric(horizontal: 4, vertical: 8);
    const size = Size(48, 60);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
    Widget cell(Grade g) {
      final onTap = enabled ? () => onGrade(g) : null;
      return switch (g) {
        Grade.lupa => OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(side: BorderSide(color: c.shu), minimumSize: size, shape: shape, padding: padding),
            child: label(g, c.shu),
          ),
        Grade.ingat => FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(minimumSize: size, shape: shape, padding: padding),
            child: label(g, c.background),
          ),
        _ => OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(minimumSize: size, shape: shape, padding: padding),
            child: label(g, c.ink),
          ),
      };
    }

    return Row(children: [
      for (final (i, g) in Grade.values.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(child: cell(g)),
      ],
    ]);
  }
}
