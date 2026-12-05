import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../domain/services/session_engine.dart';

class SessionDoneView extends StatelessWidget {
  const SessionDoneView(this.step, {super.key, required this.onBack});

  final DoneStep step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Spacer(),
        Text('Selesai untuk hari ini', textAlign: TextAlign.center, style: context.titleStyle),
        const SizedBox(height: 8),
        Text('${step.reviewed} ulangan · ${step.learned} kanji baru',
            textAlign: TextAlign.center, style: context.mutedStyle.copyWith(fontSize: 16)),
        const Spacer(),
        BottomActions(children: [FilledButton(onPressed: onBack, child: const Text('Kembali'))]),
      ]);
}
