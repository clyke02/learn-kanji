import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/genko_box.dart';
import '../../../domain/entities/entities.dart';
import '../../shared/widgets/kanji_answer.dart';

/// Kartu ulangan: kanji saja, lalu jawabannya setelah dibuka.
class ReviewView extends StatelessWidget {
  const ReviewView({super.key, required this.detail, required this.revealed, required this.romaji});

  final KanjiDetail detail;
  final bool revealed;
  final bool romaji;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 8),
        Center(child: GenkoBox(detail.literal, size: 168)),
        const SizedBox(height: 24),
        if (revealed)
          KanjiAnswer(detail, romaji: romaji)
        else
          Text('Ingat arti dan bacaannya', textAlign: TextAlign.center, style: context.mutedStyle.copyWith(fontSize: 16)),
      ]);
}
