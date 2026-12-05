import 'package:material_ui/material_ui.dart';

import '../../data/content_repo.dart';
import '../theme.dart';

/// Arti, bacaan utama (ON/KUN), dan bagian. Dipakai di jawaban ulangan dan pelajaran.
class KanjiAnswer extends StatelessWidget {
  const KanjiAnswer(this.d, {super.key, required this.romaji, this.showAllReadings = false});

  final KanjiDetail d;
  final bool romaji;
  final bool showAllReadings;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final readings = showAllReadings ? d.readings : d.primaryReadings;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(d.meaning, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: c.ink)),
      if (d.meaningEn != d.meaning) Text(d.meaningEn, style: TextStyle(fontSize: 12, color: c.muted)),
      if (d.perluCek)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('arti belum dicek', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
        ),
      const SizedBox(height: 12),
      for (final kind in ['on', 'kun'])
        if (readings.where((r) => r.kind == kind).toList() case final rs when rs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 44,
                child: Text(kind.toUpperCase(), style: TextStyle(fontSize: 12, color: c.muted, height: 1.8)),
              ),
              Expanded(
                child: Text(
                  rs.map((r) => romaji && r.romaji.isNotEmpty ? '${r.kana} ${r.romaji}' : r.kana).join('、 '),
                  style: TextStyle(fontSize: 16, color: c.ink, fontFamilyFallback: const [kanjiFont]),
                ),
              ),
            ]),
          ),
      if (d.components.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          'Bagian: ${d.components.map((x) => x.meaning.isEmpty ? x.char : '${x.char} ${x.meaning}').join(' + ')}',
          style: TextStyle(fontSize: 14, color: c.muted),
        ),
      ],
    ]);
  }
}
