import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/thin_progress_bar.dart';

class SessionHeader extends StatelessWidget {
  const SessionHeader({
    super.key,
    required this.title,
    required this.done,
    required this.total,
    required this.onClose,
    this.closeTooltip = 'Akhiri sesi',
  });

  final String title, closeTooltip;
  final int done, total;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 24, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconButton(onPressed: onClose, tooltip: closeTooltip, icon: const Icon(Icons.close)),
            Expanded(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.labelStyle.copyWith(fontSize: 16)),
            ),
            Text('$done / $total', style: context.mutedStyle.copyWith(fontSize: 14)),
          ]),
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: ThinProgressBar(value: total == 0 ? 0 : done / total, label: 'Progres sesi'),
          ),
        ]),
      );
}
