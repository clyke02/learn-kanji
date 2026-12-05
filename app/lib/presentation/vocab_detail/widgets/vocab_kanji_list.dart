import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Kanji penyusun kata, satu baris per kanji. Kanji di luar data aplikasi (artinya kosong) tidak bisa diketuk.
class VocabKanjiList extends StatelessWidget {
  const VocabKanjiList(this.kanji, {super.key, required this.onOpen});

  final List<({String literal, String meaning})> kanji;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Kanji', style: context.mutedStyle.copyWith(fontSize: 14)),
        for (final k in kanji)
          Semantics(
            container: true,
            button: k.meaning.isNotEmpty,
            label: 'Kanji ${k.literal} ${k.meaning}'.trim(),
            excludeSemantics: true,
            child: InkWell(
              onTap: k.meaning.isEmpty ? null : () => onOpen(k.literal),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(children: [
                  SizedBox(width: 40, child: Text(k.literal, style: context.kanjiStyle(24))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      k.meaning.isEmpty ? 'tidak ada di data aplikasi' : k.meaning,
                      style: k.meaning.isEmpty ? context.smallStyle : context.bodyStyle,
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]);
}
