import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'genko_box.dart';

/// Satu kata ditulis di kotak 原稿用紙, satu karakter per kotak. Kotak mengecil sampai [minCell]
/// supaya kata muat satu baris; kata yang lebih panjang turun ke baris berikutnya.
class WordBoxes extends StatelessWidget {
  const WordBoxes(this.word, {super.key, this.cell = 72, this.minCell = 48});

  final String word;
  final double cell, minCell;

  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final chars = word.characters.toList();
    return Semantics(
      label: word,
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, box) {
          final fit = (box.maxWidth - _gap * (chars.length - 1)) / chars.length;
          final size = max(minCell, min(cell, fit)).floorToDouble();
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: _gap,
            runSpacing: _gap,
            children: [for (final c in chars) GenkoBox(c, size: size)],
          );
        }),
      ),
    );
  }
}
