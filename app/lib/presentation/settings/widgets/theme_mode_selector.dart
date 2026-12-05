import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key, required this.value, required this.onChanged});

  final AppThemeMode value;
  final ValueChanged<AppThemeMode> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text('Tema', style: context.bodyStyle)),
          SegmentedButton<AppThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: AppThemeMode.system, label: Text('Ikut sistem')),
              ButtonSegment(value: AppThemeMode.light, label: Text('Terang')),
              ButtonSegment(value: AppThemeMode.dark, label: Text('Gelap')),
            ],
            selected: {value},
            onSelectionChanged: (v) => onChanged(v.first),
          ),
        ]),
      );
}
