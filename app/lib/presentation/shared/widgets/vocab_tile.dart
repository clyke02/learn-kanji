import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Satu baris kata: tulisan, bacaan, arti, dan level (kata JMdict tanpa level). Dipakai di kamus dan contoh di detail kanji.
class VocabTile extends StatelessWidget {
  const VocabTile(this.e, {super.key, this.onTap, this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10)});

  final VocabEntry e;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: padding,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.end, children: [
                      Text(e.written, style: context.kanjiStyle(22)),
                      if (e.reading != e.written)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(e.reading, style: context.captionStyle.copyWith(fontFamilyFallback: const [kanjiFont])),
                        ),
                    ]),
                    Text(e.meaning, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.bodyStyle),
                  ]),
                ),
                if (e.level > 0) ...[
                  const SizedBox(width: 8),
                  Text('N${e.level}', style: context.labelStyle.copyWith(fontSize: 13)),
                ],
              ]),
            ),
          ),
        ),
      );
}
