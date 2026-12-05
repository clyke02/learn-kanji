import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/thin_progress_bar.dart';
import '../../../domain/entities/entities.dart';

/// Level aktif dengan bar progres, lalu level berikutnya sebagai "terkunci".
class LevelStatus extends StatelessWidget {
  const LevelStatus({super.key, required this.levels, required this.active});

  final Map<int, LevelProgress> levels;
  final int? active;

  @override
  Widget build(BuildContext context) {
    final a = active;
    if (a == null) return Text('Semua kanji N5 sampai N2 sudah diperkenalkan.', style: context.mutedStyle);
    final p = levels[a]!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _row(context, 'N$a', '${p.introduced} / ${p.total} diperkenalkan', active: true),
      const SizedBox(height: 8),
      ThinProgressBar(value: p.total == 0 ? 0 : p.introduced / p.total, label: 'Progres N$a'),
      if (levels.containsKey(a - 1)) ...[
        const SizedBox(height: 16),
        _row(context, 'N${a - 1}', 'terkunci', active: false),
      ],
    ]);
  }

  Widget _row(BuildContext context, String level, String text, {required bool active}) => Row(children: [
        Text(level, style: context.labelStyle.copyWith(color: active ? context.kc.ink : context.kc.muted)),
        const Spacer(),
        Text(text, style: context.mutedStyle),
      ]);
}
