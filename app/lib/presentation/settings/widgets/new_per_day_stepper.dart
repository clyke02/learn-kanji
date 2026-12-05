import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

class NewPerDayStepper extends StatelessWidget {
  const NewPerDayStepper({super.key, required this.value, required this.min, required this.max, required this.onStep});

  final int value, min, max;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(children: [
          Expanded(child: Text('Kanji baru per hari', style: context.bodyStyle)),
          IconButton(tooltip: 'Kurangi', onPressed: value > min ? () => onStep(-1) : null, icon: const Icon(Icons.remove)),
          SizedBox(
            width: 36,
            child: Text('$value', textAlign: TextAlign.center, style: context.labelStyle.copyWith(fontSize: 16)),
          ),
          IconButton(tooltip: 'Tambah', onPressed: value < max ? () => onStep(1) : null, icon: const Icon(Icons.add)),
        ]),
      );
}
