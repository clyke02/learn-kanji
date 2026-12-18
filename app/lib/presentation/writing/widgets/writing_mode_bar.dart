import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../writing_controller.dart';

/// Empat langkah latihan; boleh dilompati.
class WritingModeBar extends StatelessWidget {
  const WritingModeBar(this.c, {super.key});

  final WritingController c;

  @override
  Widget build(BuildContext context) => Obx(() => SegmentedButton<WritingMode>(
        segments: [
          for (final m in WritingMode.values)
            ButtonSegment(value: m, label: Text(m.label, maxLines: 1, softWrap: false)),
        ],
        selected: {c.mode.value},
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 4)),
        ),
        onSelectionChanged: (s) => c.setMode(s.first),
      ));
}
