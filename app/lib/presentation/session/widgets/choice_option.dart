import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Keadaan satu opsi setelah soal dijawab. Ditandai dengan teks dan ikon, bukan warna merah:
/// merah cap hanya untuk tombol Lupa (spec 10.1).
enum OptionMark { none, correct, chosenWrong, other }

class ChoiceOption extends StatelessWidget {
  const ChoiceOption({
    super.key,
    required this.text,
    required this.romaji,
    required this.mark,
    required this.onTap,
    this.fontSize = 22,
  });

  final String text;
  final String romaji;
  final OptionMark mark;
  final VoidCallback? onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final faded = mark == OptionMark.other || mark == OptionMark.chosenWrong;
    final color = faded ? c.muted : c.ink;
    final side = switch (mark) {
      OptionMark.correct => BorderSide(color: c.ink, width: 2),
      OptionMark.none => BorderSide(color: c.border),
      _ => BorderSide(color: c.line),
    };
    final (IconData, String)? label = switch (mark) {
      OptionMark.correct => (Icons.check, 'Jawaban benar'),
      OptionMark.chosenWrong => (Icons.close, 'Pilihanmu'),
      _ => null,
    };
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        alignment: Alignment.centerLeft,
        side: side,
        foregroundColor: c.ink,
        disabledForegroundColor: color,
      ),
      // Penanda di bawah teks, bukan di kanan, supaya opsi panjang tetap muat di layar 320 dp.
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          text,
          style: context.kanjiStyle(fontSize, color: color).copyWith(
                decoration: mark == OptionMark.chosenWrong ? TextDecoration.lineThrough : null,
                decorationColor: c.muted,
              ),
        ),
        if (romaji.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(romaji, style: context.captionStyle),
        ],
        if (label != null) ...[
          const SizedBox(height: 6),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(label.$1, size: 18, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label.$2, style: context.captionStyle.copyWith(color: color, fontWeight: FontWeight.w600)),
            ),
          ]),
        ],
      ]),
    );
  }
}
