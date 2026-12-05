import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Kanji yang bentuknya mirip; masing-masing bisa diketuk.
class SimilarKanji extends StatelessWidget {
  const SimilarKanji(this.similar, {super.key, required this.onOpen});

  final List<String> similar;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Mirip', style: context.mutedStyle.copyWith(fontSize: 14)),
        Wrap(spacing: 4, children: [
          for (final s in similar)
            TextButton(
              onPressed: () => onOpen(s),
              child: Text(s, style: context.kanjiStyle(24)),
            ),
        ]),
      ]);
}
