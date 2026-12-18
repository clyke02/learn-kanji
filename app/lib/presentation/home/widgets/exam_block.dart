import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/navigation.dart';
import '../../../domain/services/exam_rules.dart';
import '../../exam/exam_screen.dart';

/// Ujian yang perlu perhatian di beranda (spec bagian 5, 5.1). Tombolnya garis luar, karena tombol utama
/// beranda tetap "Mulai sesi".
class ExamBlock extends StatelessWidget {
  const ExamBlock(this.status, {super.key});

  final ExamStatus status;

  @override
  Widget build(BuildContext context) {
    final s = status, l = s.level, a = s.last;
    final lock = l > 1 ? ' Kartu baru N${l - 1} dikunci.' : '';
    final (text, button) = switch (a) {
      final a? when s.failed && s.remaining > 0 => (
          'Ujian N$l belum lulus (${a.correct} / ${a.total}).$lock '
              'Ulangi ${s.remaining} kartu lagi di sesi, lalu ujian bisa diulang.',
          null
        ),
      _ when s.failed => ('Ujian N$l belum lulus. Kartu yang salah sudah diulang.', 'Ulangi ujian N$l'),
      _ => ('Semua kanji N$l sudah diperkenalkan. 20 soal bacaan dan tulisan, lulus 70%.', 'Mulai ujian N$l'),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(text, style: context.bodyStyle),
      if (button != null) ...[
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => context.push<void>(ExamScreen(l)), child: Text(button)),
      ],
    ]);
  }
}
