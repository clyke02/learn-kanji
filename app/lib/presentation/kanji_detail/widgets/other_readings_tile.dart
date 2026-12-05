import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/entities/entities.dart';
import '../../shared/widgets/reading_lines.dart';

class OtherReadingsTile extends StatelessWidget {
  const OtherReadingsTile(this.readings, {super.key, required this.romaji});

  final List<Reading> readings;
  final bool romaji;

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('Bacaan lain', style: context.bodyStyle.copyWith(fontSize: 15)),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [ReadingLines(readings, romaji: romaji)],
        ),
      );
}
