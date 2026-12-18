import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/thin_progress_bar.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/exam_rules.dart';
import 'exam_line.dart';

/// Satu level: baris Kanji lalu Kosakata, masing-masing angka diperkenalkan / dikuasai / total dan bar ganda,
/// lalu hasil ujian kalau pernah diuji atau terbuka.
class LevelProgressRow extends StatelessWidget {
  const LevelProgressRow({super.key, required this.level, required this.kanji, this.vocab, this.exam});

  final int level;
  final LevelProgress kanji;
  final LevelProgress? vocab;
  final ExamStatus? exam;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('N$level', style: context.labelStyle.copyWith(fontSize: 16)),
        const SizedBox(height: 6),
        _Track(title: 'Kanji', label: 'N$level kanji dikuasai', p: kanji),
        if (vocab case final v?) ...[
          const SizedBox(height: 12),
          _Track(title: 'Kosakata', label: 'N$level kosakata dikuasai', p: v),
        ],
        if (exam case final e? when e.last != null || e.canStart) ...[const SizedBox(height: 4), ExamLine(e)],
      ]);
}

class _Track extends StatelessWidget {
  const _Track({required this.title, required this.label, required this.p});

  final String title, label;
  final LevelProgress p;

  @override
  Widget build(BuildContext context) {
    double frac(int n) => p.total == 0 ? 0 : n / p.total;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: context.captionStyle.copyWith(color: context.kc.ink)),
      Text('${p.introduced} diperkenalkan · ${p.mastered} dikuasai · ${p.total} total',
          style: context.mutedStyle.copyWith(fontSize: 14)),
      const SizedBox(height: 6),
      ThinProgressBar(value: frac(p.mastered), secondary: frac(p.introduced), height: 6, label: label),
    ]);
  }
}
