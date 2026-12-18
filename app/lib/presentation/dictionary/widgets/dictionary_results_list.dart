import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/navigation.dart';
import '../../kanji_detail/kanji_detail_screen.dart';
import '../../shared/widgets/vocab_tile.dart';
import '../../vocab_detail/vocab_detail_screen.dart';
import '../dictionary_controller.dart';
import 'kanji_result_tile.dart';
import 'result_section_header.dart';

/// Hasil kamus: pesan kanji yang tidak ada di data, lalu bagian Kanji dan Kosakata.
/// Bagian yang kosong tidak ditampilkan.
class DictionaryResultsList extends StatelessWidget {
  const DictionaryResultsList(this.r, {super.key});

  final DictionaryResults r;

  @override
  Widget build(BuildContext context) {
    final divider = Divider(height: 1, color: context.kc.line);
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      for (final ch in r.missing)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text('$ch tidak ada di data kamus.', style: context.mutedStyle),
        ),
      if (r.kanji.isNotEmpty) ...[
        const ResultSectionHeader('Kanji', first: true),
        for (final (i, d) in r.kanji.indexed) ...[
          if (i > 0) divider,
          KanjiResultTile(d, onTap: () => context.push<void>(KanjiDetailScreen(d.literal))),
        ],
      ],
      if (r.vocab.isNotEmpty) ...[
        ResultSectionHeader('Kosakata', first: r.kanji.isEmpty),
        for (final (i, e) in r.vocab.indexed) ...[
          if (i > 0) divider,
          VocabTile(e, onTap: () => context.push<void>(VocabDetailScreen(e.id))),
        ],
      ],
    ]);
  }
}
