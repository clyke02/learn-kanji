import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/state_views.dart';
import 'progress_controller.dart';
import 'widgets/daily_chart.dart';
import 'widgets/level_progress_row.dart';
import 'widgets/stats_summary.dart';

class ProgressScreen extends GetView<ProgressController> {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Obx(() => AsyncStateView<ProgressData>(
                state: controller.state.value,
                errorMessage: 'Progres gagal dimuat.',
                onRetry: controller.load,
                builder: (p) => ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text('Progres', style: context.titleStyle),
                    const SizedBox(height: 4),
                    StatsSummary(reviewsToday: p.reviewsToday, stats: p.stats),
                    const SizedBox(height: 24),
                    DailyChart(p.stats.last14),
                    const SizedBox(height: 32),
                    if (!p.levels.values.any((l) => l.introduced > 0))
                      const EmptyView('Belum ada kanji yang dipelajari.')
                    else
                      for (final e in p.levels.entries) ...[
                        LevelProgressRow(level: e.key, kanji: e.value, vocab: p.vocabLevels[e.key], exam: p.exams[e.key]),
                        const SizedBox(height: 24),
                      ],
                  ],
                ),
              )),
        ),
      );
}
