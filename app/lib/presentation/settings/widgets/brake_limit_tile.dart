import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

class BrakeLimitTile extends StatelessWidget {
  const BrakeLimitTile({super.key, required this.value, required this.options, required this.onChanged});

  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text('Batas rem ulangan', style: context.bodyStyle),
        subtitle: Text('Kalau ulangan menumpuk melewati batas ini, kanji baru dikurangi.', style: context.captionStyle),
        trailing: DropdownButton<int>(
          value: options.contains(value) ? value : null,
          underline: const SizedBox.shrink(),
          items: [for (final v in options) DropdownMenuItem(value: v, child: Text(v == 0 ? 'Mati' : '$v'))],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
}
