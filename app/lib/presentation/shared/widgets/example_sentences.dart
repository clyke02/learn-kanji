import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Kalimat contoh: teks Jepang dengan kata itu ditebalkan, lalu terjemahannya.
class ExampleSentences extends StatelessWidget {
  const ExampleSentences(this.sentences, {super.key, this.showTitle = true});

  final List<ExampleSentence> sentences;
  final bool showTitle;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (showTitle) Text('Contoh kalimat', style: context.mutedStyle.copyWith(fontSize: 14)),
        for (final (i, s) in sentences.indexed) ...[
          SizedBox(height: i == 0 && !showTitle ? 0 : (i == 0 ? 8 : 12)),
          Text.rich(TextSpan(style: context.bodyStyle, children: [
            TextSpan(text: s.before),
            TextSpan(text: s.word, style: const TextStyle(fontWeight: FontWeight.w600)),
            TextSpan(text: s.after),
          ])),
          const SizedBox(height: 2),
          Text(s.translation, style: context.mutedStyle),
        ],
      ]);
}
