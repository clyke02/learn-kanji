import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/bottom_actions.dart';
import '../session/session_screen.dart';
import '../settings/settings_screen.dart';
import 'home_controller.dart';
import 'widgets/backup_reminder.dart';
import 'widgets/due_summary.dart';
import 'widgets/exam_block.dart';
import 'widgets/level_status.dart';
import '../../core/utils/navigation.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Obx(() => AsyncStateView<TodayData>(
                state: controller.state.value,
                errorMessage: 'Data hari ini gagal dimuat.',
                onRetry: controller.load,
                builder: (t) => _Today(t),
              )),
        ),
      );
}

class _Today extends StatelessWidget {
  const _Today(this.t);

  final TodayData t;

  @override
  Widget build(BuildContext context) {
    void settings() => context.push<void>(const SettingsScreen());
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Row(children: [
                Expanded(child: Text(formatTanggal(t.now), style: context.mutedStyle)),
                TextButton(onPressed: settings, child: const Text('Pengaturan')),
              ]),
              const SizedBox(height: 32),
              DueSummary(t.plan, nothingLeft: t.nothingLeft),
              const SizedBox(height: 32),
              LevelStatus(levels: t.levels, active: t.activeLevel),
              if (t.exam case final e?) ...[const SizedBox(height: 32), ExamBlock(e)],
              if (t.backupDue) ...[const SizedBox(height: 32), BackupReminder(onBackup: settings)],
            ],
          ),
        ),
        BottomActions(children: [
          if (t.nothingLeft) ...[
            const FilledButton(onPressed: null, child: Text('Belajar lagi besok')),
            OutlinedButton(
              onPressed: () => context.push<void>(const SessionScreen(extraNew: 5)),
              child: const Text('Tambah 5 kartu'),
            ),
          ] else
            FilledButton(onPressed: () => context.push<void>(const SessionScreen()), child: const Text('Mulai sesi')),
        ]),
      ]);
  }
}
