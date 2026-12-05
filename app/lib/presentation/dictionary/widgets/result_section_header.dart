import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Judul bagian hasil kamus ("Kanji", "Kosakata").
class ResultSectionHeader extends StatelessWidget {
  const ResultSectionHeader(this.title, {super.key, this.first = false});

  final String title;

  /// Bagian pertama tidak butuh jarak atas sebesar bagian berikutnya.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, first ? 8 : 24, 16, 4),
        child: Semantics(header: true, child: Text(title, style: context.labelStyle.copyWith(color: context.kc.muted))),
      );
}
