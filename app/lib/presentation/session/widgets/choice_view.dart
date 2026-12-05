import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/word_boxes.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/choice_question.dart';
import '../../shared/widgets/vocab_answer.dart';
import 'choice_option.dart';

/// Kartu baca (tulisan → bacaan) atau tulis (bacaan + arti → tulisan). Setelah dijawab ([chosen] terisi),
/// opsi dikunci, jawaban benar dan pilihan yang salah ditandai, lalu bacaan dan arti kata ditampilkan.
class ChoiceView extends StatelessWidget {
  const ChoiceView({
    super.key,
    required this.question,
    required this.romaji,
    required this.onPick,
    this.chosen,
    this.detail,
  });

  final ChoiceQuestion question;
  final bool romaji;
  final ValueChanged<int> onPick;
  final int? chosen;
  final VocabDetail? detail;

  bool get _baca => question.kind == CardKind.baca;

  OptionMark _mark(int i) {
    if (chosen == null) return OptionMark.none;
    if (i == question.correct) return OptionMark.correct;
    return i == chosen ? OptionMark.chosenWrong : OptionMark.other;
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 8),
        if (_baca)
          WordBoxes(question.prompt)
        else ...[
          Text(question.prompt, textAlign: TextAlign.center, style: context.kanjiStyle(30)),
          const SizedBox(height: 8),
          Text(question.meaning, textAlign: TextAlign.center, style: context.bodyStyle),
        ],
        const SizedBox(height: 20),
        Text(_baca ? 'Pilih bacaan yang benar' : 'Pilih tulisan yang benar',
            textAlign: TextAlign.center, style: context.mutedStyle),
        const SizedBox(height: 12),
        for (final (i, text) in question.options.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          ChoiceOption(
            text: text,
            romaji: romaji ? question.romaji[i] : '',
            mark: _mark(i),
            fontSize: _baca ? 22 : 26,
            onTap: chosen == null ? () => onPick(i) : null,
          ),
        ],
        if (chosen != null && detail != null) ...[
          const SizedBox(height: 24),
          Divider(height: 1, color: context.kc.line),
          const SizedBox(height: 16),
          VocabAnswer(detail!.entry, romaji: romaji, kanji: detail!.kanji),
        ],
      ]);
}
