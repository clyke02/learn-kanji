import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/async_state_view.dart';
import '../../domain/entities/entities.dart';
import '../about/about_screen.dart';
import 'settings_controller.dart';
import 'widgets/backup_section.dart';
import 'widgets/brake_limit_tile.dart';
import 'widgets/new_per_day_stepper.dart';
import 'widgets/reminder_tile.dart';
import 'widgets/theme_mode_selector.dart';
import '../../core/utils/navigation.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Pengaturan')),
        body: Obx(() => AsyncStateView<Settings>(
              state: controller.state.value,
              errorMessage: 'Pengaturan gagal dimuat.',
              onRetry: controller.load,
              builder: (s) => ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  NewPerDayStepper(
                    value: s.newPerDay,
                    min: minNewPerDay,
                    max: maxNewPerDay,
                    minutes: controller.newCardMinutes(s.newPerDay),
                    onStep: controller.stepNewPerDay,
                  ),
                  ReminderTile(minutes: s.reminderMinutes, onChanged: controller.setReminder),
                  SwitchListTile(
                    title: Text('Tampilkan romaji', style: context.bodyStyle),
                    value: s.romaji,
                    onChanged: controller.setRomaji,
                  ),
                  BrakeLimitTile(value: s.brakeLimit, options: brakeOptions, onChanged: controller.setBrakeLimit),
                  ThemeModeSelector(value: s.themeMode, onChanged: controller.setThemeMode),
                  const SizedBox(height: 24),
                  Divider(color: context.kc.line),
                  BackupSection(controller: controller, lastBackupAt: s.lastBackupAt),
                  Divider(color: context.kc.line),
                  ListTile(
                    title: Text('Tentang', style: context.bodyStyle),
                    onTap: () => context.push<void>(const AboutScreen()),
                  ),
                ],
              ),
            )),
      );
}
