import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Bar progres 4 px dengan sudut membulat. [secondary] (opsional) digambar di bawah [value].
class ThinProgressBar extends StatelessWidget {
  const ThinProgressBar({super.key, required this.value, this.secondary, this.height = 4, required this.label});

  final double value;
  final double? secondary;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    Widget fill(double f, Color color) => FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: f.clamp(0, 1).toDouble(),
          child: ColoredBox(color: color),
        );
    return Semantics(
      label: label,
      value: '${(value * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: SizedBox(
          height: height,
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: c.line),
            if (secondary != null) fill(secondary!, c.border),
            fill(value, c.ink),
          ]),
        ),
      ),
    );
  }
}
