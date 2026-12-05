import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/date_format.dart';

/// "Pengingat harian": ketuk untuk memilih jam, "Matikan" untuk berhenti.
class ReminderTile extends StatelessWidget {
  const ReminderTile({super.key, required this.minutes, required this.onChanged});

  /// Menit sejak 00.00; null = mati.
  final int? minutes;

  /// Mengembalikan pesan galat (mis. izin ditolak), atau null kalau tersimpan.
  final Future<String?> Function(int? minutes) onChanged;

  /// Jam awal di pemilih kalau pengingat belum pernah diatur.
  static const _defaultMinutes = 19 * 60;

  Future<void> _pick(BuildContext context) async {
    final m = minutes ?? _defaultMinutes;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      helpText: 'Jam pengingat',
      cancelText: 'Batal',
      confirmText: 'Simpan',
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null && context.mounted) await _apply(context, t.hour * 60 + t.minute);
  }

  Future<void> _apply(BuildContext context, int? value) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await onChanged(value);
    if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final on = minutes;
    return ListTile(
      title: Text('Pengingat harian', style: context.bodyStyle),
      subtitle: Text(on == null ? 'Mati' : formatClock(on), style: context.captionStyle),
      trailing: on == null ? null : TextButton(onPressed: () => _apply(context, null), child: const Text('Matikan')),
      onTap: () => _pick(context),
    );
  }
}
