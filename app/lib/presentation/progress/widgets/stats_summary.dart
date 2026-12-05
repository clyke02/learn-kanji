import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Ulangan hari ini, akurasi 30 hari, dan streak, sebagai tiga baris teks.
class StatsSummary extends StatelessWidget {
  const StatsSummary({super.key, required this.reviewsToday, required this.stats});

  final int reviewsToday;
  final StudyStats stats;

  @override
  Widget build(BuildContext context) {
    final acc = stats.accuracy30;
    final style = context.mutedStyle;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Ulangan hari ini: $reviewsToday', style: style),
      const SizedBox(height: 2),
      Text('Akurasi 30 hari: ${acc == null ? 'belum ada data' : '${(acc * 100).round()}%'}', style: style),
      const SizedBox(height: 2),
      Text('Streak: ${stats.streak} hari', style: style),
    ]);
  }
}
