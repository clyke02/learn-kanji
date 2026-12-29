import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import 'furigana_text.dart';

/// Kalimat contoh: teks Jepang berfurigana dengan kata itu ditebalkan, romajinya (kalau ada), lalu terjemahannya.
class ExampleSentences extends StatelessWidget {
  const ExampleSentences(this.sentences, {super.key, this.showTitle = true});

  final List<ExampleSentence> sentences;
  final bool showTitle;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (showTitle) Text('Contoh kalimat', style: context.mutedStyle.copyWith(fontSize: 14)),
        for (final (i, s) in sentences.indexed) ...[
          SizedBox(height: i == 0 && !showTitle ? 0 : (i == 0 ? 8 : 12)),
          FuriganaText(ja: s.ja, ruby: s.ruby, style: context.bodyStyle, start: s.start, length: s.length),
          if (s.romaji != null)
            Text.rich(TextSpan(style: context.mutedStyle.copyWith(fontSize: 14), children: [
              TextSpan(text: s.romajiBefore),
              TextSpan(text: s.romajiWord, style: const TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: s.romajiAfter),
            ])),
          const SizedBox(height: 2),
          Text(s.translation, style: context.mutedStyle),
        ],
      ]);
}
