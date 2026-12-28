import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Satu jawaban salah di layar hasil: tulisan dan bacaan jawaban benar, lalu pilihan yang dicoret.
class WrongAnswerRow extends StatelessWidget {
  const WrongAnswerRow({super.key, required this.written, required this.reading, required this.chosen});

  final String written, reading, chosen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: written, style: context.kanjiStyle(20)),
              TextSpan(text: '  $reading', style: context.mutedStyle),
            ],
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'pilihanmu '),
              TextSpan(
                text: chosen,
                style: const TextStyle(decoration: TextDecoration.lineThrough),
              ),
            ],
          ),
          style: context.mutedStyle,
        ),
      ],
    ),
  );
}
