import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';

/// Baris ON / KUN, masing-masing berisi bacaan (dengan romaji kalau diaktifkan).
class ReadingLines extends StatelessWidget {
  const ReadingLines(this.readings, {super.key, required this.romaji});

  final List<Reading> readings;
  final bool romaji;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final kind in const ['on', 'kun'])
          if (readings.where((r) => r.kind == kind).toList() case final rs when rs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 44, child: Text(kind.toUpperCase(), style: context.smallStyle.copyWith(height: 1.8))),
                Expanded(
                  child: Text(
                    rs.map((r) => formatReading(r, romaji: romaji)).join('、 '),
                    style: context.bodyStyle.copyWith(fontFamilyFallback: const [kanjiFont]),
                  ),
                ),
              ]),
            ),
      ]);
}

String formatReading(Reading r, {required bool romaji}) =>
    romaji && r.romaji.isNotEmpty ? '${r.kana} ${r.romaji}' : r.kana;
