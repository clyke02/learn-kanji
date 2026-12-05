import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../settings_controller.dart';

/// "Backup progres" dan "Pulihkan dari backup", lengkap dengan dialog dan pesannya.
class BackupSection extends StatelessWidget {
  const BackupSection({super.key, required this.controller, required this.lastBackupAt});

  final SettingsController controller;
  final DateTime? lastBackupAt;

  Future<void> _backup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (await controller.backup()) messenger.showSnackBar(const SnackBar(content: Text('Backup dibuat.')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Backup gagal dibuat.')));
    }
  }

  Future<void> _restore(BuildContext context) async {
    final f = await controller.pickBackupFile();
    if (f == null || !context.mounted) return;
    final invalid = await controller.checkBackup(f);
    if (!context.mounted) return;
    if (invalid != null) {
      return showMessageDialog(context, title: 'Backup tidak bisa dipakai', message: invalid);
    }
    final ok = await showConfirmDialog(
      context,
      title: 'Pulihkan dari backup',
      message: 'Progres di HP ini akan diganti dengan isi backup. Lanjutkan?',
      cancelLabel: 'Batal',
      confirmLabel: 'Pulihkan',
    );
    if (!ok) return;
    final error = await controller.restore(f);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text('Data', style: context.captionStyle.copyWith(fontWeight: FontWeight.w600)),
        ),
        ListTile(
          title: Text('Backup progres', style: context.bodyStyle),
          subtitle: Text(
            lastBackupAt == null ? 'Belum pernah backup.' : 'Terakhir: ${formatTanggalPendek(lastBackupAt!)}',
            style: context.captionStyle,
          ),
          onTap: () => _backup(context),
        ),
        ListTile(title: Text('Pulihkan dari backup', style: context.bodyStyle), onTap: () => _restore(context)),
      ]);
}
