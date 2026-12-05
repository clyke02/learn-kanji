import 'package:material_ui/material_ui.dart';

/// Area tombol di bawah layar: lebar penuh, jarak seragam.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(24, 8, 24, 16)});

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, w) in children.indexed) ...[if (i > 0) const SizedBox(height: 8), w],
        ]),
      );
}
