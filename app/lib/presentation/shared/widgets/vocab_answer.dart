import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Bacaan, arti, dan kanji penyusun satu kata. Dipakai di pengenalan, jawaban pilihan ganda, dan detail.
class VocabAnswer extends StatelessWidget {
  const VocabAnswer(this.e, {super.key, required this.romaji, this.kanji = const []});

  final VocabEntry e;
  final bool romaji;
  final List<({String literal, String meaning})> kanji;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(text: e.reading, style: context.kanjiStyle(22)),
            if (romaji && e.romaji.isNotEmpty) TextSpan(text: '   ${e.romaji}', style: context.mutedStyle),
          ]),
        ),
        const SizedBox(height: 12),
        Text(e.meaning, style: context.titleStyle.copyWith(fontSize: 20)),
        if (e.meaningEn != e.meaning) Text(e.meaningEn, style: context.smallStyle),
        if (e.perluCek)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('arti belum dicek', style: context.smallStyle.copyWith(fontStyle: FontStyle.italic)),
          ),
        if (kanji.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Kanji: ${kanji.map((k) => k.meaning.isEmpty ? k.literal : '${k.literal} ${k.meaning}').join(' · ')}',
            style: context.mutedStyle.copyWith(fontSize: 14, fontFamilyFallback: const [kanjiFont]),
          ),
        ],
      ]);
}
