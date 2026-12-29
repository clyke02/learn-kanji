import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import '../../session/widgets/choice_option.dart';
import '../../shared/widgets/example_sentences.dart';
import '../../shared/widgets/furigana_text.dart';

/// Satu soal: kalimat dengan kata dikosongkan dan terjemahannya, 4 opsi. Sesudah dijawab ([chosen] terisi),
/// opsi ditandai dan kalimat utuh tampil dengan romaji dan terjemahan.
class QuizQuestionView extends StatelessWidget {
  const QuizQuestionView({super.key, required this.question, required this.chosen, required this.onPick});

  final QuizQuestion question;
  final int? chosen;
  final ValueChanged<int> onPick;

  OptionMark _mark(int i) => switch (chosen) {
    null => OptionMark.none,
    _ when i == question.correct => OptionMark.correct,
    final c when i == c => OptionMark.chosenWrong,
    _ => OptionMark.other,
  };

  @override
  Widget build(BuildContext context) {
    final s = question.item.sentence;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pilih kata yang tepat untuk ＿＿.', style: context.mutedStyle),
        const SizedBox(height: 16),
        if (chosen == null) ...[
          FuriganaText(
            ja: s.ja,
            ruby: s.ruby,
            style: context.kanjiStyle(22),
            start: s.start,
            length: s.length,
            blank: true,
          ),
          const SizedBox(height: 8),
          Text(s.translation, style: context.mutedStyle),
        ] else
          ExampleSentences([s], showTitle: false),
        const SizedBox(height: 24),
        for (final (i, text) in question.options.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          ChoiceOption(text: text, romaji: '', mark: _mark(i), onTap: chosen == null ? () => onPick(i) : null),
        ],
      ],
    );
  }
}
