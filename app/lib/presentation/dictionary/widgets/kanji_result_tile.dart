import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/srs.dart';

String statusLabel(KanjiDetail d) {
  final card = d.card;
  if (card == null) return 'belum';
  return Srs.isMastered(card) ? 'dikuasai' : 'dipelajari';
}

/// Satu baris hasil kamus: kanji, arti, bacaan utama, level (kalau di jalur belajar), status.
class KanjiResultTile extends StatelessWidget {
  const KanjiResultTile(this.d, {super.key, required this.onTap});

  final KanjiDetail d;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                SizedBox(width: 48, child: Text(d.literal, style: context.kanjiStyle(28))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.meaning, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.bodyStyle),
                    Text(
                      d.primaryReadings.map((r) => r.kana).join('、 '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.captionStyle.copyWith(fontFamilyFallback: const [kanjiFont]),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (d.level > 0) Text('N${d.level}', style: context.labelStyle.copyWith(fontSize: 13)),
                  Text(statusLabel(d), style: context.smallStyle),
                ]),
              ]),
            ),
          ),
        ),
      );
}
