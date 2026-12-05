import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/word_boxes.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/session_engine.dart';
import '../../shared/widgets/vocab_answer.dart';

/// Pengenalan satu kata baru: tulisan di kotak, bacaan, arti, dan kanji penyusunnya.
class VocabLessonView extends StatelessWidget {
  const VocabLessonView({super.key, required this.step, required this.detail, required this.romaji});

  final LessonStep step;
  final VocabDetail detail;
  final bool romaji;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Kata baru ${step.index} / ${step.groupSize}', style: context.mutedStyle.copyWith(fontSize: 14)),
        const SizedBox(height: 16),
        WordBoxes(detail.entry.written),
        const SizedBox(height: 28),
        VocabAnswer(detail.entry, romaji: romaji, kanji: detail.kanji),
      ]);
}
