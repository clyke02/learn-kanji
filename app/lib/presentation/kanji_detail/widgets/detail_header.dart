import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/genko_box.dart';
import '../../../domain/entities/entities.dart';

/// Kotak besar, contoh tulisan tangan (Klee One), level, dan jumlah coretan.
class DetailHeader extends StatelessWidget {
  const DetailHeader(this.d, {super.key});

  final KanjiDetail d;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          GenkoBox(d.literal, size: 140),
          const SizedBox(width: 20),
          // Flexible: di layar 320 dp dengan teks besar, keterangan turun baris, bukan meluap.
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GenkoBox(d.literal, size: 64, fontFamily: handFont),
              const SizedBox(height: 6),
              Text('Bentuk tulisan tangan', style: context.smallStyle),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Text('${d.level > 0 ? 'N${d.level}' : 'di luar jalur belajar'} · ${d.strokes} coretan',
            style: context.mutedStyle.copyWith(fontSize: 14)),
      ]);
}
