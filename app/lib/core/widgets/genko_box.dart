import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Kotak 原稿用紙: tepi genko 2 px, garis bantu tengah putus-putus, kanji Mincho 0,7× kotak.
class GenkoBox extends StatelessWidget {
  const GenkoBox(this.literal, {super.key, this.size = 168, this.fontFamily = kanjiFont});

  final String literal;
  final double size;
  final String fontFamily;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GenkoPainter(border: c.genko, guide: c.genkoGuide),
        child: Center(
          child: Text(
            literal,
            style: TextStyle(
              fontFamily: fontFamily,
              fontWeight: FontWeight.w600,
              fontSize: size * 0.7,
              height: 1,
              color: c.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _GenkoPainter extends CustomPainter {
  _GenkoPainter({required this.border, required this.guide});

  final Color border, guide;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(Offset.zero & size, edge);
    final dash = Paint()
      ..color = guide
      ..strokeWidth = 1;
    const on = 4.0, off = 4.0;
    for (var x = 0.0; x < size.width; x += on + off) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + on, size.height / 2), dash);
    }
    for (var y = 0.0; y < size.height; y += on + off) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + on), dash);
    }
  }

  @override
  bool shouldRepaint(_GenkoPainter old) => old.border != border || old.guide != guide;
}
