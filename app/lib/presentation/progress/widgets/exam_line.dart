import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/navigation.dart';
import '../../../domain/services/exam_rules.dart';
import '../../exam/exam_screen.dart';

/// Hasil ujian terakhir satu level dan tombol ujian kalau terbuka (spec bagian 5, 5.2).
class ExamLine extends StatelessWidget {
  const ExamLine(this.status, {super.key});

  final ExamStatus status;

  @override
  Widget build(BuildContext context) {
    final s = status, a = s.last;
    return Row(children: [
      if (a != null)
        Expanded(
          child: Text('Ujian: ${a.passed ? 'lulus' : 'belum lulus'} ${a.correct} / ${a.total}',
              style: context.mutedStyle.copyWith(fontSize: 14)),
        )
      else
        const Spacer(),
      if (s.canStart)
        TextButton(
          onPressed: () => context.push<void>(ExamScreen(s.level)),
          child: Text('${s.failed ? 'Ulangi' : 'Mulai'} ujian N${s.level}'),
        ),
    ]);
  }
}
