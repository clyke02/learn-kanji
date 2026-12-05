import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/state_views.dart';
import 'progress_controller.dart';
import 'widgets/level_progress_row.dart';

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
                    Text('Ulangan hari ini: ${p.reviewsToday}', style: context.mutedStyle),
                    const SizedBox(height: 24),
                    if (!p.levels.values.any((l) => l.introduced > 0))
                      const EmptyView('Belum ada kanji yang dipelajari.')
                    else
                      for (final e in p.levels.entries) ...[
                        LevelProgressRow(level: e.key, p: e.value),
                        const SizedBox(height: 20),
                      ],
                  ],
                ),
              )),
        ),
      );
}
