import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import '../../session/widgets/choice_option.dart';

/// Satu soal: label dan perintah gaya JLPT (spec 3.3), kalimat dengan kata yang digarisbawahi, 4 opsi.
class ExamQuestionView extends StatelessWidget {
  const ExamQuestionView({super.key, required this.question, required this.level, required this.onPick});

  final ExamQuestion question;
  final int level;
  final ValueChanged<int> onPick;

  bool get _baca => question.kind == CardKind.baca;

  /// N5 dan N4 memakai hiragana, seperti lembar soal JLPT level itu.
  String get _label => '${level >= 4 ? 'もんだい' : '問題'}${_baca ? 1 : 2}';

  String get _instruction => switch ((level >= 4, _baca)) {
        (true, true) => '＿＿の ことばは ひらがなで どう かきますか。',
        (true, false) => '＿＿の ことばは どう かきますか。',
        (false, true) => '＿＿の言葉の読み方として最もよいものを一つ選びなさい。',
        (false, false) => '＿＿の言葉を漢字で書くとき、最もよいものを一つ選びなさい。',
      };

  @override
  Widget build(BuildContext context) {
    final q = question;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_label, style: context.mutedStyle),
      const SizedBox(height: 4),
      Text(_instruction, style: context.bodyStyle),
      const SizedBox(height: 24),
      Text.rich(
        TextSpan(children: [
          TextSpan(text: q.before),
          TextSpan(
            text: q.target,
            style: TextStyle(decoration: TextDecoration.underline, decorationColor: context.kc.ink),
          ),
          TextSpan(text: q.after),
        ]),
        style: context.kanjiStyle(22),
      ),
      const SizedBox(height: 24),
      for (final (i, text) in q.options.indexed) ...[
        if (i > 0) const SizedBox(height: 8),
        ChoiceOption(text: text, romaji: '', mark: OptionMark.none, fontSize: _baca ? 22 : 26, onTap: () => onPick(i)),
      ],
    ]);
  }
}
