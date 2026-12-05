import 'package:material_ui/material_ui.dart';

import '../kanji_detail_controller.dart';

/// Dialog edit arti dan bacaan utama. Dialog memiliki controller teksnya sendiri,
/// jadi aman dibuang setelah animasi tutup selesai.
class EditKanjiDialog extends StatefulWidget {
  const EditKanjiDialog({super.key, required this.meaning, required this.reading});

  final String meaning, reading;

  static Future<EditResult?> show(BuildContext context, {required String meaning, required String reading}) =>
      showDialog<EditResult>(context: context, builder: (_) => EditKanjiDialog(meaning: meaning, reading: reading));

  @override
  State<EditKanjiDialog> createState() => _EditKanjiDialogState();
}

class _EditKanjiDialogState extends State<EditKanjiDialog> {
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
              decoration: const InputDecoration(labelText: 'Bacaan utama', helperText: 'Pisahkan dengan koma'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => _close(true), child: const Text('Kembalikan asli')),
          TextButton(onPressed: () => _close(false), child: const Text('Simpan')),
        ],
      );
}
