import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../domain/entities/entities.dart';
import '../../shared/widgets/wrong_answer_row.dart';

/// Hasil latihan: skor dan jawaban yang salah.
class QuizResultView extends StatelessWidget {
  const QuizResultView({
    super.key,
    required this.total,
    required this.wrong,
    required this.onAgain,
    required this.onDone,
  });

  final int total;
  final List<({QuizQuestion q, int chosen})> wrong;
  final VoidCallback onAgain, onDone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Text('${total - wrong.length} / $total benar', textAlign: TextAlign.center, style: context.titleStyle),
            if (wrong.isNotEmpty) ...[
              const SizedBox(height: 32),
              Text('Jawaban salah', style: context.labelStyle),
              for (final w in wrong)
                WrongAnswerRow(written: w.q.item.written, reading: w.q.item.reading, chosen: w.q.options[w.chosen]),
            ],
          ],
        ),
      ),
      BottomActions(
        children: [
          OutlinedButton(onPressed: onAgain, child: const Text('Main lagi')),
          FilledButton(onPressed: onDone, child: const Text('Selesai')),
        ],
      ),
    ],
  );
}
