import 'package:material_ui/material_ui.dart';

/// Hasil dialog edit arti dan bacaan.
typedef EditResult = ({bool reset, String meaning, String reading});

/// Dialog edit arti dan bacaan (kanji atau kata). Dialog memiliki controller teksnya sendiri,
/// jadi aman dibuang setelah animasi tutup selesai.
class EditMeaningDialog extends StatefulWidget {
  const EditMeaningDialog({
    super.key,
    required this.meaning,
    required this.reading,
    this.readingLabel = 'Bacaan utama',
    this.readingHelper = 'Pisahkan dengan koma',
  });

  final String meaning, reading, readingLabel;
  final String? readingHelper;

  static Future<EditResult?> show(
    BuildContext context, {
    required String meaning,
    required String reading,
    String readingLabel = 'Bacaan utama',
    String? readingHelper = 'Pisahkan dengan koma',
  }) =>
      showDialog<EditResult>(
        context: context,
        builder: (_) => EditMeaningDialog(
          meaning: meaning,
          reading: reading,
          readingLabel: readingLabel,
          readingHelper: readingHelper,
        ),
      );

  @override
  State<EditMeaningDialog> createState() => _EditMeaningDialogState();
}

class _EditMeaningDialogState extends State<EditMeaningDialog> {
  late final _meaning = TextEditingController(text: widget.meaning);
  late final _reading = TextEditingController(text: widget.reading);

  @override
  void dispose() {
    _meaning.dispose();
    _reading.dispose();
    super.dispose();
  }

  void _close(bool reset) =>
      Navigator.pop<EditResult>(context, (reset: reset, meaning: _meaning.text.trim(), reading: _reading.text.trim()));

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit arti dan bacaan'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: _meaning, decoration: const InputDecoration(labelText: 'Arti')),
            const SizedBox(height: 12),
            TextField(
              controller: _reading,
              decoration: InputDecoration(labelText: widget.readingLabel, helperText: widget.readingHelper),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => _close(true), child: const Text('Kembalikan asli')),
          TextButton(onPressed: () => _close(false), child: const Text('Simpan')),
        ],
      );
}
