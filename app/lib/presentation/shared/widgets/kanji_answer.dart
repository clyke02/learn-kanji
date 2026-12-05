import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import 'reading_lines.dart';

/// Arti, bacaan utama, dan bagian. Dipakai di jawaban ulangan, pelajaran, dan detail.
class KanjiAnswer extends StatelessWidget {
  const KanjiAnswer(this.d, {super.key, required this.romaji});

  final KanjiDetail d;
  final bool romaji;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(d.meaning, style: context.titleStyle.copyWith(fontSize: 20)),
        if (d.meaningEn != d.meaning) Text(d.meaningEn, style: context.smallStyle),
        if (d.perluCek)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('arti belum dicek', style: context.smallStyle.copyWith(fontStyle: FontStyle.italic)),
          ),
        const SizedBox(height: 12),
        ReadingLines(d.primaryReadings, romaji: romaji),
        if (d.components.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Bagian: ${d.components.map((x) => x.meaning.isEmpty ? x.char : '${x.char} ${x.meaning}').join(' + ')}',
            style: context.mutedStyle.copyWith(fontSize: 14),
          ),
        ],
      ]);
}
