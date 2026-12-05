import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Status kartu baca dan tulis. Kata di luar jalur belajar tidak pernah punya kartu.
class VocabStatus extends StatelessWidget {
  const VocabStatus(this.d, {super.key, required this.status});

  final VocabDetail d;
  final String Function(CardState?) status;

  @override
  Widget build(BuildContext context) {
    final style = context.bodyStyle.copyWith(fontSize: 15);
    if (!d.entry.inPath) {
      return Text('Kata ini hanya ada di kamus, tidak masuk jalur belajar.', style: context.mutedStyle);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Baca: ${status(d.baca)}', style: style),
      const SizedBox(height: 4),
      Text('Tulis: ${status(d.tulis)}', style: style),
    ]);
  }
}
