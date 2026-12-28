import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../domain/entities/entities.dart';
import '../../shared/widgets/wrong_answer_row.dart';

/// Hasil ujian (spec 4.4): 合格/不合格, nilai, kunci level berikutnya kalau gagal, dan jawaban yang salah.
/// Jawaban benar adalah tulisan dan bacaan di baris pertama tiap soal, jadi tidak diulang.
class ExamResultView extends StatelessWidget {
  const ExamResultView({super.key, required this.attempt, required this.wrong, required this.onDone});

  final ExamAttempt attempt;
  final List<({ExamQuestion q, int chosen})> wrong;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final a = attempt, l = a.level;
    final pct = a.total == 0 ? 0 : (a.correct * 100 / a.total).round();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 48, 24, 24), children: [
          Text(a.passed ? '合格' : '不合格', textAlign: TextAlign.center, style: context.kanjiStyle(40)),
          const SizedBox(height: 8),
          Text('${a.correct} / ${a.total} benar ($pct%)',
              textAlign: TextAlign.center, style: context.mutedStyle.copyWith(fontSize: 16)),
          if (!a.passed && l > 1) ...[
            const SizedBox(height: 16),
            Text(
              'Kartu baru N${l - 1} dikunci sampai ujian N$l lulus. Ulangi kartu yang salah di sesi, lalu ujian bisa diulang.',
              textAlign: TextAlign.center,
              style: context.bodyStyle,
            ),
          ],
          if (wrong.isNotEmpty) ...[
            const SizedBox(height: 32),
            Text('Jawaban salah', style: context.labelStyle),
            for (final w in wrong)
              WrongAnswerRow(written: w.q.written, reading: w.q.reading, chosen: w.q.options[w.chosen]),
          ],
        ]),
      ),
      BottomActions(children: [FilledButton(onPressed: onDone, child: const Text('Selesai'))]),
    ]);
  }
}
