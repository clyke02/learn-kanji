import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import '../../shared/widgets/vocab_tile.dart';

/// Contoh kata yang memakai kanji ini (maksimal tiga, dari pipeline).
class ExampleVocab extends StatelessWidget {
  const ExampleVocab(this.examples, {super.key, required this.onOpen});

  final List<VocabEntry> examples;
  final ValueChanged<VocabEntry> onOpen;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Contoh kosakata', style: context.mutedStyle.copyWith(fontSize: 14)),
        for (final e in examples)
          VocabTile(e, onTap: () => onOpen(e), padding: const EdgeInsets.symmetric(vertical: 8)),
      ]);
}
