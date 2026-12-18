import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/genko_box.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/session_engine.dart';
import '../../shared/widgets/kanji_answer.dart';
import '../../writing/writing_screen.dart';

/// Pengenalan satu kanji baru: kotak, arti, bacaan, bagian, kanji mirip, latihan menulis, dan kolom mnemonik.
class LessonView extends StatelessWidget {
  const LessonView({super.key, required this.step, required this.detail, required this.romaji, required this.mnemonic});

  final LessonStep step;
  final KanjiDetail detail;
  final bool romaji;
  final TextEditingController mnemonic;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Kanji baru ${step.index} / ${step.groupSize}', style: context.mutedStyle.copyWith(fontSize: 14)),
        const SizedBox(height: 8),
        Center(child: GenkoBox(detail.literal, size: 168)),
        const SizedBox(height: 24),
        KanjiAnswer(detail, romaji: romaji),
        if (detail.similar.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Mirip: ${detail.similar.join('  ')}', style: context.mutedStyle.copyWith(fontSize: 14)),
        ],
        if (detail.hasStrokes) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => context.push<void>(WritingScreen(detail.literal)),
            child: const Text('Latihan menulis'),
          ),
        ],
        const SizedBox(height: 20),
        TextField(
          controller: mnemonic,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Mnemonik kamu (opsional)'),
        ),
      ]);
}
