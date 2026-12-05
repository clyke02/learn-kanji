import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../domain/services/planner.dart';

/// "Ulangan jatuh tempo", angka besar, dan rencana kanji baru hari ini.
class DueSummary extends StatelessWidget {
  const DueSummary(this.plan, {super.key, required this.nothingLeft});

  final DayPlan plan;
  final bool nothingLeft;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Ulangan jatuh tempo', style: context.mutedStyle),
        Text('${plan.dueCount}', style: context.titleStyle.copyWith(fontSize: 56, height: 1.1)),
        const SizedBox(height: 8),
        Text(
          nothingLeft
              ? 'Tidak ada ulangan. Sampai besok.'
              : '+ ${plan.newQuota} kanji baru · ≈ ${ceilMinutes(plan.estimate)} menit',
          style: context.bodyStyle,
        ),
        if (plan.braked) ...[
          const SizedBox(height: 4),
          Text('Ulangan sedang menumpuk, jadi kanji baru dikurangi dulu.', style: context.captionStyle),
        ],
      ]);
}
